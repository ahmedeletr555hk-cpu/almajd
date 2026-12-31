#!/usr/bin/env bash
# Reset the password on the single no-claim trial account, print the raw API answer and the new password.
set -u
P=al-majd-academy
TOK=$(gcloud auth print-access-token 2>/dev/null | tail -1)
echo "tokenlen=${#TOK}"
P4=$(openssl rand -hex 10)
curl -s -w '\nHTTP %{http_code}\n' \
  -H "x-goog-user-project: $P" -H "Authorization: Bearer $TOK" -H "Content-Type: application/json" \
  -d "{\"localId\":\"0BYIyxftpD6dsUgIW53U5fYfWaRk2\",\"password\":\"$P4\"}" \
  "https://identitytoolkit.googleapis.com/v1/projects/$P/accounts:update" | head -c 500
echo "student4@example.test $P4"
