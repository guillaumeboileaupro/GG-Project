#!/usr/bin/env bash
set -euo pipefail

COMPOSE_FILE="${COMPOSE_FILE:-personal-cloud-infra/docker-compose.local.yml}"
COMPOSE="docker compose -f ${COMPOSE_FILE}"

: "${MONGO_INITDB_ROOT_USERNAME:?MONGO_INITDB_ROOT_USERNAME is required}"
: "${MONGO_INITDB_ROOT_PASSWORD:?MONGO_INITDB_ROOT_PASSWORD is required}"

project="${COMPOSE_PROJECT_NAME:-personalcloud-local}"
volume="${project}_mongo_data"
user="${MONGO_INITDB_ROOT_USERNAME}"
pass="${MONGO_INITDB_ROOT_PASSWORD}"

echo "==> mongo-fix-auth (NO DATA LOSS)"
echo "Volume: $volume"
echo "User:   $user"

# Start temp mongo without auth on same volume
cid="$(docker run -d --rm --name "${project}_mongo_tmp_noauth" \
  -v "${volume}:/data/db" \
  -p 0:27017 \
  mongo:7 --noauth --bind_ip_all)"

# wait mongo
for i in {1..40}; do
  if docker exec "$cid" mongosh --quiet --eval 'db.runCommand({ ping: 1 }).ok' >/dev/null 2>&1; then
    break
  fi
  sleep 0.25
done

# update password in admin db (root user exists already)
docker exec "$cid" mongosh admin --quiet --eval "db.changeUserPassword('${user}', '${pass}')"

docker stop "$cid" >/dev/null
echo "==> Done."
