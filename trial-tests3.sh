#!/usr/bin/env bash
# Give student2 an empty claim object (no role) and confirm the stored state.
set -u
P=al-majd-academy
TOK=$(gcloud auth print-access-token 2>/dev/null | tail -1)
H=(-H "x-goog-user-project: $P" -H "Authorization: Bearer $TOK" -H "Content-Type: application/json")
B="https://identitytoolkit.googleapis.com/v1/projects/$P"
S2=$(curl -s "${H[@]}" -d '{"email":["student2@example.test"]}' "$B/accounts:lookup" | jq -r '.users[0].localId // empty')
curl -s -o /dev/null -w 'set empty claims: HTTP %{http_code}\n' "${H[@]}" -d "{\"localId\":\"$S2\",\"customAttributes\":\"{}\"}" "$B/accounts:update"
curl -s "${H[@]}" -d '{"email":["student2@example.test"]}' "$B/accounts:lookup" | jq -c '.users[0] | {customAttributes, validSince, disabled}'
