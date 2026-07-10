#!/usr/bin/env bash
set -euo pipefail

# Makefile sets COMPOSE_FILE already; fallback if not.
COMPOSE_FILE="${COMPOSE_FILE:-personal-cloud-infra/docker-compose.local.yml}"
COMPOSE=(docker compose)

trim_wrapped_quotes() {
  local value="$1"
  if [[ "${value}" =~ ^\".*\"$ ]]; then
    value="${value:1:${#value}-2}"
  elif [[ "${value}" =~ ^\'.*\'$ ]]; then
    value="${value:1:${#value}-2}"
  fi
  echo "$value"
}

read_env_value() {
  local file="$1"
  local key="$2"
  local line
  line="$(grep -E "^${key}=" "$file" 2>/dev/null | tail -n1 || true)"
  if [[ -z "$line" ]]; then
    echo ""
    return 0
  fi
  trim_wrapped_quotes "${line#*=}"
}

# Load required values from env file without sourcing (safe for spaces/special chars).
ENV_FILE="${INFRA_ENV_FILE:-}"
if [[ -z "$ENV_FILE" || ! -f "$ENV_FILE" ]]; then
  if [[ -f "personal-cloud-infra/.env.local" ]]; then
    ENV_FILE="personal-cloud-infra/.env.local"
  elif [[ -f "personal-cloud-infra/.env" ]]; then
    ENV_FILE="personal-cloud-infra/.env"
  elif [[ -f ".env" ]]; then
    ENV_FILE=".env"
  fi
fi

if [[ -n "${ENV_FILE}" && -f "${ENV_FILE}" ]]; then
  MONGO_INITDB_ROOT_USERNAME="${MONGO_INITDB_ROOT_USERNAME:-$(read_env_value "$ENV_FILE" MONGO_INITDB_ROOT_USERNAME)}"
  MONGO_INITDB_ROOT_PASSWORD="${MONGO_INITDB_ROOT_PASSWORD:-$(read_env_value "$ENV_FILE" MONGO_INITDB_ROOT_PASSWORD)}"
fi

if [[ -n "${ENV_FILE}" && -f "${ENV_FILE}" ]]; then
  COMPOSE+=(--env-file "$ENV_FILE")
fi
COMPOSE+=(-f "$COMPOSE_FILE")

: "${MONGO_INITDB_ROOT_USERNAME:?MONGO_INITDB_ROOT_USERNAME missing}"
: "${MONGO_INITDB_ROOT_PASSWORD:?MONGO_INITDB_ROOT_PASSWORD missing}"

USER="$MONGO_INITDB_ROOT_USERNAME"
PASS="$MONGO_INITDB_ROOT_PASSWORD"

# derive compose project name like docker compose does
PROJECT="${COMPOSE_PROJECT_NAME:-gg-project}"
VOLUME="${PROJECT}_mongo_data"
VOLUME_FROM_COMPOSE="$("${COMPOSE[@]}" config 2>/dev/null | awk '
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
if "${COMPOSE[@]}" ps -q mongo >/dev/null 2>&1; then
  "${COMPOSE[@]}" stop mongo >/dev/null 2>&1 || true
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

# Ensure user exists: if exists -> change password, else -> create root user.
# Credentials are passed through env vars to avoid JS injection from special chars.
docker exec \
  -e TARGET_USER="$USER" \
  -e TARGET_PASS="$PASS" \
  "$CID" \
  mongosh admin --quiet --eval "
const user = process.env.TARGET_USER || '';
const pass = process.env.TARGET_PASS || '';
if (!user || !pass) {
  print('ERROR: missing TARGET_USER/TARGET_PASS');
  quit(1);
}
try {
  const existing = db.getUser(user);
  if (existing) {
    db.changeUserPassword(user, pass);
    print('OK: password updated');
  } else {
    db.createUser({ user, pwd: pass, roles: [{ role: 'root', db: 'admin' }] });
    print('OK: user created');
  }
} catch (e) {
  print(e);
  quit(1);
}
"

docker stop "$CID" >/dev/null
echo "==> Done."
