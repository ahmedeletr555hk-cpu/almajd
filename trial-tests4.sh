#!/usr/bin/env bash
# Create one fully-populated dummy lesson for student1 (teacher1's student) so the
# positive teacher-write path can be retested: studentUid, teacherUid, title, date,
# status and startsAt are all present, matching what the v2 rules require.
set -u
P=al-majd-academy
TOK=$(gcloud auth print-access-token 2>/dev/null | tail -1)
H=(-H "x-goog-user-project: $P" -H "Authorization: Bearer $TOK" -H "Content-Type: application/json")
B="https://identitytoolkit.googleapis.com/v1/projects/$P"
FS="https://firestore.googleapis.com/v1/projects/$P/databases/(default)/documents"
uid() { curl -s "${H[@]}" -d "{\"email\":[\"$1@example.test\"]}" "$B/accounts:lookup" | jq -r '.users[0].localId // empty'; }
S1=$(uid student1); T1=$(uid teacher1)
echo "student1 found: $([ -n "$S1" ] && echo yes || echo NO), teacher1 found: $([ -n "$T1" ] && echo yes || echo NO)"
[ -z "$S1" ] || [ -z "$T1" ] && exit 1
curl -s -o /dev/null -w 'create full lesson L005: HTTP %{http_code}\n' -X PATCH "${H[@]}" \
  -d "{\"fields\":{\"studentUid\":{\"stringValue\":\"$S1\"},\"teacherUid\":{\"stringValue\":\"$T1\"},\"title\":{\"stringValue\":\"full dummy lesson\"},\"date\":{\"stringValue\":\"2026-12-31\"},\"status\":{\"stringValue\":\"scheduled\"},\"startsAt\":{\"timestampValue\":\"2026-12-31T15:00:00Z\"},\"attendance\":{\"stringValue\":\"pending\"}}}" \
  "$FS/lessons/L005"
echo "done."
