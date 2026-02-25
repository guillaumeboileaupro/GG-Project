#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "${ROOT_DIR}"

PROJECT="${COMPOSE_PROJECT_NAME:-}"
INFRA_ENV_FILE="${INFRA_ENV_FILE:-$(if [[ -f personal-cloud-infra/.env.local ]]; then echo personal-cloud-infra/.env.local; else echo personal-cloud-infra/.env; fi)}"
STATE_DIR="${ROOT_DIR}/docs/security/storage-redundancy"
REDUNDANCY_ENABLED=0
REDUNDANCY_CONFIG_ENABLED=0
REDUNDANCY_STATUS_REASON="disabled_by_config"
REDUNDANCY_MIN_DISKS=2
PRIMARY_VOLUME=""
MIRROR_VOLUMES=()
DETECTED_VOLUME_COUNT=0
DETECTED_VOLUMES=()

env_value() {
  local key="$1"
  local fallback="${2:-}"
  local value
  value="$(grep -E "^${key}=" "${INFRA_ENV_FILE}" 2>/dev/null | tail -n1 | cut -d'=' -f2- || true)"
  if [[ -z "${value}" ]]; then
    value="${fallback}"
  fi
  printf '%s' "${value}"
}

to_bool() {
  local value="${1:-}"
  local fallback="${2:-false}"
  local normalized
  normalized="$(echo "${value}" | tr '[:upper:]' '[:lower:]' | xargs)"
  if [[ -z "${normalized}" ]]; then
    normalized="$(echo "${fallback}" | tr '[:upper:]' '[:lower:]' | xargs)"
  fi
  [[ "${normalized}" == "1" || "${normalized}" == "true" || "${normalized}" == "yes" || "${normalized}" == "on" ]]
}

trim() {
  local value="$1"
  value="${value#"${value%%[![:space:]]*}"}"
  value="${value%"${value##*[![:space:]]}"}"
  printf '%s' "${value}"
}

split_csv_unique() {
  local raw="$1"
  local -n out_ref="$2"
  local token
  declare -A seen=()
  out_ref=()
  IFS=',' read -r -a __parts <<<"${raw}"
  for token in "${__parts[@]}"; do
    token="$(trim "${token}")"
    [[ -z "${token}" ]] && continue
    if [[ -z "${seen[${token}]:-}" ]]; then
      seen["${token}"]=1
      out_ref+=("${token}")
    fi
  done
}

resolve_volume_name() {
  local token="$1"
  if docker volume inspect "${token}" >/dev/null 2>&1; then
    printf '%s' "${token}"
    return 0
  fi

  local candidates=()
  case "${token}" in
    local) candidates+=("${PROJECT}_storage_data") ;;
    disk[0-9]*) candidates+=("${PROJECT}_storage_${token}") ;;
  esac
  candidates+=("${PROJECT}_${token}" "${PROJECT}_storage_${token}")

  local candidate
  for candidate in "${candidates[@]}"; do
    if docker volume inspect "${candidate}" >/dev/null 2>&1; then
      printf '%s' "${candidate}"
      return 0
    fi
  done
  return 1
}

detect_project_storage_volumes() {
  local -n out_ref="$1"
  out_ref=()
  if ! command -v docker >/dev/null 2>&1; then
    return 0
  fi

  local volume_names=()
  mapfile -t volume_names < <(docker volume ls --format '{{.Name}}' 2>/dev/null || true)
  local volume
  declare -A seen=()
  for volume in "${volume_names[@]}"; do
    [[ -z "${volume}" ]] && continue
    case "${volume}" in
      "${PROJECT}_storage_data"|\
      "${PROJECT}_storage_disk"[0-9]*)
        if [[ -z "${seen[${volume}]:-}" ]]; then
          seen["${volume}"]=1
          out_ref+=("${volume}")
        fi
        ;;
    esac
  done
}

prepare_redundancy_layout() {
  if [[ -z "${PROJECT}" ]]; then
    PROJECT="$(env_value COMPOSE_PROJECT_NAME gg-project)"
  fi

  local enabled_raw="${STORAGE_REDUNDANCY_ENABLED:-$(env_value STORAGE_REDUNDANCY_ENABLED "")}"
  local explicit_raw="${STORAGE_REDUNDANCY_VOLUMES:-$(env_value STORAGE_REDUNDANCY_VOLUMES "")}"
  local primary_raw="${STORAGE_REDUNDANCY_PRIMARY_VOLUME:-$(env_value STORAGE_REDUNDANCY_PRIMARY_VOLUME disk1)}"
  local mirrors_raw="${STORAGE_REDUNDANCY_MIRROR_VOLUMES:-$(env_value STORAGE_REDUNDANCY_MIRROR_VOLUMES disk2,local)}"
  local min_disks_raw="${STORAGE_REDUNDANCY_MIN_DISKS:-$(env_value STORAGE_REDUNDANCY_MIN_DISKS 2)}"
  local min_disks=2
  if [[ "$(trim "${min_disks_raw}")" =~ ^[0-9]+$ ]] && [[ "${min_disks_raw}" -ge 2 ]]; then
    min_disks="${min_disks_raw}"
  fi
  REDUNDANCY_MIN_DISKS="${min_disks}"

  local detected_volumes=()
  detect_project_storage_volumes detected_volumes
  DETECTED_VOLUMES=("${detected_volumes[@]}")
  DETECTED_VOLUME_COUNT="${#DETECTED_VOLUMES[@]}"

  local configured_tokens=()
  if [[ -n "$(trim "${explicit_raw}")" ]]; then
    split_csv_unique "${explicit_raw}" configured_tokens
  else
    local mirror_tokens=()
    split_csv_unique "${mirrors_raw}" mirror_tokens
    configured_tokens=("${primary_raw}" "${mirror_tokens[@]}")
  fi
  if [[ "${#configured_tokens[@]}" -eq 0 ]] && [[ "${#detected_volumes[@]}" -gt 0 ]]; then
    configured_tokens=("${detected_volumes[@]}")
  fi

  local resolved_tokens=()
  local token
  declare -A seen=()
  for token in "${configured_tokens[@]}"; do
    token="$(trim "${token}")"
    [[ -z "${token}" ]] && continue
    local resolved
    resolved="$(resolve_volume_name "${token}" || true)"
    [[ -z "${resolved}" ]] && continue
    if [[ -z "${seen[${resolved}]:-}" ]]; then
      seen["${resolved}"]=1
      resolved_tokens+=("${resolved}")
    fi
  done

  local auto_enabled="false"
  if [[ "${#resolved_tokens[@]}" -ge "${REDUNDANCY_MIN_DISKS}" ]]; then
    auto_enabled="true"
  fi
  if to_bool "${enabled_raw}" "${auto_enabled}"; then
    REDUNDANCY_CONFIG_ENABLED=1
  else
    REDUNDANCY_CONFIG_ENABLED=0
  fi

  if [[ "${REDUNDANCY_CONFIG_ENABLED}" -eq 0 ]]; then
    REDUNDANCY_ENABLED=0
    REDUNDANCY_STATUS_REASON="disabled_by_config"
    return 0
  fi
  if [[ "${#resolved_tokens[@]}" -lt "${REDUNDANCY_MIN_DISKS}" ]]; then
    REDUNDANCY_ENABLED=0
    REDUNDANCY_STATUS_REASON="not_enough_disks(${#resolved_tokens[@]}/${REDUNDANCY_MIN_DISKS})"
    return 0
  fi

  REDUNDANCY_ENABLED=1
  REDUNDANCY_STATUS_REASON="active"
  PRIMARY_VOLUME="${resolved_tokens[0]}"
  MIRROR_VOLUMES=("${resolved_tokens[@]:1}")
  return 0
}

sync_volume_exact() {
  local source_volume="$1"
  local target_volume="$2"
  if [[ "${source_volume}" == "${target_volume}" ]]; then
    echo "Refusing to sync a volume onto itself: ${source_volume}" >&2
    return 1
  fi
  docker run --rm \
    -v "${source_volume}:/src:ro" \
    -v "${target_volume}:/dst" \
    alpine:3.20 \
    sh -lc 'set -eu; mkdir -p /dst; find /dst -mindepth 1 -maxdepth 1 -exec rm -rf {} +; (cd /src && tar -cf - .) | (cd /dst && tar -xf -)'
}

verify_volume_pair() {
  local source_volume="$1"
  local target_volume="$2"
  local deep_verify_raw="${STORAGE_REDUNDANCY_DEEP_VERIFY:-$(env_value STORAGE_REDUNDANCY_DEEP_VERIFY false)}"
  docker run --rm \
    -v "${source_volume}:/src:ro" \
    -v "${target_volume}:/dst:ro" \
    alpine:3.20 \
    sh -lc "set -eu; src_files=\$(find /src -type f | wc -l); dst_files=\$(find /dst -type f | wc -l); src_size=\$(find /src -type f | while IFS= read -r f; do stat -c '%s' \"\$f\"; done | awk '{s+=\$1} END {print s+0}'); dst_size=\$(find /dst -type f | while IFS= read -r f; do stat -c '%s' \"\$f\"; done | awk '{s+=\$1} END {print s+0}'); echo \"source_files=\${src_files} target_files=\${dst_files} source_bytes=\${src_size} target_bytes=\${dst_size}\"; test \"\${src_files}\" = \"\${dst_files}\"; test \"\${src_size}\" = \"\${dst_size}\""

  if to_bool "${deep_verify_raw}" "false"; then
    docker run --rm \
      -v "${source_volume}:/src:ro" \
      -v "${target_volume}:/dst:ro" \
      alpine:3.20 \
      sh -lc 'set -eu; (cd /src && find . -type f | sort | while IFS= read -r f; do sha256sum "$f"; done) > /tmp/src.sha; (cd /dst && find . -type f | sort | while IFS= read -r f; do sha256sum "$f"; done) > /tmp/dst.sha; diff -u /tmp/src.sha /tmp/dst.sha >/dev/null'
  fi
}

write_redundancy_state() {
  local filename="$1"
  local status="$2"
  mkdir -p "${STATE_DIR}"
  local stamp
  stamp="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  {
    echo "timestamp=${stamp}"
    echo "status=${status}"
    echo "project=${PROJECT}"
    echo "reason=${REDUNDANCY_STATUS_REASON}"
    echo "min_disks=${REDUNDANCY_MIN_DISKS}"
    echo "detected_volume_count=${DETECTED_VOLUME_COUNT}"
    echo "detected_volumes=$(IFS=,; echo "${DETECTED_VOLUMES[*]}")"
    echo "primary=${PRIMARY_VOLUME}"
    echo "mirrors=$(IFS=,; echo "${MIRROR_VOLUMES[*]}")"
  } > "${STATE_DIR}/${filename}"
}
