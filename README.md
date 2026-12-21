# Caelestia Shell: Material Edition

A **Material 3** customization bundle for [Caelestia Shell](https://github.com/caelestia-dots/shell) on Hyprland. It is hardware-agnostic, so you can install it on your own Arch + Hyprland setup and make it yours.

## ✨ Features

| Feature | What you get |
|---|---|
| **Movable taskbar** | Place it on the top, bottom, left or right edge. Adjust thickness, padding and spacing live. |
| **Aurora visualiser** | GPU-accelerated ribbons, spectrum bars, hybrid and horizon wave styles with custom colours. |
| **Music-reactive wallpapers** | Pulse, Bloom, Drift and Immersive modes, plus a desktop clock overlay. |
| **Launcher and wallpaper gallery** | Pinned apps, keyboard navigation, and image, GIF and video wallpapers that persist after reboot. |
| **Screenshot Studio** | Capture, then click the preview toast to annotate, redact, crop or beautify. |
| **Night light and dimmer** | One slider and quick toggle for screen dimming or warm light. |
| **Everyday tools** | Clipboard history, emoji picker, quick links, trackpad settings and Spotlight-style search. |

## 📋 Requirements

**Required**

- Arch Linux (or similar) with **Hyprland**
- **Quickshell** and upstream **caelestia-shell** (installed at `/etc/xdg/quickshell/caelestia`)
- `git`, `wl-clipboard`, `grim`, `slurp`, `fuzzel`, `jq`
- For Screenshot Studio: `python-gobject`, `python-pillow`, `python-cairo`, `gtk4`, `libadwaita`

**Optional**

- `mpvpaper` and `ffmpeg` for video wallpapers
- `gcc` to build the file search helper (`Super + Space`)
- `qt6-shadertools` if you want to edit the aurora shader

## 🚀 Installation

### Option A: Git clone (recommended, lets you read the scripts first)

```bash
git clone https://github.com/DheerKumarSharma001/MY_ARCH_CAELESTIA.git
cd MY_ARCH_CAELESTIA
chmod +x install.sh uninstall.sh
./install.sh --with-presets --hypr
```

### Option B: One-line install

```bash
curl -fsSL https://raw.githubusercontent.com/DheerKumarSharma001/MY_ARCH_CAELESTIA/main/install.sh | \
  CAELESTIA_MATERIAL_REPO="https://github.com/DheerKumarSharma001/MY_ARCH_CAELESTIA.git" bash -s -- --with-presets --hypr
```

The installer backs up your existing configs before linking the new ones.

## ⌨️ Keybinds

| Shortcut | Action |
|---|---|
| `Super + D` | Toggle Dashboard |
| `Super + E` | File Manager (expands the grid when the Launcher is open) |
| `Super + W` | Browser (toggles the wallpaper strip when the Launcher is open) |
| `Super + Shift + W` | Wallpaper Gallery |
| `Super + Shift + S` | Screenshot a region |
| `Super + V` | Clipboard history |
| `Super + .` | Emoji and symbol picker |
| `Super + Space` | Spotlight search |

## ⚙️ Customization

- **Taskbar:** Settings → Panels → Taskbar
- **Visualiser and clock:** Settings → Aurora & Clock
- **Keybinds and window rules:** `hypr/caelestia-material.lua`

## 🗑️ Uninstall

From the cloned folder:

```bash
./uninstall.sh
```

This restores your backup, or the upstream Caelestia Shell.

## 📁 Project structure

```text
├── install.sh               # Installer (backs up existing config)
├── uninstall.sh             # Restore script
├── quickshell/caelestia/    # Material 3 QML overrides and aurora shader
├── bin/                     # Helper commands (~/.local/bin)
├── share/caelestia-editor/  # Screenshot Studio (GTK4 / Libadwaita)
├── src/filesearch.c         # Spotlight search helper
├── presets/                 # Default settings
└── hypr/                    # Hyprland keybinds and rules
```

## 🙏 Credits

Built on top of [Caelestia Shell](https://github.com/caelestia-dots/shell). Found a bug? Please open an [issue](https://github.com/DheerKumarSharma001/MY_ARCH_CAELESTIA/issues).
