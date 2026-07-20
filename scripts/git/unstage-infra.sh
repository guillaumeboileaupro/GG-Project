#!/usr/bin/env bash
set -euo pipefail
cd GG-Infra
git restore --staged .
git status --porcelain