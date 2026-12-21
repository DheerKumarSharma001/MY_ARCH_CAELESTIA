pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import Caelestia
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.containers
import qs.components.controls
import qs.services
import qs.utils

Scope {
    id: root

    property bool open: false
    property bool windowVisible: false
    property ShellScreen targetScreen: Screens.screens[0] ?? Quickshell.screens[0]

    property var allItems: []
    property var recentGlyphs: []
    property string category: "all"       // "all" | "recent" | "emojis" | "symbols" | "icons"
    property string searchText: ""
    property int selectedIndex: 0
    property bool loading: false

    readonly property string scriptPath: `${Paths.home}/.local/bin/emoji-menu`
    readonly property int cols: root.category === "symbols" ? 3 : 9

    readonly property var categoryTabs: [
        { id: "all", label: Tr.tr("All") },
        { id: "recent", label: Tr.tr("Recent") },
        { id: "emojis", label: Tr.tr("Emojis") },
        { id: "symbols", label: Tr.tr("Symbols") },
        { id: "icons", label: Tr.tr("Icons") }
    ]

    readonly property var filteredItems: {
        const q = root.searchText.trim().toLowerCase();
        const cat = root.category;

        if (cat === "recent") {
            const byGlyph = ({});
            for (const it of root.allItems)
                byGlyph[it.glyph] = it;
            const out = [];
            for (const g of root.recentGlyphs) {
                const hit = byGlyph[g];
                if (!hit)
                    continue;
                if (q.length > 0 && (hit.search ?? "").indexOf(q) === -1)
                    continue;
                out.push(hit);
            }
            return out;
        }

        const out = [];
        for (const it of root.allItems) {
            if (cat !== "all" && it.cat !== cat)
                continue;
            if (q.length > 0 && (it.search ?? "").indexOf(q) === -1)
                continue;
            out.push(it);
        }

        // Surface recent picks first when viewing "All" with empty search
        if (cat === "all" && q.length === 0 && root.recentGlyphs.length > 0) {
            const byGlyph = ({});
            for (const it of root.allItems)
                byGlyph[it.glyph] = it;
            const recSet = ({});
            const recOut = [];
            for (const g of root.recentGlyphs) {
                if (byGlyph[g]) {
                    recSet[g] = true;
                    recOut.push(byGlyph[g]);
                }
            }
            for (const it of out) {
                if (!recSet[it.glyph])
                    recOut.push(it);
            }
            return recOut;
        }

        return out;
    }

    readonly property var currentItem: (root.filteredItems.length > 0 && root.selectedIndex >= 0 && root.selectedIndex < root.filteredItems.length)
        ? root.filteredItems[root.selectedIndex]
        : null

    function pickActiveScreen(): void {
        const mon = Hypr.focusedMonitor;
        for (const s of Screens.screens) {
            if (Hypr.monitorFor(s) === mon) {
                root.targetScreen = s;
                return;
            }
        }
        if (Screens.screens.length > 0)
            root.targetScreen = Screens.screens[0];
    }

    function refreshItems(): void {
        if (loadProc.running)
            return;
        root.loading = root.allItems.length === 0;
        loadProc.running = true;
    }

    function openOverlay(): void {
        hideTimer.stop();
        root.pickActiveScreen();
        root.searchText = "";
        root.selectedIndex = 0;
        root.windowVisible = true;
        root.open = true;
        if (root.allItems.length === 0)
            root.refreshItems();
        Qt.callLater(() => {
            searchInput.text = "";
            searchInput.forceActiveFocus();
            gridView.positionViewAtIndex(0, GridView.Beginning);
        });
    }

    function closeOverlay(): void {
        if (!root.open && !root.windowVisible)
            return;
        root.open = false;
        hideTimer.restart();
    }

    function toggleOverlay(): void {
        if (root.open)
            root.closeOverlay();
        else
            root.openOverlay();
    }

    function moveSelection(delta: int): void {
        const len = root.filteredItems.length;
        if (len <= 0)
            return;
        const next = ((root.selectedIndex + delta) % len + len) % len;
        root.selectedIndex = next;
        gridView.positionViewAtIndex(next, GridView.Contain);
    }

    function cycleCategory(step: int): void {
        const n = root.categoryTabs.length;
        let idx = 0;
        for (let i = 0; i < n; i++) {
            if (root.categoryTabs[i].id === root.category) {
                idx = i;
                break;
            }
        }
        const nextIdx = (idx + step + n) % n;
        root.category = root.categoryTabs[nextIdx].id;
        root.selectedIndex = 0;
        gridView.positionViewAtIndex(0, GridView.Beginning);
    }

    function copyAndClose(item: var): void {
        if (!item)
            return;
        copyProc.command = [root.scriptPath, "--copy", item.glyph];
        copyProc.running = true;
        Toaster.toast(Tr.tr("Copied %1").arg(item.glyph), item.label, "mood");
        root.closeOverlay();
    }

    onFilteredItemsChanged: {
        if (filteredItems.length === 0)
            selectedIndex = 0;
        else if (selectedIndex >= filteredItems.length)
            selectedIndex = filteredItems.length - 1;
    }

    IpcHandler {
        function toggle(): void {
            root.toggleOverlay();
        }

        function open(): void {
            root.openOverlay();
        }

        function close(): void {
            root.closeOverlay();
        }

        target: "emoji"
    }

    Timer {
        id: hideTimer

        interval: 150
        onTriggered: {
            if (!root.open)
                root.windowVisible = false;
        }
    }

    Timer {
        running: true
        interval: 1100
        repeat: false
        onTriggered: {
            if (!root.open && root.allItems.length === 0)
                root.refreshItems();
        }
    }

    Process {
        id: loadProc

        command: [root.scriptPath, "--list-json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(text);
                    if (parsed && Array.isArray(parsed.items))
                        root.allItems = parsed.items;
                    if (parsed && Array.isArray(parsed.recent))
                        root.recentGlyphs = parsed.recent;
                } catch (e) {
                    console.warn("EmojiOverlay parse error:", e);
                }
            }
        }
        onExited: root.loading = false
    }

    Process {
        id: copyProc

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(text);
                    if (parsed && Array.isArray(parsed.recent))
                        root.recentGlyphs = parsed.recent;
                } catch (e) {
                }
            }
        }
    }

    StyledWindow {
        id: win

        name: "emoji"
        screen: root.targetScreen
        visible: root.windowVisible

        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        readonly property int cardWidth: Math.min(640, ((win.screen?.width ?? 1920) - 80))
        readonly property int cardHeight: Math.min(540, Math.round((win.screen?.height ?? 1080) * 0.68))

        implicitWidth: cardWidth
        implicitHeight: cardHeight

        HyprlandFocusGrab {
            active: root.open && win.visible
            windows: [win]
            onCleared: root.closeOverlay()
        }

        StyledRect {
            id: surfaceCard

            anchors.fill: parent
            radius: Tokens.rounding.extraLarge
            color: Colours.tPalette.m3surface
            border.width: 1
            border.color: Qt.alpha(Colours.palette.m3outlineVariant, 0.72)

            opacity: root.open ? 1 : 0
            scale: root.open ? 1 : 0.96

            Behavior on opacity {
                Anim {
                    duration: Tokens.anim.durations.expressiveFastEffects
                }
            }

            Behavior on scale {
                Anim {
                    duration: Tokens.anim.durations.expressiveFastEffects
                }
            }

            ColumnLayout {
                id: mainCol

                anchors.fill: parent
                anchors.margins: Tokens.padding.extraLarge
                spacing: Tokens.spacing.medium

                // Header Search Bar + Match Counter
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.small

                    StyledRect {
                        Layout.fillWidth: true
                        implicitHeight: Math.max(42, searchInput.implicitHeight + Tokens.padding.small * 2)
                        radius: Tokens.rounding.full
                        color: Colours.tPalette.m3surfaceContainerHigh
                        border.width: searchInput.activeFocus ? 1.5 : 1
                        border.color: searchInput.activeFocus ? Qt.alpha(Colours.palette.m3primary, 0.7) : Qt.alpha(Colours.palette.m3outlineVariant, 0.4)

                        Behavior on border.color {
                            CAnim {}
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Tokens.padding.large
                            anchors.rightMargin: Tokens.padding.small
                            spacing: Tokens.spacing.small

                            StyledText {
                                text: "emoji >"
                                color: Colours.palette.m3primary
                                font: Tokens.font.label.large
                            }

                            Item {
                                Layout.fillWidth: true
                                Layout.fillHeight: true

                                StyledText {
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: Tr.tr("Search emojis, symbols & Nerd icons")
                                    color: Colours.palette.m3onSurfaceVariant
                                    font: Tokens.font.body.small
                                    opacity: searchInput.text.length === 0 ? 0.78 : 0
                                    elide: Text.ElideRight

                                    Behavior on opacity {
                                        Anim {
                                            type: Anim.DefaultEffects
                                        }
                                    }
                                }

                                TextFieldBase {
                                    id: searchInput

                                    anchors.fill: parent
                                    leftPadding: 0
                                    rightPadding: 0
                                    topPadding: 0
                                    bottomPadding: 0
                                    background: Item {}

                                    onTextChanged: {
                                        root.searchText = text;
                                        root.selectedIndex = 0;
                                        gridView.positionViewAtIndex(0, GridView.Beginning);
                                    }

                                    onAccepted: {
                                        if (root.currentItem)
                                            root.copyAndClose(root.currentItem);
                                    }

                                    Keys.onEscapePressed: root.closeOverlay()

                                    Keys.onPressed: event => {
                                        if (event.key === Qt.Key_Right) {
                                            root.moveSelection(1);
                                            event.accepted = true;
                                        } else if (event.key === Qt.Key_Left) {
                                            root.moveSelection(-1);
                                            event.accepted = true;
                                        } else if (event.key === Qt.Key_Down) {
                                            root.moveSelection(root.cols);
                                            event.accepted = true;
                                        } else if (event.key === Qt.Key_Up) {
                                            root.moveSelection(-root.cols);
                                            event.accepted = true;
                                        } else if (event.key === Qt.Key_Tab) {
                                            root.cycleCategory(1);
                                            event.accepted = true;
                                        } else if (event.key === Qt.Key_Backtab) {
                                            root.cycleCategory(-1);
                                            event.accepted = true;
                                        }
                                    }
                                }
                            }

                            IconButton {
                                icon: "close"
                                type: IconButton.Text
                                visible: searchInput.text.length > 0
                                onClicked: {
                                    searchInput.clear();
                                    searchInput.forceActiveFocus();
                                }
                            }
                        }
                    }

                    StyledRect {
                        implicitHeight: 38
                        implicitWidth: counterTxt.implicitWidth + Tokens.padding.large * 2
                        radius: Tokens.rounding.full
                        color: Colours.tPalette.m3surfaceContainerHigh

                        StyledText {
                            id: counterTxt

                            anchors.centerIn: parent
                            text: `${root.filteredItems.length}`
                            color: Colours.palette.m3onSurfaceVariant
                            font: Tokens.font.label.medium
                        }
                    }
                }

                // Category Pill Filter Bar
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.small

                    Repeater {
                        model: root.categoryTabs

                        delegate: StyledRect {
                            id: tabChip

                            required property var modelData
                            readonly property bool active: root.category === modelData.id

                            Layout.fillWidth: true
                            implicitHeight: 32
                            radius: Tokens.rounding.full
                            color: active ? Colours.palette.m3secondaryContainer : Colours.tPalette.m3surfaceContainerHigh

                            Behavior on color {
                                CAnim {}
                            }

                            StateLayer {
                                radius: tabChip.radius
                                color: tabChip.active ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurface
                                onClicked: {
                                    root.category = tabChip.modelData.id;
                                    root.selectedIndex = 0;
                                    gridView.positionViewAtIndex(0, GridView.Beginning);
                                    searchInput.forceActiveFocus();
                                }
                            }

                            StyledText {
                                anchors.centerIn: parent
                                text: tabChip.modelData.id === "recent" && root.recentGlyphs.length > 0
                                    ? `${tabChip.modelData.label} (${root.recentGlyphs.length})`
                                    : tabChip.modelData.label
                                font: Tokens.font.label.medium
                                color: tabChip.active ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurfaceVariant
                            }
                        }
                    }
                }

                // Virtualized Grid Container
                StyledRect {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: Tokens.rounding.large
                    color: Colours.tPalette.m3surfaceContainerLow

                    GridView {
                        id: gridView

                        anchors.fill: parent
                        anchors.margins: Tokens.padding.small
                        clip: true

                        model: root.filteredItems
                        currentIndex: root.selectedIndex
                        cellWidth: Math.max(48, Math.floor(width / root.cols))
                        cellHeight: root.category === "symbols" ? 54 : 58
                        boundsBehavior: Flickable.StopAtBounds

                        delegate: Item {
                            id: cell

                            required property int index
                            required property var modelData
                            readonly property bool selected: root.selectedIndex === index

                            width: gridView.cellWidth
                            height: gridView.cellHeight

                            StyledRect {
                                anchors.fill: parent
                                anchors.margins: 3
                                radius: Tokens.rounding.medium
                                color: cell.selected
                                    ? Colours.palette.m3primaryContainer
                                    : (hoverHandler.hovered ? Colours.tPalette.m3surfaceContainerHighest : "transparent")
                                border.width: cell.selected ? 1.5 : 0
                                border.color: cell.selected ? Colours.palette.m3primary : "transparent"

                                Behavior on color {
                                    CAnim {}
                                }

                                HoverHandler {
                                    id: hoverHandler
                                    cursorShape: Qt.PointingHandCursor
                                    onHoveredChanged: {
                                        if (hovered)
                                            root.selectedIndex = cell.index;
                                    }
                                }

                                TapHandler {
                                    onTapped: root.copyAndClose(cell.modelData)
                                }

                                Text {
                                    anchors.centerIn: parent
                                    width: parent.width - 10
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                    elide: Text.ElideRight
                                    text: cell.modelData.glyph ?? ""
                                    color: cell.selected ? Colours.palette.m3onPrimaryContainer : Colours.palette.m3onSurface
                                    font.family: {
                                        if (cell.modelData.cat === "icons")
                                            return "CaskaydiaCove Nerd Font";
                                        if (cell.modelData.cat === "symbols")
                                            return Tokens.font.family.mono;
                                        return "Noto Color Emoji";
                                    }
                                    font.pixelSize: cell.modelData.cat === "symbols" ? 15 : (cell.modelData.cat === "icons" ? 23 : 27)
                                }
                            }
                        }
                    }

                    // Empty / Loading State
                    ColumnLayout {
                        anchors.centerIn: parent
                        visible: root.filteredItems.length === 0
                        spacing: Tokens.spacing.small

                        MaterialIcon {
                            Layout.alignment: Qt.AlignHCenter
                            text: root.loading ? "hourglass_top" : "mood_bad"
                            fontStyle: Tokens.font.icon.extraLarge
                            color: Colours.palette.m3onSurfaceVariant
                        }

                        StyledText {
                            Layout.alignment: Qt.AlignHCenter
                            text: {
                                if (root.loading)
                                    return Tr.tr("Loading emojis & icons…");
                                if (root.category === "recent" && root.recentGlyphs.length === 0)
                                    return Tr.tr("No recent picks yet");
                                return Tr.tr("No matching emojis or icons");
                            }
                            color: Colours.palette.m3onSurfaceVariant
                            font: Tokens.font.body.medium
                        }
                    }
                }

                // Bottom Highlighted Item Preview Strip
                StyledRect {
                    Layout.fillWidth: true
                    implicitHeight: 54
                    radius: Tokens.rounding.large
                    color: Colours.tPalette.m3surfaceContainerHigh

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Tokens.padding.medium
                        anchors.rightMargin: Tokens.padding.medium
                        spacing: Tokens.spacing.medium

                        StyledRect {
                            implicitWidth: 38
                            implicitHeight: 38
                            radius: Tokens.rounding.medium
                            color: Colours.tPalette.m3surfaceContainerHighest

                            Text {
                                anchors.centerIn: parent
                                text: root.currentItem?.glyph ?? "✨"
                                color: Colours.palette.m3onSurface
                                font.family: {
                                    const c = root.currentItem?.cat;
                                    if (c === "icons")
                                        return "CaskaydiaCove Nerd Font";
                                    if (c === "symbols")
                                        return Tokens.font.family.mono;
                                    return "Noto Color Emoji";
                                }
                                font.pixelSize: root.currentItem?.cat === "symbols" ? 14 : 22
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1

                            StyledText {
                                Layout.fillWidth: true
                                text: root.currentItem?.label ?? Tr.tr("Select an emoji or symbol")
                                color: Colours.palette.m3onSurface
                                font: Tokens.font.title.small
                                elide: Text.ElideRight
                            }

                            StyledText {
                                Layout.fillWidth: true
                                text: root.currentItem?.meta ?? ""
                                color: Colours.palette.m3onSurfaceVariant
                                font: Tokens.font.label.small
                                elide: Text.ElideRight
                            }
                        }

                        StyledText {
                            text: Tr.tr("Arrows wrap · Tab filter · Enter copy")
                            color: Colours.palette.m3onSurfaceVariant
                            font: Tokens.font.label.small
                            opacity: 0.78
                        }
                    }
                }
            }
        }
    }
}
