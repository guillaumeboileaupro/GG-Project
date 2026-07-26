#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LAUNCHER_DIR="$ROOT_DIR/GG-Launcher"
DESKTOP_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
ICON_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor/scalable/apps"
DESKTOP_FILE="$DESKTOP_DIR/gg-project-local.desktop"
ICON_SOURCE="$LAUNCHER_DIR/assets/gg-project.svg"
ICON_TARGET="$ICON_DIR/gg-project-local.svg"
EXEC_PATH="$ROOT_DIR/scripts/desktop/run_gui_launcher.sh"

for command_name in node npm; do
  if ! command -v "$command_name" >/dev/null 2>&1; then
    echo "Commande absente : $command_name" >&2
    echo "Installez Node.js et npm avant le lanceur GG-Project." >&2
    exit 1
  fi
done

if [[ ! -f "$LAUNCHER_DIR/package.json" ]]; then
  echo "Lanceur introuvable : $LAUNCHER_DIR/package.json" >&2
  exit 1
fi

if [[ ! -f "$ICON_SOURCE" ]]; then
  echo "Icône introuvable : $ICON_SOURCE" >&2
  exit 1
fi

mkdir -p "$DESKTOP_DIR" "$ICON_DIR"

printf '%s\n' "Installation des dépendances du lanceur graphique..."
npm --prefix "$LAUNCHER_DIR" install --no-audit --no-fund --package-lock=false

printf '%s\n' "Compilation du lanceur TypeScript..."
npm --prefix "$LAUNCHER_DIR" run build

install -m 0644 "$ICON_SOURCE" "$ICON_TARGET"
chmod 0755 "$EXEC_PATH"

cat >"$DESKTOP_FILE" <<EOF
[Desktop Entry]
Version=1.0
Type=Application
Name=GG-Project Local
Comment=Lance GG-Project dans une interface graphique locale
Exec=${EXEC_PATH}
Icon=gg-project-local
Terminal=false
Categories=Development;Utility;
StartupNotify=true
StartupWMClass=gg-project-local
EOF

chmod 0644 "$DESKTOP_FILE"

if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database "$DESKTOP_DIR" >/dev/null 2>&1 || true
fi

if command -v gtk-update-icon-cache >/dev/null 2>&1; then
  gtk-update-icon-cache -f -t "${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor" >/dev/null 2>&1 || true
fi

printf '%s\n' "Lanceur installé : $DESKTOP_FILE"
printf '%s\n' "Icône installée : $ICON_TARGET"
printf '%s\n' "Cherchez 'GG-Project Local' dans le menu des applications."
