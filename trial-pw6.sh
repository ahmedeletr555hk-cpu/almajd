#!/usr/bin/env bash
# Look student4 up by email, set a fresh password, print uid and password.
set -u
P=al-majd-academy
TOK=$(gcloud auth print-access-token 2>/dev/null | tail -1)
H=(-H "x-goog-user-project: $P" -H "Authorization: Bearer $TOK" -H "Content-Type: application/json")
U=$(curl -s "${H[@]}" -d '{"email":["student4@example.test"]}' "https://identitytoolkit.googleapis.com/v1/projects/$P/accounts:lookup" | jq -r '.users[0].localId // empty')
echo "uid=$U"
[ -z "$U" ] && exit 1
P4=$(openssl rand -hex 10)
curl -s -o /dev/null -w 'update HTTP %{http_code}\n' "${H[@]}" -d "{\"localId\":\"$U\",\"password\":\"$P4\"}" "https://identitytoolkit.googleapis.com/v1/projects/$P/accounts:update"
echo "student4@example.test $P4"
