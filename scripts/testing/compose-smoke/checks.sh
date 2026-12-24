#!/usr/bin/env bash
# HTTP checks against the running smoke stack (Traefik on 127.0.0.1:18080/18443).
# Usage: checks.sh full <creds-file>   register a synthetic user and run every check
#        checks.sh login <creds-file>  log in again with that user (persistence)
set -u
MODE="$1"; CREDS="$2"
H=https://demo.gg-project.test:18443; A=https://api.demo.gg-project.test:18443
ORIGIN="Origin: https://demo.gg-project.test"
CURL=(curl -sk -m 20 --resolve demo.gg-project.test:18443:127.0.0.1
  --resolve api.demo.gg-project.test:18443:127.0.0.1 --resolve demo.gg-project.test:18080:127.0.0.1)
WORK=$(mktemp -d); trap 'rm -rf "$WORK"' EXIT
pass=0; fail=0
check() { # name, expected regex, actual
  if [[ "$3" =~ ^($2)$ ]]; then echo "PASS  $1 ($3)"; pass=$((pass + 1))
  else echo "FAIL  $1 (expected $2, got $3)"; fail=$((fail + 1)); fi; }
status() { "${CURL[@]}" -o "$WORK/body" -w '%{http_code}' "$@"; }
has() { grep -q "$1" "$WORK/body" && echo yes || echo no; }
login() { status -H "$ORIGIN" -H 'Content-Type: application/json' \
  -d "{\"email\":\"$1\",\"password\":\"$2\"}" "$A/auth/login"; }

if [[ "$MODE" == login ]]; then
  { read -r EMAIL; read -r PASSWORD; } < "$CREDS"
  check "login after restart" "200|201" "$(login "$EMAIL" "$PASSWORD")"
  echo "RESULT pass=$pass fail=$fail"; [[ $fail -eq 0 ]]; exit
fi

check "http redirects to https" "30[18]" "$(status http://demo.gg-project.test:18080/)"
check "front index" 200 "$(status "$H/")"
check "front serves the Angular shell" yes "$(has '<app-root')"
check "front deep link falls back to SPA" 200 "$(status "$H/login")"
check "api health" 200 "$(status "$A/health")"
check "protected route without token" 401 "$(status "$A/welcome/summary")"

EMAIL="smoke-$(date +%s)@gg-project.invalid"
PASSWORD="Smoke-$(openssl rand -hex 8)aA1!"
umask 077; printf '%s\n%s\n' "$EMAIL" "$PASSWORD" > "$CREDS"
check "register synthetic user" 201 "$(status -H "$ORIGIN" -H 'Content-Type: application/json' \
  -d "{\"email\":\"$EMAIL\",\"password\":\"$PASSWORD\",\"displayName\":\"Smoke Test\"}" "$A/auth/register")"
TOKEN=$(python3 -I -c 'import json,sys
d=json.load(open(sys.argv[1])); t=d.get("token") or {}
print(t.get("accessToken") or d.get("accessToken") or "")' "$WORK/body" 2>/dev/null)
check "access token returned" yes "$([[ -n "$TOKEN" ]] && echo yes || echo no)"
check "refresh token kept out of the body" no "$(has refreshToken)"
check "auth/me with token" 200 "$(status -H "Authorization: Bearer $TOKEN" "$A/auth/me")"
check "auth/me returns the user" yes "$(has "$EMAIL")"
check "auth/me with invalid token" 401 "$(status -H 'Authorization: Bearer invalid' "$A/auth/me")"
check "login" "200|201" "$(login "$EMAIL" "$PASSWORD")"
check "login with wrong password" 401 "$(login "$EMAIL" 'Wrong-pass1!x')"
check "foreign origin rejected" 403 "$(status -X POST -H 'Origin: https://evil.invalid' \
  -H "Authorization: Bearer $TOKEN" "$A/auth/logout")"
headers=$("${CURL[@]}" -o /dev/null -D - "$H/" | tr -d '\r' | tr 'A-Z' 'a-z')
for name in strict-transport-security x-content-type-options content-security-policy; do
  check "front header $name" yes "$(grep -q "^$name:" <<< "$headers" && echo yes || echo no)"
done
echo "RESULT pass=$pass fail=$fail"; [[ $fail -eq 0 ]]
