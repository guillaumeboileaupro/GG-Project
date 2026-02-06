#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT_DIR"

COMPOSE_FILE="${COMPOSE_FILE:-personal-cloud-infra/docker-compose.local.yml}"

# Load COMPOSE_PROJECT_NAME from .env if not already set
ENV_FILE="$ROOT_DIR/personal-cloud-infra/.env"
if [[ -z "${COMPOSE_PROJECT_NAME:-}" && -f "$ENV_FILE" ]]; then
  COMPOSE_PROJECT_NAME="$(grep -E '^COMPOSE_PROJECT_NAME=' "$ENV_FILE" | tail -n1 | cut -d= -f2- | tr -d '"' | tr -d "'")"
  export COMPOSE_PROJECT_NAME
fi

# Ensure external network/volumes exist to avoid compose warnings
PROJECT="${COMPOSE_PROJECT_NAME:-gg-project}"
NETWORK_NAME="${PROJECT}_local"
MONGO_VOLUME="${PROJECT}_mongo_data"
STORAGE_VOLUME="${PROJECT}_storage_data"

docker network inspect "$NETWORK_NAME" >/dev/null 2>&1 || docker network create "$NETWORK_NAME" >/dev/null
docker volume inspect "$MONGO_VOLUME" >/dev/null 2>&1 || docker volume create "$MONGO_VOLUME" >/dev/null
docker volume inspect "$STORAGE_VOLUME" >/dev/null 2>&1 || docker volume create "$STORAGE_VOLUME" >/dev/null

DOZZLE_PORT="$(bash scripts/docker/select_dozzle_port.sh 8082)"
export DOZZLE_PORT
echo "Using DOZZLE_PORT=$DOZZLE_PORT"

if [[ -z "${TRAEFIK_HTTP_PORT:-}" ]]; then
  TRAEFIK_HTTP_PORT="$(bash scripts/docker/select_http_port.sh 80)"
  export TRAEFIK_HTTP_PORT
  echo "Using TRAEFIK_HTTP_PORT=$TRAEFIK_HTTP_PORT"
fi

if [[ -z "${API_HOST_PORT:-}" ]]; then
  API_HOST_PORT="$(bash scripts/docker/select_http_port.sh 6000)"
  export API_HOST_PORT
  echo "Using API_HOST_PORT=$API_HOST_PORT"
fi

export MONGO_HOST_PORT="${MONGO_HOST_PORT:-27021}"
export REDIS_HOST_PORT="${REDIS_HOST_PORT:-6383}"

docker compose -f "$COMPOSE_FILE" up -d --build

sleep 2
if docker compose -f "$COMPOSE_FILE" logs api 2>/dev/null | grep -q "Authentication failed"; then
  echo ""
  echo "Mongo auth failed (API can't connect)."
  echo "Data is still there (we did NOT delete volumes)."
  echo ""
  echo "Fix options:"
  echo "  A) Reuse the SAME Mongo creds as when the volume was created:"
  echo "     export MONGO_INITDB_ROOT_USERNAME=... ; export MONGO_INITDB_ROOT_PASSWORD=..."
  echo "     make down && make up"
  echo ""
  echo "  B) If you don't know the old password: run the non-destructive fixer:"
  echo "     export MONGO_INITDB_ROOT_PASSWORD='NEW_PASSWORD'"
  echo "     make mongo-fix"
  echo ""
fi

echo ""
docker compose -f "$COMPOSE_FILE" ps

# --- auto-fix mongo auth if needed (no data loss) ---
sleep 2
if docker compose -f "$COMPOSE_FILE" logs --no-color --tail=200 api 2>/dev/null | grep -q "Authentication failed"; then
  echo "==> Mongo auth failed detected. Running: make mongo-fix-auth"
  make mongo-fix-auth
  echo "==> Restarting stack..."
  docker compose -f "$COMPOSE_FILE" up -d --force-recreate mongo api worker
fi
