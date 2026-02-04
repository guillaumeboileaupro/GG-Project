#!/usr/bin/env bash
set -euo pipefail

# Makefile sets COMPOSE_FILE already; fallback if not.
COMPOSE_FILE="${COMPOSE_FILE:-personal-cloud-infra/docker-compose.local.yml}"
COMPOSE=(docker compose -f "$COMPOSE_FILE")

# Load .env if present (so users don't have to export vars manually)
ENV_FILE=""
if [[ -n "${COMPOSE_FILE:-}" ]]; then
  ENV_FILE="$(dirname "$COMPOSE_FILE")/.env"
fi
if [[ -z "$ENV_FILE" || ! -f "$ENV_FILE" ]]; then
  if [[ -f "personal-cloud-infra/.env" ]]; then
    ENV_FILE="personal-cloud-infra/.env"
  elif [[ -f ".env" ]]; then
    ENV_FILE=".env"
  fi
fi
if [[ -n "$ENV_FILE" && -f "$ENV_FILE" ]]; then
  set -a
  # shellcheck disable=SC1090
  . "$ENV_FILE"
  set +a
fi

: "${MONGO_INITDB_ROOT_USERNAME:?MONGO_INITDB_ROOT_USERNAME missing}"
: "${MONGO_INITDB_ROOT_PASSWORD:?MONGO_INITDB_ROOT_PASSWORD missing}"

USER="$MONGO_INITDB_ROOT_USERNAME"
PASS="$MONGO_INITDB_ROOT_PASSWORD"

# derive compose project name like docker compose does
PROJECT="${COMPOSE_PROJECT_NAME:-gg-project}"
VOLUME="${PROJECT}_mongo_data"
VOLUME_FROM_COMPOSE="$(docker compose -f "$COMPOSE_FILE" config 2>/dev/null | awk '
  $0 ~ /^volumes:/ {invol=1; next}
  invol && $0 ~ /^[^ ]/ {invol=0}
  invol && $0 ~ /^  mongo_data:/ {found=1; next}
  found && $0 ~ /^    name:/ {print $2; exit}
' )"
if [[ -n "$VOLUME_FROM_COMPOSE" ]]; then
  VOLUME="$VOLUME_FROM_COMPOSE"
fi

echo "==> mongo-fix-auth (NO DATA LOSS)"
echo "    volume=$VOLUME"
echo "    user=$USER"

# stop running mongo from this compose project to release the volume lock
if docker compose -f "$COMPOSE_FILE" ps -q mongo >/dev/null 2>&1; then
  docker compose -f "$COMPOSE_FILE" stop mongo >/dev/null 2>&1 || true
fi

# ensure no leftover temp container
TMP_NAME="${PROJECT}_mongo_tmp_noauth"
docker rm -f "$TMP_NAME" >/dev/null 2>&1 || true

# start temporary mongo without auth on SAME volume
CID="$(docker run -d --rm --name "$TMP_NAME" \
  -v "${VOLUME}:/data/db" \
  mongo:7 --noauth --bind_ip_all)"

if ! docker ps --format '{{.Names}}' | grep -qx "$TMP_NAME"; then
  echo "ERROR: temp mongo did not start (volume locked?)."
  echo "Stop mongo container and retry."
  exit 1
fi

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
