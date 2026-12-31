#!/usr/bin/env bash
# Reset the password on the single no-claim trial account and print it, nothing else.
set -u
P=al-majd-academy
TOK=$(gcloud auth print-access-token) || exit 1
H=(-H "x-goog-user-project: $P" -H "Authorization: Bearer $TOK" -H "Content-Type: application/json")
P4=$(openssl rand -hex 10)
curl -s -o /dev/null "${H[@]}" -d "{\"localId\":\"0BYIyxftpD6dsUgIW53U5fYfWaRk2\",\"password\":\"$P4\"}" "https://identitytoolkit.googleapis.com/v1/projects/$P/accounts:update"
echo "student4@example.test $P4"
