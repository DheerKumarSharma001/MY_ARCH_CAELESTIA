# Caelestia Shell — Material Edition

A streamlined, hardware-agnostic **Material 3** customization bundle for **Caelestia Shell** on Hyprland — **stripped of Jarvis AI and laptop/kernel-specific hardware scripts** so anyone can install and customize it cleanly on Arch/Hyprland.

## Highlights

- **4-Edge Movable & Resizable Taskbar** (`BarPrefs` + **Settings → Panels → Taskbar**):
  Switch bar placement live between **Top**, **Left**, **Bottom**, and **Right** with customizable thickness, padding, spacing, active-window title display across all edges, Material Shapes workspace pills + window icons, and non-dismissing tray/status popouts.
- **GPU-Accelerated Aurora Visualiser & Wallpaper Music Reaction** (`aurora.frag.qsb` + **Settings → Aurora & Clock**):
  Single-pass Qt 6 GLSL fragment shader supporting **Aurora ribbons**, **Aurora + Spectrum bars (Hybrid)**, **Horizon Wave**, and **Spectrum Bars**, customizable color palettes, ambient drift, plus **Music-Reactive Wallpapers** (`Pulse`, `Bloom`, `Drift`, `Immersive` + beat-drop punch) and a customizable **Desktop Clock** overlay.
- **Material Launcher & Integrated Wallpaper Gallery**:
  Default pinned apps tab, persistent sort order, expand toggle, keyboard-driven navigation, and an integrated multi-format Wallpaper Gallery (`caelestia-wallctl`) supporting images, animated GIFs, and MP4/WebM video wallpapers (via `mpvpaper`) with reboot persistence.
- **Material 3 Screenshot Studio & Toast-Only Capture**:
  `Super+Shift+S` captures to clipboard + shows a sleek preview toast; clicking the toast launches the custom GTK4/Libadwaita **Caelestia Screenshot Studio** (`caelestia-shot-editor`) with Material dynamic theming, annotations, redactions, crop, and Beautify frames.
- **Hardware CTM Night Light & Screen Dimmer**:
  Slider + Quick Toggle switching cleanly between neutral screen dimming and warm eye-friendly Night Light (`caelestia-bluelight`).
- **Material Bento Clipboard, Emoji Grid, Quick Links & Spotlight Search**:
  Includes `clipboard-menu`, `emoji-menu`, `copilot-menu`, `trackpad-ctl`, and `filesearch` + Settings pages (`Plugins`, `Quick Links`, `Trackpad`, `Font Style`, `Aurora & Clock`).

---

## Requirements

- **Upstream `caelestia-shell`** installed (`/etc/xdg/quickshell/caelestia`), **Quickshell**, and **Hyprland**
- **GTK4 / Libadwaita + PyGObject + Pillow + PyCairo** (`python-gobject`, `python-pillow`, `python-cairo`, `gtk4`, `libadwaita`) for Screenshot Studio (`caelestia-shot-editor`)
- Standard Wayland utilities: `wl-clipboard`, `grim`, `slurp`, `fuzzel`, `jq`
- Optional:
  - `mpvpaper` + `ffmpeg` for animated video wallpapers & thumbnails
  - `gcc` to build the `filesearch` Spotlight helper (`Super+Space`)
  - `qt6-shadertools` (`qsb`) if you modify `aurora.frag`

---

## Installation

### 1. Publish to Your GitHub Repo
Inside this folder:
```bash
git remote add origin https://github.com/<YOUR_USERNAME>/<YOUR_REPO>.git
git push -u origin main
```
*(Optional: update `DEFAULT_REPO_URL` in [install.sh](./install.sh) to point to your GitHub URL before pushing so users can run the `curl` one-liner without passing `CAELESTIA_MATERIAL_REPO`.)*

### 2. Install via Git Clone
```bash
git clone https://github.com/<YOUR_USERNAME>/<YOUR_REPO>.git "caelestia-shell-material"
cd "caelestia-shell-material"
chmod +x install.sh uninstall.sh
./install.sh --with-presets --hypr
```

### 3. Install via `curl` (One-Liner)
Once pushed to GitHub and `DEFAULT_REPO_URL` is set in `install.sh`:
```bash
curl -fsSL https://raw.githubusercontent.com/<YOUR_USERNAME>/<YOUR_REPO>/main/install.sh | \
  CAELESTIA_MATERIAL_REPO="https://github.com/<YOUR_USERNAME>/<YOUR_REPO>.git" bash -s -- --with-presets --hypr
```

---

## Repository Structure

```text
CAELESTIA SHELL/
├── install.sh                    # Safe symlink-overlay installer (backs up existing config)
├── uninstall.sh                  # Restores backup or upstream /etc/xdg/quickshell/caelestia
├── quickshell/caelestia/         # Material 3 QML overrides & compiled GPU aurora shader
├── bin/                          # Portable Material helper commands (~/.local/bin)
├── share/caelestia-editor/       # GTK4/Libadwaita Screenshot Studio Python package
├── src/filesearch.c              # Lightweight C Spotlight launcher helper
├── presets/                      # Clean portable defaults (shell.json, desktop-prefs.json, bar-prefs.json)
└── hypr/caelestia-material.lua   # Portable Hyprland keybinds & layer/window rules
```

## Portable Keybinds (`hypr/caelestia-material.lua`)

| Shortcut | Action |
|---|---|
| `Super + D` | Toggle Dashboard |
| `Super + E` | Toggle Expanded Launcher/Grid when Launcher is open, else File Manager |
| `Super + W` | Toggle Wallpaper Strip when Launcher is open, else Browser |
| `Super + Shift + W` | Open Expanded Wallpaper Gallery directly |
| `Super + Shift + S` | Screenshot region → toast preview (click toast to open Studio) |
| `Super + V` | Material Bento Clipboard Overlay |
| `Super + .` | Indexed Emoji / Symbols / Nerd Icons Overlay |
| `Super + Space` | Spotlight Launcher (`filesearch`) |

---

## What Was Deliberately Excluded

To keep this repository clean, portable, and safe across any Linux/Hyprland machine:
- **No Jarvis AI daemon / STT / TTS / Ollama services** (`Jarvis.qml`, `JarvisPopout.qml`, `JarvisStatus.qml`, `JarvisCaptions.qml`, lockscreen Jarvis pill omitted cleanly).
- **No kernel, display-Hz, or laptop-specific scripts** (no RTX/Omen `kbd`/fan/BIOS hacks, no `eDP-1` refresh overrides, no hardcoded monitor layouts).
