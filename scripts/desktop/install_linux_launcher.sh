#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
DESKTOP_DIR="${DATA_HOME}/applications"
DESKTOP_FILE="${DESKTOP_DIR}/gg-project-local.desktop"
ICON_DIR="${DATA_HOME}/icons"
ICON_PATH="${ICON_DIR}/gg-project-local.svg"
SOURCE_ICON="${ROOT_DIR}/scripts/desktop/local-launcher/logo-local.svg"
EXEC_PATH="${ROOT_DIR}/scripts/desktop/gg-project-local"

if [[ ! -f "$SOURCE_ICON" ]]; then
  echo "Icône GG-Project introuvable." >&2
  exit 1
fi

mkdir -p "$DESKTOP_DIR" "$ICON_DIR"
cp "$SOURCE_ICON" "$ICON_PATH"
rm -f "${ICON_DIR}/gg-project-local.ico" "${ICON_DIR}/gg-project-local.png"

cat >"$DESKTOP_FILE" <<EOF
[Desktop Entry]
Version=1.0
Type=Application
Name=GG-Project Local
Comment=Gérer les services locaux de GG-Project
Exec=${EXEC_PATH}
Icon=${ICON_PATH}
Terminal=false
Categories=Development;
StartupNotify=true
StartupWMClass=GGProjectLocal
EOF

chmod 755 "$EXEC_PATH"
chmod 755 "${ROOT_DIR}/scripts/desktop/uninstall_linux_launcher.sh"
chmod 644 "$DESKTOP_FILE"
chmod 644 "$ICON_PATH"

if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database "$DESKTOP_DIR" >/dev/null 2>&1 || true
fi

echo "Installed launcher: $DESKTOP_FILE"
echo "You can pin 'GG-Project Local' to the dock."
