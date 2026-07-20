#!/usr/bin/env bash
set -euo pipefail
cd GG-Infra
git stash apply stash@{0}
git status --porcelain