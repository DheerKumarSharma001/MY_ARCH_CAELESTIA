pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Components
import Caelestia.Config
import qs.components
import qs.components.effects
import qs.services

StyledRect {
    id: root

    required property Workspace activeWs
    required property Item mask
    property bool horizontal: false
    property alias contentColour: colouriser.colorizationColor

    property real start
    property real end
    property bool _snapNext: false

    function runAnim(): void {
        if (!activeWs)
            return;

        const newStart = horizontal ? activeWs.x : activeWs.LazyListView.layoutY;
        const size = horizontal ? activeWs.width : activeWs.LazyListView.preferredHeight;
        if (size <= 0)
            return;

        if (_snapNext) {
            _snapNext = false;
            startAnim.stop();
            endAnim.stop();
            start = newStart;
            end = newStart + size;
            return;
        }

        const goingBack = newStart < start;
        const leadingDuration = Tokens.anim.durations.expressiveDefaultSpatial;
        const trailingDuration = leadingDuration * (Config.bar.workspaces.activeTrail ? 1.5 : 1);

        startAnim.stop();
        endAnim.stop();
        startAnim.to = newStart;
        endAnim.to = newStart + size;
        startAnim.duration = goingBack ? leadingDuration : trailingDuration;
        endAnim.duration = goingBack ? trailingDuration : leadingDuration;
        startAnim.start();
        endAnim.start();
    }

    onActiveWsChanged: runAnim()
    onHorizontalChanged: {
        _snapNext = true;
        Qt.callLater(runAnim);
    }
    Component.onCompleted: {
        _snapNext = true;
        runAnim();
    }

    clip: true
    x: horizontal ? (start + mask.x) : 0
    y: horizontal ? 0 : (start + mask.y)
    implicitWidth: horizontal ? Math.max(0, end - start) : mask.width
    implicitHeight: horizontal ? mask.height : Math.max(0, end - start)
    radius: Tokens.rounding.full
    color: Colours.palette.m3primary

    Anim on start {
        id: startAnim
    }

    Anim on end {
        id: endAnim
    }

    Connections {
        function onLayoutYChanged(): void {
            if (!root.horizontal)
                root.runAnim();
        }

        function onPreferredHeightChanged(): void {
            if (!root.horizontal)
                root.runAnim();
        }

        target: !root.horizontal ? (root.activeWs?.LazyListView ?? null) : null
    }

    Connections {
        function onXChanged(): void {
            if (root.horizontal)
                root.runAnim();
        }

        function onWidthChanged(): void {
            if (root.horizontal)
                root.runAnim();
        }

        target: root.horizontal ? (root.activeWs ?? null) : null
    }

    Colouriser {
        id: colouriser

        source: root.mask
        sourceColor: Colours.palette.m3onSurface
        colorizationColor: Colours.palette.m3onPrimary

        x: root.horizontal ? -parent.start : 0
        y: root.horizontal ? 0 : -parent.start
        implicitWidth: root.mask.width
        implicitHeight: root.mask.height

        anchors.horizontalCenter: root.horizontal ? undefined : parent.horizontalCenter
        anchors.verticalCenter: root.horizontal ? parent.verticalCenter : undefined
    }
}
