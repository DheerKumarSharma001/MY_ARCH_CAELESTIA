pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.Config
import qs.components
import qs.modules.launcher.services

Item {
    id: root

    required property ShellScreen screen
    required property ScreenState screenState
    required property var panels

    readonly property bool shouldBeActive: screenState.launcher && Config.launcher.enabled
    property bool expanded: false

    readonly property real maxWidth: {
        const barMargins = panels.bar.isHorizontal ? Config.border.thickness : Math.max(Config.border.thickness, panels.bar.implicitWidth);
        return Math.max(Tokens.sizes.launcher.itemWidth, screen.width - Config.border.rounding * 4 - barMargins * 2);
    }

    readonly property real maxHeight: {
        const topInset = panels.bar.position === "top" ? panels.bar.implicitHeight : Config.border.thickness;
        const bottomInset = panels.bar.position === "bottom" ? panels.bar.implicitHeight : Config.border.thickness;
        let max = screen.height - topInset - bottomInset + Tokens.padding.extraLarge;
        if (screenState.dashboard)
            max -= panels.dashboard.nonAnimHeight;
        return max;
    }

    property real offsetScale: shouldBeActive ? 0 : 1
    property bool _warmed: false
    property bool _needsReset: false

    visible: offsetScale < 1
    onVisibleChanged: {
        if (visible) {
            _warmed = true;
        } else if (_needsReset) {
            _needsReset = false;
            (content.item as Content)?.resetToDefault?.();
            expanded = false;
        }
    }
    anchors.bottomMargin: (-implicitHeight - 5) * offsetScale
    implicitHeight: content.implicitHeight
    implicitWidth: content.implicitWidth || 630 // Hard coded fallback for first open
    opacity: 1 - offsetScale

    onShouldBeActiveChanged: {
        if (shouldBeActive) {
            if (_needsReset) {
                _needsReset = false;
                (content.item as Content)?.resetToDefault?.(true);
                expanded = false;
            }
            implicitHeight = Qt.binding(() => content.implicitHeight);
        } else {
            _needsReset = true;
            implicitHeight = implicitHeight; // Break binding during close anim
        }
    }

    Component.onCompleted: Qt.callLater(() => Apps) // Load apps on init

    Behavior on offsetScale {
        Anim {
            type: Anim.FastSpatial
        }
    }

    Loader {
        id: content

        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter

        active: root._warmed || root.shouldBeActive || root.visible

        sourceComponent: Content {
            id: contentItem

            screenState: root.screenState
            panels: root.panels
            maxWidth: root.maxWidth
            maxHeight: root.maxHeight
            expanded: root.expanded
            onSetExpandedRequested: val => root.expanded = val
        }
    }

    IpcHandler {
        function toggleExpand(): void {
            if (!root.screenState.launcher) {
                root._needsReset = false;
                root.screenState.launcher = true;
            }
            if (!content.item || (content.item as Content).canExpand)
                root.expanded = !root.expanded;
        }

        function expandIfOpen(): string {
            if (!root.screenState.launcher)
                return "closed";
            if (!content.item || (content.item as Content).canExpand)
                root.expanded = !root.expanded;
            return "toggled";
        }

        function wallpaperIfOpen(): string {
            if (!root.screenState.launcher)
                return "closed";
            (content.item as Content)?.toggleWallpaperMode?.();
            return "toggled";
        }

        function setExpanded(val: bool): void {
            if (val && !root.screenState.launcher) {
                root._needsReset = false;
                root.screenState.launcher = true;
            }
            root.expanded = val;
        }

        function selectCategory(id: string): void {
            if (!root.screenState.launcher) {
                root._needsReset = false;
                root.screenState.launcher = true;
            }
            root.expanded = true;
            (content.item as Content)?.selectCategory?.(id);
        }

        function navUp(): void {
            (content.item as Content)?.navUp?.();
        }

        function openWallpapers(): void {
            root._needsReset = false;
            root.expanded = true;
            if (!root.screenState.launcher)
                root.screenState.launcher = true;
            if (content.item) {
                (content.item as Content).openWallpapers();
            } else {
                Qt.callLater(() => {
                    if (content.item)
                        (content.item as Content).openWallpapers();
                });
            }
        }

        target: "launcher"
    }
}
