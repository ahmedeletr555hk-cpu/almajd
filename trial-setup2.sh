#!/usr/bin/env bash
# Al-Majd dummy trial setup: role claims + dummy Firestore data + a real permission check.
# Runs in the owner's own Cloud Shell. Touches only example.test accounts and dummy documents.
set -u
P=al-majd-academy
HDR=(-H "x-goog-user-project: $P")
TOK=$(gcloud auth print-access-token) || { echo "FAIL: gcloud token"; exit 1; }
AUTH=(-H "Authorization: Bearer $TOK" -H "Content-Type: application/json")
B="https://identitytoolkit.googleapis.com/v1/projects/$P"
FS="https://firestore.googleapis.com/v1/projects/$P/databases/(default)/documents"
KEY=$(curl -s https://ahmedeletr555hk-cpu.github.io/almajd/firebase-config.js | grep -o 'apiKey: *"[^"]*"' | head -1 | cut -d'"' -f2)
[ -z "$KEY" ] && { echo "FAIL: no apiKey"; exit 1; }

# local-part  role  teacher-local-part  active
TABLE="admin admin - yes
teacher1 teacher - yes
teacher2 teacher - yes
student1 student teacher1 yes
student2 student teacher2 yes
student3 student teacher1 yes
student4 student teacher2 no"

declare -A UID ROLE TEACHER ACTIVE
while read -r n r t a; do
  [ -z "${n:-}" ] && continue
  e="$n@example.test"
  u=$(curl -s "${AUTH[@]}" "${HDR[@]}" -d "{\"email\":[\"$e\"]}" "$B/accounts:lookup" | jq -r '.users[0].localId // empty')
  if [ -z "$u" ]; then echo "MISSING $e"; continue; fi
  UID[$n]=$u; ROLE[$n]=$r; TEACHER[$n]=$t; ACTIVE[$n]=$a
done <<< "$TABLE"

# 1) role claims; student4 is left with none on purpose (tests a revoked role)
for n in "${!UID[@]}"; do
  if [ "$n" = student4 ]; then
    curl -s -o /dev/null "${AUTH[@]}" "${HDR[@]}" -d "{\"localId\":\"${UID[$n]}\",\"customAttributes\":\"\"}" "$B/accounts:update"
    continue
  fi
  curl -s -o /dev/null "${AUTH[@]}" "${HDR[@]}" \
    -d "{\"localId\":\"${UID[$n]}\",\"customAttributes\":\"{\\\"role\\\":\\\"${ROLE[$n]}\\\"}\"}" \
    "$B/accounts:update"
done
echo "claims: set on 6 accounts, cleared on student4"

# 2) fresh trial passwords for the three accounts we test
declare -A PW
for n in teacher1 student1 student4; do
  PW[$n]=$(openssl rand -hex 10)
  curl -s -o /dev/null "${AUTH[@]}" "${HDR[@]}" \
    -d "{\"localId\":\"${UID[$n]}\",\"password\":\"${PW[$n]}\"}" "$B/accounts:update"
done
echo "passwords: rotated for teacher1, student1, student4 (not printed)"

# 3) dummy Firestore data
for n in student1 student2 student3 student4; do
  t=${TEACHER[$n]}
  curl -s -o /dev/null -X PATCH "${AUTH[@]}" "${HDR[@]}" \
    -d "{\"fields\":{\"name\":{\"stringValue\":\"$n\"},\"teacherUid\":{\"stringValue\":\"${UID[$t]}\"},\"active\":{\"booleanValue\":$([ "${ACTIVE[$n]}" = yes ] && echo true || echo false)}}}" \
    "$FS/students/${UID[$n]}"
done
i=0
for n in student1 student1 student2 student3; do
  i=$((i+1))
  curl -s -o /dev/null -X PATCH "${AUTH[@]}" "${HDR[@]}" \
    -d "{\"fields\":{\"studentUid\":{\"stringValue\":\"${UID[$n]}\"},\"title\":{\"stringValue\":\"dummy lesson $i\"},\"date\":{\"stringValue\":\"2026-12-3$i\"}}}" \
    "$FS/lessons/L00$i"
done
echo "data: 4 dummy students + 4 dummy lessons written"

# 4) real permission check with real ID tokens
signin() {
  curl -s -d "{\"email\":\"$1@example.test\",\"password\":\"$2\",\"returnSecureToken\":true}" \
    "https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=$KEY" | jq -r '.idToken // empty'
}
q() {
  curl -s -X POST -H "Authorization: Bearer $1" -H "Content-Type: application/json" \
    -d "{\"structuredQuery\":{\"from\":[{\"collectionId\":\"$2\"}],\"where\":{\"fieldFilter\":{\"field\":{\"fieldPath\":\"$3\"},\"op\":\"EQUAL\",\"value\":{\"stringValue\":\"$4\"}}}}}" \
    "$FS:runQuery"
}
checkq() { # token collection field value label
  local resp
  resp=$(q "$1" "$2" "$3" "$4")
  if echo "$resp" | jq -e '.error' >/dev/null 2>&1; then
    echo "CHECK $5: denied ($(echo "$resp" | jq -r '.error.status // .error.code'))"
  else
    echo "CHECK $5: rows = $(echo "$resp" | jq -r '[.[] | select(.document)] | length')"
  fi
}

T1=$(signin teacher1 "${PW[teacher1]}")
if [ -n "$T1" ]; then
  checkq "$T1" students teacherUid "${UID[teacher1]}" "teacher1 own students (expect 2)"
  checkq "$T1" students teacherUid "${UID[teacher2]}" "teacher1 asking teacher2 students (expect 0 or denied)"
else echo "CHECK teacher1: sign-in failed"; fi

S1=$(signin student1 "${PW[student1]}")
if [ -n "$S1" ]; then
  checkq "$S1" lessons studentUid "${UID[student1]}" "student1 own lessons (expect 2)"
  checkq "$S1" lessons studentUid "${UID[student2]}" "student1 asking student2 lessons (expect 0 or denied)"
else echo "CHECK student1: sign-in failed"; fi

S4=$(signin student4 "${PW[student4]}")
if [ -n "$S4" ]; then
  checkq "$S4" lessons studentUid "${UID[student4]}" "student4 with no claim (expect denied)"
else echo "CHECK student4: sign-in failed"; fi

echo ""
echo "portal login (use these in the trial sign-in box, do not post them in the group):"
echo "  teacher1@example.test  ${PW[teacher1]}"
echo "  student1@example.test  ${PW[student1]}"
echo "done."
