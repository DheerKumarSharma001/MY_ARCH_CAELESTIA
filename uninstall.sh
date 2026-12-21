#!/usr/bin/env bash
set -euo pipefail

CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
BIN_DIR="$HOME/.local/bin"
QS_TARGET="$CONFIG_HOME/quickshell/caelestia"

info() { printf '\033[1;34m::\033[0m %s\n' "$*"; }
ok() { printf '\033[1;32m✓\033[0m %s\n' "$*"; }

LATEST_BAK="$(ls -dt "${QS_TARGET}.bak."* 2>/dev/null | head -n 1 || true)"

if [ -n "$LATEST_BAK" ] && [ -e "$LATEST_BAK" ]; then
  info "Restoring previous config from $LATEST_BAK..."
  rm -rf "$QS_TARGET"
  mv "$LATEST_BAK" "$QS_TARGET"
elif [ -e "$QS_TARGET" ] || [ -L "$QS_TARGET" ]; then
  info "Removing $QS_TARGET overrides (falling back to /etc/xdg/quickshell/caelestia)..."
  rm -rf "$QS_TARGET"
fi

for tool in caelestia-shot-editor caelestia-wallctl caelestia-bluelight clipboard-menu emoji-menu filesearch filesearch-index copilot-menu trackpad-ctl swappy; do
  rm -f "$BIN_DIR/$tool"
done
rm -rf "$DATA_HOME/caelestia-editor"
rm -f "$CONFIG_HOME/caelestia/caelestia-material.lua"

ok "Uninstalled Caelestia Material overrides."
echo "Restart shell cleanly when ready: caelestia shell -k && caelestia shell -d"
