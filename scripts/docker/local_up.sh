#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT_DIR"

COMPOSE_FILE="${COMPOSE_FILE:-personal-cloud-infra/docker-compose.local.yml}"
CV_AGENT_COMPOSE_FILE="${CV_AGENT_COMPOSE_FILE:-personal-cloud-infra/docker-compose.cv-agent.yml}"

# Canonical env source for local runs.
ENV_FILE_LOCAL="$ROOT_DIR/personal-cloud-infra/.env.local"
ENV_FILE_DEFAULT="$ROOT_DIR/personal-cloud-infra/.env"
if [[ -n "${INFRA_ENV_FILE:-}" ]]; then
  ENV_FILE="$INFRA_ENV_FILE"
elif [[ -f "$ENV_FILE_LOCAL" ]]; then
  ENV_FILE="$ENV_FILE_LOCAL"
else
  ENV_FILE="$ENV_FILE_DEFAULT"
fi

if [[ ! -f "$ENV_FILE" ]]; then
  echo "Missing env file: $ENV_FILE"
  exit 1
fi

if [[ ! -f "$CV_AGENT_COMPOSE_FILE" ]]; then
  echo "Missing CV agent compose override: $CV_AGENT_COMPOSE_FILE"
  exit 1
fi

echo "Using INFRA env file: $ENV_FILE"
echo "ENV=local"

echo "Running env security audit..."
bash scripts/security/env_audit.sh "$ENV_FILE"

read_env_value() {
  local key="$1"
  grep -E "^${key}=" "$ENV_FILE" | tail -n1 | cut -d= -f2- | tr -d '"' | tr -d "'" || true
}

# Load COMPOSE_PROJECT_NAME from env file if not already set
if [[ -z "${COMPOSE_PROJECT_NAME:-}" ]]; then
  COMPOSE_PROJECT_NAME="$(read_env_value COMPOSE_PROJECT_NAME)"
  export COMPOSE_PROJECT_NAME
fi

# Ensure external network/volumes exist to avoid compose warnings
PROJECT="${COMPOSE_PROJECT_NAME:-gg-project}"
NETWORK_NAME="${PROJECT}_local"
VAULT_NETWORK_NAME="${PROJECT}_vault"
ADMIN_CONSOLE_NETWORK_NAME="${PROJECT}_admin_console"
MONGO_VOLUME_DEFAULT="${PROJECT}_mongo_data"
STORAGE_VOLUME="${PROJECT}_storage_data"
STORAGE_DISK1_VOLUME="${PROJECT}_storage_disk1"
STORAGE_DISK2_VOLUME="${PROJECT}_storage_disk2"
VAULTWARDEN_VOLUME="${PROJECT}_vaultwarden_data"
ADMIN_CONSOLE_LOGS_VOLUME="${PROJECT}_admin_console_logs"
MONGO_VOLUME_FROM_ENV_FILE="$(read_env_value MONGO_VOLUME_NAME)"
MONGO_VOLUME="${MONGO_VOLUME_NAME:-${MONGO_VOLUME_FROM_ENV_FILE:-$MONGO_VOLUME_DEFAULT}}"
export MONGO_VOLUME_NAME="$MONGO_VOLUME"

project_has_running_containers() {
  docker ps --format '{{.Names}}' | grep -q "^${PROJECT}_"
}

recreate_network_if_stale() {
  local network_name="$1"
  if ! docker network inspect "$network_name" >/dev/null 2>&1; then
    docker network create "$network_name" >/dev/null
    return 0
  fi

  if project_has_running_containers; then
    return 0
  fi

  echo "Recreating Docker network: $network_name"
  docker network rm "$network_name" >/dev/null 2>&1 || true
  docker network create "$network_name" >/dev/null
}

recreate_network_if_stale "$NETWORK_NAME"
recreate_network_if_stale "$VAULT_NETWORK_NAME"
recreate_network_if_stale "$ADMIN_CONSOLE_NETWORK_NAME"
docker volume inspect "$MONGO_VOLUME" >/dev/null 2>&1 || docker volume create "$MONGO_VOLUME" >/dev/null
docker volume inspect "$STORAGE_VOLUME" >/dev/null 2>&1 || docker volume create "$STORAGE_VOLUME" >/dev/null
docker volume inspect "$STORAGE_DISK1_VOLUME" >/dev/null 2>&1 || docker volume create "$STORAGE_DISK1_VOLUME" >/dev/null
docker volume inspect "$STORAGE_DISK2_VOLUME" >/dev/null 2>&1 || docker volume create "$STORAGE_DISK2_VOLUME" >/dev/null
docker volume inspect "$VAULTWARDEN_VOLUME" >/dev/null 2>&1 || docker volume create "$VAULTWARDEN_VOLUME" >/dev/null
docker volume inspect "$ADMIN_CONSOLE_LOGS_VOLUME" >/dev/null 2>&1 || docker volume create "$ADMIN_CONSOLE_LOGS_VOLUME" >/dev/null

current_dozzle_port() {
  local container_name="${PROJECT}_dozzle"
  docker inspect -f '{{range $p, $bindings := .NetworkSettings.Ports}}{{if eq $p "8080/tcp"}}{{if $bindings}}{{(index $bindings 0).HostPort}}{{end}}{{end}}{{end}}' "$container_name" 2>/dev/null || true
}

DOZZLE_PORT="$(current_dozzle_port)"
if [[ -z "$DOZZLE_PORT" ]]; then
  DOZZLE_PORT="$(bash scripts/docker/select_dozzle_port.sh 8082)"
fi
export DOZZLE_PORT
echo "Using DOZZLE_PORT=$DOZZLE_PORT"

# Ensure front container runs with host user to avoid root-owned npm artifacts.
export FRONT_UID="${FRONT_UID:-$(id -u)}"
export FRONT_GID="${FRONT_GID:-$(id -g)}"
mkdir -p "$ROOT_DIR/personal-cloud-front/node_modules" "$ROOT_DIR/personal-cloud-front/stubs/personal-cloud-shared/node_modules"
echo "Using FRONT_UID=${FRONT_UID} FRONT_GID=${FRONT_GID}"

# When front profile is requested, self-heal npm permissions/deps automatically
# so "make down && make up-front" works without extra manual commands.
if [[ "${COMPOSE_PROFILES:-}" == *front* ]]; then
  echo "Front profile detected: syncing front version from git commit indexes..."
  if [[ -x "scripts/version/sync_front_version.sh" ]]; then
    bash scripts/version/sync_front_version.sh
  fi
  echo "Front profile detected: running npm permission/dependency self-heal..."
  FULL_CLEAN="${NPM_FIX_FULL_CLEAN:-0}" bash scripts/dev/fix_npm_permissions_front.sh "$ROOT_DIR/personal-cloud-front"
  if [[ -z "${COMPOSE_SERVICES:-}" ]]; then
    COMPOSE_SERVICES="storage-perms mongo redis docker-proxy api front"
    export COMPOSE_SERVICES
    echo "Front profile detected: narrowing startup to ${COMPOSE_SERVICES}"
  fi
fi

if [[ -z "${TRAEFIK_HTTP_PORT:-}" ]]; then
  TRAEFIK_HTTP_PORT="$(read_env_value TRAEFIK_HTTP_PORT)"
  if [[ -z "$TRAEFIK_HTTP_PORT" ]]; then
    TRAEFIK_HTTP_PORT="$(bash scripts/docker/select_http_port.sh 80)"
  fi
  export TRAEFIK_HTTP_PORT
  echo "Using TRAEFIK_HTTP_PORT=$TRAEFIK_HTTP_PORT"
fi

if [[ -z "${API_HOST_PORT:-}" ]]; then
  API_HOST_PORT="$(read_env_value API_HOST_PORT)"
  if [[ -z "$API_HOST_PORT" ]]; then
    API_HOST_PORT="$(bash scripts/docker/select_http_port.sh 6000)"
  fi
  export API_HOST_PORT
  echo "Using API_HOST_PORT=$API_HOST_PORT"
fi

DOMAIN_BASE="${DOMAIN_BASE:-$(read_env_value DOMAIN_BASE)}"
echo "DOMAIN_BASE=${DOMAIN_BASE:-localhost}"

export MONGO_HOST_PORT="${MONGO_HOST_PORT:-27021}"
export REDIS_HOST_PORT="${REDIS_HOST_PORT:-6383}"
MONGO_BIND_FROM_ENV="$(read_env_value MONGO_BIND)"
PHOTO_AI_BIND_FROM_ENV="$(read_env_value PHOTO_AI_BIND)"
API_BIND_FROM_ENV="$(read_env_value API_BIND)"
FRONT_BIND_FROM_ENV="$(read_env_value FRONT_BIND)"
export MONGO_BIND="${MONGO_BIND:-${MONGO_BIND_FROM_ENV:-127.0.0.1}}"
export PHOTO_AI_BIND="${PHOTO_AI_BIND:-${PHOTO_AI_BIND_FROM_ENV:-127.0.0.1}}"
export API_BIND="${API_BIND:-${API_BIND_FROM_ENV:-127.0.0.1}}"
export FRONT_BIND="${FRONT_BIND:-${FRONT_BIND_FROM_ENV:-127.0.0.1}}"

export GOOGLE_REDIRECT_URI="${GOOGLE_REDIRECT_URI:-http://localhost:${API_HOST_PORT}/auth/google/callback}"
export GOOGLE_CONTACTS_REDIRECT_URI="${GOOGLE_CONTACTS_REDIRECT_URI:-http://localhost:${API_HOST_PORT}/contacts/google/callback}"

echo "Using GOOGLE_REDIRECT_URI=$GOOGLE_REDIRECT_URI"
echo "Using GOOGLE_CONTACTS_REDIRECT_URI=$GOOGLE_CONTACTS_REDIRECT_URI"
echo "Bind policy: mongo=${MONGO_BIND} api=${API_BIND} front=${FRONT_BIND} photo-ai=${PHOTO_AI_BIND}"

compose() {
  docker compose --env-file "$ENV_FILE" -f "$COMPOSE_FILE" -f "$CV_AGENT_COMPOSE_FILE" "$@"
}

service_status() {
  local service="$1"
  compose ps --format json 2>/dev/null | grep "\"Service\":\"${service}\"" | head -n1 || true
}

service_has_exited() {
  local service="$1"
  local line
  line="$(service_status "$service")"
  [[ "$line" == *'"State":"exited"'* ]]
}

service_is_running() {
  local service="$1"
  local line
  line="$(service_status "$service")"
  [[ "$line" == *'"State":"running"'* ]]
}

service_is_healthy() {
  local service="$1"
  local line
  line="$(service_status "$service")"
  [[ "$line" == *'"Health":"healthy"'* ]]
}

wait_for_compose_services() {
  local service
  local deadline=$((SECONDS + ${COMPOSE_WAIT_SECONDS:-120}))
  local -a services=("$@")

  while (( SECONDS < deadline )); do
    local pending=0
    for service in "${services[@]}"; do
      if service_has_exited "$service"; then
        echo "Service ${service} exited during startup."
        return 1
      fi

      case "$service" in
        mongo|redis|photo-ai)
          if ! service_is_healthy "$service"; then
            pending=1
          fi
          ;;
        *)
          if ! service_is_running "$service"; then
            pending=1
          fi
          ;;
      esac
    done

    if [[ "$pending" -eq 0 ]]; then
      return 0
    fi

    sleep 2
  done

  echo "Timed out waiting for services: ${services[*]}"
  return 1
}

print_start_failure_diagnostics() {
  local service="$1"
  echo ""
  echo "Startup diagnostics for ${service}:"
  compose ps "$service" || true
  compose logs --no-color --tail=120 "$service" || true

  if [[ "$service" == "mongo" ]] && compose logs --no-color --tail=200 mongo 2>/dev/null | grep -Eq 'WiredTiger|checksum error|potential hardware corruption'; then
    echo ""
    echo "Mongo local volume appears corrupted."
    echo "No data was deleted."
    echo "Next step must be non-destructive: inspect, back up, then decide recovery."
  fi
}

compose_services=(mongo redis docker-proxy api)

if [[ -n "${COMPOSE_SERVICES:-}" ]]; then
  read -r -a compose_services <<<"$COMPOSE_SERVICES"
  echo "Starting selected services: ${compose_services[*]}"
  compose up -d --build "${compose_services[@]}"
else
  compose up -d --build
fi

wait_targets=()
for service in "${compose_services[@]}"; do
  case "$service" in
    storage-perms)
      ;;
    *)
      wait_targets+=("$service")
      ;;
  esac
done

if ! wait_for_compose_services "${wait_targets[@]}"; then
  for service in "${wait_targets[@]}"; do
    if service_has_exited "$service"; then
      print_start_failure_diagnostics "$service"
      exit 1
    fi
  done

  for service in "${wait_targets[@]}"; do
    if ! service_is_running "$service"; then
      print_start_failure_diagnostics "$service"
      exit 1
    fi
  done

  echo "Stack startup failed without a single clear culprit."
  compose ps || true
  exit 1
fi

sleep 2
if compose logs api 2>/dev/null | grep -q "Authentication failed"; then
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
compose ps

# --- auto-fix mongo auth if needed (no data loss) ---
sleep 2
if compose logs --no-color --tail=200 api 2>/dev/null | grep -q "Authentication failed"; then
  echo "==> Mongo auth failed detected. Running: make mongo-fix-auth"
  make mongo-fix-auth
  echo "==> Restarting stack..."
  compose up -d --force-recreate mongo api worker
fi
