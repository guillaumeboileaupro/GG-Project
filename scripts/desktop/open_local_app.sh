#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"

ENV_FILE_LOCAL="$ROOT_DIR/personal-cloud-infra/.env.local"
ENV_FILE_DEFAULT="$ROOT_DIR/personal-cloud-infra/.env"

if [[ -n "${INFRA_ENV_FILE:-}" ]]; then
  ENV_FILE="$INFRA_ENV_FILE"
elif [[ -f "$ENV_FILE_LOCAL" ]]; then
  ENV_FILE="$ENV_FILE_LOCAL"
else
  ENV_FILE="$ENV_FILE_DEFAULT"
fi

read_env_value() {
  local key="$1"
  if [[ -f "$ENV_FILE" ]]; then
    grep -E "^${key}=" "$ENV_FILE" | tail -n1 | cut -d= -f2- | tr -d '"' | tr -d "'" || true
  fi
}

APP_URL="${APP_URL:-$(read_env_value FRONTEND_BASE_URL)}"
APP_URL="${APP_URL:-http://localhost:4200}"
START_TARGET="${START_TARGET:-up-front}"
COMPOSE_SERVICES="${COMPOSE_SERVICES:-storage-perms mongo redis docker-proxy api front}"
WAIT_SECONDS="${WAIT_SECONDS:-180}"
COMPOSE_FILE="${COMPOSE_FILE:-personal-cloud-infra/docker-compose.local.yml}"
COMPOSE_PROFILES="${COMPOSE_PROFILES:-}"
KEEP_ALIVE_UNTIL_CLOSE="${KEEP_ALIVE_UNTIL_CLOSE:-1}"
cleanup_done=0
browser_pid=""
browser_profile_dir=""

if [[ -z "$COMPOSE_PROFILES" && "$START_TARGET" == "up-front" ]]; then
  COMPOSE_PROFILES="front"
fi

find_browser_cmd() {
  if command -v chromium >/dev/null 2>&1; then
    printf '%s\n' "chromium"
    return 0
  fi
  if command -v chromium-browser >/dev/null 2>&1; then
    printf '%s\n' "chromium-browser"
    return 0
  fi
  if command -v google-chrome >/dev/null 2>&1; then
    printf '%s\n' "google-chrome"
    return 0
  fi

  return 1
}

open_browser() {
  local browser_cmd
  if ! browser_cmd="$(find_browser_cmd)"; then
    echo "No Chromium-compatible browser launcher found."
    exit 1
  fi

  browser_profile_dir="$(mktemp -d /tmp/gg-project-browser-XXXXXX)"
  "$browser_cmd" \
    --app="$APP_URL" \
    --user-data-dir="$browser_profile_dir" \
    --no-first-run \
    --no-default-browser-check \
    >/dev/null 2>&1 &
  browser_pid=$!
}

wait_for_browser_close() {
  if [[ -z "$browser_pid" ]]; then
    return 0
  fi

  wait "$browser_pid" 2>/dev/null || true
}

wait_for_url() {
  local deadline=$((SECONDS + WAIT_SECONDS))

  while (( SECONDS < deadline )); do
    if command -v curl >/dev/null 2>&1; then
      if curl --silent --fail --max-time 2 "$APP_URL" >/dev/null 2>&1; then
        return 0
      fi
    elif command -v python3 >/dev/null 2>&1; then
      if python3 - "$APP_URL" <<'PY' >/dev/null 2>&1
import sys
from urllib.request import urlopen

with urlopen(sys.argv[1], timeout=2):
    pass
PY
      then
        return 0
      fi
    else
      sleep 5
      return 0
    fi
    sleep 2
  done

  echo "Timed out waiting for $APP_URL"
  return 1
}

cleanup() {
  if [[ "$cleanup_done" -eq 1 ]]; then
    return 0
  fi
  cleanup_done=1

  if [[ "$KEEP_ALIVE_UNTIL_CLOSE" != "1" ]]; then
    return 0
  fi

  echo ""
  echo "Stopping local services started by this launcher..."
  COMPOSE_PROFILES="$COMPOSE_PROFILES" make down >/dev/null || true

  if [[ -n "$browser_profile_dir" && -d "$browser_profile_dir" ]]; then
    rm -rf "$browser_profile_dir"
  fi
}

trap cleanup EXIT HUP INT TERM

echo "Starting local stack with: make ${START_TARGET}"
COMPOSE_SERVICES="$COMPOSE_SERVICES" COMPOSE_PROFILES="$COMPOSE_PROFILES" make "$START_TARGET"

echo "Running runtime security audit..."
make security-audit

echo "Waiting for app to answer on ${APP_URL}..."
wait_for_url

echo "Opening Chromium on ${APP_URL}"
open_browser

if [[ "$KEEP_ALIVE_UNTIL_CLOSE" == "1" ]]; then
  echo ""
  echo "Session active. Close the Chromium app window to stop the local services."
  wait_for_browser_close
fi
