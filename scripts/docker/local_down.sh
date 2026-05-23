#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT_DIR"

COMPOSE_FILE="${COMPOSE_FILE:-personal-cloud-infra/docker-compose.local.yml}"
ENV_FILE_LOCAL="$ROOT_DIR/personal-cloud-infra/.env.local"
ENV_FILE_DEFAULT="$ROOT_DIR/personal-cloud-infra/.env"

if [[ -n "${INFRA_ENV_FILE:-}" ]]; then
  ENV_FILE="$INFRA_ENV_FILE"
elif [[ -f "$ENV_FILE_LOCAL" ]]; then
  ENV_FILE="$ENV_FILE_LOCAL"
else
  ENV_FILE="$ENV_FILE_DEFAULT"
fi

read_env_value() {
  local key="$1"
  if [[ -f "$ENV_FILE" ]]; then
    grep -E "^${key}=" "$ENV_FILE" | tail -n1 | cut -d= -f2- | tr -d '"' | tr -d "'" || true
  fi
}

if [[ -z "${COMPOSE_PROJECT_NAME:-}" ]]; then
  COMPOSE_PROJECT_NAME="$(read_env_value COMPOSE_PROJECT_NAME)"
  export COMPOSE_PROJECT_NAME
fi

PROJECT="${COMPOSE_PROJECT_NAME:-gg-project}"
compose_cmd=(docker compose --env-file "$ENV_FILE" -f "$COMPOSE_FILE")
tmp_output="$(mktemp)"
cleanup_tmp() {
  rm -f "$tmp_output"
}
trap cleanup_tmp EXIT

run_compose_down() {
  if [[ -n "${COMPOSE_PROFILES:-}" ]]; then
    COMPOSE_PROFILES="$COMPOSE_PROFILES" "${compose_cmd[@]}" down 2>&1 | tee "$tmp_output"
  else
    "${compose_cmd[@]}" down 2>&1 | tee "$tmp_output"
  fi
}

sudo_container_ids() {
  sudo docker ps -a --filter "label=com.docker.compose.project=${PROJECT}" -q
}

sudo_container_names() {
  sudo docker ps -a --filter "label=com.docker.compose.project=${PROJECT}" --format '{{.Names}}'
}

wait_for_docker_daemon() {
  local deadline=$((SECONDS + 30))
  while (( SECONDS < deadline )); do
    if sudo docker version >/dev/null 2>&1; then
      return 0
    fi
    sleep 1
  done
  echo "Docker daemon did not come back in time after restart."
  return 1
}

force_cleanup_with_sudo() {
  local attempt

  for attempt in 1 2 3; do
    mapfile -t container_ids < <(sudo_container_ids)
    if [[ "${#container_ids[@]}" -eq 0 ]]; then
      return 0
    fi

    echo "Docker stop fallback: attempt ${attempt} on stuck project containers with sudo..."
    sudo docker update --restart=no "${container_ids[@]}" >/dev/null 2>&1 || true
    sudo docker stop -t 1 "${container_ids[@]}" >/dev/null 2>&1 || true
    sudo docker kill "${container_ids[@]}" >/dev/null 2>&1 || true
    for container_id in "${container_ids[@]}"; do
      pid="$(sudo docker inspect "$container_id" --format '{{.State.Pid}}' 2>/dev/null || true)"
      if [[ -n "$pid" && "$pid" != "0" ]]; then
        sudo kill -KILL "$pid" >/dev/null 2>&1 || true
      fi
    done

    if (( attempt == 1 )); then
      echo "Restarting Docker daemon to clear stale shims..."
      sudo systemctl restart snap.docker.dockerd
      wait_for_docker_daemon
    fi

    mapfile -t remaining_ids < <(sudo_container_ids)
    if [[ "${#remaining_ids[@]}" -gt 0 ]]; then
      sudo docker update --restart=no "${remaining_ids[@]}" >/dev/null 2>&1 || true
      sudo docker rm -f "${remaining_ids[@]}" >/dev/null 2>&1 || true
    fi

    sleep 2
  done

  mapfile -t still_running < <(sudo_container_names)
  if [[ "${#still_running[@]}" -gt 0 ]]; then
    echo "Shutdown fallback failed. Remaining project containers:"
    printf '%s\n' "${still_running[@]}"
    return 1
  fi

  return 0
}

if run_compose_down; then
  exit 0
fi

if grep -q "permission denied" "$tmp_output"; then
  force_cleanup_with_sudo
  exit $?
fi

exit 1
