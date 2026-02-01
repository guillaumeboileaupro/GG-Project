#!/usr/bin/env bash
set -euo pipefail

# Makefile sets COMPOSE_FILE already; fallback if not.
COMPOSE_FILE="${COMPOSE_FILE:-personal-cloud-infra/docker-compose.local.yml}"
COMPOSE=(docker compose -f "$COMPOSE_FILE")

: "${MONGO_INITDB_ROOT_USERNAME:?MONGO_INITDB_ROOT_USERNAME missing}"
: "${MONGO_INITDB_ROOT_PASSWORD:?MONGO_INITDB_ROOT_PASSWORD missing}"

USER="$MONGO_INITDB_ROOT_USERNAME"
PASS="$MONGO_INITDB_ROOT_PASSWORD"

# derive compose project name like docker compose does
PROJECT="${COMPOSE_PROJECT_NAME:-personalcloud-local}"
VOLUME="${PROJECT}_mongo_data"

echo "==> mongo-fix-auth (NO DATA LOSS)"
echo "    volume=$VOLUME"
echo "    user=$USER"

# start temporary mongo without auth on SAME volume
CID="$(docker run -d --rm --name "${PROJECT}_mongo_tmp_noauth" \
  -v "${VOLUME}:/data/db" \
  mongo:7 --noauth --bind_ip_all)"

# wait mongo ready
for _ in $(seq 1 60); do
  if docker exec "$CID" mongosh --quiet --eval 'db.runCommand({ ping: 1 }).ok' >/dev/null 2>&1; then
    break
  fi
  sleep 0.25
done

# Ensure user exists: if exists -> change password, else -> create root user
docker exec "$CID" mongosh admin --quiet --eval "
try {
  const u = db.getUser('$USER');
  if (u) {
    db.changeUserPassword('$USER', '$PASS');
    print('OK: password updated');
  } else {
    db.createUser({user: '$USER', pwd: '$PASS', roles: [{role:'root', db:'admin'}]});
    print('OK: user created');
  }
} catch (e) { print(e); quit(1); }
"

docker stop "$CID" >/dev/null
echo "==> Done."
