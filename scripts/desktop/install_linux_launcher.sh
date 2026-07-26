#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
DESKTOP_DIR="${DATA_HOME}/applications"
DESKTOP_FILE="${DESKTOP_DIR}/gg-project-local.desktop"
ICON_DIR="${DATA_HOME}/icons"
ICON_PATH="${ICON_DIR}/gg-project-local-v2.svg"
SOURCE_ICON="${ROOT_DIR}/scripts/desktop/local-launcher/logo-local.svg"
LIB_DIR="${DATA_HOME}/../lib/gg-project-local"
EXEC_PATH="${LIB_DIR}/gg-project-local"
SOURCE_FILE="${ROOT_DIR}/scripts/desktop/local-launcher/gg_project_local.c"

if [[ ! -f "$SOURCE_ICON" ]]; then
  echo "Icône GG-Project introuvable." >&2
  exit 1
fi

if ! pkg-config --exists gtk+-3.0 webkit2gtk-4.0; then
  echo "GTK 3 and WebKitGTK development files are required." >&2
  exit 1
fi

mkdir -p "$DESKTOP_DIR" "$ICON_DIR" "$LIB_DIR"
cp "$SOURCE_ICON" "$ICON_PATH"
rm -f \
  "${ICON_DIR}/gg-project-local.svg" \
  "${ICON_DIR}/gg-project-local.ico" \
  "${ICON_DIR}/gg-project-local.png"
gcc -std=c11 -O2 -Wall -Wextra \
  "-DGG_PROJECT_ROOT=\"${ROOT_DIR}\"" \
  "$SOURCE_FILE" -o "$EXEC_PATH" \
  $(pkg-config --cflags --libs gtk+-3.0 webkit2gtk-4.0)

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
