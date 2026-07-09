#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "${ROOT_DIR}"

PROJECT="${COMPOSE_PROJECT_NAME:-gg-project}"
INFRA_ENV_FILE="${INFRA_ENV_FILE:-$(if [[ -f personal-cloud-infra/.env.local ]]; then echo personal-cloud-infra/.env.local; else echo personal-cloud-infra/.env; fi)}"
BACKUP_ROOT="${BACKUP_ROOT:-${ROOT_DIR}/docs/backups}"
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
SNAPSHOT_DIR="${BACKUP_ROOT}/${STAMP}"
MONGO_CONTAINER="${PROJECT}_mongo"

mkdir -p "${SNAPSHOT_DIR}"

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

MONGO_USER="$(env_value MONGO_INITDB_ROOT_USERNAME admin)"
MONGO_PASS="$(env_value MONGO_INITDB_ROOT_PASSWORD change_me)"
MONGO_DB="$(env_value MONGO_DB personal_cloud)"

if ! docker ps --format '{{.Names}}' | grep -qx "${MONGO_CONTAINER}"; then
  echo "Mongo container not running: ${MONGO_CONTAINER}" >&2
  exit 1
fi

echo "Creating Mongo backup in ${SNAPSHOT_DIR}/mongo.archive.gz"
docker exec \
  -e MONGO_USER="${MONGO_USER}" \
  -e MONGO_PASS="${MONGO_PASS}" \
  -e MONGO_DB="${MONGO_DB}" \
  "${MONGO_CONTAINER}" \
  sh -lc 'mongodump --authenticationDatabase admin -u "$MONGO_USER" -p "$MONGO_PASS" --db "$MONGO_DB" --archive --gzip' \
  > "${SNAPSHOT_DIR}/mongo.archive.gz"

backup_volume() {
  local volume_name="$1"
  if ! docker volume inspect "${volume_name}" >/dev/null 2>&1; then
    echo "Skipping missing volume: ${volume_name}"
    return 0
  fi
  local archive_name="${volume_name}.tar.gz"
  echo "Archiving volume ${volume_name} -> ${archive_name}"
  docker run --rm \
    -v "${volume_name}:/volume:ro" \
    -v "${SNAPSHOT_DIR}:/backup" \
    alpine:3.20 \
    sh -lc "cd /volume && tar -czf /backup/${archive_name} ."
}

backup_volume "${PROJECT}_storage_data"
backup_volume "${PROJECT}_storage_disk1"
backup_volume "${PROJECT}_storage_disk2"
backup_volume "${PROJECT}_vaultwarden_data"

{
  echo "generated_at=${STAMP}"
  echo "project=${PROJECT}"
  echo "mongo_container=${MONGO_CONTAINER}"
  echo "mongo_db=${MONGO_DB}"
  echo "included=mongo.archive.gz"
  echo "included=${PROJECT}_storage_data.tar.gz"
  echo "included=${PROJECT}_storage_disk1.tar.gz"
  echo "included=${PROJECT}_storage_disk2.tar.gz"
  echo "included=${PROJECT}_vaultwarden_data.tar.gz"
  echo "excluded=traefik_acme,mailu_data,redis_runtime,container_images,env_files"
} > "${SNAPSHOT_DIR}/manifest.txt"

(
  cd "${SNAPSHOT_DIR}"
  sha256sum ./*.gz > SHA256SUMS
)

ln -sfn "${STAMP}" "${BACKUP_ROOT}/latest"
echo "Backup complete: ${SNAPSHOT_DIR}"
