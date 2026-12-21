pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Services
import qs.components
import qs.components.controls
import qs.components.images
import qs.services
import qs.modules.nexus.common
import qs.modules.background as Bg

PageBase {
    id: root

    readonly property list<MenuItem> auroraStyleItems: [
        MenuItem {
            text: Tr.tr("Aurora ribbons")
            activeText: Tr.tr("Aurora")
            value: "aurora"
        },
        MenuItem {
            text: Tr.tr("Aurora + Spectrum bars")
            activeText: Tr.tr("Hybrid")
            value: "hybrid"
        },
        MenuItem {
            text: Tr.tr("Horizon sound wave")
            activeText: Tr.tr("Wave")
            value: "wave"
        },
        MenuItem {
            text: Tr.tr("Spectrum bars only")
            activeText: Tr.tr("Bars")
            value: "bars"
        }
    ]

    readonly property list<MenuItem> auroraPositionItems: [
        MenuItem {
            text: Tr.tr("Bottom horizon")
            activeText: Tr.tr("Bottom")
            value: "bottom"
        },
        MenuItem {
            text: Tr.tr("Top curtain")
            activeText: Tr.tr("Top")
            value: "top"
        },
        MenuItem {
            text: Tr.tr("Center horizon")
            activeText: Tr.tr("Center")
            value: "center"
        },
        MenuItem {
            text: Tr.tr("Full screen veil")
            activeText: Tr.tr("Full")
            value: "full"
        }
    ]

    readonly property list<MenuItem> auroraPaletteItems: [
        MenuItem {
            text: Tr.tr("Wallpaper dynamic (Theme)")
            activeText: Tr.tr("Theme")
            value: "theme"
        },
        MenuItem {
            text: Tr.tr("Aurora Borealis (Emerald / Cyan / Violet)")
            activeText: Tr.tr("Borealis")
            value: "borealis"
        },
        MenuItem {
            text: Tr.tr("Sunset Glow (Amber / Rose / Magenta)")
            activeText: Tr.tr("Sunset")
            value: "sunset"
        },
        MenuItem {
            text: Tr.tr("Deep Nebula (Indigo / Blue / Cyan)")
            activeText: Tr.tr("Nebula")
            value: "nebula"
        },
        MenuItem {
            text: Tr.tr("Crimson Ember (Red / Orange / Gold)")
            activeText: Tr.tr("Crimson")
            value: "crimson"
        },
        MenuItem {
            text: Tr.tr("Monochrome Mist (Silver / Ice)")
            activeText: Tr.tr("Monochrome")
            value: "monochrome"
        }
    ]

    readonly property list<MenuItem> clockStyleItems: [
        MenuItem {
            text: Tr.tr("Modern editorial")
            activeText: Tr.tr("Editorial")
            value: "modern"
        },
        MenuItem {
            text: Tr.tr("Stacked display")
            activeText: Tr.tr("Stacked")
            value: "stacked"
        },
        MenuItem {
            text: Tr.tr("Split giant digits")
            activeText: Tr.tr("Split")
            value: "split"
        },
        MenuItem {
            text: Tr.tr("Minimal floating")
            activeText: Tr.tr("Minimal")
            value: "minimal"
        },
        MenuItem {
            text: Tr.tr("Compact pill")
            activeText: Tr.tr("Compact")
            value: "compact"
        }
    ]

    readonly property list<MenuItem> clockPosItems: [
        MenuItem { text: Tr.tr("Top left"); value: "top-left" },
        MenuItem { text: Tr.tr("Top center"); value: "top-center" },
        MenuItem { text: Tr.tr("Top right"); value: "top-right" },
        MenuItem { text: Tr.tr("Middle left"); value: "middle-left" },
        MenuItem { text: Tr.tr("Middle center"); value: "middle-center" },
        MenuItem { text: Tr.tr("Middle right"); value: "middle-right" },
        MenuItem { text: Tr.tr("Bottom left"); value: "bottom-left" },
        MenuItem { text: Tr.tr("Bottom center"); value: "bottom-center" },
        MenuItem { text: Tr.tr("Bottom right"); value: "bottom-right" }
    ]

    readonly property list<MenuItem> clockFormatItems: [
        MenuItem { text: Tr.tr("System default"); activeText: Tr.tr("Auto"); value: "auto" },
        MenuItem { text: Tr.tr("24-hour"); value: "24h" },
        MenuItem { text: Tr.tr("12-hour (AM/PM)"); activeText: Tr.tr("12h"); value: "12h" }
    ]

    readonly property list<MenuItem> dateFormatItems: [
        MenuItem { text: Tr.tr("Editorial stack"); activeText: Tr.tr("Editorial"); value: "editorial" },
        MenuItem { text: Tr.tr("Full (Weekday, Month Day)"); activeText: Tr.tr("Full"); value: "full" },
        MenuItem { text: Tr.tr("Short (Mon, Dec 21)"); activeText: Tr.tr("Short"); value: "short" },
        MenuItem { text: Tr.tr("Numeric (YYYY-MM-DD)"); activeText: Tr.tr("Numeric"); value: "numeric" }
    ]

    readonly property list<MenuItem> clockFontItems: [
        MenuItem { text: "Rubik"; value: "Rubik" },
        MenuItem { text: "Google Sans Flex"; value: "GoogleSansFlex" },
        MenuItem { text: "JetBrainsMono NF"; value: "JetBrainsMono NF" },
        MenuItem { text: "CaskaydiaCove NF"; value: "CaskaydiaCove NF" },
        MenuItem { text: "Noto Serif"; value: "Noto Serif" },
        MenuItem { text: "Adwaita Sans"; value: "Adwaita Sans" }
    ]

    readonly property list<MenuItem> clockWeightItems: [
        MenuItem { text: Tr.tr("Light"); value: 300 },
        MenuItem { text: Tr.tr("Regular"); value: 400 },
        MenuItem { text: Tr.tr("Medium"); value: 500 },
        MenuItem { text: Tr.tr("SemiBold"); value: 600 },
        MenuItem { text: Tr.tr("Bold"); value: 700 },
        MenuItem { text: Tr.tr("Black"); value: 900 }
    ]

    readonly property list<MenuItem> clockColorItems: [
        MenuItem { text: Tr.tr("Theme palette"); activeText: Tr.tr("Theme"); value: "theme" },
        MenuItem { text: Tr.tr("Match Aurora palette"); activeText: Tr.tr("Aurora"); value: "aurora" },
        MenuItem { text: Tr.tr("Inverted theme container"); activeText: Tr.tr("Inverted"); value: "inverted" },
        MenuItem { text: Tr.tr("Crisp white"); activeText: Tr.tr("White"); value: "white" },
        MenuItem { text: Tr.tr("Soft charcoal"); activeText: Tr.tr("Charcoal"); value: "charcoal" },
        MenuItem { text: Tr.tr("Primary monochrome"); activeText: Tr.tr("Primary"); value: "primary" }
    ]

    readonly property list<MenuItem> wallpaperReactModeItems: [
        MenuItem {
            text: Tr.tr("Bass pulse (Zoom kick)")
            activeText: Tr.tr("Pulse")
            value: "pulse"
        },
        MenuItem {
            text: Tr.tr("Color bloom (Brightness & glow)")
            activeText: Tr.tr("Bloom")
            value: "bloom"
        },
        MenuItem {
            text: Tr.tr("Camera drift (Breathe & pan)")
            activeText: Tr.tr("Drift")
            value: "drift"
        },
        MenuItem {
            text: Tr.tr("Immersive (Pulse + Bloom + Aurora rim)")
            activeText: Tr.tr("Immersive")
            value: "immersive"
        }
    ]

    title: Tr.tr("Aurora & Clock")

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        // Live preview card
        StyledClippingRect {
            id: previewCard

            Layout.alignment: Qt.AlignHCenter
            Layout.bottomMargin: Tokens.spacing.small
            implicitWidth: {
                const screen = root.nState.screen;
                return Math.min(root.cappedWidth, implicitHeight / screen.height * screen.width);
            }
            implicitHeight: {
                const screen = root.nState.screen;
                const cWidth = root.cappedWidth;
                return Math.min(Math.round(cWidth * 0.42), cWidth / screen.width * screen.height);
            }

            color: Colours.tPalette.m3surfaceContainer
            radius: Tokens.rounding.large

            Bg.MusicReactiveBox {
                anchors.fill: parent
                active: Config.background.wallpaperEnabled && DesktopPrefs.wallpaperReact && root.visible
                previewMode: true
                values: Audio.cava.values

                FadeImage {
                    anchors.fill: parent
                    visible: Config.background.wallpaperEnabled && Boolean(Wallpapers.current)
                    source: Wallpapers.current
                    fadeOutAnim: Anim.DefaultEffects
                    fadeInAnim: Anim.SlowEffects
                }
            }

            Loader {
                active: (Config.background.visualiser.enabled || DesktopPrefs.wallpaperReact) && root.visible
                sourceComponent: Item {
                    ServiceRef {
                        service: Audio.cava
                    }

                    ServiceRef {
                        service: Audio.beatTracker
                    }
                }
            }

            Bg.AuroraRibbonLayer {
                anchors.fill: parent
                active: Config.background.visualiser.enabled && root.visible
                visible: Config.background.visualiser.enabled
                previewMode: true
                values: Audio.cava.values
                barPadLeft: 12
                barPadRight: 12
                barPadTop: 8
                barPadBottom: 8
            }

            Item {
                id: clockPreviewSlot

                anchors.fill: parent
                anchors.margins: 16
                visible: Config.background.desktopClock.enabled

                Bg.DesktopClock {
                    id: clockPreview

                    wallpaper: previewCard
                    absX: 0
                    absY: 0
                    previewMode: true
                    previewScaleFactor: 0.34

                    transform: Translate {
                        x: DesktopPrefs.clockOffsetX * 0.25
                        y: DesktopPrefs.clockOffsetY * 0.25
                    }

                    anchors.horizontalCenter: Config.background.desktopClock.position.endsWith("center") ? parent.horizontalCenter : undefined
                    anchors.left: Config.background.desktopClock.position.endsWith("left") ? parent.left : undefined
                    anchors.right: Config.background.desktopClock.position.endsWith("right") ? parent.right : undefined
                    anchors.verticalCenter: Config.background.desktopClock.position.startsWith("middle") ? parent.verticalCenter : undefined
                    anchors.top: Config.background.desktopClock.position.startsWith("top") ? parent.top : undefined
                    anchors.bottom: Config.background.desktopClock.position.startsWith("bottom") ? parent.bottom : undefined
                }
            }

            StyledRect {
                anchors.centerIn: parent
                visible: !Config.background.visualiser.enabled && !Config.background.desktopClock.enabled
                radius: Tokens.rounding.full
                color: Qt.alpha(Colours.tPalette.m3surface, 0.78)
                implicitWidth: offHintRow.implicitWidth + Tokens.padding.large * 2
                implicitHeight: offHintRow.implicitHeight + Tokens.padding.small * 2

                RowLayout {
                    id: offHintRow
                    anchors.centerIn: parent
                    spacing: Tokens.spacing.small

                    MaterialIcon {
                        text: "auto_awesome"
                        color: Colours.palette.m3primary
                    }

                    StyledText {
                        text: Tr.tr("Enable Aurora visualiser or Desktop clock below")
                        font: Tokens.font.label.medium
                    }
                }
            }
        }

        // Preset row
        RowLayout {
            Layout.fillWidth: true
            Layout.bottomMargin: Tokens.spacing.small
            spacing: Tokens.spacing.small

            IconTextButton {
                Layout.fillWidth: true
                icon: "flare"
                text: Tr.tr("Borealis")
                type: IconTextButton.Tonal
                isRound: true
                onClicked: {
                    DesktopPrefs.applyPreset("northern");
                    Toaster.toast(Tr.tr("Aurora & Clock"), Tr.tr("Applied Borealis preset"), "flare", Toast.Success);
                }
            }

            IconTextButton {
                Layout.fillWidth: true
                icon: "article"
                text: Tr.tr("Editorial")
                type: IconTextButton.Tonal
                isRound: true
                onClicked: {
                    DesktopPrefs.applyPreset("editorial");
                    Toaster.toast(Tr.tr("Aurora & Clock"), Tr.tr("Applied Editorial Glass preset"), "article", Toast.Success);
                }
            }

            IconTextButton {
                Layout.fillWidth: true
                icon: "contrast"
                text: Tr.tr("Minimal")
                type: IconTextButton.Tonal
                isRound: true
                onClicked: {
                    DesktopPrefs.applyPreset("minimal");
                    Toaster.toast(Tr.tr("Aurora & Clock"), Tr.tr("Applied Minimalist preset"), "contrast", Toast.Success);
                }
            }

            IconTextButton {
                Layout.fillWidth: true
                icon: "gradient"
                text: Tr.tr("Sunset")
                type: IconTextButton.Tonal
                isRound: true
                onClicked: {
                    DesktopPrefs.applyPreset("cyber");
                    Toaster.toast(Tr.tr("Aurora & Clock"), Tr.tr("Applied Sunset Split preset"), "gradient", Toast.Success);
                }
            }
        }

        // === AURORA VISUALISER ===
        SectionHeader {
            first: true
            text: Tr.tr("Aurora visualiser")
        }

        ToggleRow {
            first: true
            text: Tr.tr("Aurora visualiser overlay")
            subtext: Tr.tr("Render northern lights ribbons & audio spectrum over the desktop")
            checked: Config.background.visualiser.enabled
            onToggled: GlobalConfig.background.visualiser.enabled = checked
        }

        ToggleRow {
            text: Tr.tr("Auto-hide behind windows")
            subtext: Tr.tr("Pause visualiser when tiled windows occupy the workspace")
            disabled: !Config.background.visualiser.enabled
            checked: Config.background.visualiser.autoHide
            onToggled: GlobalConfig.background.visualiser.autoHide = checked
        }

        ToggleRow {
            text: Tr.tr("Ambient drift when silent")
            subtext: Tr.tr("Keep gentle northern lights flowing when audio is paused")
            disabled: !Config.background.visualiser.enabled
            checked: DesktopPrefs.auroraAmbient
            onToggled: DesktopPrefs.setAuroraAmbient(checked)
        }

        ToggleRow {
            text: Tr.tr("Atmospheric blur & glow")
            subtext: Tr.tr("Diffuse aurora ribbons into a soft luminous veil")
            disabled: !Config.background.visualiser.enabled
            checked: Config.background.visualiser.blur
            onToggled: GlobalConfig.background.visualiser.blur = checked
        }

        ToggleRow {
            text: Tr.tr("Mirror symmetry")
            subtext: Tr.tr("Mirror frequency response symmetrically from screen center")
            disabled: !Config.background.visualiser.enabled
            checked: DesktopPrefs.auroraMirror
            onToggled: DesktopPrefs.setAuroraMirror(checked)
        }

        SelectRow {
            label: Tr.tr("Visualiser style")
            subtext: Tr.tr("Choose aurora ribbons, hybrid bars, wave, or spectrum")
            enabled: Config.background.visualiser.enabled
            opacity: enabled ? 1 : 0.5
            menuItems: root.auroraStyleItems
            active: root.auroraStyleItems.find(i => i.value === DesktopPrefs.auroraStyle) ?? root.auroraStyleItems[0]
            onSelected: item => DesktopPrefs.setAuroraStyle(item.value)
        }

        SelectRow {
            label: Tr.tr("Screen zone")
            subtext: Tr.tr("Anchor aurora origin at bottom, top, center horizon, or full")
            enabled: Config.background.visualiser.enabled
            opacity: enabled ? 1 : 0.5
            menuItems: root.auroraPositionItems
            active: root.auroraPositionItems.find(i => i.value === DesktopPrefs.auroraPosition) ?? root.auroraPositionItems[0]
            onSelected: item => DesktopPrefs.setAuroraPosition(item.value)
        }

        SelectRow {
            label: Tr.tr("Colour palette")
            subtext: Tr.tr("Sync with wallpaper Material colours or choose an aurora gradient")
            enabled: Config.background.visualiser.enabled
            opacity: enabled ? 1 : 0.5
            menuItems: root.auroraPaletteItems
            active: root.auroraPaletteItems.find(i => i.value === DesktopPrefs.auroraPalette) ?? root.auroraPaletteItems[0]
            onSelected: item => DesktopPrefs.setAuroraPalette(item.value)
        }

        SliderRow {
            icon: "height"
            label: Tr.tr("Aurora height / coverage")
            valueLabel: `${Math.round(DesktopPrefs.auroraHeight * 100)}%`
            enabled: Config.background.visualiser.enabled && DesktopPrefs.auroraPosition !== "full"
            opacity: enabled ? 1 : 0.5
            value: (DesktopPrefs.auroraHeight - 0.18) / (1.0 - 0.18)
            onMoved: v => DesktopPrefs.setAuroraHeight(0.18 + v * (1.0 - 0.18))
        }

        SliderRow {
            icon: "opacity"
            label: Tr.tr("Glow intensity")
            valueLabel: `${Math.round(DesktopPrefs.auroraIntensity * 100)}%`
            enabled: Config.background.visualiser.enabled
            opacity: enabled ? 1 : 0.5
            value: (DesktopPrefs.auroraIntensity - 0.15) / (1.0 - 0.15)
            onMoved: v => DesktopPrefs.setAuroraIntensity(0.15 + v * (1.0 - 0.15))
        }

        SliderRow {
            icon: "graphic_eq"
            label: Tr.tr("Audio reactivity")
            valueLabel: `${DesktopPrefs.auroraReactivity.toFixed(2)}×`
            enabled: Config.background.visualiser.enabled
            opacity: enabled ? 1 : 0.5
            value: (DesktopPrefs.auroraReactivity - 0.3) / (2.5 - 0.3)
            onMoved: v => DesktopPrefs.setAuroraReactivity(0.3 + v * (2.5 - 0.3))
        }

        SliderRow {
            icon: "speed"
            label: Tr.tr("Flow speed")
            valueLabel: `${DesktopPrefs.auroraSpeed.toFixed(2)}×`
            enabled: Config.background.visualiser.enabled
            opacity: enabled ? 1 : 0.5
            value: (DesktopPrefs.auroraSpeed - 0.2) / (2.5 - 0.2)
            onMoved: v => DesktopPrefs.setAuroraSpeed(0.2 + v * (2.5 - 0.2))
        }

        StepperRow {
            label: Tr.tr("Aurora curtain layers")
            subtext: Tr.tr("Number of overlapping aurora ribbon strata (2 – 5)")
            enabled: Config.background.visualiser.enabled
            opacity: enabled ? 1 : 0.5
            from: 2
            to: 5
            stepSize: 1
            value: DesktopPrefs.auroraLayers
            onMoved: v => DesktopPrefs.setAuroraLayers(v)
        }

        StepperRow {
            label: Tr.tr("Spectrum bars")
            subtext: Tr.tr("Cava frequency bins shared with visualiser bars")
            enabled: Config.background.visualiser.enabled
            opacity: enabled ? 1 : 0.5
            from: 10
            to: 120
            stepSize: 2
            value: GlobalConfig.services.visualiserBars
            onMoved: v => GlobalConfig.services.visualiserBars = v
        }

        SliderRow {
            icon: "rounded_corner"
            label: Tr.tr("Bar corner rounding")
            valueLabel: `${Config.background.visualiser.rounding.toFixed(2)}×`
            enabled: Config.background.visualiser.enabled
            opacity: enabled ? 1 : 0.5
            value: Math.min(1, Config.background.visualiser.rounding / 2.0)
            onMoved: v => GlobalConfig.background.visualiser.rounding = Math.round(v * 200) / 100
        }

        SliderRow {
            last: true
            icon: "space_bar"
            label: Tr.tr("Bar spacing")
            valueLabel: `${Config.background.visualiser.spacing.toFixed(2)}×`
            enabled: Config.background.visualiser.enabled
            opacity: enabled ? 1 : 0.5
            value: Math.min(1, Config.background.visualiser.spacing / 2.5)
            onMoved: v => GlobalConfig.background.visualiser.spacing = Math.round(v * 250) / 100
        }

        // === WALLPAPER MUSIC REACTION ===
        SectionHeader {
            text: Tr.tr("Wallpaper music reaction")
        }

        ToggleRow {
            first: true
            text: Tr.tr("React wallpaper to music")
            subtext: Tr.tr("Pulse, bloom, or drift your desktop wallpaper with audio beats")
            checked: DesktopPrefs.wallpaperReact
            onToggled: DesktopPrefs.setWallpaperReact(checked)
        }

        SelectRow {
            label: Tr.tr("Reaction style")
            subtext: Tr.tr("Choose zoom kick, color bloom, camera drift, or full immersive")
            enabled: DesktopPrefs.wallpaperReact
            opacity: enabled ? 1 : 0.5
            menuItems: root.wallpaperReactModeItems
            active: root.wallpaperReactModeItems.find(i => i.value === DesktopPrefs.wallpaperReactMode) ?? root.wallpaperReactModeItems[0]
            onSelected: item => DesktopPrefs.setWallpaperReactMode(item.value)
        }

        SliderRow {
            icon: "vibration"
            label: Tr.tr("Reaction intensity")
            valueLabel: `${DesktopPrefs.wallpaperReactStrength.toFixed(2)}×`
            enabled: DesktopPrefs.wallpaperReact
            opacity: enabled ? 1 : 0.5
            value: (DesktopPrefs.wallpaperReactStrength - 0.2) / (2.0 - 0.2)
            onMoved: v => DesktopPrefs.setWallpaperReactStrength(0.2 + v * (2.0 - 0.2))
        }

        ToggleRow {
            last: true
            text: Tr.tr("Beat drop punch")
            subtext: Tr.tr("Add extra transient snap on detected audio beats")
            disabled: !DesktopPrefs.wallpaperReact
            checked: DesktopPrefs.wallpaperReactBeat
            onToggled: DesktopPrefs.setWallpaperReactBeat(checked)
        }

        // === DESKTOP CLOCK ===
        SectionHeader {
            text: Tr.tr("Desktop clock")
        }

        ToggleRow {
            first: true
            text: Tr.tr("Desktop clock overlay")
            subtext: Tr.tr("Show a customisable clock widget over your desktop wallpaper")
            checked: Config.background.desktopClock.enabled
            onToggled: GlobalConfig.background.desktopClock.enabled = checked
        }

        ToggleRow {
            text: Tr.tr("Auto-hide behind windows")
            subtext: Tr.tr("Fade out desktop clock when tiled windows are open")
            disabled: !Config.background.desktopClock.enabled
            checked: DesktopPrefs.clockAutoHide
            onToggled: DesktopPrefs.setClockAutoHide(checked)
        }

        SelectRow {
            label: Tr.tr("Clock layout preset")
            subtext: Tr.tr("Choose editorial, stacked, split giant digits, minimal, or compact pill")
            enabled: Config.background.desktopClock.enabled
            opacity: enabled ? 1 : 0.5
            menuItems: root.clockStyleItems
            active: root.clockStyleItems.find(i => i.value === DesktopPrefs.clockStyle) ?? root.clockStyleItems[0]
            onSelected: item => DesktopPrefs.setClockStyle(item.value)
        }

        SelectRow {
            label: Tr.tr("Screen position")
            subtext: Tr.tr("Anchor edge/corner around your active taskbar margin")
            enabled: Config.background.desktopClock.enabled
            opacity: enabled ? 1 : 0.5
            menuItems: root.clockPosItems
            active: root.clockPosItems.find(i => i.value === Config.background.desktopClock.position) ?? root.clockPosItems[8]
            onSelected: item => GlobalConfig.background.desktopClock.position = item.value
        }

        SliderRow {
            icon: "swap_horiz"
            label: Tr.tr("Horizontal nudge")
            valueLabel: `${DesktopPrefs.clockOffsetX} px`
            enabled: Config.background.desktopClock.enabled
            opacity: enabled ? 1 : 0.5
            value: (DesktopPrefs.clockOffsetX + 320) / 640
            onMoved: v => DesktopPrefs.setClockOffsetX(-320 + v * 640)
        }

        SliderRow {
            icon: "swap_vert"
            label: Tr.tr("Vertical nudge")
            valueLabel: `${DesktopPrefs.clockOffsetY} px`
            enabled: Config.background.desktopClock.enabled
            opacity: enabled ? 1 : 0.5
            value: (DesktopPrefs.clockOffsetY + 320) / 640
            onMoved: v => DesktopPrefs.setClockOffsetY(-320 + v * 640)
        }

        SelectRow {
            label: Tr.tr("Time format")
            enabled: Config.background.desktopClock.enabled
            opacity: enabled ? 1 : 0.5
            menuItems: root.clockFormatItems
            active: root.clockFormatItems.find(i => i.value === DesktopPrefs.clockFormat) ?? root.clockFormatItems[0]
            onSelected: item => DesktopPrefs.setClockFormat(item.value)
        }

        ToggleRow {
            text: Tr.tr("Show seconds")
            disabled: !Config.background.desktopClock.enabled
            checked: DesktopPrefs.clockShowSeconds
            onToggled: DesktopPrefs.setClockShowSeconds(checked)
        }

        ToggleRow {
            text: Tr.tr("Show date")
            disabled: !Config.background.desktopClock.enabled
            checked: DesktopPrefs.clockShowDate
            onToggled: DesktopPrefs.setClockShowDate(checked)
        }

        SelectRow {
            label: Tr.tr("Date format")
            enabled: Config.background.desktopClock.enabled && DesktopPrefs.clockShowDate
            opacity: enabled ? 1 : 0.5
            menuItems: root.dateFormatItems
            active: root.dateFormatItems.find(i => i.value === DesktopPrefs.clockDateFormat) ?? root.dateFormatItems[0]
            onSelected: item => DesktopPrefs.setClockDateFormat(item.value)
        }

        ToggleRow {
            text: Tr.tr("Show live weather")
            subtext: Tr.tr("Include weather icon and temperature on the desktop clock")
            disabled: !Config.background.desktopClock.enabled
            checked: DesktopPrefs.clockShowWeather
            onToggled: DesktopPrefs.setClockShowWeather(checked)
        }

        ToggleRow {
            text: Tr.tr("Show greeting or custom caption")
            disabled: !Config.background.desktopClock.enabled
            checked: DesktopPrefs.clockShowGreeting
            onToggled: DesktopPrefs.setClockShowGreeting(checked)
        }

        TextFieldRow {
            label: Tr.tr("Custom caption text")
            subtext: Tr.tr("Leave blank for automatic time-of-day greeting")
            placeholderText: Tr.tr("Automatic greeting")
            enabled: Config.background.desktopClock.enabled && DesktopPrefs.clockShowGreeting
            opacity: enabled ? 1 : 0.5
            value: DesktopPrefs.clockCustomLabel
            onEditingFinished: val => DesktopPrefs.setClockCustomLabel(val)
        }

        SelectRow {
            label: Tr.tr("Clock typeface")
            enabled: Config.background.desktopClock.enabled
            opacity: enabled ? 1 : 0.5
            menuItems: root.clockFontItems
            active: root.clockFontItems.find(i => i.value === DesktopPrefs.clockFont) ?? root.clockFontItems[0]
            onSelected: item => DesktopPrefs.setClockFont(item.value)
        }

        SelectRow {
            label: Tr.tr("Font weight")
            enabled: Config.background.desktopClock.enabled
            opacity: enabled ? 1 : 0.5
            menuItems: root.clockWeightItems
            active: root.clockWeightItems.find(i => i.value === DesktopPrefs.clockWeight) ?? root.clockWeightItems[4]
            onSelected: item => DesktopPrefs.setClockWeight(item.value)
        }

        SliderRow {
            icon: "photo_size_select_small"
            label: Tr.tr("Clock scale")
            valueLabel: `${Config.background.desktopClock.scale.toFixed(2)}×`
            enabled: Config.background.desktopClock.enabled
            opacity: enabled ? 1 : 0.5
            value: (Config.background.desktopClock.scale - 0.5) / (2.2 - 0.5)
            onMoved: v => GlobalConfig.background.desktopClock.scale = Math.round((0.5 + v * (2.2 - 0.5)) * 100) / 100
        }

        SliderRow {
            icon: "format_letter_spacing"
            label: Tr.tr("Letter spacing")
            valueLabel: `${DesktopPrefs.clockLetterSpacing.toFixed(1)} px`
            enabled: Config.background.desktopClock.enabled
            opacity: enabled ? 1 : 0.5
            value: (DesktopPrefs.clockLetterSpacing + 2) / 14
            onMoved: v => DesktopPrefs.setClockLetterSpacing(-2 + v * 14)
        }

        SliderRow {
            icon: "opacity"
            label: Tr.tr("Widget opacity")
            valueLabel: `${Math.round(DesktopPrefs.clockOpacity * 100)}%`
            enabled: Config.background.desktopClock.enabled
            opacity: enabled ? 1 : 0.5
            value: (DesktopPrefs.clockOpacity - 0.2) / 0.8
            onMoved: v => DesktopPrefs.setClockOpacity(0.2 + v * 0.8)
        }

        SelectRow {
            label: Tr.tr("Colour style")
            enabled: Config.background.desktopClock.enabled
            opacity: enabled ? 1 : 0.5
            menuOnTop: true
            menuItems: root.clockColorItems
            active: root.clockColorItems.find(i => i.value === DesktopPrefs.clockColorMode) ?? root.clockColorItems[0]
            onSelected: item => DesktopPrefs.setClockColorMode(item.value)
        }

        ToggleRow {
            text: Tr.tr("Invert theme colours")
            disabled: !Config.background.desktopClock.enabled || DesktopPrefs.clockColorMode !== "theme"
            checked: Config.background.desktopClock.invertColors
            onToggled: GlobalConfig.background.desktopClock.invertColors = checked
        }

        ToggleRow {
            text: Tr.tr("Backdrop glass card")
            disabled: !Config.background.desktopClock.enabled || DesktopPrefs.clockStyle === "minimal"
            checked: Config.background.desktopClock.background.enabled
            onToggled: GlobalConfig.background.desktopClock.background.enabled = checked
        }

        ToggleRow {
            text: Tr.tr("Frosted wallpaper blur")
            subtext: Tr.tr("Blur wallpaper & aurora ribbons behind the clock card")
            disabled: !Config.background.desktopClock.enabled || !Config.background.desktopClock.background.enabled || DesktopPrefs.clockStyle === "minimal"
            checked: Config.background.desktopClock.background.blur
            onToggled: GlobalConfig.background.desktopClock.background.blur = checked
        }

        SliderRow {
            icon: "contrast"
            label: Tr.tr("Card opacity")
            valueLabel: `${Math.round(Config.background.desktopClock.background.opacity * 100)}%`
            enabled: Config.background.desktopClock.enabled && Config.background.desktopClock.background.enabled && DesktopPrefs.clockStyle !== "minimal"
            opacity: enabled ? 1 : 0.5
            value: Config.background.desktopClock.background.opacity
            onMoved: v => GlobalConfig.background.desktopClock.background.opacity = Math.round(v * 100) / 100
        }

        SliderRow {
            icon: "rounded_corner"
            label: Tr.tr("Card corner rounding")
            valueLabel: `${DesktopPrefs.clockRadius} px`
            enabled: Config.background.desktopClock.enabled && Config.background.desktopClock.background.enabled && DesktopPrefs.clockStyle !== "minimal"
            opacity: enabled ? 1 : 0.5
            value: DesktopPrefs.clockRadius / 48
            onMoved: v => DesktopPrefs.setClockRadius(v * 48)
        }

        ToggleRow {
            text: Tr.tr("Card accent border")
            disabled: !Config.background.desktopClock.enabled || !Config.background.desktopClock.background.enabled || DesktopPrefs.clockStyle === "minimal"
            checked: DesktopPrefs.clockShowBorder
            onToggled: DesktopPrefs.setClockShowBorder(checked)
        }

        ToggleRow {
            text: Tr.tr("Drop shadow")
            disabled: !Config.background.desktopClock.enabled
            checked: Config.background.desktopClock.shadow.enabled
            onToggled: GlobalConfig.background.desktopClock.shadow.enabled = checked
        }

        SliderRow {
            icon: "blur_on"
            label: Tr.tr("Shadow opacity")
            valueLabel: `${Math.round(Config.background.desktopClock.shadow.opacity * 100)}%`
            enabled: Config.background.desktopClock.enabled && Config.background.desktopClock.shadow.enabled
            opacity: enabled ? 1 : 0.5
            value: Config.background.desktopClock.shadow.opacity
            onMoved: v => GlobalConfig.background.desktopClock.shadow.opacity = Math.round(v * 100) / 100
        }

        SliderRow {
            last: true
            icon: "deblur"
            label: Tr.tr("Shadow softness")
            valueLabel: `${Math.round(Config.background.desktopClock.shadow.blur * 100)}%`
            enabled: Config.background.desktopClock.enabled && Config.background.desktopClock.shadow.enabled
            opacity: enabled ? 1 : 0.5
            value: Config.background.desktopClock.shadow.blur
            onMoved: v => GlobalConfig.background.desktopClock.shadow.blur = Math.round(v * 100) / 100
        }

        // === RESET ===
        SectionHeader {
            text: Tr.tr("Defaults")
        }

        RowButton {
            first: true
            last: true
            icon: "restart_alt"
            text: Tr.tr("Reset Aurora & Clock settings")
            subtext: Tr.tr("Restore default visualiser curves, typography, and placement")
            onClicked: {
                DesktopPrefs.resetDefaults();
                Toaster.toast(Tr.tr("Aurora & Clock"), Tr.tr("Restored default overlay settings"), "restart_alt", Toast.Success);
            }
        }
    }
}
