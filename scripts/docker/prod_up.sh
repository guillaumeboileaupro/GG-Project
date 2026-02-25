#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT_DIR"

ENV_FILE_DEFAULT="$ROOT_DIR/personal-cloud-infra/.env.prod"
if [[ -n "${INFRA_ENV_FILE:-}" ]]; then
  ENV_FILE="$INFRA_ENV_FILE"
else
  ENV_FILE="$ENV_FILE_DEFAULT"
fi

if [[ ! -f "$ENV_FILE" ]]; then
  echo "Missing prod env file: $ENV_FILE"
  echo "Create it manually with production values (personal-cloud-infra/.env.prod)"
  exit 1
fi

COMPOSE_FILE_BASE="${COMPOSE_FILE_BASE:-personal-cloud-infra/docker-compose.yml}"
COMPOSE_FILE_PROD="${COMPOSE_FILE_PROD:-personal-cloud-infra/docker-compose.prod.yml}"

read_env_value() {
  local key="$1"
  grep -E "^${key}=" "$ENV_FILE" | tail -n1 | cut -d= -f2- | tr -d '"' | tr -d "'"
}

if [[ -z "${COMPOSE_PROJECT_NAME:-}" ]]; then
  COMPOSE_PROJECT_NAME="$(read_env_value COMPOSE_PROJECT_NAME)"
  export COMPOSE_PROJECT_NAME
fi
PROJECT="${COMPOSE_PROJECT_NAME:-gg-project}"

DOMAIN_BASE="${DOMAIN_BASE:-$(read_env_value DOMAIN_BASE)}"
ENV_MODE="${ENV:-$(read_env_value ENV)}"
ENV_MODE="${ENV_MODE:-production}"

if [[ "$ENV_MODE" != "production" ]]; then
  echo "Refusing production start: ENV must be 'production' in $ENV_FILE (current: $ENV_MODE)"
  exit 1
fi

echo "ENV=production"
echo "Env file source: $ENV_FILE"
echo "Compose files: $COMPOSE_FILE_BASE + $COMPOSE_FILE_PROD"
echo "DOMAIN_BASE=${DOMAIN_BASE:-unset}"

echo "Running env security audit..."
bash scripts/security/env_audit.sh "$ENV_FILE"

# Create external networks/volumes expected by compose.
docker network inspect "${PROJECT}_traefik" >/dev/null 2>&1 || docker network create "${PROJECT}_traefik" >/dev/null
docker network inspect "${PROJECT}_internal" >/dev/null 2>&1 || docker network create "${PROJECT}_internal" >/dev/null
docker network inspect "${PROJECT}_mail" >/dev/null 2>&1 || docker network create "${PROJECT}_mail" >/dev/null

for volume in mongo_data storage_data storage_disk1 storage_disk2 mail_data mail_state mail_logs mail_filter; do
  docker volume inspect "${PROJECT}_${volume}" >/dev/null 2>&1 || docker volume create "${PROJECT}_${volume}" >/dev/null
done

mkdir -p "$ROOT_DIR/personal-cloud-infra/traefik/acme"
if [[ ! -f "$ROOT_DIR/personal-cloud-infra/traefik/acme/acme.json" ]]; then
  touch "$ROOT_DIR/personal-cloud-infra/traefik/acme/acme.json"
  chmod 600 "$ROOT_DIR/personal-cloud-infra/traefik/acme/acme.json"
fi

docker compose --env-file "$ENV_FILE" -f "$COMPOSE_FILE_BASE" -f "$COMPOSE_FILE_PROD" up -d --build
docker compose --env-file "$ENV_FILE" -f "$COMPOSE_FILE_BASE" -f "$COMPOSE_FILE_PROD" ps
