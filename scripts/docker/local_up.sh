#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT_DIR"

COMPOSE_FILE="${COMPOSE_FILE:-personal-cloud-infra/docker-compose.local.yml}"

DOZZLE_PORT="$(bash scripts/docker/select_dozzle_port.sh 8082)"
export DOZZLE_PORT
echo "Using DOZZLE_PORT=$DOZZLE_PORT"

export API_HOST_PORT="${API_HOST_PORT:-6000}"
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
