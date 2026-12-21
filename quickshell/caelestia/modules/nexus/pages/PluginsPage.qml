pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.services
import qs.utils
import qs.modules.nexus.common

PageBase {
    id: root

    readonly property int extensionCount: 6
    property int spotlightItems: 0
    property int spotlightRecents: 0
    property int quickLinkCount: 9
    property int clipboardPins: 0
    property int clipboardThumbs: 0
    property bool swappyReady: true
    property bool pdfReady: true
    property bool fuzzelThemeReady: true

    title: Tr.tr("Plugins")

    function refreshStats(): void {
        if (!statsProc.running)
            statsProc.running = true;
    }

    Component.onCompleted: statsTimer.start()

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        Connections {
            function onSubPageClosed(): void {
                root.refreshStats();
            }

            target: root.nState
        }

        Timer {
            id: statsTimer

            interval: 35
            onTriggered: root.refreshStats()
        }

        Process {
            id: statsProc

            command: [
                "sh",
                "-c",
                "cache=\"${XDG_CACHE_HOME:-$HOME/.cache}\"; state=\"${XDG_STATE_HOME:-$HOME/.local/state}\"; " +
                "payload=\"$cache/caelestia/spotlight/payload.txt\"; frec=\"$state/caelestia/spotlight-frecency.json\"; " +
                "pins=\"$state/caelestia/clipboard-pins/index.json\"; thumbs=\"$cache/caelestia/clipboard-thumbs\"; " +
                "s_items=0; [ -f \"$payload\" ] && s_items=$(wc -l < \"$payload\"); " +
                "s_rec=0; [ -f \"$frec\" ] && s_rec=$(grep -c '\"count\"' \"$frec\" || true); " +
                "c_pins=0; [ -f \"$pins\" ] && c_pins=$(grep -c '\"hash\"' \"$pins\" || true); " +
                "c_thumbs=0; [ -d \"$thumbs\" ] && c_thumbs=$(find \"$thumbs\" -maxdepth 1 \\( -name '*.png' -o -name '*.svg' \\) | wc -l); " +
                "swappy=0; [ -f \"$HOME/.local/bin/swappy\" ] && [ -f \"$HOME/.local/lib/libswappy-resizable.so\" ] && swappy=1; " +
                "pdf=0; [ -f \"$HOME/Documents/caelestia-keybindings.pdf\" ] && pdf=1; " +
                "ftheme=0; [ -f \"$state/caelestia/theme/fuzzel-colors.ini\" ] && ftheme=1; " +
                "q_links=$(python3 -c 'import json, os; p=os.path.expanduser(\"~/.config/caelestia/copilot-links.json\"); print(len(json.load(open(p))) if os.path.isfile(p) else 9)' 2>/dev/null || echo 9); " +
                "printf '%s %s %s %s %s %s %s %s\\n' \"$s_items\" \"$s_rec\" \"$c_pins\" \"$c_thumbs\" \"$swappy\" \"$pdf\" \"$ftheme\" \"$q_links\""
            ]
            stdout: StdioCollector {
                onStreamFinished: {
                    const parts = text.trim().split(/\s+/);
                    if (parts.length >= 7) {
                        root.spotlightItems = parseInt(parts[0], 10) || 0;
                        root.spotlightRecents = parseInt(parts[1], 10) || 0;
                        root.clipboardPins = parseInt(parts[2], 10) || 0;
                        root.clipboardThumbs = parseInt(parts[3], 10) || 0;
                        root.swappyReady = parts[4] === "1";
                        root.pdfReady = parts[5] === "1";
                        root.fuzzelThemeReady = parts[6] === "1";
                        if (parts.length >= 8)
                            root.quickLinkCount = parseInt(parts[7], 10) || 0;
                    }
                }
            }
        }

        Process {
            id: reindexProc

            command: [`${Paths.home}/.local/bin/filesearch-index`]
            onExited: code => {
                root.refreshStats();
                if (code === 0)
                    Toaster.toast(Tr.tr("Spotlight"), Tr.tr("Rebuilt Spotlight index"), "search", Toast.Success);
                else
                    Toaster.toast(Tr.tr("Spotlight"), Tr.tr("Failed to rebuild Spotlight index"), "error", Toast.Error);
            }
        }

        Process {
            id: clearThumbsProc

            command: [
                "sh",
                "-c",
                "d=\"${XDG_CACHE_HOME:-$HOME/.cache}/caelestia/clipboard-thumbs\"; [ -d \"$d\" ] && rm -f \"$d\"/*.png \"$d\"/*.svg \"$d/meta.json\" || true"
            ]
            onExited: code => {
                root.refreshStats();
                if (code === 0)
                    Toaster.toast(Tr.tr("Clipboard"), Tr.tr("Cleared cached preview thumbnails"), "delete_sweep", Toast.Success);
            }
        }

        Process {
            id: hyprReloadProc

            command: ["hyprctl", "reload"]
            onExited: code => {
                if (code === 0)
                    Toaster.toast(Tr.tr("Hyprland"), Tr.tr("Reloaded keybinds & user rules"), "sync", Toast.Success);
                else
                    Toaster.toast(Tr.tr("Hyprland"), Tr.tr("Reload returned an error"), "error", Toast.Error);
            }
        }

        // Overview
        SectionHeader {
            first: true
            text: Tr.tr("Overview")
        }

        InfoRow {
            first: true
            icon: "extension"
            label: Tr.tr("Active user extensions")
            value: root.extensionCount.toString()
        }

        InfoRow {
            icon: "folder"
            label: Tr.tr("QML shell override")
            subtext: Tr.tr("Symlinked overlay over /etc/xdg/quickshell/caelestia")
            value: "~/.config/quickshell/caelestia"
        }

        InfoRow {
            last: true
            icon: "build"
            label: Tr.tr("Custom launchers & scripts")
            value: "~/.local/bin"
        }

        // Launchers & Fuzzel
        SectionHeader {
            text: Tr.tr("Launchers & Fuzzel")
        }

        RowButton {
            first: true
            icon: "search"
            text: Tr.tr("Spotlight Search (Super + Space)")
            subtext: `${root.spotlightItems} indexed items · ${root.spotlightRecents} recent · C launcher`
            trailingIcon: "open_in_new"
            onClicked: Quickshell.execDetached([`${Paths.home}/.local/bin/filesearch`])
        }

        RowButton {
            icon: "refresh"
            text: reindexProc.running ? Tr.tr("Rebuilding Spotlight index…") : Tr.tr("Rebuild Spotlight index")
            subtext: Tr.tr("Rescan desktop apps, folders, files & Papirus icons")
            disabled: reindexProc.running
            onClicked: reindexProc.running = true
        }

        RowButton {
            icon: "bolt"
            text: Tr.tr("Copilot Quick Links & Web (Copilot key)")
            subtext: `${root.quickLinkCount} custom presets · Opens unknown inputs as websites/search`
            trailingIcon: "open_in_new"
            onClicked: Quickshell.execDetached([`${Paths.home}/.local/bin/copilot-menu`])
        }

        NavRow {
            icon: "edit"
            text: Tr.tr("Edit Quick Links menu")
            subtext: Tr.tr("Add, edit, reorder & delete Fuzzel quick links")
            onClicked: root.nState.openSubPage(1)
        }

        RowButton {
            icon: "content_paste"
            text: Tr.tr("Clipboard History & Pins (Super + V)")
            subtext: `${root.clipboardPins} pinned · ${root.clipboardThumbs} cached image thumbnails`
            trailingIcon: "open_in_new"
            onClicked: Quickshell.execDetached([`${Paths.home}/.local/bin/clipboard-menu`])
        }

        RowButton {
            last: true
            icon: "delete_sweep"
            text: Tr.tr("Clear clipboard thumbnail cache")
            subtext: Tr.tr("Removes cached image previews while preserving pinned items")
            disabled: clearThumbsProc.running
            onClicked: clearThumbsProc.running = true
        }

        // Shell & Integrations
        SectionHeader {
            text: Tr.tr("Shell & Integrations")
        }

        InfoRow {
            first: true
            icon: "dashboard"
            label: Tr.tr("Dashboard section navigation")
            subtext: Tr.tr("Super + D · Left / Right cycles sections, Esc closes")
            value: Config.dashboard.enabled ? Tr.tr("Active") : Tr.tr("Disabled")
        }

        InfoRow {
            icon: "palette"
            label: Tr.tr("Fuzzel Material 3 theme")
            subtext: Tr.tr("Google Sans Flex · Papirus-Dark icons · Live theme colors")
            value: root.fuzzelThemeReady ? Tr.tr("Synced") : Tr.tr("Not generated")
        }

        InfoRow {
            icon: "screenshot_monitor"
            label: Tr.tr("Swappy resizable screenshot editor")
            subtext: Tr.tr("GTK3 resize shim · Auto-copy & ~/Pictures/Screenshots save")
            value: root.swappyReady ? Tr.tr("Active") : Tr.tr("Inactive")
        }

        ToggleRow {
            last: true
            text: Tr.tr("Open screenshot in Swappy on click")
            subtext: Tr.tr("Left-clicking a capture notification opens the editor")
            checked: GlobalConfig.notifs.actionOnClick
            onToggled: GlobalConfig.notifs.actionOnClick = checked
        }

        // Tools & Maintenance
        SectionHeader {
            text: Tr.tr("Tools & Maintenance")
        }

        RowButton {
            first: true
            icon: "description"
            text: Tr.tr("Keybindings reference PDF")
            subtext: "~/Documents/caelestia-keybindings.pdf"
            trailingIcon: "open_in_new"
            disabled: !root.pdfReady
            onClicked: Quickshell.execDetached(["xdg-open", `${Paths.home}/Documents/caelestia-keybindings.pdf`])
        }

        RowButton {
            icon: "sync"
            text: Tr.tr("Reload Hyprland configuration")
            subtext: Tr.tr("Apply changes in hypr-user.lua & hypr-vars.lua")
            disabled: hyprReloadProc.running
            onClicked: hyprReloadProc.running = true
        }

        RowButton {
            icon: "folder"
            text: Tr.tr("Open ~/.config/caelestia")
            subtext: Tr.tr("Hyprland overrides, shell.json & Fuzzel template")
            trailingIcon: "open_in_new"
            onClicked: Quickshell.execDetached(["xdg-open", `${Paths.home}/.config/caelestia`])
        }

        RowButton {
            last: true
            icon: "folder_open"
            text: Tr.tr("Open ~/.local/bin")
            subtext: Tr.tr("Custom scripts & compiled Spotlight launcher")
            trailingIcon: "open_in_new"
            onClicked: Quickshell.execDetached(["xdg-open", `${Paths.home}/.local/bin`])
        }
    }
}
