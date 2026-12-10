#!/usr/bin/env bash
set -euo pipefail

API_URL="${API_URL:-http://127.0.0.1:54321}"
API_KEY="${ANON_KEY:-${PUBLISHABLE_KEY:-}}"
: "${API_KEY:?Supabase API key is missing}"

OWNER_EMAIL="klyro-owner@example.test"
OTHER_EMAIL="klyro-other@example.test"
PASSWORD="Klyro-QA-2026!Secure"

signup() {
  local email="$1"
  curl --max-time 25 -fsS -X POST "$API_URL/auth/v1/signup" \
    -H "apikey: $API_KEY" \
    -H "Content-Type: application/json" \
    -d "{\"email\":\"$email\",\"password\":\"$PASSWORD\"}"
}

echo "Creating first test account"
OWNER_AUTH="$(signup "$OWNER_EMAIL")"
OWNER_TOKEN="$(python3 -c 'import json,sys; print(json.load(sys.stdin)["access_token"])' <<< "$OWNER_AUTH")"
OWNER_ID="$(python3 -c 'import json,sys; print(json.load(sys.stdin)["user"]["id"])' <<< "$OWNER_AUTH")"

echo "Creating owner workspace"
WORKSPACE_RESPONSE="$(curl --max-time 25 -sS -w '\n%{http_code}' -X POST "$API_URL/rest/v1/rpc/klyro_create_workspace" \
  -H "apikey: $API_KEY" \
  -H "Authorization: Bearer $OWNER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"p_name":"KLYRO QA Workspace"}')"
WORKSPACE_STATUS="$(printf '%s\n' "$WORKSPACE_RESPONSE" | tail -n 1)"
WORKSPACE_RAW="$(printf '%s\n' "$WORKSPACE_RESPONSE" | sed '$d')"
if [[ "$WORKSPACE_STATUS" != "200" ]]; then
  echo "Workspace RPC failed with HTTP $WORKSPACE_STATUS: $WORKSPACE_RAW"
  exit 1
fi
WORKSPACE_ID="$(python3 -c 'import json,sys; x=json.load(sys.stdin); print(x if isinstance(x,str) else x[0])' <<< "$WORKSPACE_RAW")"

echo "Inserting a contact"
echo "Inserting a contact"
CONTACT_RAW="$(curl --max-time 25 -fsS -X POST "$API_URL/rest/v1/klyro_contacts" \
  -H "apikey: $API_KEY" \
  -H "Authorization: Bearer $OWNER_TOKEN" \
  -H "Content-Type: application/json" \
  -H "Prefer: return=representation" \
  -d "{\"workspace_id\":\"$WORKSPACE_ID\",\"name\":\"QA Customer\",\"company\":\"KLYRO Test\",\"status\":\"Lead\",\"deal_value\":1250,\"created_by\":\"$OWNER_ID\"}")"
CONTACT_ID="$(python3 -c 'import json,sys; print(json.load(sys.stdin)[0]["id"])' <<< "$CONTACT_RAW")"

echo "Inserting a follow-up task"
TASK_RAW="$(curl --max-time 25 -fsS -X POST "$API_URL/rest/v1/klyro_tasks" \
  -H "apikey: $API_KEY" \
  -H "Authorization: Bearer $OWNER_TOKEN" \
  -H "Content-Type: application/json" \
  -H "Prefer: return=representation" \
  -d "{\"workspace_id\":\"$WORKSPACE_ID\",\"contact_id\":\"$CONTACT_ID\",\"title\":\"QA follow-up\",\"due_date\":\"2026-12-20\",\"created_by\":\"$OWNER_ID\"}")"
TASK_ID="$(python3 -c 'import json,sys; print(json.load(sys.stdin)[0]["id"])' <<< "$TASK_RAW")"

echo "Checking owner read access"
OWNER_ROWS="$(curl --max-time 25 -fsS "$API_URL/rest/v1/klyro_contacts?select=id,name" \
  -H "apikey: $API_KEY" \
  -H "Authorization: Bearer $OWNER_TOKEN")"
OWNER_COUNT="$(python3 -c 'import json,sys; print(len(json.load(sys.stdin)))' <<< "$OWNER_ROWS")"
[[ "$OWNER_COUNT" == "1" ]] || { echo "Owner should read one contact, got $OWNER_COUNT"; exit 1; }

echo "Creating second test account"
OTHER_AUTH="$(signup "$OTHER_EMAIL")"
OTHER_TOKEN="$(python3 -c 'import json,sys; print(json.load(sys.stdin)["access_token"])' <<< "$OTHER_AUTH")"
OTHER_ID="$(python3 -c 'import json,sys; print(json.load(sys.stdin)["user"]["id"])' <<< "$OTHER_AUTH")"

echo "Checking cross-workspace read isolation"
OTHER_ROWS="$(curl --max-time 25 -fsS "$API_URL/rest/v1/klyro_contacts?select=id,name" \
  -H "apikey: $API_KEY" \
  -H "Authorization: Bearer $OTHER_TOKEN")"
OTHER_COUNT="$(python3 -c 'import json,sys; print(len(json.load(sys.stdin)))' <<< "$OTHER_ROWS")"
[[ "$OTHER_COUNT" == "0" ]] || { echo "Cross-workspace leak: other user read $OTHER_COUNT contacts"; exit 1; }

echo "Checking cross-workspace insert rejection"
INSERT_RESPONSE="$(curl --max-time 25 -sS -w '\n%{http_code}' -X POST "$API_URL/rest/v1/klyro_contacts" \
  -H "apikey: $API_KEY" \
  -H "Authorization: Bearer $OTHER_TOKEN" \
  -H "Content-Type: application/json" \
  -H "Prefer: return=representation" \
  -d "{\"workspace_id\":\"$WORKSPACE_ID\",\"name\":\"Unauthorized Contact\",\"status\":\"Lead\",\"created_by\":\"$OTHER_ID\"}")"
INSERT_STATUS="$(printf '%s\n' "$INSERT_RESPONSE" | tail -n 1)"
if [[ "$INSERT_STATUS" == "200" || "$INSERT_STATUS" == "201" ]]; then
  echo "Cross-workspace insert unexpectedly succeeded"
  exit 1
fi

echo "KLYRO cloud smoke test passed: signup, workspace creation, contact/task insert and cross-workspace RLS isolation."
\n'}"
WORKSPACE_RAW="${WORKSPACE_RESPONSE%

echo "Inserting a contact"
CONTACT_RAW="$(curl --max-time 25 -fsS -X POST "$API_URL/rest/v1/klyro_contacts" \
  -H "apikey: $API_KEY" \
  -H "Authorization: Bearer $OWNER_TOKEN" \
  -H "Content-Type: application/json" \
  -H "Prefer: return=representation" \
  -d "{\"workspace_id\":\"$WORKSPACE_ID\",\"name\":\"QA Customer\",\"company\":\"KLYRO Test\",\"status\":\"Lead\",\"deal_value\":1250,\"created_by\":\"$OWNER_ID\"}")"
CONTACT_ID="$(python3 -c 'import json,sys; print(json.load(sys.stdin)[0]["id"])' <<< "$CONTACT_RAW")"

echo "Inserting a follow-up task"
TASK_RAW="$(curl --max-time 25 -fsS -X POST "$API_URL/rest/v1/klyro_tasks" \
  -H "apikey: $API_KEY" \
  -H "Authorization: Bearer $OWNER_TOKEN" \
  -H "Content-Type: application/json" \
  -H "Prefer: return=representation" \
  -d "{\"workspace_id\":\"$WORKSPACE_ID\",\"contact_id\":\"$CONTACT_ID\",\"title\":\"QA follow-up\",\"due_date\":\"2026-12-20\",\"created_by\":\"$OWNER_ID\"}")"
TASK_ID="$(python3 -c 'import json,sys; print(json.load(sys.stdin)[0]["id"])' <<< "$TASK_RAW")"

echo "Checking owner read access"
OWNER_ROWS="$(curl --max-time 25 -fsS "$API_URL/rest/v1/klyro_contacts?select=id,name" \
  -H "apikey: $API_KEY" \
  -H "Authorization: Bearer $OWNER_TOKEN")"
OWNER_COUNT="$(python3 -c 'import json,sys; print(len(json.load(sys.stdin)))' <<< "$OWNER_ROWS")"
[[ "$OWNER_COUNT" == "1" ]] || { echo "Owner should read one contact, got $OWNER_COUNT"; exit 1; }

echo "Creating second test account"
OTHER_AUTH="$(signup "$OTHER_EMAIL")"
OTHER_TOKEN="$(python3 -c 'import json,sys; print(json.load(sys.stdin)["access_token"])' <<< "$OTHER_AUTH")"
OTHER_ID="$(python3 -c 'import json,sys; print(json.load(sys.stdin)["user"]["id"])' <<< "$OTHER_AUTH")"

echo "Checking cross-workspace read isolation"
OTHER_ROWS="$(curl --max-time 25 -fsS "$API_URL/rest/v1/klyro_contacts?select=id,name" \
  -H "apikey: $API_KEY" \
  -H "Authorization: Bearer $OTHER_TOKEN")"
OTHER_COUNT="$(python3 -c 'import json,sys; print(len(json.load(sys.stdin)))' <<< "$OTHER_ROWS")"
[[ "$OTHER_COUNT" == "0" ]] || { echo "Cross-workspace leak: other user read $OTHER_COUNT contacts"; exit 1; }

echo "Checking cross-workspace insert rejection"
INSERT_RESPONSE="$(curl --max-time 25 -sS -w '\n%{http_code}' -X POST "$API_URL/rest/v1/klyro_contacts" \
  -H "apikey: $API_KEY" \
  -H "Authorization: Bearer $OTHER_TOKEN" \
  -H "Content-Type: application/json" \
  -H "Prefer: return=representation" \
  -d "{\"workspace_id\":\"$WORKSPACE_ID\",\"name\":\"Unauthorized Contact\",\"status\":\"Lead\",\"created_by\":\"$OTHER_ID\"}")"
INSERT_STATUS="${INSERT_RESPONSE##*$'\n'}"
if [[ "$INSERT_STATUS" == "200" || "$INSERT_STATUS" == "201" ]]; then
  echo "Cross-workspace insert unexpectedly succeeded"
  exit 1
fi

echo "KLYRO cloud smoke test passed: signup, workspace creation, contact/task insert and cross-workspace RLS isolation."
\n'*}"
if [[ "$WORKSPACE_STATUS" != "200" ]]; then
  echo "Workspace RPC failed with HTTP $WORKSPACE_STATUS: $WORKSPACE_RAW"
  exit 1
fi
WORKSPACE_ID="$(python3 -c 'import json,sys; x=json.load(sys.stdin); print(x if isinstance(x,str) else x[0])' <<< "$WORKSPACE_RAW")"

echo "Inserting a contact"
CONTACT_RAW="$(curl --max-time 25 -fsS -X POST "$API_URL/rest/v1/klyro_contacts" \
  -H "apikey: $API_KEY" \
  -H "Authorization: Bearer $OWNER_TOKEN" \
  -H "Content-Type: application/json" \
  -H "Prefer: return=representation" \
  -d "{\"workspace_id\":\"$WORKSPACE_ID\",\"name\":\"QA Customer\",\"company\":\"KLYRO Test\",\"status\":\"Lead\",\"deal_value\":1250,\"created_by\":\"$OWNER_ID\"}")"
CONTACT_ID="$(python3 -c 'import json,sys; print(json.load(sys.stdin)[0]["id"])' <<< "$CONTACT_RAW")"

echo "Inserting a follow-up task"
TASK_RAW="$(curl --max-time 25 -fsS -X POST "$API_URL/rest/v1/klyro_tasks" \
  -H "apikey: $API_KEY" \
  -H "Authorization: Bearer $OWNER_TOKEN" \
  -H "Content-Type: application/json" \
  -H "Prefer: return=representation" \
  -d "{\"workspace_id\":\"$WORKSPACE_ID\",\"contact_id\":\"$CONTACT_ID\",\"title\":\"QA follow-up\",\"due_date\":\"2026-12-20\",\"created_by\":\"$OWNER_ID\"}")"
TASK_ID="$(python3 -c 'import json,sys; print(json.load(sys.stdin)[0]["id"])' <<< "$TASK_RAW")"

echo "Checking owner read access"
OWNER_ROWS="$(curl --max-time 25 -fsS "$API_URL/rest/v1/klyro_contacts?select=id,name" \
  -H "apikey: $API_KEY" \
  -H "Authorization: Bearer $OWNER_TOKEN")"
OWNER_COUNT="$(python3 -c 'import json,sys; print(len(json.load(sys.stdin)))' <<< "$OWNER_ROWS")"
[[ "$OWNER_COUNT" == "1" ]] || { echo "Owner should read one contact, got $OWNER_COUNT"; exit 1; }

echo "Creating second test account"
OTHER_AUTH="$(signup "$OTHER_EMAIL")"
OTHER_TOKEN="$(python3 -c 'import json,sys; print(json.load(sys.stdin)["access_token"])' <<< "$OTHER_AUTH")"
OTHER_ID="$(python3 -c 'import json,sys; print(json.load(sys.stdin)["user"]["id"])' <<< "$OTHER_AUTH")"

echo "Checking cross-workspace read isolation"
OTHER_ROWS="$(curl --max-time 25 -fsS "$API_URL/rest/v1/klyro_contacts?select=id,name" \
  -H "apikey: $API_KEY" \
  -H "Authorization: Bearer $OTHER_TOKEN")"
OTHER_COUNT="$(python3 -c 'import json,sys; print(len(json.load(sys.stdin)))' <<< "$OTHER_ROWS")"
[[ "$OTHER_COUNT" == "0" ]] || { echo "Cross-workspace leak: other user read $OTHER_COUNT contacts"; exit 1; }

echo "Checking cross-workspace insert rejection"
INSERT_RESPONSE="$(curl --max-time 25 -sS -w '\n%{http_code}' -X POST "$API_URL/rest/v1/klyro_contacts" \
  -H "apikey: $API_KEY" \
  -H "Authorization: Bearer $OTHER_TOKEN" \
  -H "Content-Type: application/json" \
  -H "Prefer: return=representation" \
  -d "{\"workspace_id\":\"$WORKSPACE_ID\",\"name\":\"Unauthorized Contact\",\"status\":\"Lead\",\"created_by\":\"$OTHER_ID\"}")"
INSERT_STATUS="${INSERT_RESPONSE##*$'\n'}"
if [[ "$INSERT_STATUS" == "200" || "$INSERT_STATUS" == "201" ]]; then
  echo "Cross-workspace insert unexpectedly succeeded"
  exit 1
fi

echo "KLYRO cloud smoke test passed: signup, workspace creation, contact/task insert and cross-workspace RLS isolation."
