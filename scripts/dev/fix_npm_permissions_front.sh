#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
DEFAULT_FRONT_DIR="${ROOT_DIR}/personal-cloud-front"
WORKSPACE_FRONT_DIR="/workspace/personal-cloud-front"

FRONT_DIR="${1:-}"
FULL_CLEAN="${FULL_CLEAN:-0}"

if [[ -z "${FRONT_DIR}" ]]; then
  if [[ -d "${DEFAULT_FRONT_DIR}" ]]; then
    FRONT_DIR="${DEFAULT_FRONT_DIR}"
  elif [[ -d "${WORKSPACE_FRONT_DIR}" ]]; then
    FRONT_DIR="${WORKSPACE_FRONT_DIR}"
  else
    echo "Cannot find personal-cloud-front directory."
    echo "Usage: $0 [/absolute/or/relative/path/to/personal-cloud-front]"
    exit 1
  fi
fi

if [[ ! -d "${FRONT_DIR}" ]]; then
  echo "Invalid front directory: ${FRONT_DIR}"
  exit 1
fi

STUB_DIR="${FRONT_DIR}/stubs/personal-cloud-shared"
if [[ ! -d "${STUB_DIR}" ]]; then
  echo "Invalid stub directory: ${STUB_DIR}"
  exit 1
fi

OWNER="$(id -un):$(id -gn)"
if [[ "$(id -u)" -eq 0 ]]; then
  echo "Do not run this script as root."
  exit 1
fi

fix_owner() {
  local target="$1"
  [[ -e "${target}" ]] || return 0
  if sudo -n true >/dev/null 2>&1; then
    sudo chown -R "${OWNER}" "${target}"
  else
    chown -R "${OWNER}" "${target}" 2>/dev/null || true
  fi
}

echo "==> Fix npm permissions"
fix_owner "${HOME}/.npm"
fix_owner "${FRONT_DIR}/node_modules"
fix_owner "${STUB_DIR}/node_modules"
fix_owner "${FRONT_DIR}/package-lock.json"
fix_owner "${STUB_DIR}/package-lock.json"

echo "==> Clean problematic npm artifacts"
rm -f "${STUB_DIR}/node_modules/.bin/tsc" "${STUB_DIR}/node_modules/.bin/tsserver" 2>/dev/null || true
if sudo -n true >/dev/null 2>&1; then
  sudo rm -rf "${STUB_DIR}/node_modules/.typescript-"* 2>/dev/null || true
else
  rm -rf "${STUB_DIR}/node_modules/.typescript-"* 2>/dev/null || true
fi

if [[ "${FULL_CLEAN}" == "1" ]]; then
  echo "==> FULL_CLEAN=1: removing node_modules + lockfile"
  if sudo -n true >/dev/null 2>&1; then
    sudo rm -rf "${STUB_DIR}/node_modules" "${FRONT_DIR}/node_modules"
    sudo rm -f "${FRONT_DIR}/package-lock.json"
  else
    rm -rf "${STUB_DIR}/node_modules" "${FRONT_DIR}/node_modules"
    rm -f "${FRONT_DIR}/package-lock.json"
  fi
fi

echo "==> Reinstall dependencies (stub)"
npm --prefix "${STUB_DIR}" install --no-audit --no-fund --loglevel=error
echo "==> Reinstall dependencies (front)"
npm --prefix "${FRONT_DIR}" install --no-audit --no-fund --loglevel=error

echo "Done: npm permissions/install repaired for ${FRONT_DIR}"
