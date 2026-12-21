pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Caelestia.Config
import qs.components
import qs.components.containers
import qs.services

Variants {
    model: Screens.screens.filter(s => GlobalConfig.forScreen(s.name).background.enabled)

    StyledWindow {
        id: win

        required property ShellScreen modelData

        readonly property var barComp: ShellState.componentsFor(win.modelData)?.bar
        readonly property real barZone: barComp?.exclusiveZone ?? Config.border.thickness
        readonly property bool noTiledWindows: Hypr.monitorFor(win.modelData)?.activeWorkspace?.toplevels?.values.every(t => t.lastIpcObject?.floating) ?? true
        readonly property bool clockHiddenByWindows: DesktopPrefs.clockAutoHide && !noTiledWindows

        screen: modelData
        name: "background"
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: contentItem.Config.background.wallpaperEnabled ? WlrLayer.Background : WlrLayer.Bottom
        color: contentItem.Config.background.wallpaperEnabled ? "black" : "transparent"
        surfaceFormat.opaque: false

        anchors.top: true
        anchors.bottom: true
        anchors.left: true
        anchors.right: true

        ShellState.ComponentRef {
            screen: win.screen
            slot: "background"
            component: win
        }

        Item {
            id: behindClock

            anchors.fill: parent

            MusicReactiveBox {
                id: reactBox

                anchors.fill: parent
                active: Config.background.wallpaperEnabled && DesktopPrefs.wallpaperReact && (!Config.background.visualiser.autoHide || win.noTiledWindows)

                Loader {
                    id: wallpaper

                    asynchronous: true

                    anchors.fill: parent
                    active: Config.background.wallpaperEnabled

                    sourceComponent: Wallpaper {}
                }
            }

            Visualiser {
                anchors.fill: parent
                screen: win.modelData
                wallpaper: reactBox
            }
        }

        Loader {
            id: clockLoader

            asynchronous: true
            active: Config.background.desktopClock.enabled
            opacity: win.clockHiddenByWindows ? 0 : 1
            visible: opacity > 0

            Behavior on opacity {
                Anim {
                    type: Anim.DefaultEffects
                }
            }

            anchors.leftMargin: Tokens.padding.extraLargeIncreased + (BarPrefs.position === "left" ? win.barZone : Config.border.thickness)
            anchors.rightMargin: Tokens.padding.extraLargeIncreased + (BarPrefs.position === "right" ? win.barZone : Config.border.thickness)
            anchors.topMargin: Tokens.padding.extraLargeIncreased + (BarPrefs.position === "top" ? win.barZone : Config.border.thickness)
            anchors.bottomMargin: Tokens.padding.extraLargeIncreased + (BarPrefs.position === "bottom" ? win.barZone : Config.border.thickness)

            transform: Translate {
                x: DesktopPrefs.clockOffsetX
                y: DesktopPrefs.clockOffsetY
            }

            state: Config.background.desktopClock.position
            states: [
                State {
                    name: "top-left"

                    AnchorChanges {
                        target: clockLoader
                        anchors.top: parent.top
                        anchors.left: parent.left
                    }
                },
                State {
                    name: "top-center"

                    AnchorChanges {
                        target: clockLoader
                        anchors.top: parent.top
                        anchors.horizontalCenter: parent.horizontalCenter
                    }
                },
                State {
                    name: "top-right"

                    AnchorChanges {
                        target: clockLoader
                        anchors.top: parent.top
                        anchors.right: parent.right
                    }
                },
                State {
                    name: "middle-left"

                    AnchorChanges {
                        target: clockLoader
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                    }
                },
                State {
                    name: "middle-center"

                    AnchorChanges {
                        target: clockLoader
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.horizontalCenter: parent.horizontalCenter
                    }
                },
                State {
                    name: "middle-right"

                    AnchorChanges {
                        target: clockLoader
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.right: parent.right
                    }
                },
                State {
                    name: "bottom-left"

                    AnchorChanges {
                        target: clockLoader
                        anchors.bottom: parent.bottom
                        anchors.left: parent.left
                    }
                },
                State {
                    name: "bottom-center"

                    AnchorChanges {
                        target: clockLoader
                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                    }
                },
                State {
                    name: "bottom-right"

                    AnchorChanges {
                        target: clockLoader
                        anchors.bottom: parent.bottom
                        anchors.right: parent.right
                    }
                }
            ]

            transitions: Transition {
                AnchorAnim {}
            }

            sourceComponent: DesktopClock {
                wallpaper: behindClock
                absX: clockLoader.x + DesktopPrefs.clockOffsetX
                absY: clockLoader.y + DesktopPrefs.clockOffsetY
            }
        }
    }
}
