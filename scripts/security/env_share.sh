#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "${ROOT_DIR}"

readonly ALLOWED_ENV_PATHS=(
  "personal-cloud-infra/.env"
  "personal-cloud-infra/.env.local"
  "personal-cloud-infra/.env.prod"
  "personal-cloud-api/.env"
  "personal-cloud-api/.env.local"
  "personal-cloud-api/.env.production"
)

die() {
  echo "ERROR: $*" >&2
  exit 1
}

is_true() {
  local value
  value="$(echo "${1:-}" | tr '[:upper:]' '[:lower:]' | xargs || true)"
  [[ "${value}" == "1" || "${value}" == "true" || "${value}" == "yes" || "${value}" == "on" ]]
}

require_cmd() {
  local cmd="$1"
  command -v "${cmd}" >/dev/null 2>&1 || die "Missing required command: ${cmd}"
}

hash_tool() {
  if command -v sha256sum >/dev/null 2>&1; then
    echo "sha256sum"
    return 0
  fi
  if command -v shasum >/dev/null 2>&1; then
    echo "shasum"
    return 0
  fi
  echo ""
}

write_checksum_file() {
  local file_path="$1"
  local checksum_file="$2"
  local tool
  tool="$(hash_tool)"
  if [[ -z "${tool}" ]]; then
    return 1
  fi
  if [[ "${tool}" == "sha256sum" ]]; then
    sha256sum "${file_path}" > "${checksum_file}"
    return 0
  fi
  shasum -a 256 "${file_path}" > "${checksum_file}"
  return 0
}

verify_checksum_file() {
  local archive="$1"
  local checksum_file="$2"
  local tool

  if is_true "${ENV_SHARE_SKIP_CHECKSUM:-0}"; then
    echo "Skipping checksum verification (ENV_SHARE_SKIP_CHECKSUM=1)."
    return 0
  fi

  tool="$(hash_tool)"
  if [[ -z "${tool}" ]]; then
    echo "WARNING: sha256sum/shasum unavailable. Skipping checksum verification."
    return 0
  fi

  echo "Verifying checksum: ${checksum_file}"
  if [[ "${tool}" == "sha256sum" ]]; then
    (cd "$(dirname "${archive}")" && sha256sum -c "$(basename "${checksum_file}")")
    return 0
  fi
  (cd "$(dirname "${archive}")" && shasum -a 256 -c "$(basename "${checksum_file}")")
}

timestamp_utc() {
  date -u +%Y%m%dT%H%M%SZ
}

runtime_infra_env() {
  if [[ -f "personal-cloud-infra/.env.local" ]]; then
    echo "personal-cloud-infra/.env.local"
    return 0
  fi
  if [[ -f "personal-cloud-infra/.env" ]]; then
    echo "personal-cloud-infra/.env"
    return 0
  fi
  echo ""
}

is_allowed_env_path() {
  local candidate="$1"
  local allowed
  for allowed in "${ALLOWED_ENV_PATHS[@]}"; do
    if [[ "${candidate}" == "${allowed}" ]]; then
      return 0
    fi
  done
  return 1
}

list_pack_files() {
  local include_prod="${1:-0}"
  local files=()

  [[ -f "personal-cloud-infra/.env" ]] && files+=("personal-cloud-infra/.env")
  [[ -f "personal-cloud-infra/.env.local" ]] && files+=("personal-cloud-infra/.env.local")
  [[ -f "personal-cloud-api/.env" ]] && files+=("personal-cloud-api/.env")

  if is_true "${include_prod}" && [[ -f "personal-cloud-infra/.env.prod" ]]; then
    files+=("personal-cloud-infra/.env.prod")
  fi

  if [[ ${#files[@]} -eq 0 ]]; then
    die "No env file found to package."
  fi

  printf '%s\n' "${files[@]}"
}

pack_env_archive() {
  require_cmd tar
  require_cmd gpg

  local include_prod="${ENV_SHARE_INCLUDE_PROD:-0}"
  local archive_dir="${ENV_SHARE_ARCHIVE_DIR:-/tmp}"
  local archive_name="${ENV_SHARE_ARCHIVE_NAME:-gg-envs-$(timestamp_utc)}"
  local clear_archive="${archive_dir%/}/${archive_name}.tar.gz"
  local encrypted_archive="${clear_archive}.gpg"
  local checksum_file="${encrypted_archive}.sha256"
  local files=()
  local f

  mkdir -p "${archive_dir}"
  mapfile -t files < <(list_pack_files "${include_prod}")

  echo "Packing env files:"
  for f in "${files[@]}"; do
    echo "  - ${f}"
  done
  if is_true "${include_prod}"; then
    echo "  - production env included when present"
  fi

  tar -czf "${clear_archive}" "${files[@]}"
  chmod 600 "${clear_archive}" 2>/dev/null || true

  echo ""
  echo "Enter a passphrase in the GPG prompt to encrypt the archive."
  gpg --symmetric --cipher-algo AES256 --output "${encrypted_archive}" "${clear_archive}"
  chmod 600 "${encrypted_archive}" 2>/dev/null || true

  if write_checksum_file "${encrypted_archive}" "${checksum_file}"; then
    chmod 600 "${checksum_file}" 2>/dev/null || true
  else
    checksum_file=""
    echo "WARNING: sha256sum/shasum unavailable. Checksum file was not generated."
  fi

  rm -f "${clear_archive}"

  echo ""
  echo "Encrypted archive created:"
  echo "  ${encrypted_archive}"
  if [[ -n "${checksum_file}" ]]; then
    echo "Checksum file:"
    echo "  ${checksum_file}"
  fi
  echo ""
  echo "Transfer example:"
  if [[ -n "${checksum_file}" ]]; then
    echo "  scp \"${encrypted_archive}\" \"${checksum_file}\" <user>@<host>:/tmp/"
  else
    echo "  scp \"${encrypted_archive}\" <user>@<host>:/tmp/"
  fi
}

discover_archive() {
  local explicit="${ENV_SHARE_ARCHIVE:-}"
  local discovered=""
  if [[ -n "${explicit}" ]]; then
    echo "${explicit}"
    return 0
  fi
  discovered="$(ls -1t /tmp/gg-envs-*.tar.gz.gpg 2>/dev/null | head -n1 || true)"
  if [[ -n "${discovered}" ]]; then
    echo "${discovered}"
    return 0
  fi
  discovered="$(ls -1t "${ROOT_DIR}"/gg-envs-*.tar.gz.gpg 2>/dev/null | head -n1 || true)"
  echo "${discovered}"
}

unpack_env_archive() {
  require_cmd tar
  require_cmd gpg

  local archive
  archive="$(discover_archive)"
  [[ -n "${archive}" ]] || die "No archive found. Set ENV_SHARE_ARCHIVE=/path/to/archive.tar.gz.gpg"
  [[ -f "${archive}" ]] || die "Archive not found: ${archive}"

  local dest_dir="${ENV_SHARE_DEST_DIR:-${ROOT_DIR}}"
  [[ -d "${dest_dir}" ]] || die "Destination directory not found: ${dest_dir}"

  local checksum_file="${archive}.sha256"
  if [[ -f "${checksum_file}" ]]; then
    verify_checksum_file "${archive}" "${checksum_file}"
  fi

  local tmp_tar
  tmp_tar="$(mktemp /tmp/gg-env-share.XXXXXX.tar.gz)"
  trap 'rm -f "${tmp_tar}"' EXIT

  echo ""
  echo "Enter the GPG passphrase to decrypt:"
  gpg --decrypt --output "${tmp_tar}" "${archive}"

  local entries=()
  local extract_files=()
  local invalid_files=()
  local entry
  local normalized
  local rel
  mapfile -t entries < <(tar -tzf "${tmp_tar}")

  for entry in "${entries[@]}"; do
    normalized="${entry#./}"
    [[ -z "${normalized}" ]] && continue
    [[ "${normalized}" == */ ]] && continue
    if is_allowed_env_path "${normalized}"; then
      extract_files+=("${normalized}")
    else
      invalid_files+=("${normalized}")
    fi
  done

  if [[ ${#invalid_files[@]} -gt 0 ]]; then
    echo "Archive contains unexpected paths:"
    for rel in "${invalid_files[@]}"; do
      echo "  - ${rel}"
    done
    die "Refusing to extract unexpected files."
  fi

  if [[ ${#extract_files[@]} -eq 0 ]]; then
    die "No allowed env files found in archive."
  fi

  local backup_dir="/tmp/gg-env-backup-$(timestamp_utc)"
  local has_backup=0
  for rel in "${extract_files[@]}"; do
    if [[ -f "${dest_dir}/${rel}" ]]; then
      mkdir -p "${backup_dir}/$(dirname "${rel}")"
      cp -p "${dest_dir}/${rel}" "${backup_dir}/${rel}"
      has_backup=1
    fi
  done

  tar -xzf "${tmp_tar}" -C "${dest_dir}" "${extract_files[@]}"
  for rel in "${extract_files[@]}"; do
    chmod 600 "${dest_dir}/${rel}" 2>/dev/null || true
  done

  echo ""
  echo "Extracted files:"
  for rel in "${extract_files[@]}"; do
    echo "  - ${rel}"
  done
  if [[ "${has_backup}" -eq 1 ]]; then
    echo "Backup of replaced files:"
    echo "  ${backup_dir}"
  fi
}

verify_env_setup() {
  local files=()
  local infra_runtime_env

  infra_runtime_env="$(runtime_infra_env)"
  [[ -n "${infra_runtime_env}" ]] && files+=("${infra_runtime_env}")
  [[ -f "personal-cloud-api/.env" ]] && files+=("personal-cloud-api/.env")

  if [[ ${#files[@]} -eq 0 ]]; then
    die "No runtime env files found."
  fi

  echo "Running env audit on:"
  printf '  - %s\n' "${files[@]}"
  bash scripts/security/env_audit.sh "${files[@]}"

  echo ""
  echo "Effective env preview:"
  bash scripts/docker/print_effective_env.sh
}

show_help() {
  cat <<'EOF'
Usage: scripts/security/env_share.sh <pack|unpack|verify>

Actions:
  pack    Create encrypted archive (.tar.gz.gpg) from local env files.
  unpack  Decrypt + extract env files into the current repository.
  verify  Run env audit + print effective API env source.

Environment variables:
  ENV_SHARE_ARCHIVE_DIR   Output directory for pack (default: /tmp)
  ENV_SHARE_ARCHIVE_NAME  Archive base name without extension
  ENV_SHARE_INCLUDE_PROD  Include personal-cloud-infra/.env.prod in pack (0/1, default: 0)
  ENV_SHARE_ARCHIVE       Input archive path for unpack (.tar.gz.gpg)
  ENV_SHARE_DEST_DIR      Destination directory for unpack (default: repository root)
  ENV_SHARE_SKIP_CHECKSUM Skip checksum verification in unpack (0/1, default: 0)
EOF
}

main() {
  local action="${1:-help}"
  case "${action}" in
    pack)
      pack_env_archive
      ;;
    unpack)
      unpack_env_archive
      ;;
    verify)
      verify_env_setup
      ;;
    help|-h|--help)
      show_help
      ;;
    *)
      die "Unknown action: ${action}. Use: pack, unpack, verify"
      ;;
  esac
}

main "$@"
