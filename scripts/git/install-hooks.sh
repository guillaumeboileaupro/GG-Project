#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "${ROOT_DIR}"

HOOKS_DIR="${ROOT_DIR}/.githooks"
PRE_PUSH_HOOK="${HOOKS_DIR}/pre-push"

if [[ ! -f "${PRE_PUSH_HOOK}" ]]; then
  echo "Missing hook file: ${PRE_PUSH_HOOK}"
  exit 1
fi

chmod +x "${PRE_PUSH_HOOK}"
git config core.hooksPath .githooks

echo "Git hooks installed."
echo "core.hooksPath=$(git config --get core.hooksPath)"
