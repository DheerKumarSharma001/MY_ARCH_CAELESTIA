pragma Singleton

import QtQuick
import Caelestia.I18n

QtObject {
    id: root

    readonly property list<var> pages: [
        // Appearance
        {
            label: Tr.tr("Wallpaper & style"),
            icon: "palette",
            description: Tr.tr("Wallpaper, fonts, colours"),
            category: "appearance"
        },

        // Connectivity
        // TODO
        // {
        //     label: Tr.tr("Display"),
        //     icon: "monitor",
        //     description: Tr.tr("Output configuration"),
        //     category: "connectivity"
        // },
        {
            label: Tr.tr("Network"),
            icon: "wifi",
            description: Tr.tr("Wi-Fi, ethernet, VPN"),
            category: "connectivity"
        },
        {
            label: Tr.tr("Connected devices"),
            icon: "devices_other",
            description: Tr.tr("Bluetooth, pairing"),
            category: "connectivity",
            noFill: true
        },
        {
            label: Tr.tr("Audio"),
            icon: "volume_up",
            description: Tr.tr("App volumes, sound devices"),
            category: "connectivity"
        },

        // System
        {
            label: Tr.tr("Updates"),
            icon: "update",
            description: Tr.tr("System updates"),
            category: "system"
        },
        {
            label: Tr.tr("Plugins"),
            icon: "extension",
            description: Tr.tr("Manage plugins"),
            category: "system"
        },

        // Shell
        {
            label: Tr.tr("Font style"),
            icon: "text_fields",
            description: Tr.tr("UI font, monospace, clock, scale"),
            category: "shell"
        },
        {
            label: Tr.tr("Trackpad"),
            icon: "touchpad_mouse",
            description: Tr.tr("Sensitivity, scroll, tap, gestures"),
            category: "shell"
        },
        {
            label: Tr.tr("Panels"),
            icon: "dock_to_bottom",
            description: Tr.tr("Dashboard, taskbar, launcher, sidebar"),
            category: "shell"
        },
        {
            label: Tr.tr("Aurora & Clock"),
            icon: "auto_awesome",
            description: Tr.tr("Desktop aurora visualiser, ambient clock"),
            category: "shell"
        },
        {
            label: Tr.tr("Apps"),
            icon: "apps",
            description: Tr.tr("Default apps, favourites, hidden apps"),
            category: "shell"
        },
        {
            label: Tr.tr("Services"),
            icon: "build",
            description: Tr.tr("Poll intervals, lyrics backend"),
            category: "shell"
        },
        {
            label: Tr.tr("Language & region"),
            icon: "globe",
            description: Tr.tr("UI language, weather location, display units"),
            category: "shell"
        },

        // About
        {
            label: Tr.tr("About"),
            icon: "info",
            description: Tr.tr("System information, credits"),
            category: "about"
        }
    ]

    readonly property list<var> searchEntries: [
        // Top-level pages
        {
            label: Tr.tr("Wallpaper & style"),
            icon: "palette",
            description: Tr.tr("Wallpaper, fonts, colours"),
            keywords: "wallpaper background image theme palette scheme dark light dynamic colour color",
            pageIdx: 0,
            subPageIdx: -1
        },
        {
            label: Tr.tr("Wallpaper picker"),
            icon: "wallpaper",
            description: Tr.tr("Wallpaper & style · Choose desktop wallpaper"),
            keywords: "wallpaper background picture gif video",
            pageIdx: 0,
            subPageIdx: 1
        },
        {
            label: Tr.tr("Colour scheme"),
            icon: "colors",
            description: Tr.tr("Wallpaper & style · M3 palette & scheme"),
            keywords: "colour color scheme palette variant material accent theme",
            pageIdx: 0,
            subPageIdx: 3
        },
        {
            label: Tr.tr("Network"),
            icon: "wifi",
            description: Tr.tr("Wi-Fi, ethernet, VPN"),
            keywords: "wifi wi-fi wireless internet ethernet network vpn saved",
            pageIdx: 1,
            subPageIdx: -1
        },
        {
            label: Tr.tr("Connected devices"),
            icon: "devices_other",
            description: Tr.tr("Bluetooth, pairing"),
            keywords: "bluetooth bt pair headphones speaker device",
            pageIdx: 2,
            subPageIdx: -1,
            noFill: true
        },
        {
            label: Tr.tr("Audio"),
            icon: "volume_up",
            description: Tr.tr("App volumes, sound devices"),
            keywords: "audio sound volume mic microphone speaker output input pipewire",
            pageIdx: 3,
            subPageIdx: -1
        },
        {
            label: Tr.tr("App volumes"),
            icon: "tune",
            description: Tr.tr("Audio · Per-app volume mixer"),
            keywords: "app volume mixer streams audio",
            pageIdx: 3,
            subPageIdx: 1
        },
        {
            label: Tr.tr("Updates"),
            icon: "update",
            description: Tr.tr("System updates"),
            keywords: "update upgrade packages pacman",
            pageIdx: 4,
            subPageIdx: -1
        },
        {
            label: Tr.tr("Plugins"),
            icon: "extension",
            description: Tr.tr("Spotlight, Copilot Quick Links, Clipboard, Swappy"),
            keywords: "plugins extensions spotlight search copilot quick links clipboard swappy keybindings hyprland",
            pageIdx: 5,
            subPageIdx: -1
        },
        {
            label: Tr.tr("Quick Links"),
            icon: "link",
            description: Tr.tr("Plugins · Edit Copilot quick links"),
            keywords: "quick links copilot web urls bookmarks menu",
            pageIdx: 5,
            subPageIdx: 1
        },
        {
            label: Tr.tr("Font style"),
            icon: "text_fields",
            description: Tr.tr("UI font, monospace, clock, scale"),
            keywords: "font style typeface sans mono clock size scale text",
            pageIdx: 6,
            subPageIdx: -1
        },
        {
            label: Tr.tr("Trackpad"),
            icon: "touchpad_mouse",
            description: Tr.tr("Sensitivity, scroll, tap, gestures"),
            keywords: "trackpad touchpad mouse sensitivity natural scroll tap click swipe gesture",
            pageIdx: 7,
            subPageIdx: -1
        },
        {
            label: Tr.tr("Panels"),
            icon: "dock_to_bottom",
            description: Tr.tr("Dashboard, taskbar, launcher, sidebar"),
            keywords: "panels drawers ui layout",
            pageIdx: 8,
            subPageIdx: -1
        },
        {
            label: Tr.tr("Dashboard"),
            icon: "dashboard",
            description: Tr.tr("Panels · Clock seconds, weather, performance"),
            keywords: "dashboard super d widgets media performance weather clock seconds",
            pageIdx: 8,
            subPageIdx: 1
        },
        {
            label: Tr.tr("Taskbar"),
            icon: "toolbar",
            description: Tr.tr("Panels · Position, size, workspaces, clock, tray"),
            keywords: "taskbar bar position resize size width height margin spacing top bottom left right location workspaces active window tray status icons clock",
            pageIdx: 8,
            subPageIdx: 2
        },
        {
            label: Tr.tr("Launcher"),
            icon: "rocket_launch",
            description: Tr.tr("Panels · Action prefix, max items, fuzzy, vim"),
            keywords: "launcher action prefix dot trigger max items wallpapers drag threshold vim fuzzy",
            pageIdx: 8,
            subPageIdx: 3
        },
        {
            label: Tr.tr("Sidebar"),
            icon: "view_sidebar",
            description: Tr.tr("Panels · Sidebar drawer options"),
            keywords: "sidebar right panel notifications utilities",
            pageIdx: 8,
            subPageIdx: 4
        },
        {
            label: Tr.tr("Utilities"),
            icon: "widgets",
            description: Tr.tr("Panels · Screen recorder, quick toggles, toasts"),
            keywords: "utilities quick toggles recording toasts night light dim",
            pageIdx: 8,
            subPageIdx: 5
        },
        {
            label: Tr.tr("Aurora & Clock"),
            icon: "auto_awesome",
            description: Tr.tr("Desktop aurora visualiser, ambient clock"),
            keywords: "aurora visualiser visualizer northern lights wave bars spectrum desktop clock overlay ambient glass widget wallpaper react music beat pulse bloom drift",
            pageIdx: 9,
            subPageIdx: -1
        },
        {
            label: Tr.tr("Apps"),
            icon: "apps",
            description: Tr.tr("Default apps, favourites, hidden apps"),
            keywords: "apps terminal browser editor favourites pinned hidden applications",
            pageIdx: 10,
            subPageIdx: -1
        },
        {
            label: Tr.tr("Services"),
            icon: "build",
            description: Tr.tr("Poll intervals, lyrics backend, GPU, visualiser"),
            keywords: "services poll interval refresh lyrics backend default player volume brightness gpu visualiser bars smart scheme",
            pageIdx: 11,
            subPageIdx: -1
        },
        {
            label: Tr.tr("Notifications"),
            icon: "notifications",
            description: Tr.tr("Services · Notifications, toasts, timeouts"),
            keywords: "notifications toasts expire timeout popup dnd",
            pageIdx: 11,
            subPageIdx: 1
        },
        {
            label: Tr.tr("Language & region"),
            icon: "globe",
            description: Tr.tr("UI language, weather location, display units"),
            keywords: "language locale weather location celsius fahrenheit units 12h 24h",
            pageIdx: 12,
            subPageIdx: -1
        },
        {
            label: Tr.tr("About"),
            icon: "info",
            description: Tr.tr("System information, credits"),
            keywords: "about system info version credits material caelestia",
            pageIdx: 13,
            subPageIdx: -1
        }
    ]
}
