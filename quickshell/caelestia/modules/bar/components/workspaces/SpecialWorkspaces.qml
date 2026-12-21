pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Caelestia
import Caelestia.Components
import Caelestia.Config
import qs.components
import qs.components.effects
import qs.services

Item {
    id: root

    required property HyprlandMonitor monitor
    property bool horizontal: false

    readonly property int activeSpecialId: monitor?.lastIpcObject.specialWorkspace?.id ?? 0
    readonly property var wsIds: {
        const allMonitors = !Config.bar.workspaces.perMonitor;
        return Hypr.workspaces.values.filter(w => w.name.startsWith("special:") && (allMonitors || w.monitor === root.monitor)).map(w => w.id);
    }
    readonly property int activeIdx: wsIds.indexOf(activeSpecialId)
    readonly property real maxViewPos: horizontal ? Math.max(0, viewH.width - width) : Math.max(0, viewV.contentHeight - height)

    readonly property Workspace activeWs: {
        if (horizontal) {
            viewHRepeater.count;
            return viewHRepeater.itemAt(activeIdx) as Workspace;
        }
        viewV.itemsDirty;
        return viewV.itemAtIndex(activeIdx) as Workspace;
    }

    function ensureVisible(animate = true): void {
        if (!activeWs)
            return;

        const lead = horizontal ? activeWs.x : activeWs.LazyListView.layoutY;
        const size = horizontal ? activeWs.width : activeWs.LazyListView.preferredHeight;
        const trail = lead + size;
        const viewSize = horizontal ? width : height;
        const curPos = horizontal ? viewH.x : viewV.y;

        let target = curPos;
        if (lead < -target)
            target = -lead;
        else if (trail > -target + viewSize)
            target = -(trail - viewSize);

        target = CUtils.clamp(target, -maxViewPos, 0);
        if (target !== curPos) {
            if (horizontal) {
                if (animate) {
                    viewXBehavior.enabled = true;
                    viewH.x = target;
                } else {
                    viewXBehavior.enabled = false;
                    viewH.x = target;
                    viewXBehavior.enabled = true;
                }
            } else {
                if (animate) {
                    const type = viewYAnim.type;
                    viewYAnim.type = Anim.DefaultSpatial;
                    viewV.y = target;
                    viewYAnim.type = type;
                } else {
                    viewYBehavior.enabled = false;
                    viewV.y = target;
                    viewYBehavior.enabled = true;
                }
            }
        }
    }

    onActiveWsChanged: ensureVisible()
    onHeightChanged: ensureVisible(false)
    onWidthChanged: ensureVisible(false)
    Component.onCompleted: ensureVisible(false)
    onMaxViewPosChanged: ensureVisible()

    layer.enabled: true
    layer.effect: Mask {
        maskSource: mask
    }

    Connections {
        function onLayoutYChanged(): void {
            if (!root.horizontal)
                root.ensureVisible();
        }

        function onPreferredHeightChanged(): void {
            if (!root.horizontal)
                root.ensureVisible();
        }

        target: !root.horizontal ? (root.activeWs?.LazyListView ?? null) : null
    }

    Connections {
        function onXChanged(): void {
            if (root.horizontal)
                root.ensureVisible();
        }

        function onWidthChanged(): void {
            if (root.horizontal)
                root.ensureVisible();
        }

        target: root.horizontal ? (root.activeWs ?? null) : null
    }

    Item {
        id: mask

        anchors.fill: parent
        layer.enabled: true
        visible: false

        Rectangle {
            anchors.fill: parent
            radius: Tokens.rounding.full

            gradient: Gradient {
                orientation: root.horizontal ? Gradient.Horizontal : Gradient.Vertical

                GradientStop {
                    position: 0
                    color: Qt.rgba(0, 0, 0, 0)
                }
                GradientStop {
                    position: 0.2
                    color: Qt.rgba(0, 0, 0, 1)
                }
                GradientStop {
                    position: 0.8
                    color: Qt.rgba(0, 0, 0, 1)
                }
                GradientStop {
                    position: 1
                    color: Qt.rgba(0, 0, 0, 0)
                }
            }
        }

        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: root.horizontal ? undefined : parent.right
            anchors.bottom: root.horizontal ? parent.bottom : undefined

            radius: Tokens.rounding.full
            implicitWidth: root.horizontal ? parent.width / 2 : 0
            implicitHeight: root.horizontal ? 0 : parent.height / 2
            opacity: (root.horizontal ? viewH.x : viewV.y) < -Tokens.padding.extraSmall ? 0 : 1

            Behavior on opacity {
                Anim {
                    type: Anim.DefaultEffects
                }
            }
        }

        Rectangle {
            anchors.bottom: parent.bottom
            anchors.right: parent.right
            anchors.left: root.horizontal ? undefined : parent.left
            anchors.top: root.horizontal ? parent.top : undefined

            radius: Tokens.rounding.full
            implicitWidth: root.horizontal ? parent.width / 2 : 0
            implicitHeight: root.horizontal ? 0 : parent.height / 2
            opacity: (root.horizontal ? viewH.x : viewV.y) > -root.maxViewPos + Tokens.padding.extraSmall ? 0 : 1

            Behavior on opacity {
                Anim {
                    type: Anim.DefaultEffects
                }
            }
        }
    }

    LazyListView {
        id: viewV

        visible: !root.horizontal
        anchors.left: parent.left
        anchors.right: parent.right
        implicitHeight: contentHeight

        cullDelegates: false
        spacing: Tokens.spacing.small
        removeDuration: Tokens.anim.durations.expressiveDefaultEffects

        onContentHeightChanged: root.ensureVisible()

        model: ScriptModel {
            values: root.horizontal ? [] : root.wsIds
        }

        delegate: Workspace {
            activeWsId: root.activeSpecialId
            ws: modelData
            monitor: root.monitor
            horizontal: false
            offMonitorColour: Colours.palette.m3outline
            displayType: Config.bar.workspaces.specialDisplayType
            showWindows: Config.bar.workspaces.showWindowsOnSpecialWorkspaces
            iconRules: GlobalConfig.bar.workspaces.specialWorkspaceIcons
        }

        Behavior on y {
            id: viewYBehavior

            Anim {
                id: viewYAnim

                type: Anim.FastEffects
            }
        }
    }

    Row {
        id: viewH

        visible: root.horizontal
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        spacing: Tokens.spacing.small

        onWidthChanged: root.ensureVisible()

        Repeater {
            id: viewHRepeater

            model: ScriptModel {
                values: root.horizontal ? root.wsIds : []
            }

            delegate: Workspace {
                activeWsId: root.activeSpecialId
                ws: modelData
                monitor: root.monitor
                horizontal: true
                offMonitorColour: Colours.palette.m3outline
                displayType: Config.bar.workspaces.specialDisplayType
                showWindows: Config.bar.workspaces.showWindowsOnSpecialWorkspaces
                iconRules: GlobalConfig.bar.workspaces.specialWorkspaceIcons
            }
        }

        Behavior on x {
            id: viewXBehavior

            Anim {
                type: Anim.FastEffects
            }
        }
    }

    Loader {
        asynchronous: true
        x: root.horizontal ? viewH.x : viewV.x
        y: root.horizontal ? viewH.y : viewV.y
        width: root.horizontal ? implicitWidth : viewV.width
        height: root.horizontal ? viewH.height : implicitHeight
        active: Config.bar.workspaces.activeIndicator

        sourceComponent: ActiveIndicator {
            horizontal: root.horizontal
            activeWs: root.activeWs
            mask: root.horizontal ? viewH : viewV
            color: Colours.palette.m3tertiary
            contentColour: Colours.palette.m3onTertiary
        }
    }

    MouseArea {
        property real startPos
        property real startViewPos
        property bool dragging

        anchors.fill: parent

        onPressed: event => {
            startPos = root.horizontal ? event.x : event.y;
            startViewPos = root.horizontal ? viewH.x : viewV.y;
            dragging = false;
        }

        onPositionChanged: event => {
            const cur = root.horizontal ? event.x : event.y;
            if (!dragging && Math.abs(cur - startPos) > drag.threshold)
                dragging = true;

            if (dragging) {
                const clamped = CUtils.clamp(startViewPos + (cur - startPos), -root.maxViewPos, 0);
                if (root.horizontal)
                    viewH.x = clamped;
                else
                    viewV.y = clamped;
            }
        }

        onClicked: event => {
            if (dragging)
                return;

            const ws = root.horizontal
                ? viewH.childAt(event.x - viewH.x, event.y) as Workspace
                : viewV.itemAt(event.x, event.y - viewV.y) as Workspace;
            if (ws) {
                const match = Hypr.workspaces.values.find(w => w.id === ws.ws);
                if (match)
                    Hypr.toggleSpecial(Hypr.trimWsName(match.name));
            } else {
                Hypr.toggleSpecial("special");
            }
        }
    }
}
