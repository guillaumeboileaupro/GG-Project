#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT_DIR"

COMPOSE_FILE="${COMPOSE_FILE:-personal-cloud-infra/docker-compose.local.yml}"

: "${MONGO_INITDB_ROOT_USERNAME:=admin}"
: "${MONGO_INITDB_ROOT_PASSWORD:?export MONGO_INITDB_ROOT_PASSWORD (NEW password)}"

project="${COMPOSE_PROJECT_NAME:-$(basename "$(pwd)")}"
volume="${project}_mongo_data"

echo "==> Mongo password fix (NO DATA DELETION)"
echo "Project: $project"
echo "Volume:  $volume"
echo "User:    $MONGO_INITDB_ROOT_USERNAME"
echo ""

docker compose -f "$COMPOSE_FILE" down

tmp_name="${project}_mongo_tmp_noauth"
docker rm -f "$tmp_name" >/dev/null 2>&1 || true

echo "==> Starting temporary mongo (no auth) on SAME volume..."
docker run -d --rm --name "$tmp_name" -p 127.0.0.1:27099:27017 -v "$volume:/data/db" mongo:7 --noauth --bind_ip_all >/dev/null

echo "==> Waiting mongo..."
for i in {1..40}; do
  if docker exec "$tmp_name" mongosh --quiet --eval 'db.runCommand({ping:1})' >/dev/null 2>&1; then
    break
  fi
  sleep 1
done

echo "==> Updating password in admin DB..."
docker exec -i "$tmp_name" mongosh --quiet <<EOS
use admin;
db.changeUserPassword("${MONGO_INITDB_ROOT_USERNAME}", "${MONGO_INITDB_ROOT_PASSWORD}");
EOS

echo "==> Stopping temporary mongo..."
docker rm -f "$tmp_name" >/dev/null 2>&1 || true

echo "==> Restarting stack..."
docker compose -f "$COMPOSE_FILE" up -d --build
docker compose -f "$COMPOSE_FILE" ps

echo ""
echo "Done. Your data volume was kept."