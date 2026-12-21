-- Caelestia Material Shell — Portable Hyprland Keybinds & Rules (no hardware/kernel assumptions)
-- Source this file from ~/.config/caelestia/hypr-user.lua via:
--   pcall(dofile, (os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")) .. "/caelestia/caelestia-material.lua")

local home = os.getenv("HOME")
local cur_path = os.getenv("PATH") or "/usr/local/bin:/usr/bin"
if not cur_path:find(home .. "/.local/bin", 1, true) then
  hl.env("PATH", home .. "/.local/bin:" .. cur_path)
end

-- Rounded corner blur & popin rules for Material overlays
hl.layer_rule({ match = { namespace = "launcher" }, ignore_alpha = 0.5 })
hl.layer_rule({ match = { namespace = "caelestia-clipboard" }, blur = true, ignore_alpha = 0.5, animation = "popin 85%" })
hl.layer_rule({ match = { namespace = "caelestia-emoji" }, blur = true, ignore_alpha = 0.5, animation = "popin 85%" })

-- Screenshot Studio window sizing
hl.window_rule({
  match = { class = "^org\\.caelestia\\.ScreenshotStudio$" },
  opaque = true,
  float = true,
  center = true,
  size = "(monitor_w*0.82) (monitor_h*0.84)",
})

-- Material overlays & Dashboard
hl.bind("SUPER + D", hl.dsp.global("caelestia:dashboard"))
hl.bind("SUPER + V", hl.dsp.exec_cmd(home .. "/.local/bin/clipboard-menu"))
pcall(hl.unbind, "SUPER + Period")
hl.bind("SUPER + Period", hl.dsp.exec_cmd(home .. "/.local/bin/emoji-menu"))
hl.bind("SUPER + Space", hl.dsp.exec_cmd(home .. "/.local/bin/filesearch"))

-- Context-aware Launcher / Wallpaper Gallery controls
hl.bind("SUPER + SHIFT + W", hl.dsp.exec_cmd("qs ipc -c caelestia call launcher openWallpapers"))
pcall(hl.unbind, "SUPER + E")
hl.bind("SUPER + E", hl.dsp.exec_cmd("sh -c '[ \"$(qs ipc -c caelestia call launcher expandIfOpen 2>/dev/null)\" = \"toggled\" ] || exec ${FILE_MANAGER:-thunar}'"))
pcall(hl.unbind, "SUPER + W")
hl.bind("SUPER + W", hl.dsp.exec_cmd("sh -c '[ \"$(qs ipc -c caelestia call launcher wallpaperIfOpen 2>/dev/null)\" = \"toggled\" ] || exec ${BROWSER:-firefox}'"))

-- Load Nexus-managed trackpad settings if present
pcall(require, "hypr-trackpad")
