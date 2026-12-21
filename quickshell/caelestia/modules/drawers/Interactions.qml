import QtQuick
import QtQuick.Controls
import Quickshell
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.modules.bar as Bar
import qs.modules.bar.popouts as BarPopouts

CustomMouseArea {
    id: root

    required property ShellScreen screen
    required property BarPopouts.Wrapper popouts
    required property ScreenState screenState
    required property Panels panels
    required property Bar.BarWrapper bar
    required property real borderThickness
    required property bool fullscreen

    property point dragStart
    property bool dashboardShortcutActive
    property bool dashboardKeyboardFocus
    property bool _updatingDashboardFromHover
    property bool osdShortcutActive
    property bool utilitiesShortcutActive

    function withinPanelHeight(panel: Item, x: real, y: real): bool {
        const panelY = panels.y + panel.y;
        return y >= panelY - Config.border.rounding && y <= panelY + panel.height + Config.border.rounding;
    }

    function withinPanelWidth(panel: Item, x: real, y: real): bool {
        const panelX = panels.x + panel.x;
        return x >= panelX - Config.border.rounding && x <= panelX + panel.width + Config.border.rounding;
    }

    function inPanelRect(panel: Item, x: real, y: real): bool {
        return withinPanelWidth(panel, x, y) && withinPanelHeight(panel, x, y);
    }

    function inBarArea(x: real, y: real): bool {
        if (bar.position === "top")
            return y < bar.implicitHeight;
        if (bar.position === "bottom")
            return y > height - bar.implicitHeight;
        if (bar.position === "right")
            return x > width - bar.implicitWidth;
        return x < bar.implicitWidth;
    }

    function inBarTrigger(x: real, y: real): bool {
        if (bar.position === "top")
            return y < bar.clampedHeight;
        if (bar.position === "bottom")
            return y > height - bar.clampedHeight;
        if (bar.position === "right")
            return x > width - bar.clampedWidth;
        return x < bar.clampedWidth;
    }

    function inLeftPanel(panel: Item, x: real, y: real): bool {
        return (!Config.bar.persistent || bar.position !== "left" || !inBarArea(x, y))
            && x < panels.x + panel.x + panel.width && withinPanelHeight(panel, x, y);
    }

    function inRightPanel(panel: Item, x: real, y: real): bool {
        const rightGap = bar.position === "right" ? Math.max(Config.border.minThickness, bar.implicitWidth) + Config.border.minThickness : Config.border.minThickness;
        return (!Config.bar.persistent || bar.position !== "right" || !inBarArea(x, y))
            && x > Math.min(width - rightGap, panels.x + panel.x) && withinPanelHeight(panel, x, y);
    }

    function inTopPanel(panel: Item, x: real, y: real): bool {
        const panelHeight = panel.height * (1 - (panel.offsetScale ?? 0)); // qmllint disable missing-property
        const topTrigger = panels.y + Math.max(Config.border.minThickness, panelHeight);
        return (!Config.bar.persistent || bar.position !== "top" || !inBarArea(x, y))
            && y < topTrigger && withinPanelWidth(panel, x, y);
    }

    function inBottomPanel(panel: Item, x: real, y: real, isCorner = false): bool {
        const panelHeight = panel.height * (1 - (panel.offsetScale ?? 0)); // qmllint disable missing-property
        const bottomGap = bar.position === "bottom" ? Math.max(Config.border.minThickness, bar.implicitHeight) : Config.border.thickness;
        return (!Config.bar.persistent || bar.position !== "bottom" || !inBarArea(x, y))
            && y > height - Math.max(Config.border.minThickness, bottomGap + Math.max(Config.border.minThickness, panelHeight)) - (isCorner ? Config.border.rounding : 0) && withinPanelWidth(panel, x, y);
    }

    function onWheel(event: WheelEvent): void {
        if (fullscreen)
            return;
        if (inBarArea(event.x, event.y)) {
            bar.handleWheel(event.x - bar.x, event.y - bar.y, event.angleDelta);
        }
    }

    anchors.fill: parent
    acceptedButtons: fullscreen ? Qt.NoButton : Qt.AllButtons
    hoverEnabled: true

    // Track pointer across child MouseAreas (e.g. StateLayer buttons/menus inside popouts)
    // without falsely triggering MouseArea hover-leave.
    HoverHandler {
        id: pointerHover

        onHoveredChanged: {
            if (!hovered)
                root.handleHoverExit();
        }

        onPointChanged: {
            if (!root.pressed && hovered)
                root.handlePointerMove(point.position.x, point.position.y, false);
        }
    }

    function handleHoverExit(): void {
        if (popouts.isDetached)
            return;

        if (!osdShortcutActive) {
            screenState.osd = false;
            root.panels.osd.hovered = false;
        }

        if (!dashboardShortcutActive)
            screenState.dashboard = false;

        if (!utilitiesShortcutActive)
            screenState.utilities = false;

        if (!popouts.currentName.startsWith("traymenu") || ((popouts.current as StackView)?.depth ?? 0) <= 1) {
            popouts.hasCurrent = false;
            bar.closeTray();
        }

        if (Config.bar.showOnHover)
            bar.isHovered = false;

        if (Config.sidebar.showOnHover)
            screenState.sidebar = false;
    }

    function handlePointerMove(x: real, y: real, isPressed: bool): void {
        if (popouts.isDetached)
            return;

        const dragX = x - dragStart.x;
        const dragY = y - dragStart.y;

        if (fullscreen) {
            root.panels.osd.hovered = inRightPanel(panels.osdWrapper, x, y);
            return;
        }

        // Show bar in non-exclusive mode on hover
        if (!screenState.bar && Config.bar.showOnHover && inBarTrigger(x, y))
            bar.isHovered = true;

        // Show/hide bar on drag
        if (isPressed && inBarTrigger(dragStart.x, dragStart.y)) {
            const inwardDrag = bar.position === "left" ? dragX
                : bar.position === "right" ? -dragX
                : bar.position === "top" ? dragY
                : -dragY;
            if (inwardDrag > Config.bar.dragThreshold)
                screenState.bar = true;
            else if (inwardDrag < -Config.bar.dragThreshold)
                screenState.bar = false;
        }

        if (panels.sidebar.offsetScale === 1) {
            // Show osd on hover
            const showOsd = inRightPanel(panels.osdWrapper, x, y);

            // Always update visibility based on hover if not in shortcut mode
            if (!osdShortcutActive) {
                screenState.osd = showOsd;
                root.panels.osd.hovered = showOsd;
            } else if (showOsd) {
                // If hovering over OSD area while in shortcut mode, transition to hover control
                osdShortcutActive = false;
                root.panels.osd.hovered = true;
            }

            const showSidebar = isPressed && dragStart.x > Math.min(width - Config.border.minThickness, panels.x + panels.sidebar.x);

            // Show sidebar on hover (top-right corner, bounded by notification panel height)
            if (Config.sidebar.showOnHover) {
                const sidebarTriggerY = Math.max(Config.sidebar.minHoverThreshold, panels.y + panels.notifications.y + panels.notifications.height);
                const showSidebarHover = x > Math.min(width - Config.border.minThickness, panels.x + panels.sidebar.x) && y >= panels.y && y <= sidebarTriggerY;
                if (showSidebarHover && !screenState.sidebar)
                    screenState.sidebar = true;
            }

            // Show/hide session on drag
            if (isPressed && inRightPanel(panels.sessionWrapper, dragStart.x, dragStart.y) && withinPanelHeight(panels.sessionWrapper, x, y)) {
                if (dragX < -Config.session.dragThreshold)
                    screenState.session = true;
                else if (dragX > Config.session.dragThreshold)
                    screenState.session = false;

                // Show sidebar on drag if in session area and session is nearly fully visible
                if (showSidebar && panels.session.offsetScale <= 0 && dragX < -Config.sidebar.dragThreshold)
                    screenState.sidebar = true;
            } else if (showSidebar && dragX < -Config.sidebar.dragThreshold) {
                // Show sidebar on drag if not in session area
                screenState.sidebar = true;
            }
        } else {
            const outOfSidebar = x < width - panels.sidebar.width * (1 - panels.sidebar.offsetScale);
            // Show osd on hover
            const showOsd = outOfSidebar && inRightPanel(panels.osdWrapper, x, y);

            // Always update visibility based on hover if not in shortcut mode
            if (!osdShortcutActive) {
                screenState.osd = showOsd;
                root.panels.osd.hovered = showOsd;
            } else if (showOsd) {
                // If hovering over OSD area while in shortcut mode, transition to hover control
                osdShortcutActive = false;
                root.panels.osd.hovered = true;
            }

            // Show/hide session on drag
            if (isPressed && outOfSidebar && inRightPanel(panels.sessionWrapper, dragStart.x, dragStart.y) && withinPanelHeight(panels.sessionWrapper, x, y)) {
                if (dragX < -Config.session.dragThreshold)
                    screenState.session = true;
                else if (dragX > Config.session.dragThreshold)
                    screenState.session = false;
            }

            // Show/hide sidebar on hover
            if (Config.sidebar.showOnHover && !isPressed) {
                const sidebarTriggerY = Math.max(Config.sidebar.minHoverThreshold, panels.y + panels.notifications.y + panels.notifications.height);
                const showSidebarHover = x > Math.min(width - Config.border.minThickness, panels.x + panels.sidebar.x) && y >= panels.y && y <= sidebarTriggerY;
                if (showSidebarHover && !screenState.sidebar) {
                    screenState.sidebar = true;
                } else {
                    const inSidebarArea = inRightPanel(panels.sidebar, x, y) || inRightPanel(panels.sessionWrapper, x, y);
                    if (!inSidebarArea)
                        screenState.sidebar = false;
                }
            }

            // Hide sidebar on drag
            if (isPressed && inRightPanel(panels.sidebar, dragStart.x, 0) && dragX > Config.sidebar.dragThreshold)
                screenState.sidebar = false;
        }

        // Show launcher on hover, or show/hide on drag if hover is disabled
        if (Config.launcher.showOnHover) {
            if (!screenState.launcher && inBottomPanel(panels.launcher, x, y))
                screenState.launcher = true;
        } else if (isPressed && inBottomPanel(panels.launcher, dragStart.x, dragStart.y) && withinPanelWidth(panels.launcher, x, y)) {
            if (dragY < -Config.launcher.dragThreshold)
                screenState.launcher = true;
            else if (dragY > Config.launcher.dragThreshold)
                screenState.launcher = false;
        }

        // Show dashboard on hover
        const showDashboard = Config.dashboard.showOnHover && inTopPanel(panels.dashboard, x, y);

        // Always update visibility based on hover if not in shortcut mode
        if (!dashboardShortcutActive) {
            _updatingDashboardFromHover = true;
            screenState.dashboard = showDashboard;
            _updatingDashboardFromHover = false;
        } else if (showDashboard) {
            // If hovering over dashboard area while in shortcut mode, transition to hover control
            dashboardShortcutActive = false;
        }

        // Show/hide dashboard on drag (for touchscreen devices)
        if (isPressed && inTopPanel(panels.dashboard, dragStart.x, dragStart.y) && withinPanelWidth(panels.dashboard, x, y)) {
            if (dragY > Config.dashboard.dragThreshold)
                screenState.dashboard = true;
            else if (dragY < -Config.dashboard.dragThreshold)
                screenState.dashboard = false;
        }

        // Show utilities on hover (avoid popping utilities open when hovering a bottom toast)
        const hoveringToast = panels.toasts.implicitHeight > 0 && withinPanelWidth(panels.toasts, x, y) && withinPanelHeight(panels.toasts, x, y);
        const showUtilities = inBottomPanel(panels.utilities, x, y, true) && (screenState.utilities || !hoveringToast);

        // Always update visibility based on hover if not in shortcut mode
        if (!utilitiesShortcutActive) {
            screenState.utilities = showUtilities;
        } else if (showUtilities) {
            // If hovering over utilities area while in shortcut mode, transition to hover control
            utilitiesShortcutActive = false;
        }

        // Show popouts on hover
        if (inBarArea(x, y)) {
            bar.checkPopout(x - bar.x, y - bar.y);
        } else if ((!popouts.currentName.startsWith("traymenu") || ((popouts.current as StackView)?.depth ?? 0) <= 1) && !inPanelRect(panels.popoutsWrapper, x, y)) {
            popouts.hasCurrent = false;
            bar.closeTray();
        }
    }

    onPressed: event => dragStart = Qt.point(event.x, event.y)
    onPositionChanged: event => handlePointerMove(event.x, event.y, pressed)

    // Monitor individual visibility changes
    Connections {
        function onLauncherChanged() {
            // If launcher is hidden, clear shortcut flags for dashboard and OSD
            if (!root.screenState.launcher) {
                root.dashboardShortcutActive = false;
                root.osdShortcutActive = false;
                root.utilitiesShortcutActive = false;

                // Also hide dashboard and OSD if they're not being hovered
                const inDashboardArea = root.inTopPanel(root.panels.dashboard, root.mouseX, root.mouseY);
                const inOsdArea = root.inRightPanel(root.panels.osdWrapper, root.mouseX, root.mouseY);

                if (!inDashboardArea) {
                    root.screenState.dashboard = false;
                }
                if (!inOsdArea) {
                    root.screenState.osd = false;
                    root.panels.osd.hovered = false;
                }
            }
        }

        function onDashboardChanged() {
            if (root.screenState.dashboard) {
                // Dashboard became visible, immediately check if this should be shortcut mode
                const inDashboardArea = root.inTopPanel(root.panels.dashboard, root.mouseX, root.mouseY);
                if (!inDashboardArea) {
                    root.dashboardShortcutActive = true;
                }
                if (!root._updatingDashboardFromHover)
                    root.dashboardKeyboardFocus = true;
            } else {
                // Dashboard hidden, clear shortcut flag
                root.dashboardShortcutActive = false;
                root.dashboardKeyboardFocus = false;
            }
        }

        function onOsdChanged() {
            if (root.screenState.osd) {
                // OSD became visible, immediately check if this should be shortcut mode
                const inOsdArea = root.inRightPanel(root.panels.osdWrapper, root.mouseX, root.mouseY);
                if (!inOsdArea) {
                    root.osdShortcutActive = true;
                }
            } else {
                // OSD hidden, clear shortcut flag
                root.osdShortcutActive = false;
            }
        }

        function onUtilitiesChanged() {
            if (root.screenState.utilities) {
                // Utilities became visible, immediately check if this should be shortcut mode
                const inUtilitiesArea = root.inBottomPanel(root.panels.utilities, root.mouseX, root.mouseY);
                if (!inUtilitiesArea) {
                    root.utilitiesShortcutActive = true;
                }
            } else {
                // Utilities hidden, clear shortcut flag
                root.utilitiesShortcutActive = false;
            }
        }

        target: root.screenState
    }
}
