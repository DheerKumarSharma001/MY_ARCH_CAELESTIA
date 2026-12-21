#!/usr/bin/env bash
set -euo pipefail

# Caelestia Shell — Material Edition Installer
# Works both from a local git clone (./install.sh) and via:
#   curl -fsSL https://raw.githubusercontent.com/<USER>/<REPO>/main/install.sh | bash

DEFAULT_REPO_URL="https://github.com/YOUR_USERNAME/caelestia-shell-material.git"
REPO_URL="${CAELESTIA_MATERIAL_REPO:-$DEFAULT_REPO_URL}"
BRANCH="${CAELESTIA_MATERIAL_BRANCH:-main}"
UPSTREAM_DIR="${UPSTREAM_DIR:-/etc/xdg/quickshell/caelestia}"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
BIN_DIR="$HOME/.local/bin"

APPLY_PRESETS="missing" # missing | force | none
HOOK_HYPR=0
NO_RELOAD=0

while [ "$#" -gt 0 ]; do
  case "$1" in
    --with-presets|--force-presets) APPLY_PRESETS="force" ;;
    --no-presets) APPLY_PRESETS="none" ;;
    --hypr) HOOK_HYPR=1 ;;
    --no-reload) NO_RELOAD=1 ;;
    --repo)
      shift
      REPO_URL="${1:?--repo requires a URL}"
      ;;
    -h|--help)
      cat <<'EOF'
Usage: install.sh [OPTIONS]

Options:
  --with-presets   Overwrite shell.json, desktop-prefs.json, and bar-prefs.json (with backups)
  --no-presets     Do not install default preset configs
  --hypr           Source caelestia-material.lua from ~/.config/caelestia/hypr-user.lua
  --no-reload      Do not restart caelestia-shell after installation
  --repo <URL>     Override GitHub repository URL for curl-piped installs
  -h, --help       Show this help text
EOF
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
  shift
done

info() { printf '\033[1;34m::\033[0m %s\n' "$*"; }
ok() { printf '\033[1;32m✓\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!\033[0m %s\n' "$*"; }

# Locate repo root (or shallow-clone if piped from curl)
TMP_CLONE=""
cleanup() {
  if [ -n "$TMP_CLONE" ]; then
    rm -rf "$TMP_CLONE"
  fi
}
trap cleanup EXIT

SCRIPT_PATH="${BASH_SOURCE[0]:-}"
SCRIPT_DIR=""
if [ -n "$SCRIPT_PATH" ] && [ -e "$SCRIPT_PATH" ]; then
  SCRIPT_DIR="$(cd "$(dirname "$SCRIPT_PATH")" && pwd)"
fi

if [ -n "$SCRIPT_DIR" ] && [ -d "$SCRIPT_DIR/quickshell/caelestia" ]; then
  REPO_DIR="$SCRIPT_DIR"
else
  if [[ "$REPO_URL" == *"YOUR_USERNAME"* ]]; then
    echo "Error: Set CAELESTIA_MATERIAL_REPO or pass --repo <git-url>, or run ./install.sh inside a cloned repo." >&2
    exit 1
  fi
  command -v git >/dev/null 2>&1 || { echo "Error: git is required for remote install." >&2; exit 1; }
  TMP_CLONE="$(mktemp -d)"
  info "Downloading Caelestia Material Shell from $REPO_URL ($BRANCH)..."
  git clone --depth 1 --branch "$BRANCH" "$REPO_URL" "$TMP_CLONE/repo"
  REPO_DIR="$TMP_CLONE/repo"
fi

if [ ! -d "$UPSTREAM_DIR" ]; then
  echo "Error: Upstream Caelestia shell directory not found at $UPSTREAM_DIR." >&2
  echo "Please install upstream caelestia-shell first (or set UPSTREAM_DIR)." >&2
  exit 1
fi

QS_TARGET="$CONFIG_HOME/quickshell/caelestia"
TS="$(date +%Y%m%d-%H%M%S)"

if [ -e "$QS_TARGET" ] || [ -L "$QS_TARGET" ]; then
  BAK="${QS_TARGET}.bak.${TS}"
  info "Backing up existing $QS_TARGET -> $BAK"
  mv "$QS_TARGET" "$BAK"
fi

info "Linking upstream base from $UPSTREAM_DIR..."
mkdir -p "$QS_TARGET"
(
  cd "$UPSTREAM_DIR"
  find . -type d -exec mkdir -p "$QS_TARGET/{}" \;
  find . \( -type f -o -type l \) | while IFS= read -r rel; do
    ln -sfn "$UPSTREAM_DIR/${rel#./}" "$QS_TARGET/${rel#./}"
  done
)

info "Applying Material shell overrides (Jarvis-free)..."
(
  cd "$REPO_DIR/quickshell/caelestia"
  find . -type f | while IFS= read -r rel; do
    clean="${rel#./}"
    mkdir -p "$QS_TARGET/$(dirname "$clean")"
    rm -f "$QS_TARGET/$clean"
    cp "$clean" "$QS_TARGET/$clean"
  done
)

# Recompile GPU shader against host Qt version if qsb is present
QSB_BIN="$(command -v qsb 2>/dev/null || true)"
if [ -z "$QSB_BIN" ] && [ -x /usr/lib/qt6/bin/qsb ]; then
  QSB_BIN="/usr/lib/qt6/bin/qsb"
fi
if [ -n "$QSB_BIN" ] && [ -f "$QS_TARGET/modules/background/aurora.frag" ]; then
  info "Compiling GPU Aurora shader with $QSB_BIN..."
  "$QSB_BIN" --qt6 -o "$QS_TARGET/modules/background/aurora.frag.qsb" "$QS_TARGET/modules/background/aurora.frag"
fi

info "Installing companion Material tools into $BIN_DIR and $DATA_HOME/caelestia-editor..."
mkdir -p "$BIN_DIR" "$DATA_HOME/caelestia-editor"
for script in "$REPO_DIR/bin/"*; do
  [ -f "$script" ] || continue
  base="$(basename "$script")"
  cp "$script" "$BIN_DIR/$base"
  chmod +x "$BIN_DIR/$base"
done

rm -rf "$DATA_HOME/caelestia-editor/caelestia_editor"
cp -r "$REPO_DIR/share/caelestia-editor/caelestia_editor" "$DATA_HOME/caelestia-editor/"

if [ -f "$REPO_DIR/src/filesearch.c" ] && command -v gcc >/dev/null 2>&1; then
  info "Building Spotlight launcher helper (filesearch)..."
  gcc -O2 -Wall -o "$BIN_DIR/filesearch" "$REPO_DIR/src/filesearch.c" || warn "Failed to compile filesearch.c (skipping optional binary)"
fi

# Presets
install_json() {
  local src="$1" dst="$2"
  mkdir -p "$(dirname "$dst")"
  if [ "$APPLY_PRESETS" = "force" ]; then
    [ -f "$dst" ] && cp "$dst" "${dst}.bak.${TS}"
    cp "$src" "$dst"
    ok "Installed preset: $dst"
  elif [ "$APPLY_PRESETS" = "missing" ] && [ ! -f "$dst" ]; then
    cp "$src" "$dst"
    ok "Initialized preset: $dst"
  fi
}

if [ "$APPLY_PRESETS" != "none" ]; then
  install_json "$REPO_DIR/presets/shell.json" "$CONFIG_HOME/caelestia/shell.json"
  install_json "$REPO_DIR/presets/desktop-prefs.json" "$STATE_HOME/caelestia/desktop-prefs.json"
  install_json "$REPO_DIR/presets/bar-prefs.json" "$STATE_HOME/caelestia/bar-prefs.json"
fi

# Portable Hyprland Lua snippet
mkdir -p "$CONFIG_HOME/caelestia"
cp "$REPO_DIR/hypr/caelestia-material.lua" "$CONFIG_HOME/caelestia/caelestia-material.lua"
if [ "$HOOK_HYPR" -eq 1 ]; then
  HYPR_USER="$CONFIG_HOME/caelestia/hypr-user.lua"
  touch "$HYPR_USER"
  HOOK_LINE='pcall(dofile, (os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")) .. "/caelestia/caelestia-material.lua")'
  if ! grep -Fq "caelestia-material.lua" "$HYPR_USER"; then
    printf '\n%s\n' "$HOOK_LINE" >> "$HYPR_USER"
    ok "Added Material keybinds & rules to $HYPR_USER"
  fi
fi

# Reload shell cleanly if unlocked and running
if [ "$NO_RELOAD" -eq 0 ] && command -v qs >/dev/null 2>&1 && pgrep -f "qs -c caelestia" >/dev/null 2>&1; then
  LOCKED="$(qs ipc -c caelestia call lock isLocked 2>/dev/null || echo "false")"
  if [ "$LOCKED" = "true" ]; then
    warn "Screen is locked — skipping automatic caelestia-shell restart."
  elif command -v caelestia >/dev/null 2>&1; then
    info "Reloading caelestia-shell..."
    caelestia shell -k >/dev/null 2>&1 || true
    sleep 0.5
    nohup caelestia shell -d >/dev/null 2>&1 &
  fi
fi

ok "Caelestia Material Shell installed!"
echo ""
echo "Next steps:"
echo "  • Add ~/.local/bin to PATH if not already present."
echo "  • Optional: run './install.sh --hypr' (or source ~/.config/caelestia/caelestia-material.lua) for Super+D/E/W/V/. keybinds."
echo "  • Optional: run './install.sh --with-presets' to apply the exact Material bar/aurora/launcher presets."
