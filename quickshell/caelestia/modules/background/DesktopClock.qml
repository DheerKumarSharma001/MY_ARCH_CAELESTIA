pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.services

Item {
    id: root

    required property Item wallpaper
    required property real absX
    required property real absY
    property bool previewMode: false
    property real previewScaleFactor: 1.0

    property real clockScale: Config.background.desktopClock.scale * previewScaleFactor
    readonly property string style: DesktopPrefs.clockStyle
    readonly property bool bgEnabled: Config.background.desktopClock.background.enabled && style !== "minimal"
    readonly property bool blurEnabled: bgEnabled && Config.background.desktopClock.background.blur && !GameMode.enabled && !previewMode
    readonly property bool invertColors: Config.background.desktopClock.invertColors
    readonly property bool useLightSet: Colours.light ? !invertColors : invertColors

    readonly property bool is12h: DesktopPrefs.clockFormat === "12h" ? true : DesktopPrefs.clockFormat === "24h" ? false : Units.twelveHourClock
    readonly property string hourText: is12h ? String(Time.hours % 12 === 0 ? 12 : Time.hours % 12).padStart(2, "0") : Time.format("HH")
    readonly property string minText: Time.format("mm")
    readonly property string secText: Time.format("ss")
    readonly property string amPmText: is12h ? Time.format("AP") : ""
    readonly property string fontFamily: DesktopPrefs.clockFont || Tokens.font.clock.family
    readonly property int fontWeight: DesktopPrefs.clockWeight
    readonly property real letterGap: DesktopPrefs.clockLetterSpacing * previewScaleFactor

    readonly property string greetingText: {
        if (DesktopPrefs.clockCustomLabel.trim().length > 0)
            return DesktopPrefs.clockCustomLabel.trim();
        const h = Time.hours;
        if (h < 5)
            return Tr.tr("Late night");
        if (h < 12)
            return Tr.tr("Good morning");
        if (h < 17)
            return Tr.tr("Good afternoon");
        if (h < 21)
            return Tr.tr("Good evening");
        return Tr.tr("Good night");
    }

    readonly property string singleDateText: {
        switch (DesktopPrefs.clockDateFormat) {
        case "numeric":
            return Time.format("yyyy-MM-dd");
        case "short":
            return Time.format("ddd, MMM d");
        case "full":
        case "editorial":
        default:
            return Time.format("dddd, MMMM d");
        }
    }

    readonly property color safePrimary: {
        switch (DesktopPrefs.clockColorMode) {
        case "aurora":
            return Qt.color(DesktopPrefs.auroraColors[0] ?? "#2de2a6");
        case "white":
            return "#ffffff";
        case "charcoal":
            return "#18181b";
        case "primary":
            return Colours.palette.m3primary;
        case "inverted":
            return Colours.palette.m3onPrimaryContainer;
        case "theme":
        default:
            return useLightSet ? Colours.palette.m3primaryContainer : Colours.palette.m3primary;
        }
    }

    readonly property color safeSecondary: {
        switch (DesktopPrefs.clockColorMode) {
        case "aurora":
            return Qt.color(DesktopPrefs.auroraColors[1] ?? "#38bdf8");
        case "white":
            return Qt.alpha("#ffffff", 0.86);
        case "charcoal":
            return Qt.alpha("#27272a", 0.85);
        case "primary":
            return Colours.palette.m3onSurface;
        case "inverted":
            return Colours.palette.m3onSecondaryContainer;
        case "theme":
        default:
            return useLightSet ? Colours.palette.m3secondaryContainer : Colours.palette.m3secondary;
        }
    }

    readonly property color safeTertiary: {
        switch (DesktopPrefs.clockColorMode) {
        case "aurora":
            return Qt.color(DesktopPrefs.auroraColors[2] ?? "#a855f7");
        case "white":
            return Qt.alpha("#ffffff", 0.72);
        case "charcoal":
            return Qt.alpha("#3f3f46", 0.75);
        case "primary":
            return Colours.palette.m3primary;
        case "inverted":
            return Colours.palette.m3tertiary;
        case "theme":
        default:
            return useLightSet ? Colours.palette.m3tertiaryContainer : Colours.palette.m3tertiary;
        }
    }

    readonly property real padH: (style === "compact" ? Tokens.padding.large * 2.2 : Tokens.padding.large * 3.4) * root.clockScale
    readonly property real padV: (style === "compact" ? Tokens.padding.medium * 1.4 : Tokens.padding.extraLargeIncreased) * root.clockScale

    opacity: DesktopPrefs.clockOpacity
    implicitWidth: (styleLoader.item?.implicitWidth ?? 120) + (bgEnabled || style === "minimal" ? padH : 0)
    implicitHeight: (styleLoader.item?.implicitHeight ?? 60) + (bgEnabled || style === "minimal" ? padV : 0)

    Item {
        id: clockContainer

        anchors.fill: parent

        layer.enabled: Config.background.desktopClock.shadow.enabled && !root.previewMode
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Colours.palette.m3shadow
            shadowOpacity: Config.background.desktopClock.shadow.opacity
            shadowBlur: Config.background.desktopClock.shadow.blur
        }

        Loader {
            asynchronous: true
            anchors.fill: parent
            active: root.blurEnabled

            sourceComponent: MultiEffect {
                source: ShaderEffectSource {
                    sourceItem: root.wallpaper
                    sourceRect: Qt.rect(root.absX, root.absY, root.width, root.height)
                }
                maskSource: backgroundPlate
                maskEnabled: true
                blurEnabled: true
                blur: 1
                blurMax: 32
                autoPaddingEnabled: false
            }
        }

        StyledRect {
            id: backgroundPlate

            visible: root.bgEnabled
            anchors.fill: parent
            radius: Math.min(height / 2, DesktopPrefs.clockRadius * root.clockScale)
            opacity: Config.background.desktopClock.background.opacity
            color: DesktopPrefs.clockColorMode === "charcoal" ? Qt.rgba(1, 1, 1, 0.72) : Colours.palette.m3surface
            border.width: DesktopPrefs.clockShowBorder ? Math.max(1, Math.round(root.clockScale)) : 0
            border.color: Qt.alpha(root.safePrimary, 0.25)

            layer.enabled: root.blurEnabled
        }

        Loader {
            id: styleLoader

            anchors.centerIn: parent
            sourceComponent: {
                switch (root.style) {
                case "stacked":
                    return stackedComp;
                case "split":
                    return splitComp;
                case "compact":
                    return compactComp;
                case "minimal":
                    return minimalComp;
                case "modern":
                default:
                    return modernComp;
                }
            }
        }
    }

    Behavior on clockScale {
        Anim {}
    }

    Behavior on implicitWidth {
        Anim {
            type: Anim.StandardSmall
        }
    }

    Behavior on implicitHeight {
        Anim {
            type: Anim.StandardSmall
        }
    }

    Component {
        id: metaChipsComp

        RowLayout {
            visible: DesktopPrefs.clockShowWeather || DesktopPrefs.clockShowGreeting
            spacing: Tokens.spacing.medium * root.clockScale

            RowLayout {
                visible: DesktopPrefs.clockShowWeather
                spacing: Tokens.spacing.extraSmall * root.clockScale

                MaterialIcon {
                    text: Weather.icon
                    color: root.safeTertiary
                    fontStyle: Tokens.font.icon.builders.small.scale(Math.max(0.5, root.clockScale)).build()
                }

                ClockText {
                    owner: root
                    text: Weather.temp
                    basePt: 11
                    extraWeight: Font.Medium
                    extraSpacing: 0.4
                    color: root.safeSecondary
                }
            }

            ClockText {
                owner: root
                visible: DesktopPrefs.clockShowGreeting && root.greetingText.length > 0
                text: root.greetingText
                basePt: 11
                extraWeight: Font.Medium
                extraSpacing: 0.5
                color: root.safeTertiary
            }
        }
    }

    // 1. Modern Editorial (upgraded Caelestia classic)
    Component {
        id: modernComp

        ColumnLayout {
            spacing: Tokens.spacing.small * root.clockScale

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: Tokens.spacing.large * root.clockScale

                RowLayout {
                    spacing: Tokens.spacing.small * root.clockScale

                    ClockText {
                        owner: root
                        text: root.hourText
                        basePt: Tokens.font.headline.medium.pointSize * 2.8
                        color: root.safePrimary
                    }

                    ClockText {
                        owner: root
                        text: ":"
                        basePt: Tokens.font.headline.medium.pointSize * 2.6
                        extraWeight: Font.Normal
                        color: root.safeTertiary
                        opacity: 0.8
                        Layout.topMargin: -Tokens.padding.medium * root.clockScale
                    }

                    ClockText {
                        owner: root
                        text: root.minText
                        basePt: Tokens.font.headline.medium.pointSize * 2.8
                        color: root.safeSecondary
                    }

                    ClockText {
                        owner: root
                        visible: DesktopPrefs.clockShowSeconds
                        text: `:${root.secText}`
                        basePt: Tokens.font.headline.medium.pointSize * 1.35
                        extraWeight: Font.Medium
                        color: root.safeTertiary
                        Layout.alignment: Qt.AlignBottom
                        Layout.bottomMargin: Tokens.padding.small * root.clockScale
                    }

                    ClockText {
                        owner: root
                        visible: root.is12h
                        text: root.amPmText
                        basePt: Tokens.font.title.medium.pointSize * 0.9
                        extraWeight: Font.DemiBold
                        extraSpacing: 1
                        color: root.safeSecondary
                        Layout.alignment: Qt.AlignTop
                        Layout.topMargin: Tokens.padding.small * root.clockScale
                    }
                }

                StyledRect {
                    visible: DesktopPrefs.clockShowDate
                    Layout.fillHeight: true
                    Layout.preferredWidth: Math.max(2, 4 * root.clockScale)
                    Layout.topMargin: Tokens.spacing.medium * root.clockScale
                    Layout.bottomMargin: Tokens.spacing.medium * root.clockScale
                    radius: Tokens.rounding.full
                    color: root.safePrimary
                    opacity: 0.78
                }

                Loader {
                    active: DesktopPrefs.clockShowDate
                    visible: active
                    sourceComponent: DesktopPrefs.clockDateFormat === "editorial" ? editorialDateComp : lineDateComp
                }
            }

            Loader {
                Layout.alignment: Qt.AlignHCenter
                active: DesktopPrefs.clockShowWeather || DesktopPrefs.clockShowGreeting
                visible: active
                sourceComponent: metaChipsComp
            }
        }
    }

    Component {
        id: editorialDateComp

        ColumnLayout {
            spacing: 0

            ClockText {
                owner: root
                text: Time.format("MMMM").toUpperCase()
                basePt: Tokens.font.title.medium.pointSize * 0.95
                extraWeight: Font.Bold
                extraSpacing: 3
                color: root.safeSecondary
            }

            ClockText {
                owner: root
                text: Time.format("dd")
                basePt: Tokens.font.headline.medium.pointSize
                extraWeight: Font.Medium
                extraSpacing: 1.5
                color: root.safePrimary
            }

            ClockText {
                owner: root
                text: Time.format("dddd")
                basePt: Tokens.font.body.large.pointSize
                extraWeight: Font.Normal
                extraSpacing: 1.5
                color: root.safeSecondary
            }
        }
    }

    Component {
        id: lineDateComp

        ClockText {
            owner: root
            text: root.singleDateText
            basePt: Tokens.font.title.medium.pointSize
            extraWeight: Font.Medium
            extraSpacing: 1.2
            color: root.safeSecondary
        }
    }

    // 2. Stacked Centered Display
    Component {
        id: stackedComp

        ColumnLayout {
            spacing: Tokens.spacing.extraSmall * root.clockScale

            Loader {
                Layout.alignment: Qt.AlignHCenter
                active: DesktopPrefs.clockShowGreeting && root.greetingText.length > 0
                visible: active
                sourceComponent: ClockText {
                    owner: root
                    text: root.greetingText.toUpperCase()
                    basePt: 11
                    extraWeight: Font.DemiBold
                    extraSpacing: 3.2
                    color: root.safeTertiary
                }
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: Tokens.spacing.extraSmall * root.clockScale

                ClockText {
                    owner: root
                    text: `${root.hourText}:${root.minText}`
                    basePt: 54
                    color: root.safePrimary
                }

                ClockText {
                    owner: root
                    visible: DesktopPrefs.clockShowSeconds
                    text: `:${root.secText}`
                    basePt: 22
                    extraWeight: Font.Medium
                    color: root.safeSecondary
                    Layout.alignment: Qt.AlignBottom
                    Layout.bottomMargin: 8 * root.clockScale
                }

                ClockText {
                    owner: root
                    visible: root.is12h
                    text: root.amPmText
                    basePt: 14
                    extraWeight: Font.Bold
                    extraSpacing: 1.5
                    color: root.safeTertiary
                    Layout.alignment: Qt.AlignTop
                    Layout.topMargin: 10 * root.clockScale
                }
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: Tokens.spacing.medium * root.clockScale
                visible: DesktopPrefs.clockShowDate || DesktopPrefs.clockShowWeather

                ClockText {
                    owner: root
                    visible: DesktopPrefs.clockShowDate
                    text: root.singleDateText
                    basePt: 13
                    extraWeight: Font.Medium
                    extraSpacing: 1.2
                    color: root.safeSecondary
                }

                RowLayout {
                    visible: DesktopPrefs.clockShowWeather
                    spacing: 4 * root.clockScale

                    MaterialIcon {
                        text: Weather.icon
                        color: root.safeTertiary
                        fontStyle: Tokens.font.icon.builders.small.scale(Math.max(0.5, root.clockScale)).build()
                    }

                    ClockText {
                        owner: root
                        text: Weather.temp
                        basePt: 12
                        extraWeight: Font.Medium
                        extraSpacing: 0.5
                        color: root.safeSecondary
                    }
                }
            }
        }
    }

    // 3. Split Vertical Giant Hours / Minutes
    Component {
        id: splitComp

        RowLayout {
            spacing: Tokens.spacing.large * root.clockScale

            ColumnLayout {
                spacing: -14 * root.clockScale

                ClockText {
                    owner: root
                    text: root.hourText
                    basePt: 52
                    extraWeight: Font.Bold
                    extraSpacing: 1
                    color: root.safePrimary
                }

                ClockText {
                    owner: root
                    text: root.minText
                    basePt: 52
                    extraWeight: Font.Light
                    extraSpacing: 1
                    color: root.safeSecondary
                }
            }

            ColumnLayout {
                Layout.alignment: Qt.AlignVCenter
                spacing: Tokens.spacing.extraSmall * root.clockScale

                ClockText {
                    owner: root
                    visible: DesktopPrefs.clockShowSeconds || root.is12h
                    text: (DesktopPrefs.clockShowSeconds ? `${root.secText}s` : "") + (DesktopPrefs.clockShowSeconds && root.is12h ? " · " : "") + root.amPmText
                    basePt: 12
                    extraWeight: Font.DemiBold
                    extraSpacing: 1.8
                    color: root.safeTertiary
                }

                ClockText {
                    owner: root
                    visible: DesktopPrefs.clockShowDate
                    text: Time.format("ddd").toUpperCase()
                    basePt: 13
                    extraWeight: Font.Bold
                    extraSpacing: 2.5
                    color: root.safePrimary
                }

                ClockText {
                    owner: root
                    visible: DesktopPrefs.clockShowDate
                    text: Time.format("MMM dd")
                    basePt: 14
                    extraWeight: Font.Medium
                    extraSpacing: 1
                    color: root.safeSecondary
                }

                RowLayout {
                    visible: DesktopPrefs.clockShowWeather
                    spacing: 4 * root.clockScale

                    MaterialIcon {
                        text: Weather.icon
                        color: root.safeTertiary
                        fontStyle: Tokens.font.icon.builders.small.scale(Math.max(0.5, root.clockScale)).build()
                    }

                    ClockText {
                        owner: root
                        text: Weather.temp
                        basePt: 11
                        extraWeight: Font.Medium
                        extraSpacing: 0.4
                        color: root.safeSecondary
                    }
                }
            }
        }
    }

    // 4. Minimal Typographic
    Component {
        id: minimalComp

        ColumnLayout {
            spacing: 2 * root.clockScale

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: Tokens.spacing.small * root.clockScale

                ClockText {
                    owner: root
                    text: DesktopPrefs.clockShowSeconds ? `${root.hourText}:${root.minText}:${root.secText}` : `${root.hourText}:${root.minText}`
                    basePt: 46
                    extraWeight: Font.Light
                    extraSpacing: 2
                    color: root.safePrimary
                }

                ClockText {
                    owner: root
                    visible: root.is12h
                    text: root.amPmText
                    basePt: 13
                    extraWeight: Font.Normal
                    extraSpacing: 1.5
                    color: root.safeSecondary
                }
            }

            ClockText {
                owner: root
                visible: DesktopPrefs.clockShowDate
                Layout.alignment: Qt.AlignHCenter
                text: root.singleDateText
                basePt: 12
                extraWeight: Font.Normal
                extraSpacing: 1.8
                color: root.safeSecondary
            }

            Loader {
                Layout.alignment: Qt.AlignHCenter
                active: DesktopPrefs.clockShowWeather || DesktopPrefs.clockShowGreeting
                visible: active
                sourceComponent: metaChipsComp
            }
        }
    }

    // 5. Compact Pill
    Component {
        id: compactComp

        RowLayout {
            spacing: Tokens.spacing.medium * root.clockScale

            ClockText {
                owner: root
                text: DesktopPrefs.clockShowSeconds ? `${root.hourText}:${root.minText}:${root.secText}` : `${root.hourText}:${root.minText}`
                basePt: 22
                extraWeight: Font.Bold
                extraSpacing: 0.5
                color: root.safePrimary
            }

            ClockText {
                owner: root
                visible: root.is12h
                text: root.amPmText
                basePt: 10
                extraWeight: Font.DemiBold
                extraSpacing: 1
                color: root.safeTertiary
            }

            StyledRect {
                visible: DesktopPrefs.clockShowDate || DesktopPrefs.clockShowWeather
                Layout.preferredWidth: Math.max(1, 2 * root.clockScale)
                Layout.preferredHeight: 18 * root.clockScale
                radius: Tokens.rounding.full
                color: root.safeSecondary
                opacity: 0.4
            }

            ClockText {
                owner: root
                visible: DesktopPrefs.clockShowDate
                text: root.singleDateText
                basePt: 11
                extraWeight: Font.Medium
                extraSpacing: 0.6
                color: root.safeSecondary
            }

            RowLayout {
                visible: DesktopPrefs.clockShowWeather
                spacing: 4 * root.clockScale

                MaterialIcon {
                    text: Weather.icon
                    color: root.safeTertiary
                    fontStyle: Tokens.font.icon.builders.small.scale(Math.max(0.5, root.clockScale)).build()
                }

                ClockText {
                    owner: root
                    text: Weather.temp
                    basePt: 11
                    extraWeight: Font.Medium
                    extraSpacing: 0.4
                    color: root.safeSecondary
                }
            }
        }
    }
}
