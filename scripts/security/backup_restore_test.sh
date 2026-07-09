#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "${ROOT_DIR}"

PROJECT="${COMPOSE_PROJECT_NAME:-gg-project}"
INFRA_ENV_FILE="${INFRA_ENV_FILE:-$(if [[ -f personal-cloud-infra/.env.local ]]; then echo personal-cloud-infra/.env.local; else echo personal-cloud-infra/.env; fi)}"
BACKUP_ROOT="${BACKUP_ROOT:-${ROOT_DIR}/docs/backups}"
SNAPSHOT_PATH="${BACKUP_SNAPSHOT:-}"
MONGO_CONTAINER="${PROJECT}_mongo"

if [[ -z "${SNAPSHOT_PATH}" ]]; then
  SNAPSHOT_PATH="$(find "${BACKUP_ROOT}" -mindepth 1 -maxdepth 1 -type d -name '20*' | sort | tail -n1 || true)"
fi

if [[ -z "${SNAPSHOT_PATH}" || ! -d "${SNAPSHOT_PATH}" ]]; then
  echo "No backup snapshot found. Run make backup-create first." >&2
  exit 1
fi

if [[ ! -f "${SNAPSHOT_PATH}/mongo.archive.gz" ]]; then
  echo "Invalid snapshot: missing mongo.archive.gz in ${SNAPSHOT_PATH}" >&2
  exit 1
fi

if [[ -f "${SNAPSHOT_PATH}/SHA256SUMS" ]]; then
  (
    cd "${SNAPSHOT_PATH}"
    sha256sum -c SHA256SUMS
  )
fi

for archive in "${SNAPSHOT_PATH}"/*.tar.gz; do
  [[ -f "${archive}" ]] || continue
  docker run --rm -v "${SNAPSHOT_PATH}:/backup:ro" alpine:3.20 sh -lc "tar -tzf /backup/$(basename "${archive}") >/dev/null"
done

if ! docker ps --format '{{.Names}}' | grep -qx "${MONGO_CONTAINER}"; then
  echo "Mongo container not running: ${MONGO_CONTAINER}" >&2
  exit 1
fi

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
TEST_DB="restore_smoke_$(date +%s)"

if [[ -z "${TEST_DB}" || "${TEST_DB}" == "${MONGO_DB}" ]]; then
  echo "Unsafe restore target db: ${TEST_DB}" >&2
  exit 1
fi

case "${TEST_DB}" in
  restore_smoke_*) ;;
  *)
    echo "Unsafe restore target prefix: ${TEST_DB}" >&2
    exit 1
    ;;
esac

echo "Restore smoke-test into temporary db: ${TEST_DB}"
echo "Volume archives are verified for integrity only; no storage volume is overwritten by this command."
docker exec -i \
  -e MONGO_USER="${MONGO_USER}" \
  -e MONGO_PASS="${MONGO_PASS}" \
  -e MONGO_DB="${MONGO_DB}" \
  -e TEST_DB="${TEST_DB}" \
  "${MONGO_CONTAINER}" \
  sh -lc 'mongorestore --authenticationDatabase admin -u "$MONGO_USER" -p "$MONGO_PASS" --gzip --archive --nsFrom="$MONGO_DB.*" --nsTo="$TEST_DB.*"' \
  < "${SNAPSHOT_PATH}/mongo.archive.gz"

docker exec \
  -e MONGO_USER="${MONGO_USER}" \
  -e MONGO_PASS="${MONGO_PASS}" \
  -e TEST_DB="${TEST_DB}" \
  "${MONGO_CONTAINER}" \
  mongosh --quiet --authenticationDatabase admin -u "${MONGO_USER}" -p "${MONGO_PASS}" --eval 'const stats=db.getSiblingDB(process.env.TEST_DB).stats(); if (!stats || stats.ok !== 1) { throw new Error("restore check failed"); } printjson({ db: process.env.TEST_DB, collections: stats.collections, objects: stats.objects });'

docker exec \
  -e MONGO_USER="${MONGO_USER}" \
  -e MONGO_PASS="${MONGO_PASS}" \
  -e TEST_DB="${TEST_DB}" \
  "${MONGO_CONTAINER}" \
  mongosh --quiet --authenticationDatabase admin -u "${MONGO_USER}" -p "${MONGO_PASS}" --eval 'db.getSiblingDB(process.env.TEST_DB).dropDatabase()' >/dev/null

echo "Restore test passed for snapshot: ${SNAPSHOT_PATH}"
