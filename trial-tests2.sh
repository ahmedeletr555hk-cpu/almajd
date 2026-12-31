#!/usr/bin/env bash
# Clear student2's role claim and revoke its tokens, printing each raw API answer.
set -u
P=al-majd-academy
TOK=$(gcloud auth print-access-token 2>/dev/null | tail -1)
H=(-H "x-goog-user-project: $P" -H "Authorization: Bearer $TOK" -H "Content-Type: application/json")
B="https://identitytoolkit.googleapis.com/v1/projects/$P"
S2=$(curl -s "${H[@]}" -d '{"email":["student2@example.test"]}' "$B/accounts:lookup" | jq -r '.users[0].localId // empty')
echo "student2 uid found: $([ -n "$S2" ] && echo yes || echo NO)"
NOW=$(date +%s)
echo "--- clear claim:"
curl -s -w '\nHTTP %{http_code}\n' "${H[@]}" -d "{\"localId\":\"$S2\",\"customAttributes\":\"\"}" "$B/accounts:update" | head -c 400
echo "--- revoke tokens:"
curl -s -w '\nHTTP %{http_code}\n' "${H[@]}" -d "{\"localId\":\"$S2\",\"validSince\":\"$NOW\"}" "$B/accounts:update" | head -c 400
echo "--- state now:"
curl -s "${H[@]}" -d '{"email":["student2@example.test"]}' "$B/accounts:lookup" | jq -c '.users[0] | {customAttributes, validSince, disabled}'
