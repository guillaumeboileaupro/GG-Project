#!/usr/bin/env bash
set -euo pipefail

# Trouver la racine du repo (le dossier qui contient personal-cloud-infra/)
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

COMPOSE_FILE="${REPO_ROOT}/personal-cloud-infra/docker-compose.local.yml"

# ---- Ports (évite conflits avec ton autre stack + colle au front) ----
export API_HOST_PORT="${API_HOST_PORT:-6000}"     # IMPORTANT: ton front proxy vise 6000
export MONGO_HOST_PORT="${MONGO_HOST_PORT:-27021}" # évite le conflit 27018
export REDIS_HOST_PORT="${REDIS_HOST_PORT:-6383}"  # évite le conflit 6380

# ---- Mongo creds (DOIVENT matcher ceux du volume existant) ----
export MONGO_INITDB_ROOT_USERNAME="${MONGO_INITDB_ROOT_USERNAME:-admin}"
export MONGO_INITDB_ROOT_PASSWORD="${MONGO_INITDB_ROOT_PASSWORD:-change_me}"
export MONGO_DB="${MONGO_DB:-personal_cloud}"

echo "==> Starting local stack with:"
echo "    API_HOST_PORT=$API_HOST_PORT"
echo "    MONGO_HOST_PORT=$MONGO_HOST_PORT"
echo "    REDIS_HOST_PORT=$REDIS_HOST_PORT"
echo "    MONGO_USER=$MONGO_INITDB_ROOT_USERNAME  DB=$MONGO_DB"
echo

docker compose -f "$COMPOSE_FILE" up -d --build

echo
echo "==> Status:"
docker compose -f "$COMPOSE_FILE" ps

echo
echo "==> Quick checks:"
echo "API docs:"
curl -sS -o /dev/null -w "HTTP %{http_code}\n" "http://localhost:${API_HOST_PORT}/docs" || true
