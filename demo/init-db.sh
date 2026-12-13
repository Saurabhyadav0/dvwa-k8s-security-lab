#!/usr/bin/env bash
# One-time DVWA database setup: DVWA ships empty and needs /setup.php to be
# submitted once. This script does the same POST a browser does.
set -euo pipefail

BASE="${BASE:-http://127.0.0.1:30080}"
JAR="$(mktemp)"
trap 'rm -f "$JAR"' EXIT

token() { grep -oE "name='user_token' value='[a-f0-9]+'" | head -1 | sed -E "s/.*value='([a-f0-9]+)'.*/\1/"; }

T="$(curl -fsS -c "$JAR" "$BASE/setup.php" | token)"
[ -n "${T:-}" ] || { echo "could not read setup token"; exit 1; }

echo "POST /setup.php (create/reset database)"
curl -fsS -b "$JAR" -c "$JAR" -X POST "$BASE/setup.php" \
  --data-urlencode "create_db=Create / Reset Database" \
  --data-urlencode "user_token=$T" -o /dev/null

if curl -fsS -b "$JAR" "$BASE/login.php" | grep -q "DVWA"; then
  echo "database initialized; login page reachable at $BASE/login.php"
else
  echo "warning: login page did not answer as expected"; exit 1
fi
