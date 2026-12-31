#!/usr/bin/env bash
# Closing tests on the dummy trial data:
#   1) move student3 from teacher1 to teacher2
#   2) disable student2: clear its role claim and revoke its refresh tokens
#   3) set fresh passwords on teacher2 and student2 so the browser checks can run
# Touches only the seven example.test accounts and the dummy students/lessons documents.
set -u
P=al-majd-academy
TOK=$(gcloud auth print-access-token 2>/dev/null | tail -1)
H=(-H "x-goog-user-project: $P" -H "Authorization: Bearer $TOK" -H "Content-Type: application/json")
B="https://identitytoolkit.googleapis.com/v1/projects/$P"
FS="https://firestore.googleapis.com/v1/projects/$P/databases/(default)/documents"

uid() { curl -s "${H[@]}" -d "{\"email\":[\"$1@example.test\"]}" "$B/accounts:lookup" | jq -r '.users[0].localId // empty'; }

T2=$(uid teacher2); S2=$(uid student2); S3=$(uid student3)
echo "teacher2 uid found: $([ -n "$T2" ] && echo yes || echo NO)"
echo "student2 uid found: $([ -n "$S2" ] && echo yes || echo NO)"
echo "student3 uid found: $([ -n "$S3" ] && echo yes || echo NO)"
[ -z "$T2" ] || [ -z "$S2" ] || [ -z "$S3" ] && exit 1

# 1) move student3 to teacher2
curl -s -o /dev/null -w 'move student3 -> teacher2: HTTP %{http_code}\n' -X PATCH "${H[@]}" \
  -d "{\"fields\":{\"teacherUid\":{\"stringValue\":\"$T2\"}}}" \
  "$FS/students/$S3?updateMask.fieldPaths=teacherUid"

# 2) disable student2: clear the claim and revoke its refresh tokens
NOW=$(date +%s)
curl -s -o /dev/null -w 'disable student2 (claim cleared + tokens revoked): HTTP %{http_code}\n' "${H[@]}" \
  -d "{\"localId\":\"$S2\",\"customAttributes\":\"\",\"validSince\":\"$NOW\"}" "$B/accounts:update"

# 3) passwords for the browser checks
PT=$(openssl rand -hex 10); PS=$(openssl rand -hex 10)
curl -s -o /dev/null "${H[@]}" -d "{\"localId\":\"$T2\",\"password\":\"$PT\"}" "$B/accounts:update"
curl -s -o /dev/null "${H[@]}" -d "{\"localId\":\"$S2\",\"password\":\"$PS\"}" "$B/accounts:update"

echo "teacher2@example.test $PT"
echo "student2@example.test $PS"
echo "done."
