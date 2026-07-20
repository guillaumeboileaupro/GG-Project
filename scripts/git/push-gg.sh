#!/usr/bin/env bash
set -euo pipefail
SUBMODULES=(GG-API GG-Front GG-Infra GG-Shared)

git status --porcelain | grep -q . || { echo "clean"; exit 0; }

git add Makefile scripts/docker/select_dozzle_port.sh "${SUBMODULES[@]}"
git commit -m "Update tooling + submodule pointers"
git push origin main
git status
