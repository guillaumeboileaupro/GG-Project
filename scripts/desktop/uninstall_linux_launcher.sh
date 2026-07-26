#!/usr/bin/env bash
set -euo pipefail

DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
rm -f \
  "$DATA_HOME/applications/gg-project-local.desktop" \
  "$DATA_HOME/applications/gg-project-prod.desktop" \
  "$DATA_HOME/icons/gg-project-local-v2.svg" \
  "$DATA_HOME/icons/gg-project-prod-v2.svg" \
  "$DATA_HOME/icons/gg-project-local.svg" \
  "$DATA_HOME/icons/gg-project-local.png" \
  "$DATA_HOME/icons/gg-project-local.ico"
rm -f "$DATA_HOME/../lib/gg-project-local/gg-project-local"
rmdir "$DATA_HOME/../lib/gg-project-local" 2>/dev/null || true

if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database "$DATA_HOME/applications" >/dev/null 2>&1 || true
fi
echo "GG-Project Local désinstallé (données et volumes inchangés)."
