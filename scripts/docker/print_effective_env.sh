#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT_DIR"

COMPOSE_FILE="${COMPOSE_FILE:-personal-cloud-infra/docker-compose.local.yml}"
ENV_FILE_LOCAL="$ROOT_DIR/personal-cloud-infra/.env.local"
ENV_FILE_DEFAULT="$ROOT_DIR/personal-cloud-infra/.env"

if [[ -n "${INFRA_ENV_FILE:-}" ]]; then
  ENV_FILE="$INFRA_ENV_FILE"
elif [[ -f "$ENV_FILE_LOCAL" ]]; then
  ENV_FILE="$ENV_FILE_LOCAL"
else
  ENV_FILE="$ENV_FILE_DEFAULT"
fi

if [[ ! -f "$ENV_FILE" ]]; then
  echo "Missing env file: $ENV_FILE"
  exit 1
fi

read_env_value() {
  local key="$1"
  grep -E "^${key}=" "$ENV_FILE" | tail -n1 | cut -d= -f2- | tr -d '"' | tr -d "'"
}

API_HOST_PORT="${API_HOST_PORT:-$(read_env_value API_HOST_PORT)}"
API_HOST_PORT="${API_HOST_PORT:-6000}"
GOOGLE_REDIRECT_URI="${GOOGLE_REDIRECT_URI:-$(read_env_value GOOGLE_REDIRECT_URI)}"
GOOGLE_REDIRECT_URI="${GOOGLE_REDIRECT_URI:-http://localhost:${API_HOST_PORT}/auth/google/callback}"
GOOGLE_CONTACTS_REDIRECT_URI="${GOOGLE_CONTACTS_REDIRECT_URI:-$(read_env_value GOOGLE_CONTACTS_REDIRECT_URI)}"
GOOGLE_CONTACTS_REDIRECT_URI="${GOOGLE_CONTACTS_REDIRECT_URI:-http://localhost:${API_HOST_PORT}/contacts/google/callback}"
FRONTEND_BASE_URL="${FRONTEND_BASE_URL:-$(read_env_value FRONTEND_BASE_URL)}"

PROJECT_NAME="${COMPOSE_PROJECT_NAME:-$(read_env_value COMPOSE_PROJECT_NAME)}"
PROJECT_NAME="${PROJECT_NAME:-gg-project}"
API_CONTAINER="${PROJECT_NAME}_api"

echo "Env file source: $ENV_FILE"
echo "Compose file: $COMPOSE_FILE"
if [[ "$ENV_FILE" == *".env.prod" ]]; then
  echo "ENV=prod"
else
  echo "ENV=local"
fi
echo "API_HOST_PORT=$API_HOST_PORT"
echo "FRONTEND_BASE_URL=${FRONTEND_BASE_URL:-}"
DOMAIN_BASE="$(read_env_value DOMAIN_BASE)"
echo "DOMAIN_BASE=${DOMAIN_BASE:-unset}"
echo "GOOGLE_REDIRECT_URI=$GOOGLE_REDIRECT_URI"
echo "GOOGLE_CONTACTS_REDIRECT_URI=$GOOGLE_CONTACTS_REDIRECT_URI"

if docker ps --format '{{.Names}}' 2>/dev/null | grep -qx "$API_CONTAINER"; then
  echo ""
  echo "Running container env ($API_CONTAINER):"
  docker exec "$API_CONTAINER" env | grep -E '^GOOGLE_REDIRECT_URI=|^GOOGLE_CONTACTS_REDIRECT_URI=|^FRONTEND_BASE_URL=' || true
else
  echo ""
  echo "Container $API_CONTAINER not running."
  echo "Run 'make up' then re-run this script to inspect effective container env."
fi
