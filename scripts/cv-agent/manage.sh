#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
INFRA_DIR="${ROOT_DIR}/personal-cloud-infra"
BASE_COMPOSE="${INFRA_DIR}/docker-compose.yml"
CV_COMPOSE="${INFRA_DIR}/docker-compose.cv-agent.yml"
PROD_COMPOSE="${INFRA_DIR}/docker-compose.prod.yml"
CV_PROD_COMPOSE="${INFRA_DIR}/docker-compose.cv-agent.prod.yml"
LOCAL_ENV="${INFRA_DIR}/.env.local"
DEFAULT_ENV="${INFRA_DIR}/.env"
PROD_ENV="${INFRA_DIR}/.env.prod"
DEFAULT_GIT_URL="git@github-ggproject:guillaumeboileaupro/CV.git"

usage() {
  cat <<'EOF'
Usage: bash scripts/cv-agent/manage.sh <command>

Commands:
  init        Clone the CV agent into the ignored private workspace directory
  up          Build and start the optional local CV agent service
  down        Stop and remove the local CV agent container
  logs        Follow local CV agent logs
  up-prod     Build and start the protected production CV agent service
  down-prod   Stop and remove the production CV agent container
  logs-prod   Follow production CV agent logs
EOF
}

resolve_source_dir() {
  local configured="${CV_AGENT_SOURCE_DIR:-${ROOT_DIR}/cv-agent}"
  if [[ "${configured}" = /* ]]; then
    printf '%s\n' "${configured}"
  else
    printf '%s\n' "${ROOT_DIR}/${configured#./}"
  fi
}

require_file() {
  local path="$1"
  if [[ ! -f "${path}" ]]; then
    echo "Missing required file: ${path}" >&2
    exit 1
  fi
}

require_checkout() {
  local source_dir="$1"
  if [[ ! -f "${source_dir}/scripts/run_cv_agent.py" ]]; then
    echo "CV agent checkout not found at ${source_dir}." >&2
    echo "Run: bash scripts/cv-agent/manage.sh init" >&2
    exit 1
  fi
}

local_env_file() {
  if [[ -f "${LOCAL_ENV}" ]]; then
    printf '%s\n' "${LOCAL_ENV}"
  else
    printf '%s\n' "${DEFAULT_ENV}"
  fi
}

run_compose() {
  local env_file="$1"
  shift
  local source_dir agent_uid agent_gid
  source_dir="$(resolve_source_dir)"
  agent_uid="${CV_AGENT_UID:-$(id -u)}"
  agent_gid="${CV_AGENT_GID:-$(id -g)}"
  require_checkout "${source_dir}"
  require_file "${env_file}"
  require_file "${BASE_COMPOSE}"
  require_file "${CV_COMPOSE}"

  CV_AGENT_SOURCE_DIR="${source_dir}" \
  CV_AGENT_UID="${agent_uid}" \
  CV_AGENT_GID="${agent_gid}" \
    docker compose --env-file "${env_file}" "$@"
}

init_checkout() {
  local source_dir git_url
  source_dir="$(resolve_source_dir)"
  git_url="${CV_AGENT_GIT_URL:-${DEFAULT_GIT_URL}}"

  if [[ -d "${source_dir}/.git" ]]; then
    echo "CV agent checkout already exists: ${source_dir}"
    exit 0
  fi

  if [[ -e "${source_dir}" ]]; then
    echo "Refusing to overwrite existing path: ${source_dir}" >&2
    exit 1
  fi

  mkdir -p "$(dirname "${source_dir}")"
  git clone "${git_url}" "${source_dir}"
  echo "CV agent cloned into private ignored directory: ${source_dir}"
}

command="${1:-}"
case "${command}" in
  init)
    init_checkout
    ;;
  up)
    env_file="$(local_env_file)"
    run_compose "${env_file}" \
      -f "${BASE_COMPOSE}" \
      -f "${CV_COMPOSE}" \
      --profile cv-agent \
      up -d --build cv-agent
    ;;
  down)
    env_file="$(local_env_file)"
    run_compose "${env_file}" \
      -f "${BASE_COMPOSE}" \
      -f "${CV_COMPOSE}" \
      --profile cv-agent \
      rm -f -s cv-agent
    ;;
  logs)
    env_file="$(local_env_file)"
    run_compose "${env_file}" \
      -f "${BASE_COMPOSE}" \
      -f "${CV_COMPOSE}" \
      --profile cv-agent \
      logs -f --tail=200 cv-agent
    ;;
  up-prod)
    require_file "${PROD_COMPOSE}"
    require_file "${CV_PROD_COMPOSE}"
    run_compose "${PROD_ENV}" \
      -f "${BASE_COMPOSE}" \
      -f "${PROD_COMPOSE}" \
      -f "${CV_COMPOSE}" \
      -f "${CV_PROD_COMPOSE}" \
      --profile cv-agent \
      up -d --build cv-agent
    ;;
  down-prod)
    require_file "${PROD_COMPOSE}"
    require_file "${CV_PROD_COMPOSE}"
    run_compose "${PROD_ENV}" \
      -f "${BASE_COMPOSE}" \
      -f "${PROD_COMPOSE}" \
      -f "${CV_COMPOSE}" \
      -f "${CV_PROD_COMPOSE}" \
      --profile cv-agent \
      rm -f -s cv-agent
    ;;
  logs-prod)
    require_file "${PROD_COMPOSE}"
    require_file "${CV_PROD_COMPOSE}"
    run_compose "${PROD_ENV}" \
      -f "${BASE_COMPOSE}" \
      -f "${PROD_COMPOSE}" \
      -f "${CV_COMPOSE}" \
      -f "${CV_PROD_COMPOSE}" \
      --profile cv-agent \
      logs -f --tail=200 cv-agent
    ;;
  *)
    usage
    exit 1
    ;;
esac
