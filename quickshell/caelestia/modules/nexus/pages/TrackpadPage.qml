pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.utils
import qs.modules.nexus.common

PageBase {
    id: root

    property bool loaded: false
    property string deviceName: ""
    property real sensitivity: 0.0
    property string accelProfile: "adaptive"
    property bool touchpadOnly: true
    property real scrollFactor: 0.3
    property bool naturalScroll: true
    property bool disableWhileTyping: true
    property bool tapToClick: true
    property bool tapAndDrag: true
    property int dragLock: 0
    property int drag3fg: 0
    property bool clickfinger: false
    property string tapButtonMap: "lrm"
    property bool middleEmulation: false
    property int swipeDistance: 700
    property real swipeCancelRatio: 0.15
    property bool swipeInvert: true
    property bool swipeCreateNew: true
    property int swipeMinSpeed: 5
    property bool pendingReload: false

    readonly property list<MenuItem> accelItems: [
        MenuItem {
            text: Tr.tr("Adaptive (Default)")
            activeText: Tr.tr("Adaptive")
            value: "adaptive"
        },
        MenuItem {
            text: Tr.tr("Flat (Raw 1:1 speed)")
            activeText: Tr.tr("Flat")
            value: "flat"
        }
    ]

    readonly property list<MenuItem> dragLockItems: [
        MenuItem {
            text: Tr.tr("Disabled")
            value: 0
        },
        MenuItem {
            text: Tr.tr("Timeout")
            value: 1
        },
        MenuItem {
            text: Tr.tr("Sticky")
            value: 2
        }
    ]

    readonly property list<MenuItem> drag3fgItems: [
        MenuItem {
            text: Tr.tr("Disabled")
            value: 0
        },
        MenuItem {
            text: Tr.tr("3-finger drag")
            value: 1
        },
        MenuItem {
            text: Tr.tr("4-finger drag")
            value: 2
        }
    ]

    readonly property list<MenuItem> tapMapItems: [
        MenuItem {
            text: Tr.tr("Left · Right · Middle (LRM)")
            activeText: "LRM"
            value: "lrm"
        },
        MenuItem {
            text: Tr.tr("Left · Middle · Right (LMR)")
            activeText: "LMR"
            value: "lmr"
        }
    ]

    function syncSelectBindings(): void {
        accelSelect.active = Qt.binding(() => root.accelItems.find(i => i.value === root.accelProfile) ?? root.accelItems[0]);
        dragLockSelect.active = Qt.binding(() => root.dragLockItems.find(i => i.value === root.dragLock) ?? root.dragLockItems[0]);
        drag3fgSelect.active = Qt.binding(() => root.drag3fgItems.find(i => i.value === root.drag3fg) ?? root.drag3fgItems[0]);
        tapMapSelect.active = Qt.binding(() => root.tapMapItems.find(i => i.value === root.tapButtonMap) ?? root.tapMapItems[0]);
    }

    function applyStateFromJson(raw: string): void {
        try {
            const data = JSON.parse(raw);
            if (typeof data.deviceName === "string")
                root.deviceName = data.deviceName;
            if (typeof data.sensitivity === "number")
                root.sensitivity = data.sensitivity;
            if (typeof data.accelProfile === "string")
                root.accelProfile = data.accelProfile;
            if (typeof data.touchpadOnly === "boolean")
                root.touchpadOnly = data.touchpadOnly;
            if (typeof data.scrollFactor === "number")
                root.scrollFactor = data.scrollFactor;
            if (typeof data.naturalScroll === "boolean")
                root.naturalScroll = data.naturalScroll;
            if (typeof data.disableWhileTyping === "boolean")
                root.disableWhileTyping = data.disableWhileTyping;
            if (typeof data.tapToClick === "boolean")
                root.tapToClick = data.tapToClick;
            if (typeof data.tapAndDrag === "boolean")
                root.tapAndDrag = data.tapAndDrag;
            if (typeof data.dragLock === "number")
                root.dragLock = Math.round(data.dragLock);
            if (typeof data.drag3fg === "number")
                root.drag3fg = Math.round(data.drag3fg);
            if (typeof data.clickfinger === "boolean")
                root.clickfinger = data.clickfinger;
            if (typeof data.tapButtonMap === "string")
                root.tapButtonMap = data.tapButtonMap;
            if (typeof data.middleEmulation === "boolean")
                root.middleEmulation = data.middleEmulation;
            if (typeof data.swipeDistance === "number")
                root.swipeDistance = Math.round(data.swipeDistance);
            if (typeof data.swipeCancelRatio === "number")
                root.swipeCancelRatio = data.swipeCancelRatio;
            if (typeof data.swipeInvert === "boolean")
                root.swipeInvert = data.swipeInvert;
            if (typeof data.swipeCreateNew === "boolean")
                root.swipeCreateNew = data.swipeCreateNew;
            if (typeof data.swipeMinSpeed === "number")
                root.swipeMinSpeed = Math.round(data.swipeMinSpeed);
            root.syncSelectBindings();
            root.loaded = true;
        } catch (e) {
            root.loaded = true;
        }
    }

    function serializeState(): string {
        return JSON.stringify({
            deviceName: root.deviceName,
            sensitivity: Number(root.sensitivity.toFixed(2)),
            accelProfile: root.accelProfile,
            touchpadOnly: root.touchpadOnly,
            scrollFactor: Number(root.scrollFactor.toFixed(2)),
            naturalScroll: root.naturalScroll,
            disableWhileTyping: root.disableWhileTyping,
            tapToClick: root.tapToClick,
            tapAndDrag: root.tapAndDrag,
            dragLock: root.dragLock,
            drag3fg: root.drag3fg,
            clickfinger: root.clickfinger,
            tapButtonMap: root.tapButtonMap,
            middleEmulation: root.middleEmulation,
            swipeDistance: root.swipeDistance,
            swipeCancelRatio: Number(root.swipeCancelRatio.toFixed(2)),
            swipeInvert: root.swipeInvert,
            swipeCreateNew: root.swipeCreateNew,
            swipeMinSpeed: root.swipeMinSpeed
        });
    }

    function scheduleApply(needReload: bool): void {
        if (!root.loaded)
            return;
        if (needReload)
            root.pendingReload = true;
        applyTimer.restart();
    }

    function flushApply(): void {
        const reloadArg = root.pendingReload ? "reload" : "";
        root.pendingReload = false;
        const payload = root.serializeState();
        applyProc.command = reloadArg
            ? [`${Paths.home}/.local/bin/trackpad-ctl`, "apply", payload, reloadArg]
            : [`${Paths.home}/.local/bin/trackpad-ctl`, "apply", payload];
        applyProc.running = true;
    }

    title: Tr.tr("Trackpad")

    Component.onCompleted: loadTimer.start()

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        Timer {
            id: loadTimer

            interval: 30
            onTriggered: readProc.running = true
        }

        Timer {
            id: applyTimer

            interval: 120
            onTriggered: root.flushApply()
        }

        Process {
            id: readProc

            command: [`${Paths.home}/.local/bin/trackpad-ctl`, "read"]
            stdout: StdioCollector {
                onStreamFinished: root.applyStateFromJson(text)
            }
        }

        Process {
            id: applyProc
        }

        Process {
            id: resetProc

            command: [`${Paths.home}/.local/bin/trackpad-ctl`, "reset"]
            stdout: StdioCollector {
                onStreamFinished: {
                    root.applyStateFromJson(text);
                    Toaster.toast(Tr.tr("Trackpad"), Tr.tr("Restored default trackpad settings"), "restart_alt", Toast.Success);
                }
            }
        }

        Process {
            id: reloadProc

            command: ["hyprctl", "reload"]
            onExited: code => {
                if (code === 0)
                    Toaster.toast(Tr.tr("Hyprland"), Tr.tr("Reloaded trackpad & gesture rules"), "sync", Toast.Success);
                else
                    Toaster.toast(Tr.tr("Hyprland"), Tr.tr("Reload returned an error"), "error", Toast.Error);
            }
        }

        Process {
            id: rebindReloadProc

            command: ["hyprctl", "reload"]
            onExited: code => {
                if (code === 0)
                    Toaster.toast(Tr.tr("Touchpad"), Tr.tr("Re-initialized touchpad driver & reloaded rules"), "touchpad_mouse", Toast.Success);
                else
                    Toaster.toast(Tr.tr("Touchpad"), Tr.tr("Touchpad rebound, but Hyprland reload failed"), "error", Toast.Error);
            }
        }

        Process {
            id: rebindProc

            command: [
                "pkexec",
                "sh",
                "-c",
                "found=0; for d in /sys/bus/i2c/drivers/i2c_hid_acpi/i2c-*; do [ -e \"$d\" ] || continue; found=1; b=\"${d##*/}\"; echo \"$b\" > /sys/bus/i2c/drivers/i2c_hid_acpi/unbind && sleep 0.4 && echo \"$b\" > /sys/bus/i2c/drivers/i2c_hid_acpi/bind || exit 1; done; [ \"$found\" -eq 1 ]"
            ]
            onExited: code => {
                if (code === 0)
                    rebindReloadProc.running = true;
                else if (code !== 126)
                    Toaster.toast(Tr.tr("Touchpad"), Tr.tr("Failed to re-initialize touchpad driver"), "error", Toast.Error);
            }
        }

        // Overview
        SectionHeader {
            first: true
            text: Tr.tr("Overview")
        }

        InfoRow {
            first: true
            icon: "touchpad_mouse"
            label: Tr.tr("Touchpad device")
            subtext: Tr.tr("Managed via ~/.config/caelestia/hypr-trackpad.lua")
            value: root.deviceName ? root.deviceName : Tr.tr("Detecting…")
        }

        InfoRow {
            last: true
            icon: "speed"
            label: Tr.tr("Current profile")
            subtext: root.touchpadOnly ? Tr.tr("Sensitivity isolated from external mice") : Tr.tr("Applied globally to all pointing devices")
            value: `${root.sensitivity > 0 ? "+" : ""}${root.sensitivity.toFixed(2)} · ${root.scrollFactor.toFixed(2)}× scroll`
        }

        // Pointer & Sensitivity
        SectionHeader {
            text: Tr.tr("Pointer & Sensitivity")
        }

        SliderRow {
            first: true
            icon: "speed"
            label: Tr.tr("Touchpad sensitivity")
            valueLabel: `${root.sensitivity > 0 ? "+" : ""}${root.sensitivity.toFixed(2)}`
            value: (root.sensitivity + 1.0) / 2.0
            onMoved: v => {
                root.sensitivity = Math.round(((v * 2.0) - 1.0) * 20) / 20;
                root.scheduleApply(true);
            }
        }

        SelectRow {
            id: accelSelect

            label: Tr.tr("Acceleration profile")
            subtext: Tr.tr("Adaptive speeds up on fast flicks; Flat keeps linear 1:1 tracking")
            menuItems: root.accelItems
            active: root.accelItems.find(i => i.value === root.accelProfile) ?? root.accelItems[0]
            onSelected: item => {
                root.accelProfile = String(item.value);
                root.scheduleApply(true);
            }
        }

        ToggleRow {
            last: true
            text: Tr.tr("Isolate speed to trackpad only")
            subtext: Tr.tr("Keep external USB / Bluetooth mouse sensitivity untouched")
            checked: root.touchpadOnly
            onToggled: {
                root.touchpadOnly = checked;
                root.scheduleApply(true);
            }
        }

        // Scrolling
        SectionHeader {
            text: Tr.tr("Scrolling")
        }

        SliderRow {
            first: true
            icon: "swipe"
            label: Tr.tr("Two-finger scroll speed")
            valueLabel: `${root.scrollFactor.toFixed(2)}×`
            value: (root.scrollFactor - 0.1) / 1.9
            onMoved: v => {
                root.scrollFactor = Math.round((0.1 + v * 1.9) * 20) / 20;
                root.scheduleApply(false);
            }
        }

        ToggleRow {
            last: true
            text: Tr.tr("Natural scrolling")
            subtext: Tr.tr("Content follows finger direction like a touchscreen")
            checked: root.naturalScroll
            onToggled: {
                root.naturalScroll = checked;
                root.scheduleApply(false);
            }
        }

        // Tapping & Clicking
        SectionHeader {
            text: Tr.tr("Tapping & Clicking")
        }

        ToggleRow {
            first: true
            text: Tr.tr("Tap to click")
            subtext: Tr.tr("1-finger tap for left, 2 for right, 3 for middle click")
            checked: root.tapToClick
            onToggled: {
                root.tapToClick = checked;
                root.scheduleApply(false);
            }
        }

        ToggleRow {
            text: Tr.tr("Tap and drag")
            subtext: Tr.tr("Double-tap and hold to drag windows or highlight text")
            checked: root.tapAndDrag
            disabled: !root.tapToClick
            onToggled: {
                root.tapAndDrag = checked;
                root.scheduleApply(false);
            }
        }

        SelectRow {
            id: dragLockSelect

            label: Tr.tr("Drag lock")
            subtext: Tr.tr("Hold drag after lifting finger (requires Tap and drag)")
            menuItems: root.dragLockItems
            active: root.dragLockItems.find(i => i.value === root.dragLock) ?? root.dragLockItems[0]
            onSelected: item => {
                root.dragLock = item.value;
                root.scheduleApply(false);
            }
        }

        SelectRow {
            id: drag3fgSelect

            label: Tr.tr("Multi-finger drag")
            subtext: Tr.tr("Slide 3 or 4 fingers to drag without clicking")
            menuItems: root.drag3fgItems
            active: root.drag3fgItems.find(i => i.value === root.drag3fg) ?? root.drag3fgItems[0]
            onSelected: item => {
                root.drag3fg = item.value;
                root.scheduleApply(false);
            }
        }

        ToggleRow {
            text: Tr.tr("Clickfinger behavior")
            subtext: Tr.tr("Use 1 / 2 / 3 finger physical press instead of bottom button zones")
            checked: root.clickfinger
            onToggled: {
                root.clickfinger = checked;
                root.scheduleApply(false);
            }
        }

        SelectRow {
            id: tapMapSelect

            label: Tr.tr("Tap finger mapping")
            subtext: Tr.tr("Button mapping for 1 / 2 / 3 finger taps")
            menuOnTop: true
            menuItems: root.tapMapItems
            active: root.tapMapItems.find(i => i.value === root.tapButtonMap) ?? root.tapMapItems[0]
            onSelected: item => {
                root.tapButtonMap = String(item.value);
                root.scheduleApply(false);
            }
        }

        ToggleRow {
            last: true
            text: Tr.tr("Middle button emulation")
            subtext: Tr.tr("Press left and right areas together to middle-click")
            checked: root.middleEmulation
            onToggled: {
                root.middleEmulation = checked;
                root.scheduleApply(false);
            }
        }

        // Palm Rejection
        SectionHeader {
            text: Tr.tr("Palm Rejection")
        }

        ToggleRow {
            first: true
            last: true
            text: Tr.tr("Disable while typing")
            subtext: Tr.tr("Ignore accidental palm touches while typing on keyboard")
            checked: root.disableWhileTyping
            onToggled: {
                root.disableWhileTyping = checked;
                root.scheduleApply(false);
            }
        }

        // Touchpad Gestures
        SectionHeader {
            text: Tr.tr("Touchpad Gestures")
        }

        StepperRow {
            first: true
            label: Tr.tr("Workspace swipe distance (px)")
            subtext: Tr.tr("Finger travel required to switch workspaces")
            value: root.swipeDistance
            from: 200
            to: 1400
            stepSize: 50
            onMoved: v => {
                root.swipeDistance = Math.round(v);
                root.scheduleApply(false);
            }
        }

        SliderRow {
            icon: "gesture"
            label: Tr.tr("Swipe cancel threshold")
            valueLabel: `${Math.round(root.swipeCancelRatio * 100)}%`
            value: (root.swipeCancelRatio - 0.05) / 0.75
            onMoved: v => {
                root.swipeCancelRatio = Math.round((0.05 + v * 0.75) * 20) / 20;
                root.scheduleApply(false);
            }
        }

        StepperRow {
            label: Tr.tr("Minimum flick speed")
            subtext: Tr.tr("Fast swipe velocity that commits workspace switch")
            value: root.swipeMinSpeed
            from: 0
            to: 20
            stepSize: 1
            onMoved: v => {
                root.swipeMinSpeed = Math.round(v);
                root.scheduleApply(false);
            }
        }

        ToggleRow {
            text: Tr.tr("Invert workspace swipe")
            subtext: Tr.tr("Natural direction for 4-finger workspace switching")
            checked: root.swipeInvert
            onToggled: {
                root.swipeInvert = checked;
                root.scheduleApply(false);
            }
        }

        ToggleRow {
            text: Tr.tr("Create new workspace on swipe")
            subtext: Tr.tr("Swiping past the last workspace creates a fresh empty one")
            checked: root.swipeCreateNew
            onToggled: {
                root.swipeCreateNew = checked;
                root.scheduleApply(false);
            }
        }

        InfoRow {
            last: true
            icon: "touch_app"
            label: Tr.tr("Active gesture shortcuts")
            subtext: Tr.tr("Defined in ~/.config/hypr/hyprland/gestures.lua")
            value: Tr.tr("4-finger ↔ · 3-finger ↕")
        }

        // Actions
        SectionHeader {
            text: Tr.tr("Actions")
        }

        RowButton {
            first: true
            icon: "sync"
            text: Tr.tr("Reload Hyprland input configuration")
            subtext: Tr.tr("Re-apply ~/.config/caelestia/hypr-trackpad.lua")
            onClicked: reloadProc.running = true
        }

        RowButton {
            icon: "touchpad_mouse"
            text: Tr.tr("Reset touchpad driver (rebind I2C-HID)")
            subtext: Tr.tr("Re-initializes I2C-HID touchpad via pkexec like the hardware toggle key")
            disabled: rebindProc.running || rebindReloadProc.running
            onClicked: rebindProc.running = true
        }

        RowButton {
            last: true
            icon: "restart_alt"
            text: Tr.tr("Reset trackpad settings to defaults")
            subtext: Tr.tr("Restore 0.00 sensitivity, 0.30× scroll & default gestures")
            disabled: resetProc.running
            onClicked: resetProc.running = true
        }
    }
}
