pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Caelestia.Config
import qs.components
import qs.services

StyledRect {
    id: root

    property bool horizontal: false
    readonly property alias layout: layout
    readonly property alias items: items
    readonly property alias expandIcon: expandIcon

    readonly property int padding: Config.bar.tray.background ? Math.max(4, Math.round(BarPrefs.barSize * 0.22)) : Math.max(2, Math.round(BarPrefs.barSize * 0.1))
    readonly property int spacing: Config.bar.tray.background ? Math.max(4, Math.round(BarPrefs.barSize * 0.2)) : Tokens.spacing.extraSmall

    property bool expanded

    readonly property real nonAnimSize: {
        const layoutMain = horizontal ? layout.implicitWidth : layout.implicitHeight;
        const expandMain = horizontal ? expandIcon.implicitWidth : expandIcon.implicitHeight;
        const crossSize = BarPrefs.barSize;
        if (!Config.bar.tray.compact)
            return items.count > 0 ? layoutMain + padding * 2 : 0;
        if (items.count === 0)
            return 0;
        const pad = (Config.bar.tray.background ? Tokens.padding.extraSmall : 0) + padding;
        if (expanded)
            return expandMain + layoutMain + spacing + pad;
        return Math.max(Config.bar.tray.background ? crossSize : 0, expandMain + pad);
    }

    readonly property real nonAnimHeight: horizontal ? BarPrefs.barSize : nonAnimSize
    readonly property real nonAnimWidth: horizontal ? nonAnimSize : BarPrefs.barSize

    clip: true
    visible: (horizontal ? width : height) > 0

    implicitWidth: horizontal ? nonAnimSize : BarPrefs.barSize
    implicitHeight: horizontal ? BarPrefs.barSize : nonAnimSize

    color: Qt.alpha(Colours.tPalette.m3surfaceContainer, (Config.bar.tray.background && items.count > 0) ? Colours.tPalette.m3surfaceContainer.a : 0)
    radius: Tokens.rounding.full

    Grid {
        id: layout

        rows: root.horizontal ? 1 : -1
        columns: root.horizontal ? -1 : 1
        x: root.horizontal ? root.padding : Math.round((parent.width - width) / 2)
        y: root.horizontal ? Math.round((parent.height - height) / 2) : root.padding
        spacing: Tokens.spacing.small

        opacity: root.expanded || !Config.bar.tray.compact ? 1 : 0

        add: Transition {
            Anim {
                properties: "scale"
                from: 0
                to: 1
                easing: Tokens.anim.standardDecel
            }
        }

        move: Transition {
            Anim {
                properties: "scale"
                to: 1
                easing: Tokens.anim.standardDecel
            }
            Anim {
                properties: "x,y"
            }
        }

        Repeater {
            id: items

            model: ScriptModel {
                values: SystemTray.items.values.filter(i => i.status !== Status.Passive && !GlobalConfig.bar.tray.hiddenIcons.includes(i.id))
            }

            TrayItem {}
        }

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }
    }

    Loader {
        id: expandIcon

        asynchronous: true

        x: root.horizontal ? (parent.width - width) : Math.round((parent.width - width) / 2)
        y: root.horizontal ? Math.round((parent.height - height) / 2) : (parent.height - height)

        active: Config.bar.tray.compact && items.count > 0

        sourceComponent: Item {
            implicitWidth: root.horizontal ? (expandIconInner.implicitHeight - Tokens.padding.small) : expandIconInner.implicitWidth
            implicitHeight: root.horizontal ? expandIconInner.implicitWidth : (expandIconInner.implicitHeight - Tokens.padding.small)

            MaterialIcon {
                id: expandIconInner

                readonly property int edgeMargin: Config.bar.tray.background ? Tokens.padding.extraSmall : -Tokens.padding.small

                x: root.horizontal ? (parent.width - width - edgeMargin) : Math.round((parent.width - width) / 2)
                y: root.horizontal ? Math.round((parent.height - height) / 2) : (parent.height - height - edgeMargin)
                text: "expand_less"
                color: Colours.palette.m3onSurfaceVariant
                fontStyle: Tokens.font.icon.medium
                rotation: root.horizontal ? (root.expanded ? 90 : -90) : (root.expanded ? 180 : 0)

                Behavior on rotation {
                    Anim {}
                }

                Behavior on x {
                    Anim {}
                }

                Behavior on y {
                    Anim {}
                }
            }
        }
    }

    Behavior on implicitHeight {
        enabled: !root.horizontal

        Anim {}
    }

    Behavior on implicitWidth {
        enabled: root.horizontal

        Anim {}
    }
}
