#!/usr/bin/env bash
set -euo pipefail

# Volume mongo du compose local (d'après ton docker-compose.local.yml)
MONGO_VOLUME="${MONGO_VOLUME:-personalcloud_local_mongo_data}"

# Identifiants que tu veux imposer (et que l'API utilisera ensuite)
export MONGO_INITDB_ROOT_USERNAME="${MONGO_INITDB_ROOT_USERNAME:-admin}"
export MONGO_INITDB_ROOT_PASSWORD="${MONGO_INITDB_ROOT_PASSWORD:-change_me}"

echo "==> This will NOT delete data."
echo "==> It will start Mongo temporarily WITHOUT auth on the SAME volume, then change the root password."
echo "Volume: $MONGO_VOLUME"
echo "User:   $MONGO_INITDB_ROOT_USERNAME"
echo

# Stop existing containers using this volume (safe)
docker ps --format '{{.Names}}' | grep -E 'personalcloud-local_mongo|personalcloud_local_mongo|mongo' >/dev/null 2>&1 || true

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
