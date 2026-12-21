pragma ComponentBehavior: Bound

import "popouts" as BarPopouts
import "components"
import "components/workspaces"
import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import qs.components
import qs.services

GridLayout {
    id: root

    required property ShellScreen screen
    required property ScreenState screenState
    required property BarPopouts.Wrapper popouts
    required property bool fullscreen
    property bool horizontal: false
    readonly property int vPadding: BarPrefs.edgePadding

    function closeTray(): void {
        if (!Config.bar.tray.compact)
            return;

        for (let i = 0; i < repeater.count; i++) {
            const tray = (repeater.itemAt(i) as EntryWrapper)?.item as Tray;
            if (tray)
                tray.expanded = false;
        }
    }

    function checkPopout(x: real, y: real): void {
        const ch = childAt(horizontal ? x : width / 2, horizontal ? height / 2 : y) as EntryWrapper;

        if (ch?.entryId !== "tray")
            closeTray();

        if (!ch) {
            popouts.hasCurrent = false;
            return;
        }

        const id = ch.entryId;

        if (id === "statusIcons" && Config.bar.popouts.statusIcons) {
            const items = (ch.item as StatusIcons).items;
            const pt = mapToItem(items, x, y);
            const icon = items.childAt(horizontal ? pt.x : items.width / 2, horizontal ? items.height / 2 : pt.y);
            if (icon) {
                popouts.currentName = icon.name;
                popouts.currentCenter = Qt.binding(() => horizontal
                    ? icon.mapToItem(root, icon.implicitWidth / 2, 0).x
                    : icon.mapToItem(root, 0, icon.implicitHeight / 2).y);
                popouts.hasCurrent = true;
            }
        } else if (id === "tray" && Config.bar.popouts.tray) {
            const tray = ch.item as Tray;
            const expandPt = tray.expandIcon && tray.expandIcon.active ? mapToItem(tray.expandIcon, x, y) : Qt.point(-1, -1);
            const inExpand = tray.expandIcon && tray.expandIcon.active && tray.expandIcon.contains(expandPt);
            if (!Config.bar.tray.compact || (tray.expanded && !inExpand)) {
                let hitIdx = -1;
                const halfGap = tray.layout.spacing / 2 + 1;
                for (let i = 0; i < tray.items.count; i++) {
                    const ti = tray.items.itemAt(i);
                    if (!ti)
                        continue;
                    const pt = mapToItem(ti, x, y);
                    // Only constrain along the tray's main axis so moving cross-axis toward the popout never drops hover
                    const mainCoord = horizontal ? pt.x : pt.y;
                    const mainSpan = horizontal ? ti.width : ti.height;
                    if (mainCoord >= -halfGap && mainCoord <= mainSpan + halfGap) {
                        hitIdx = i;
                        break;
                    }
                }
                const trayItem = hitIdx >= 0 ? tray.items.itemAt(hitIdx) : null;
                if (trayItem && trayItem.modelData?.hasMenu) {
                    popouts.currentName = `traymenu${hitIdx}`;
                    popouts.currentCenter = Qt.binding(() => horizontal
                        ? trayItem.mapToItem(root, trayItem.implicitWidth / 2, 0).x
                        : trayItem.mapToItem(root, 0, trayItem.implicitHeight / 2).y);
                    popouts.hasCurrent = true;
                } else if (!popouts.currentName.startsWith("traymenu")) {
                    popouts.hasCurrent = false;
                }
            } else {
                popouts.hasCurrent = false;
                tray.expanded = true;
            }
        } else if (id === "activeWindow" && Config.bar.popouts.activeWindow && Config.bar.activeWindow.showOnHover) {
            popouts.currentName = id.toLowerCase();
            popouts.currentCenter = (horizontal
                ? (ch.item as Item).mapToItem(root, (ch.item as Item).implicitWidth / 2, 0).x
                : (ch.item as Item).mapToItem(root, 0, (ch.item as Item).implicitHeight / 2).y) ?? 0;
            popouts.hasCurrent = true;
        }
    }

    function handleWheel(x: real, y: real, angleDelta: point): void {
        const ch = childAt(horizontal ? x : width / 2, horizontal ? height / 2 : y) as EntryWrapper;
        if (ch?.entryId === "workspaces" && Config.bar.scrollActions.workspaces) {
            // Workspace scroll
            const mon = Hypr.monitorFor(screen);
            const specialWs = mon?.lastIpcObject.specialWorkspace.name;
            if (specialWs?.length > 0)
                Hypr.dispatch(Hypr.usingLua ? `hl.dsp.workspace.toggle_special("${specialWs.slice(8)}")` : `togglespecialworkspace ${specialWs.slice(8)}`);
            else if (angleDelta.y < 0 || mon.activeWorkspace?.id > 1)
                Hypr.dispatch(Hypr.usingLua ? `hl.dsp.focus({ workspace = "r${angleDelta.y > 0 ? "-" : "+"}1" })` : `workspace r${angleDelta.y > 0 ? "-" : "+"}1`);
        } else if ((horizontal ? x < screen.width / 2 : y < screen.height / 2) && Config.bar.scrollActions.volume) {
            // Volume scroll on first half
            if (angleDelta.y > 0)
                Audio.incrementVolume();
            else if (angleDelta.y < 0)
                Audio.decrementVolume();
        } else if (Config.bar.scrollActions.brightness) {
            // Brightness scroll on second half
            const monitor = Brightness.getMonitorForScreen(screen);
            if (angleDelta.y > 0)
                monitor.setBrightness(monitor.brightness + GlobalConfig.services.brightnessIncrement);
            else if (angleDelta.y < 0)
                monitor.setBrightness(monitor.brightness - GlobalConfig.services.brightnessIncrement);
        }
    }

    rows: horizontal ? 1 : -1
    columns: horizontal ? -1 : 1
    columnSpacing: horizontal ? BarPrefs.itemSpacing : 0
    rowSpacing: horizontal ? 0 : BarPrefs.itemSpacing

    Repeater {
        id: repeater

        model: ScriptModel {
            values: root.Config.bar.entries.values.filter(e => e.enabled)
        }

        DelegateChooser {
            role: "id"

            DelegateChoice {
                roleValue: "spacer"
                delegate: EntryWrapper {
                    Layout.fillWidth: root.horizontal
                    Layout.fillHeight: !root.horizontal
                }
            }
            DelegateChoice {
                roleValue: "logo"
                delegate: EntryWrapper {
                    OsIcon {
                        objectName: "taskbarLogo"
                    }
                }
            }
            DelegateChoice {
                roleValue: "workspaces"
                delegate: EntryWrapper {
                    Workspaces {
                        objectName: "taskbarWorkspaces"
                        screen: root.screen
                        fullscreen: root.fullscreen
                        horizontal: root.horizontal
                    }
                }
            }
            DelegateChoice {
                roleValue: "activeWindow"
                delegate: EntryWrapper {
                    ActiveWindow {
                        objectName: "taskbarActiveWindow"
                        bar: root
                        monitor: Brightness.getMonitorForScreen(root.screen)
                        horizontal: root.horizontal
                    }
                }
            }
            DelegateChoice {
                roleValue: "tray"
                delegate: EntryWrapper {
                    Tray {
                        objectName: "taskbarTray"
                        horizontal: root.horizontal
                    }
                }
            }
            DelegateChoice {
                roleValue: "clock"
                delegate: EntryWrapper {
                    Clock {
                        objectName: "taskbarClock"
                        horizontal: root.horizontal
                    }
                }
            }
            DelegateChoice {
                roleValue: "statusIcons"
                delegate: EntryWrapper {
                    StatusIcons {
                        objectName: "taskbarStatusIcons"
                        horizontal: root.horizontal
                    }
                }
            }
            DelegateChoice {
                roleValue: "power"
                delegate: EntryWrapper {
                    Power {
                        objectName: "taskbarPowerButton"
                        screenState: root.screenState
                    }
                }
            }
        }
    }

    component EntryWrapper: Item {
        required property var modelData
        required property int index
        default property Item item
        readonly property string entryId: modelData.id

        Layout.topMargin: !root.horizontal && index === 0 ? root.vPadding : 0
        Layout.bottomMargin: !root.horizontal && index === repeater.count - 1 ? root.vPadding : 0
        Layout.leftMargin: root.horizontal && index === 0 ? root.vPadding : 0
        Layout.rightMargin: root.horizontal && index === repeater.count - 1 ? root.vPadding : 0
        Layout.alignment: root.horizontal ? Qt.AlignVCenter : Qt.AlignHCenter

        implicitWidth: item?.implicitWidth ?? 0
        implicitHeight: item?.implicitHeight ?? 0

        children: item
    }
}
