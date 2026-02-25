#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

# Keep one hardened startup path (local_up.sh) to avoid security drift.
exec bash "${ROOT_DIR}/scripts/docker/local_up.sh"
