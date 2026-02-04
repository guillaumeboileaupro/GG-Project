#!/usr/bin/env bash
set -euo pipefail

# Load .env if present (so users don't have to export vars manually)
ENV_FILE="personal-cloud-infra/.env"
if [[ -f "$ENV_FILE" ]]; then
  set -a
  # shellcheck disable=SC1090
  . "$ENV_FILE"
  set +a
fi

PROJECT="${COMPOSE_PROJECT_NAME:-gg-project}"
# Volume mongo du compose local
MONGO_VOLUME="${MONGO_VOLUME:-${PROJECT}_mongo_data}"
VOLUME_FROM_COMPOSE="$(docker compose -f "${COMPOSE_FILE:-personal-cloud-infra/docker-compose.local.yml}" config 2>/dev/null | awk '
  $0 ~ /^volumes:/ {invol=1; next}
  invol && $0 ~ /^[^ ]/ {invol=0}
  invol && $0 ~ /^  mongo_data:/ {found=1; next}
  found && $0 ~ /^    name:/ {print $2; exit}
' )"
if [[ -n "$VOLUME_FROM_COMPOSE" ]]; then
  MONGO_VOLUME="$VOLUME_FROM_COMPOSE"
fi

# Identifiants que tu veux imposer (et que l'API utilisera ensuite)
export MONGO_INITDB_ROOT_USERNAME="${MONGO_INITDB_ROOT_USERNAME:-admin}"
export MONGO_INITDB_ROOT_PASSWORD="${MONGO_INITDB_ROOT_PASSWORD:-change_me}"

echo "==> This will NOT delete data."
echo "==> It will start Mongo temporarily WITHOUT auth on the SAME volume, then change the root password."
echo "Volume: $MONGO_VOLUME"
echo "User:   $MONGO_INITDB_ROOT_USERNAME"
echo

# Stop existing containers using this volume (safe)
docker ps --format '{{.Names}}' | grep -E "${PROJECT}[_-]mongo|mongo" >/dev/null 2>&1 || true

echo "==> Starting temporary mongo (no auth) ..."
TMP_NAME="mongo-noauth-fix"

# Nettoyage au cas où
docker rm -f "$TMP_NAME" >/dev/null 2>&1 || true

docker run -d --name "$TMP_NAME" \
  -v "${MONGO_VOLUME}:/data/db" \
  -p 27099:27017 \
  mongo:7 \
  mongod --bind_ip_all --noauth

# attendre que Mongo réponde
echo "==> Waiting mongo..."
for i in {1..30}; do
  if docker exec "$TMP_NAME" mongosh --quiet --eval 'db.runCommand({ ping: 1 }).ok' >/dev/null 2>&1; then
    break
  fi
  sleep 1
done

echo "==> Updating password in admin DB..."
docker exec "$TMP_NAME" mongosh --quiet --eval "
use admin;
try {
  db.changeUserPassword('${MONGO_INITDB_ROOT_USERNAME}', '${MONGO_INITDB_ROOT_PASSWORD}');
  print('Password updated for ${MONGO_INITDB_ROOT_USERNAME}');
} catch (e) {
  print('ERROR: ' + e);
  quit(1);
}
"

echo "==> Stopping temporary mongo..."
docker rm -f "$TMP_NAME" >/dev/null

echo "==> Done."
echo "Now run: ./pc-local-up.sh"
