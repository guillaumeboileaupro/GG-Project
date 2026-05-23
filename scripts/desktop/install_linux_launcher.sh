#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
DESKTOP_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
DESKTOP_FILE="${DESKTOP_DIR}/gg-project-local.desktop"
ICON_PATH="${ROOT_DIR}/personal-cloud-front/src/favicon.ico"
EXEC_PATH="${ROOT_DIR}/scripts/desktop/open_local_app.sh"

mkdir -p "$DESKTOP_DIR"

cat >"$DESKTOP_FILE" <<EOF
[Desktop Entry]
Version=1.0
Type=Application
Name=GG-Project Local
Comment=Demarre la stack locale puis ouvre Chromium
Exec=${EXEC_PATH}
Icon=${ICON_PATH}
Terminal=true
Categories=Development;
StartupNotify=true
EOF

chmod 755 "$EXEC_PATH"
chmod 644 "$DESKTOP_FILE"

echo "Installed launcher: $DESKTOP_FILE"
echo "You can pin 'GG-Project Local' to the dock."
