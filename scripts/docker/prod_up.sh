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
COMPOSE_FILE_CV_AGENT="${COMPOSE_FILE_CV_AGENT:-personal-cloud-infra/docker-compose.cv-agent.prod.yml}"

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

if [[ ! -f "$COMPOSE_FILE_CV_AGENT" ]]; then
  echo "Missing CV agent compose override: $COMPOSE_FILE_CV_AGENT"
  exit 1
fi

echo "ENV=production"
echo "Env file source: $ENV_FILE"
echo "Compose files: $COMPOSE_FILE_BASE + $COMPOSE_FILE_PROD + $COMPOSE_FILE_CV_AGENT"
echo "DOMAIN_BASE=${DOMAIN_BASE:-unset}"
echo "Optional profiles: ${COMPOSE_PROFILES:-none} (Vaultwarden stays disabled unless profile 'vault' is enabled or password-manager-up-prod is used)"

echo "Running env security audit..."
bash scripts/security/env_audit.sh "$ENV_FILE"

# Create external networks/volumes expected by compose.
for network in traefik vault internal mail admin_console; do
  docker network inspect "${PROJECT}_${network}" >/dev/null 2>&1 || docker network create "${PROJECT}_${network}" >/dev/null
done

# Create external volumes expected by compose.
for volume in mongo_data storage_data storage_disk1 storage_disk2 vaultwarden_data mail_data mail_state mail_logs mail_filter admin_console_logs; do
  docker volume inspect "${PROJECT}_${volume}" >/dev/null 2>&1 || docker volume create "${PROJECT}_${volume}" >/dev/null
done

docker compose --env-file "$ENV_FILE" -f "$COMPOSE_FILE_BASE" -f "$COMPOSE_FILE_PROD" -f "$COMPOSE_FILE_CV_AGENT" up -d --build
docker compose --env-file "$ENV_FILE" -f "$COMPOSE_FILE_BASE" -f "$COMPOSE_FILE_PROD" -f "$COMPOSE_FILE_CV_AGENT" ps
