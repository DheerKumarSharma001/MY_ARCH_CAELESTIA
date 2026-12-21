pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Caelestia
import Caelestia.Components
import Caelestia.Config
import qs.components
import qs.services

StyledClippingRect {
    id: root

    required property ShellScreen screen
    required property bool fullscreen
    property bool horizontal: false

    readonly property HyprlandMonitor monitor: Hypr.monitorFor(screen)
    readonly property bool onSpecial: monitor?.lastIpcObject.specialWorkspace?.name !== ""
    readonly property int activeWsId: monitor.activeWorkspace?.id ?? 1
    readonly property int activeWsIdx: workspaceIndex(activeWsId)
    readonly property int shown: Math.max(1, Config.bar.workspaces.shown)

    readonly property var wsIds: {
        if (Config.bar.workspaces.showUnoccupied)
            return Array.from({
                length: shown
            }, (_, i) => i + 1);

        const allMonitors = !Config.bar.workspaces.perMonitor;
        const ignoredTags = GlobalConfig.bar.workspaces.ignoredTags;
        const workspaces = Hypr.workspaces.values.filter(w => w.id > 0 && (allMonitors || w.monitor === root.monitor) && (w.id === activeWsId || w.toplevels.values.some(t => !Hypr.isToplevelIgnored(t, ignoredTags))));
        const currentIdx = workspaces.findIndex(w => w.id === activeWsId);
        if (currentIdx < 0)
            return [];

        const end = CUtils.clamp(currentIdx + 1, Math.min(shown, workspaces.length), workspaces.length);
        const start = Math.max(0, end - shown);

        return workspaces.slice(start, end).map(w => w.id);
    }

    readonly property var workspaces: {
        if (horizontal) {
            workspacesHRepeater.count;
            return wsIds.map(id => workspacesHRepeater.itemAt(workspaceIndex(id)));
        }
        workspacesV.itemsDirty;
        return wsIds.map(id => workspacesV.itemAtIndex(workspaceIndex(id)));
    }

    // Only relevant for when showUnoccupied is true
    readonly property int groupOffset: {
        if (!Config.bar.workspaces.showUnoccupied)
            return 0;
        return Math.floor((activeWsId - 1) / shown) * shown;
    }

    property real blur: onSpecial ? 1 : 0
    readonly property int innerMargin: Math.max(2, Math.round(BarPrefs.barSize * 0.1))

    function workspaceIndex(id: int): int {
        if (!Config.bar.workspaces.showUnoccupied)
            return wsIds.indexOf(id);

        let index = id - 1;
        while (index < 0)
            index += shown;
        return index % shown;
    }

    implicitWidth: horizontal ? (workspacesH.implicitWidth + innerMargin * 2) : BarPrefs.barSize
    implicitHeight: horizontal ? BarPrefs.barSize : (workspacesV.layoutHeight + workspacesV.anchors.margins * 2)

    color: Colours.tPalette.m3surfaceContainer
    radius: Tokens.rounding.full

    Item {
        anchors.fill: parent
        scale: root.onSpecial ? 0.8 : 1
        opacity: root.onSpecial ? 0.5 : 1
        visible: !root.fullscreen

        layer.enabled: root.blur > 0
        layer.effect: MultiEffect {
            blurEnabled: true
            blur: root.blur
            blurMax: 32
        }

        Loader {
            asynchronous: true
            opacity: Config.bar.workspaces.occupiedBg ? 1 : 0
            active: opacity > 0

            anchors.fill: parent
            anchors.margins: root.innerMargin

            sourceComponent: OccupiedBg {
                workspaces: root.workspaces
                wsSpacing: Tokens.spacing.extraSmall
                horizontal: root.horizontal
            }

            Behavior on opacity {
                Anim {
                    type: Anim.DefaultEffects
                }
            }
        }

        LazyListView {
            id: workspacesV

            visible: !root.horizontal
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: root.innerMargin
            implicitHeight: contentHeight

            spacing: Tokens.spacing.extraSmall
            removeDuration: Tokens.anim.durations.expressiveDefaultEffects

            model: ScriptModel {
                values: root.horizontal ? [] : root.wsIds
            }

            delegate: Workspace {
                activeWsId: root.activeWsId
                ws: Config.bar.workspaces.showUnoccupied ? root.groupOffset + index + 1 : modelData
                monitor: root.monitor
                horizontal: false

                displayType: Config.bar.workspaces.displayType
                showWindows: Config.bar.workspaces.showWindows
                iconRules: GlobalConfig.bar.workspaces.workspaceIcons
                activeLabel: Config.bar.workspaces.activeLabel
                occupiedLabel: Config.bar.workspaces.occupiedLabel
                label: Config.bar.workspaces.label
            }
        }

        Row {
            id: workspacesH

            visible: root.horizontal
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.margins: root.innerMargin
            spacing: Tokens.spacing.extraSmall

            Repeater {
                id: workspacesHRepeater

                model: ScriptModel {
                    values: root.horizontal ? root.wsIds : []
                }

                delegate: Workspace {
                    activeWsId: root.activeWsId
                    ws: Config.bar.workspaces.showUnoccupied ? root.groupOffset + index + 1 : modelData
                    monitor: root.monitor
                    horizontal: true

                    displayType: Config.bar.workspaces.displayType
                    showWindows: Config.bar.workspaces.showWindows
                    iconRules: GlobalConfig.bar.workspaces.workspaceIcons
                    activeLabel: Config.bar.workspaces.activeLabel
                    occupiedLabel: Config.bar.workspaces.occupiedLabel
                    label: Config.bar.workspaces.label
                }
            }
        }

        Loader {
            asynchronous: true
            opacity: Config.bar.workspaces.showUnoccupied ? 0 : 1
            active: opacity > 0

            anchors.fill: parent
            anchors.margins: root.innerMargin

            sourceComponent: GapMarkers {
                workspaces: root.workspaces
                wsSpacing: Tokens.spacing.extraSmall
                horizontal: root.horizontal
            }

            Behavior on opacity {
                Anim {
                    type: Anim.DefaultEffects
                }
            }
        }

        Loader {
            asynchronous: true
            x: root.horizontal ? workspacesH.x : workspacesV.x
            y: root.horizontal ? workspacesH.y : workspacesV.y
            width: root.horizontal ? implicitWidth : workspacesV.width
            height: root.horizontal ? workspacesH.height : implicitHeight
            active: Config.bar.workspaces.activeIndicator

            sourceComponent: ActiveIndicator {
                horizontal: root.horizontal
                activeWs: {
                    if (root.horizontal) {
                        workspacesHRepeater.count;
                        return workspacesHRepeater.itemAt(root.activeWsIdx) as Workspace;
                    }
                    workspacesV.itemsDirty;
                    return workspacesV.itemAtIndex(root.activeWsIdx) as Workspace;
                }
                mask: root.horizontal ? workspacesH : workspacesV
            }
        }

        MouseArea {
            anchors.fill: parent
            anchors.margins: root.innerMargin
            onClicked: event => {
                const ws = root.horizontal
                    ? (workspacesH.childAt(event.x, event.y) as Workspace)?.ws
                    : (workspacesV.itemAt(event.x, event.y) as Workspace)?.ws;
                if (!ws)
                    return;
                if (Hypr.activeWsId !== ws)
                    Hypr.focusWorkspace(ws);
                else
                    Hypr.toggleSpecial("special");
            }
        }

        Behavior on scale {
            Anim {}
        }

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }
    }

    Loader {
        id: specialWs

        anchors.fill: parent

        asynchronous: true
        active: opacity > 0
        opacity: root.onSpecial ? 1 : 0

        sourceComponent: Item {
            StyledRect {
                anchors.fill: parent
                radius: Tokens.rounding.full
                color: Qt.alpha(Colours.palette.m3scrim, Colours.light ? 0 : 0.2)
            }

            SpecialWorkspaces {
                anchors.fill: parent
                anchors.margins: root.innerMargin
                monitor: root.monitor
                horizontal: root.horizontal

                scale: 0.5
                Component.onCompleted: scale = Qt.binding(() => root.onSpecial ? 1 : 0.5)

                Behavior on scale {
                    Anim {}
                }
            }
        }

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }
    }

    Behavior on blur {
        Anim {
            type: Anim.StandardSmall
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
