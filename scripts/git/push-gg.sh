#!/usr/bin/env bash
set -euo pipefail
SUBMODULES=(personal-cloud-api personal-cloud-front personal-cloud-infra personal-cloud-shared)

git status --porcelain | grep -q . || { echo "clean"; exit 0; }

git add Makefile scripts/docker/select_dozzle_port.sh "${SUBMODULES[@]}"
git commit -m "Update tooling + submodule pointers"
git push origin main
git status
