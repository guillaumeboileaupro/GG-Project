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
docker_cmd=(docker)
tmp_output="$(mktemp)"
cleanup_tmp() {
  rm -f "$tmp_output"
}
trap cleanup_tmp EXIT

if ! docker version >/dev/null 2>&1; then
  if command -v sudo >/dev/null 2>&1 && sudo -n docker version >/dev/null 2>&1; then
    docker_cmd=(sudo docker)
  fi
fi

run_docker() {
  "${docker_cmd[@]}" "$@"
}

can_use_sudo() {
  command -v sudo >/dev/null 2>&1 && sudo -n true >/dev/null 2>&1
}

run_compose_down() {
  local effective_profiles="${COMPOSE_PROFILES:-}"

  if [[ -z "$effective_profiles" ]]; then
    if run_docker ps -a --filter "label=com.docker.compose.project=${PROJECT}" --filter "label=com.docker.compose.service=front" -q | grep -q .; then
      effective_profiles="front"
    fi
  fi

  if [[ -n "$effective_profiles" ]]; then
    COMPOSE_PROFILES="$effective_profiles" "${compose_cmd[@]}" down 2>&1 | tee "$tmp_output"
  else
    "${compose_cmd[@]}" down 2>&1 | tee "$tmp_output"
  fi
}

container_ids_for_project() {
  run_docker ps -a --filter "label=com.docker.compose.project=${PROJECT}" -q
}

container_names_for_project() {
  run_docker ps -a --filter "label=com.docker.compose.project=${PROJECT}" --format '{{.Names}}'
}

wait_for_docker_daemon() {
  local deadline=$((SECONDS + 30))
  while (( SECONDS < deadline )); do
    if run_docker version >/dev/null 2>&1; then
      return 0
    fi
    sleep 1
  done
  echo "Docker daemon did not come back in time after restart."
  return 1
}

is_service_active() {
  local service_name="$1"
  systemctl is-active --quiet "$service_name"
}

restart_preferred_docker_service() {
  local standard_active="false"
  local snap_active="false"

  if is_service_active docker.service; then
    standard_active="true"
  fi

  if is_service_active snap.docker.dockerd.service; then
    snap_active="true"
  fi

  if [[ "$standard_active" == "true" ]]; then
    if [[ "$snap_active" == "true" ]]; then
      sudo systemctl stop snap.docker.dockerd.service >/dev/null 2>&1 || true
    fi
    sudo systemctl restart docker.service
    return 0
  fi

  if [[ "$snap_active" == "true" ]]; then
    sudo systemctl restart snap.docker.dockerd.service
    return 0
  fi

  sudo systemctl restart docker.service
}

force_cleanup_with_sudo() {
  local attempt

  for attempt in 1 2 3; do
    mapfile -t container_ids < <(container_ids_for_project)
    if [[ "${#container_ids[@]}" -eq 0 ]]; then
      return 0
    fi

    echo "Docker stop fallback: attempt ${attempt} on stuck project containers..."
    run_docker update --restart=no "${container_ids[@]}" >/dev/null 2>&1 || true
    run_docker stop -t 1 "${container_ids[@]}" >/dev/null 2>&1 || true
    run_docker kill "${container_ids[@]}" >/dev/null 2>&1 || true
    for container_id in "${container_ids[@]}"; do
      pid="$(run_docker inspect "$container_id" --format '{{.State.Pid}}' 2>/dev/null || true)"
      if [[ -n "$pid" && "$pid" != "0" ]]; then
        kill -KILL "$pid" >/dev/null 2>&1 || true
        if can_use_sudo; then
          sudo kill -KILL "$pid" >/dev/null 2>&1 || true
        fi
      fi
    done

    if (( attempt == 1 )) && can_use_sudo; then
      echo "Restarting Docker daemon to clear stale shims..."
      restart_preferred_docker_service
      wait_for_docker_daemon
    elif (( attempt == 1 )); then
      echo "Skipping Docker daemon restart: sudo is not available in this environment."
    fi

    mapfile -t remaining_ids < <(container_ids_for_project)
    if [[ "${#remaining_ids[@]}" -gt 0 ]]; then
      run_docker update --restart=no "${remaining_ids[@]}" >/dev/null 2>&1 || true
      run_docker rm -f "${remaining_ids[@]}" >/dev/null 2>&1 || true
    fi

    sleep 2
  done

  mapfile -t still_running < <(container_names_for_project)
  if [[ "${#still_running[@]}" -gt 0 ]]; then
    echo "Shutdown fallback failed. Remaining project containers:"
    printf '%s\n' "${still_running[@]}"
    return 1
  fi

  return 0
}

if run_compose_down; then
  echo "Project stack stopped cleanly."
  exit 0
fi

if grep -q "permission denied" "$tmp_output"; then
  force_cleanup_with_sudo
  status=$?
  if [[ $status -eq 0 ]]; then
    echo "Project stack stopped via Docker fallback."
  fi
  exit $status
fi

exit 1
