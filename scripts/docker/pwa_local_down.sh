#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT_DIR"

BASE_COMPOSE_FILE="personal-cloud-infra/docker-compose.local.yml"
PWA_COMPOSE_FILE="personal-cloud-infra/docker-compose.pwa-local.yml"

ENV_FILE_LOCAL="$ROOT_DIR/personal-cloud-infra/.env.local"
ENV_FILE_DEFAULT="$ROOT_DIR/personal-cloud-infra/.env"
if [[ -n "${INFRA_ENV_FILE:-}" ]]; then
  ENV_FILE="$INFRA_ENV_FILE"
elif [[ -f "$ENV_FILE_LOCAL" ]]; then
  ENV_FILE="$ENV_FILE_LOCAL"
else
  ENV_FILE="$ENV_FILE_DEFAULT"
fi

compose() {
  docker compose --env-file "$ENV_FILE" -f "$BASE_COMPOSE_FILE" -f "$PWA_COMPOSE_FILE" "$@"
}

compose stop front-pwa >/dev/null 2>&1 || true
compose rm -f -s front-pwa >/dev/null 2>&1 || true

echo "Local PWA front stopped."
