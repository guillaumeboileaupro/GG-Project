#!/usr/bin/env bash
set -euo pipefail
cd personal-cloud-infra
git stash push -u -m "WIP infra (re-stash after manual apply)"
git status --porcelain
git stash list | head -5