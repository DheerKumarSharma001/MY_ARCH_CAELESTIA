pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Caelestia.Config
import Caelestia.Services
import qs.components
import qs.services

Item {
    id: root

    required property ShellScreen screen
    required property Item wallpaper

    readonly property var barComp: ShellState.componentsFor(root.screen)?.bar
    readonly property real barZone: barComp?.exclusiveZone ?? Config.border.thickness
    readonly property real barPad: Tokens.spacing.small * Config.background.visualiser.spacing
    readonly property bool shouldBeActive: Config.background.visualiser.enabled && (!Config.background.visualiser.autoHide || (Hypr.monitorFor(screen)?.activeWorkspace?.toplevels?.values.every(t => t.lastIpcObject?.floating) ?? true))
    property real offset: shouldBeActive ? 0 : screen.height * 0.2

    opacity: shouldBeActive ? 1 : 0
    visible: opacity > 0

    Loader {
        asynchronous: true
        anchors.fill: parent
        active: root.opacity > 0 && Config.background.visualiser.blur && DesktopPrefs.auroraStyle === "bars"

        sourceComponent: MultiEffect {
            source: root.wallpaper
            maskSource: wrapper
            maskEnabled: true
            blurEnabled: true
            blur: 1
            blurMax: 32
            autoPaddingEnabled: false
        }
    }

    Item {
        id: wrapper

        anchors.fill: parent
        layer.enabled: DesktopPrefs.auroraStyle === "bars" && Config.background.visualiser.blur

        Loader {
            asynchronous: true
            anchors.fill: parent
            anchors.topMargin: root.offset
            anchors.bottomMargin: -root.offset

            active: root.opacity > 0

            sourceComponent: Item {
                ServiceRef {
                    service: Audio.cava
                }

                AuroraRibbonLayer {
                    anchors.fill: parent
                    active: root.opacity > 0
                    values: Audio.cava.values
                    barPadLeft: (BarPrefs.position === "left" ? root.barZone : Config.border.thickness) + root.barPad
                    barPadRight: (BarPrefs.position === "right" ? root.barZone : Config.border.thickness) + (BarPrefs.position === "right" ? root.barPad : 0)
                    barPadTop: (BarPrefs.position === "top" ? root.barZone : Config.border.thickness) + (BarPrefs.position === "top" ? root.barPad : 0)
                    barPadBottom: (BarPrefs.position === "bottom" ? root.barZone : Config.border.thickness) + (BarPrefs.position === "bottom" ? root.barPad : 0)
                }
            }
        }
    }

    Behavior on offset {
        Anim {}
    }

    Behavior on opacity {
        Anim {
            type: Anim.DefaultEffects
        }
    }
}
