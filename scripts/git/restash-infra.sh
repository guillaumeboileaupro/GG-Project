#!/usr/bin/env bash
set -euo pipefail
cd GG-Infra
git stash push -u -m "WIP infra (re-stash after manual apply)"
git status --porcelain
git stash list | head -5