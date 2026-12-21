pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    readonly property list<MenuItem> uiFontItems: [
        MenuItem {
            text: Tr.tr("Google Sans Flex (Default)")
            activeText: "Google Sans Flex"
            value: "GoogleSansFlex"
        },
        MenuItem {
            text: "Rubik"
            value: "Rubik"
        },
        MenuItem {
            text: "Adwaita Sans"
            value: "Adwaita Sans"
        },
        MenuItem {
            text: "Noto Sans"
            value: "Noto Sans"
        },
        MenuItem {
            text: "Noto Serif"
            value: "Noto Serif"
        },
        MenuItem {
            text: "DejaVu Sans"
            value: "DejaVu Sans"
        },
        MenuItem {
            text: "Liberation Sans"
            value: "Liberation Sans"
        }
    ]

    readonly property list<MenuItem> monoFontItems: [
        MenuItem {
            text: "CaskaydiaCove NF (Default)"
            activeText: "CaskaydiaCove NF"
            value: "CaskaydiaCove NF"
        },
        MenuItem {
            text: "JetBrainsMono NF"
            value: "JetBrainsMono NF"
        },
        MenuItem {
            text: "Adwaita Mono"
            value: "Adwaita Mono"
        },
        MenuItem {
            text: "Noto Sans Mono"
            value: "Noto Sans Mono"
        },
        MenuItem {
            text: "DejaVu Sans Mono"
            value: "DejaVu Sans Mono"
        },
        MenuItem {
            text: "Liberation Mono"
            value: "Liberation Mono"
        }
    ]

    readonly property list<MenuItem> displayFontItems: [
        MenuItem {
            text: "Rubik (Default)"
            activeText: "Rubik"
            value: "Rubik"
        },
        MenuItem {
            text: "Google Sans Flex"
            value: "GoogleSansFlex"
        },
        MenuItem {
            text: "Adwaita Sans"
            value: "Adwaita Sans"
        },
        MenuItem {
            text: "Noto Sans"
            value: "Noto Sans"
        },
        MenuItem {
            text: "CaskaydiaCove NF"
            value: "CaskaydiaCove NF"
        },
        MenuItem {
            text: "JetBrainsMono NF"
            value: "JetBrainsMono NF"
        }
    ]

    readonly property list<MenuItem> weightItems: [
        MenuItem {
            text: Tr.tr("Light")
            value: Font.Light
        },
        MenuItem {
            text: Tr.tr("Regular (Default)")
            activeText: Tr.tr("Regular")
            value: Font.Normal
        },
        MenuItem {
            text: Tr.tr("Medium")
            value: Font.Medium
        },
        MenuItem {
            text: Tr.tr("Semibold")
            value: Font.DemiBold
        },
        MenuItem {
            text: Tr.tr("Bold")
            value: Font.Bold
        }
    ]

    function applyUiFamily(family: string): void {
        if (!family)
            return;
        GlobalConfig.appearance.font.headline.family = family;
        GlobalConfig.appearance.font.title.family = family;
        GlobalConfig.appearance.font.body.family = family;
        GlobalConfig.appearance.font.label.family = family;
    }

    function applyBodyWeight(w: int): void {
        GlobalConfig.appearance.font.body.large.weight = w;
        GlobalConfig.appearance.font.body.medium.weight = w;
        GlobalConfig.appearance.font.body.small.weight = w;
        GlobalConfig.appearance.font.label.small.weight = w;

        const strong = w < Font.Medium ? Font.Medium : (w >= Font.Bold ? Font.ExtraBold : Font.DemiBold);
        GlobalConfig.appearance.font.title.large.weight = strong;
        GlobalConfig.appearance.font.title.medium.weight = strong;
        GlobalConfig.appearance.font.title.small.weight = strong;
        GlobalConfig.appearance.font.headline.large.weight = strong;
        GlobalConfig.appearance.font.headline.medium.weight = strong;
        GlobalConfig.appearance.font.headline.small.weight = strong;
        GlobalConfig.appearance.font.label.large.weight = strong;
        GlobalConfig.appearance.font.label.medium.weight = strong;
    }

    function applyBodyItalic(italic: bool): void {
        GlobalConfig.appearance.font.body.large.italic = italic;
        GlobalConfig.appearance.font.body.medium.italic = italic;
        GlobalConfig.appearance.font.body.small.italic = italic;
        GlobalConfig.appearance.font.label.large.italic = italic;
        GlobalConfig.appearance.font.label.medium.italic = italic;
        GlobalConfig.appearance.font.label.small.italic = italic;
    }

    function syncSelectBindings(): void {
        uiFontSelect.active = Qt.binding(() => root.uiFontItems.find(i => i.value === GlobalConfig.appearance.font.body.family) ?? null);
        weightSelect.active = Qt.binding(() => root.weightItems.find(i => i.value === GlobalConfig.appearance.font.body.small.weight) ?? root.weightItems[1]);
        monoSelect.active = Qt.binding(() => root.monoFontItems.find(i => i.value === GlobalConfig.appearance.font.mono.family) ?? null);
        clockSelect.active = Qt.binding(() => root.displayFontItems.find(i => i.value === GlobalConfig.appearance.font.clock) ?? null);
        wsSelect.active = Qt.binding(() => root.displayFontItems.find(i => i.value === GlobalConfig.appearance.font.workspaces) ?? null);
    }

    function resetDefaults(): void {
        GlobalConfig.appearance.font.scale = 1.0;
        applyUiFamily("GoogleSansFlex");
        GlobalConfig.appearance.font.mono.family = "CaskaydiaCove NF";
        GlobalConfig.appearance.font.clock = "Rubik";
        GlobalConfig.appearance.font.workspaces = "Rubik";
        applyBodyWeight(Font.Normal);
        applyBodyItalic(false);
        syncSelectBindings();
        Toaster.toast(Tr.tr("Font style"), Tr.tr("Restored default shell typography"), "restart_alt", Toast.Success);
    }

    title: Tr.tr("Font style")

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        Process {
            id: syncFuzzelProc

            readonly property string uiFont: GlobalConfig.appearance.font.body.family === "GoogleSansFlex" ? "Google Sans Flex" : GlobalConfig.appearance.font.body.family
            readonly property string monoFont: GlobalConfig.appearance.font.mono.family
            readonly property int ptSize: Math.max(10, Math.min(18, Math.round(13 * GlobalConfig.appearance.font.scale)))

            command: [
                "python3",
                "-c",
                "import pathlib, re, sys; p = pathlib.Path.home() / '.config/fuzzel/fuzzel.ini'\nif p.is_file():\n t = p.read_text()\n line = f'font={sys.argv[1]}:size={sys.argv[4]},{sys.argv[2]}:size={sys.argv[4]},{sys.argv[3]}:size={sys.argv[4]}'\n p.write_text(re.sub(r'^font=.*', line, t, count=1, flags=re.M))",
                uiFont,
                GlobalConfig.appearance.font.clock,
                monoFont,
                String(ptSize)
            ]
            onExited: code => {
                if (code === 0)
                    Toaster.toast(Tr.tr("Fuzzel"), Tr.tr("Synced launcher font to %1 (%2pt)").arg(syncFuzzelProc.uiFont).arg(syncFuzzelProc.ptSize), "sync", Toast.Success);
                else
                    Toaster.toast(Tr.tr("Fuzzel"), Tr.tr("Could not update fuzzel.ini"), "error", Toast.Error);
            }
        }

        // Live preview card
        ConnectedRect {
            Layout.fillWidth: true
            first: true
            last: true
            implicitHeight: previewCol.implicitHeight + Tokens.padding.largeIncreased * 2

            ColumnLayout {
                id: previewCol

                anchors.centerIn: parent
                width: parent.width - Tokens.padding.largeIncreased * 2
                spacing: Tokens.spacing.small

                StyledText {
                    Layout.fillWidth: true
                    text: Tr.tr("Caelestia Shell Typography")
                    font: Tokens.font.headline.small
                    elide: Text.ElideRight
                }

                StyledText {
                    Layout.fillWidth: true
                    text: Tr.tr("The quick brown fox jumps over the lazy dog · 0123456789")
                    color: Colours.palette.m3onSurfaceVariant
                    font: Tokens.font.body.medium
                    wrapMode: Text.WordWrap
                }

                StyledText {
                    Layout.fillWidth: true
                    text: "super + space · hyprctl reload · ~/.config/caelestia"
                    color: Colours.palette.m3primary
                    font: Tokens.font.mono.small
                    elide: Text.ElideRight
                }
            }
        }

        // Overall typography
        SectionHeader {
            text: Tr.tr("Overall Typography")
        }

        SelectRow {
            id: uiFontSelect

            first: true
            label: Tr.tr("UI font family")
            subtext: Tr.tr("Applies globally to headlines, titles, labels & body text")
            menuItems: root.uiFontItems
            active: root.uiFontItems.find(i => i.value === GlobalConfig.appearance.font.body.family) ?? null
            fallbackText: GlobalConfig.appearance.font.body.family
            onSelected: item => root.applyUiFamily(String(item.value))
        }

        TextFieldRow {
            label: Tr.tr("Custom UI font name")
            subtext: Tr.tr("Enter any installed font family name and press Enter")
            value: GlobalConfig.appearance.font.body.family
            placeholderText: "GoogleSansFlex"
            onEditingFinished: v => {
                const trimmed = v.trim();
                if (trimmed && trimmed !== GlobalConfig.appearance.font.body.family) {
                    root.applyUiFamily(trimmed);
                    root.syncSelectBindings();
                }
            }
        }

        StepperRow {
            label: Tr.tr("Global font scale (%)")
            subtext: Tr.tr("Scales text size across all shell panels & settings")
            value: Math.round(GlobalConfig.appearance.font.scale * 100)
            from: 75
            to: 140
            stepSize: 5
            onMoved: v => GlobalConfig.appearance.font.scale = Math.round(v) / 100
        }

        SelectRow {
            id: weightSelect

            label: Tr.tr("Body text weight")
            subtext: Tr.tr("Adjusts standard text thickness & heading contrast")
            menuItems: root.weightItems
            active: root.weightItems.find(i => i.value === GlobalConfig.appearance.font.body.small.weight) ?? root.weightItems[1]
            onSelected: item => root.applyBodyWeight(item.value)
        }

        ToggleRow {
            last: true
            text: Tr.tr("Italic body text")
            subtext: Tr.tr("Render body & small labels in italic style")
            checked: GlobalConfig.appearance.font.body.small.italic
            onToggled: root.applyBodyItalic(checked)
        }

        // Role Overrides
        SectionHeader {
            text: Tr.tr("Role Overrides")
        }

        SelectRow {
            id: monoSelect

            first: true
            label: Tr.tr("Monospace font")
            subtext: Tr.tr("Used for commands, paths & numeric stats")
            menuOnTop: true
            menuItems: root.monoFontItems
            active: root.monoFontItems.find(i => i.value === GlobalConfig.appearance.font.mono.family) ?? null
            fallbackText: GlobalConfig.appearance.font.mono.family
            onSelected: item => GlobalConfig.appearance.font.mono.family = String(item.value)
        }

        SelectRow {
            id: clockSelect

            label: Tr.tr("Clock font")
            subtext: Tr.tr("Used on bar, dashboard & lock screen clocks")
            menuOnTop: true
            menuItems: root.displayFontItems
            active: root.displayFontItems.find(i => i.value === GlobalConfig.appearance.font.clock) ?? null
            fallbackText: GlobalConfig.appearance.font.clock
            onSelected: item => GlobalConfig.appearance.font.clock = String(item.value)
        }

        SelectRow {
            id: wsSelect

            last: true
            label: Tr.tr("Workspaces font")
            subtext: Tr.tr("Used for taskbar workspace labels & symbols")
            menuOnTop: true
            menuItems: root.displayFontItems
            active: root.displayFontItems.find(i => i.value === GlobalConfig.appearance.font.workspaces) ?? null
            fallbackText: GlobalConfig.appearance.font.workspaces
            onSelected: item => GlobalConfig.appearance.font.workspaces = String(item.value)
        }

        // Actions
        SectionHeader {
            text: Tr.tr("Actions")
        }

        RowButton {
            first: true
            icon: "sync"
            text: Tr.tr("Sync Fuzzel launcher font")
            subtext: Tr.tr("Update ~/.config/fuzzel/fuzzel.ini to match shell fonts")
            disabled: syncFuzzelProc.running
            onClicked: syncFuzzelProc.running = true
        }

        RowButton {
            last: true
            icon: "restart_alt"
            text: Tr.tr("Reset typography to defaults")
            subtext: Tr.tr("Restore Google Sans Flex, CaskaydiaCove NF, Rubik & 100% scale")
            onClicked: root.resetDefaults()
        }
    }
}
