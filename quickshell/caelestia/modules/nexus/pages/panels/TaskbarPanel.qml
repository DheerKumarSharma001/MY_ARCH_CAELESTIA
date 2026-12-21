pragma ComponentBehavior: Bound

import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components.controls
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    readonly property list<MenuItem> positionItems: [
        MenuItem {
            text: Tr.tr("Top edge")
            activeText: Tr.tr("Top")
            value: "top"
        },
        MenuItem {
            text: Tr.tr("Left edge")
            activeText: Tr.tr("Left")
            value: "left"
        },
        MenuItem {
            text: Tr.tr("Bottom edge")
            activeText: Tr.tr("Bottom")
            value: "bottom"
        },
        MenuItem {
            text: Tr.tr("Right edge")
            activeText: Tr.tr("Right")
            value: "right"
        }
    ]

    title: Tr.tr("Taskbar")
    isSubPage: true

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        // Position & Size
        SectionHeader {
            first: true
            text: Tr.tr("Position & Size")
        }

        SelectRow {
            first: true
            label: Tr.tr("Position")
            subtext: Tr.tr("Choose which screen edge the taskbar appears on")
            menuItems: root.positionItems
            active: root.positionItems.find(i => i.value === BarPrefs.position) ?? root.positionItems[0]
            onSelected: item => BarPrefs.setPosition(item.value)
        }

        SliderRow {
            icon: BarPrefs.isHorizontal ? "height" : "width"
            label: BarPrefs.isHorizontal ? Tr.tr("Bar height") : Tr.tr("Bar width")
            valueLabel: `${BarPrefs.barSize} px (${BarPrefs.totalSize} px total)`
            value: (BarPrefs.barSize - 22) / (64 - 22)
            onMoved: v => BarPrefs.setBarSize(22 + v * (64 - 22))
        }

        SliderRow {
            icon: "padding"
            label: Tr.tr("Outer margin")
            valueLabel: `${BarPrefs.barPadding} px`
            value: BarPrefs.barPadding / 16
            onMoved: v => BarPrefs.setBarPadding(v * 16)
        }

        SliderRow {
            icon: "space_bar"
            label: Tr.tr("Item spacing")
            valueLabel: `${BarPrefs.itemSpacing} px`
            value: (BarPrefs.itemSpacing - 2) / (24 - 2)
            onMoved: v => BarPrefs.setItemSpacing(2 + v * (24 - 2))
        }

        SliderRow {
            icon: "format_indent_increase"
            label: Tr.tr("Edge padding")
            valueLabel: `${BarPrefs.edgePadding} px`
            value: BarPrefs.edgePadding / 32
            onMoved: v => BarPrefs.setEdgePadding(v * 32)
        }

        SliderRow {
            icon: "title"
            label: Tr.tr("Window title max width")
            valueLabel: `${BarPrefs.titleMaxWidth} px`
            value: (BarPrefs.titleMaxWidth - 80) / (640 - 80)
            onMoved: v => BarPrefs.setTitleMaxWidth(80 + v * (640 - 80))
        }

        RowButton {
            last: true
            icon: "restart_alt"
            text: Tr.tr("Reset size & spacing")
            subtext: Tr.tr("Restore compact Top / Bottom and standard Left / Right dimensions")
            onClicked: BarPrefs.resetSizes()
        }

        // Behaviour
        SectionHeader {
            text: Tr.tr("Behaviour")
        }

        ToggleRow {
            first: true
            text: Tr.tr("Persistent")
            subtext: Tr.tr("Keep the bar visible at all times")
            checked: Config.bar.persistent
            onToggled: GlobalConfig.bar.persistent = checked
        }

        ToggleRow {
            text: Tr.tr("Show on hover")
            subtext: Tr.tr("Reveal the bar when the cursor reaches the screen edge")
            checked: Config.bar.showOnHover
            onToggled: GlobalConfig.bar.showOnHover = checked
        }

        StepperRow {
            last: true
            label: Tr.tr("Drag threshold")
            subtext: Tr.tr("Pixels dragged before the bar reveals")
            value: Config.bar.dragThreshold
            from: 0
            to: 200
            stepSize: 5
            onMoved: v => GlobalConfig.bar.dragThreshold = v
        }

        // Components
        SectionHeader {
            text: Tr.tr("Components")
        }

        NavRow {
            first: true
            icon: "workspaces"
            text: Tr.tr("Workspaces")
            subtext: Tr.tr("Indicators, window icons")
            onClicked: root.nState.openSubPage(6)
        }

        NavRow {
            icon: "web_asset"
            text: Tr.tr("Active window")
            subtext: Tr.tr("Title display, popout")
            onClicked: root.nState.openSubPage(7)
        }

        NavRow {
            icon: "widgets"
            text: Tr.tr("Tray")
            subtext: Tr.tr("System tray icons")
            onClicked: root.nState.openSubPage(8)
        }

        NavRow {
            icon: "signal_cellular_alt"
            text: Tr.tr("Status icons")
            subtext: Tr.tr("Visible indicators")
            onClicked: root.nState.openSubPage(9)
        }

        NavRow {
            last: true
            icon: "schedule"
            text: Tr.tr("Clock")
            subtext: Tr.tr("Date, icon, background")
            onClicked: root.nState.openSubPage(10)
        }

        // Scroll actions
        SectionHeader {
            text: Tr.tr("Scroll actions")
        }

        ToggleRow {
            first: true
            text: Tr.tr("Workspaces")
            subtext: Tr.tr("Scroll over the workspace indicator to switch workspaces")
            checked: Config.bar.scrollActions.workspaces
            onToggled: GlobalConfig.bar.scrollActions.workspaces = checked
        }

        ToggleRow {
            text: Tr.tr("Volume")
            subtext: BarPrefs.isHorizontal ? Tr.tr("Scroll on the left half of the bar to adjust volume") : Tr.tr("Scroll on the top half of the bar to adjust volume")
            checked: Config.bar.scrollActions.volume
            onToggled: GlobalConfig.bar.scrollActions.volume = checked
        }

        ToggleRow {
            last: true
            text: Tr.tr("Brightness")
            subtext: BarPrefs.isHorizontal ? Tr.tr("Scroll on the right half of the bar to adjust brightness") : Tr.tr("Scroll on the bottom half of the bar to adjust brightness")
            checked: Config.bar.scrollActions.brightness
            onToggled: GlobalConfig.bar.scrollActions.brightness = checked
        }
    }
}
