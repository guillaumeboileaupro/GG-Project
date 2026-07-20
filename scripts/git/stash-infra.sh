#!/usr/bin/env bash
set -euo pipefail
cd GG-Infra
git stash push -u -m "WIP infra local"
git status --porcelain
git stash list | head -5