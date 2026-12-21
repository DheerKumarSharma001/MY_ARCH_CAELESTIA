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
import qs.components.effects
import qs.services
import qs.utils

Scope {
    id: root

    property bool open: false
    property bool windowVisible: false
    property ShellScreen targetScreen: Screens.screens[0] ?? Quickshell.screens[0]

    property var allItems: []
    property int pinnedCount: 0
    property string searchText: ""
    property bool pinnedOnly: false
    property bool clearConfirmOpen: false
    property int selectedIndex: 0
    property bool loading: false
    property bool showAll: false
    property string lastPayloadText: ""
    readonly property int initialDisplayLimit: 24

    readonly property string scriptPath: `${Paths.home}/.local/bin/clipboard-menu`

    readonly property var filteredItems: {
        const q = root.searchText.trim().toLowerCase();
        const pinnedFilter = root.pinnedOnly;
        const out = [];
        for (const item of root.allItems) {
            if (pinnedFilter && !item.isPinned)
                continue;
            if (q.length > 0 && (item.searchText ?? "").indexOf(q) === -1)
                continue;
            out.push(item);
        }
        return out;
    }

    readonly property var visibleFilteredItems: {
        if (root.showAll || root.searchText.trim().length > 0 || filteredItems.length <= root.initialDisplayLimit)
            return filteredItems;
        return filteredItems.slice(0, root.initialDisplayLimit);
    }

    readonly property int hiddenItemCount: Math.max(0, filteredItems.length - visibleFilteredItems.length)
    readonly property var packedItems: packBento(visibleFilteredItems)

    function isShortText(item: var): bool {
        if (!item || item.isImage)
            return false;
        return (item.lineCount ?? 1) <= 1 && (item.charCount ?? 0) <= 44;
    }

    function isLongText(item: var): bool {
        if (!item || item.isImage)
            return false;
        return (item.lineCount ?? 1) > 1 || (item.charCount ?? 0) > 58;
    }

    function packBento(items: var): var {
        const n = items ? items.length : 0;
        if (n === 0)
            return [];

        const packed = [];
        let i = 0;
        let rowIdx = 0;

        while (i < n) {
            const rem = n - i;
            if (rem === 1) {
                const one = items[i];
                const singleSpan = one.isImage ? (rowIdx === 0 ? 3 : 2) : 6;
                const singleH = one.isImage ? (rowIdx === 0 ? 176 : 150) : 108;
                packed.push(Object.assign({}, one, { bentoSpan: singleSpan, bentoHeight: singleH, flatIndex: i }));
                i += 1;
            } else if (rem === 2) {
                const a = items[i];
                const b = items[i + 1];
                let sA = 3;
                let sB = 3;
                let h = 112;
                if (a.isImage && b.isImage) {
                    sA = rowIdx === 0 ? 3 : 2;
                    sB = rowIdx === 0 ? 3 : 2;
                    h = rowIdx === 0 ? 172 : 150;
                } else if (a.isImage !== b.isImage) {
                    sA = a.isImage ? 2 : 4;
                    sB = b.isImage ? 2 : 4;
                    h = 148;
                } else if (rowIdx > 0) {
                    if (isShortText(a) && isLongText(b)) {
                        sA = 2;
                        sB = 4;
                    } else {
                        sA = 4;
                        sB = 2;
                    }
                    h = 108;
                } else {
                    sA = 3;
                    sB = 3;
                    h = 118;
                }
                packed.push(Object.assign({}, a, { bentoSpan: sA, bentoHeight: h, flatIndex: i }));
                packed.push(Object.assign({}, b, { bentoSpan: sB, bentoHeight: h, flatIndex: i + 1 }));
                i += 2;
            } else {
                const a = items[i];
                const b = items[i + 1];
                const c = items[i + 2];
                const allMediaRow = a.isImage && b.isImage;
                if (rowIdx === 0 || allMediaRow) {
                    const hasMedia = a.isImage || b.isImage || c.isImage;
                    const h3 = hasMedia ? 152 : 114;
                    packed.push(Object.assign({}, a, { bentoSpan: 2, bentoHeight: h3, flatIndex: i }));
                    packed.push(Object.assign({}, b, { bentoSpan: 2, bentoHeight: h3, flatIndex: i + 1 }));
                    packed.push(Object.assign({}, c, { bentoSpan: 2, bentoHeight: h3, flatIndex: i + 2 }));
                    i += 3;
                } else {
                    let sA = 4;
                    let sB = 2;
                    if (a.isImage !== b.isImage) {
                        sA = a.isImage ? 2 : 4;
                        sB = b.isImage ? 2 : 4;
                    } else if (isShortText(a) && isLongText(b)) {
                        sA = 2;
                        sB = 4;
                    }
                    const h2 = (a.isImage || b.isImage) ? 148 : 108;
                    packed.push(Object.assign({}, a, { bentoSpan: sA, bentoHeight: h2, flatIndex: i }));
                    packed.push(Object.assign({}, b, { bentoSpan: sB, bentoHeight: h2, flatIndex: i + 1 }));
                    i += 2;
                }
            }
            rowIdx += 1;
        }
        return packed;
    }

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

    function openOverlay(): void {
        hideTimer.stop();
        root.pickActiveScreen();
        root.searchText = "";
        root.showAll = false;
        root.clearConfirmOpen = false;
        root.selectedIndex = 0;
        root.windowVisible = true;
        root.open = true;
        root.refreshItems();
        Qt.callLater(() => {
            searchInput.text = "";
            searchInput.forceActiveFocus();
        });
    }

    function closeOverlay(): void {
        if (!root.open && !root.windowVisible)
            return;
        root.open = false;
        root.clearConfirmOpen = false;
        hideTimer.restart();
    }

    function toggleOverlay(): void {
        if (root.open)
            root.closeOverlay();
        else
            root.openOverlay();
    }

    function refreshItems(): void {
        if (actionProc.running)
            return;
        root.loading = true;
        refreshProc.running = true;
    }

    function applyJsonPayload(raw: string): void {
        if (raw === root.lastPayloadText && root.allItems.length > 0)
            return;
        try {
            const parsed = JSON.parse(raw);
            if (parsed && Array.isArray(parsed.items)) {
                root.lastPayloadText = raw;
                root.allItems = parsed.items;
                root.pinnedCount = parsed.pinnedCount ?? 0;
                if (root.packedItems.length === 0)
                    root.selectedIndex = 0;
                else if (root.selectedIndex >= root.packedItems.length)
                    root.selectedIndex = root.packedItems.length - 1;
            }
        } catch (e) {
            console.warn("ClipboardOverlay: failed to parse JSON:", e);
        }
    }

    function copyAndClose(item: var): void {
        if (!item)
            return;
        Quickshell.execDetached([root.scriptPath, "--copy", item.kind, item.id]);
        root.closeOverlay();
    }

    function togglePinItem(item: var): void {
        if (!item || actionProc.running)
            return;
        actionProc.command = [root.scriptPath, "--pin", item.kind, item.id];
        actionProc.running = true;
    }

    function deleteItem(item: var): void {
        if (!item || actionProc.running)
            return;
        actionProc.command = [root.scriptPath, "--delete", item.kind, item.id];
        actionProc.running = true;
    }

    function clearHistory(mode: string): void {
        if (actionProc.running)
            return;
        root.clearConfirmOpen = false;
        actionProc.command = [root.scriptPath, "--clear", mode];
        actionProc.running = true;
    }

    function moveSelection(delta: int): void {
        const len = root.packedItems.length;
        if (len <= 0)
            return;
        const next = (root.selectedIndex + delta + len) % len;
        root.selectedIndex = next;
    }

    function ensureVisible(itemY: real, itemH: real): void {
        const pad = surfaceCard.Tokens.spacing.small;
        if (itemY - pad < flick.contentY) {
            flick.contentY = Math.max(0, itemY - pad);
        } else if (itemY + itemH + pad > flick.contentY + flick.height) {
            const maxY = Math.max(0, flick.contentHeight - flick.height);
            flick.contentY = Math.min(maxY, itemY + itemH + pad - flick.height);
        }
    }

    onPackedItemsChanged: {
        if (packedItems.length === 0)
            selectedIndex = 0;
        else if (selectedIndex >= packedItems.length)
            selectedIndex = packedItems.length - 1;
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

        target: "clipboard"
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
        interval: 900
        repeat: false
        onTriggered: {
            if (!root.open && root.allItems.length === 0)
                root.refreshItems();
        }
    }

    Process {
        id: refreshProc

        command: [root.scriptPath, "--list-json"]
        stdout: StdioCollector {
            onStreamFinished: root.applyJsonPayload(text)
        }
        onExited: root.loading = false
    }

    Process {
        id: actionProc

        stdout: StdioCollector {
            onStreamFinished: root.applyJsonPayload(text)
        }
    }

    StyledWindow {
        id: win

        name: "clipboard"
        screen: root.targetScreen
        visible: root.windowVisible

        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        readonly property int cardWidth: Math.min(820, ((win.screen?.width ?? 1920) - 80))
        readonly property int maxWinHeight: Math.min(620, Math.round((win.screen?.height ?? 1080) * 0.72))

        implicitWidth: cardWidth
        implicitHeight: Math.min(maxWinHeight, mainCol.implicitHeight + contentItem.Tokens.padding.extraLarge * 2)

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
            border.color: Qt.alpha(Colours.palette.m3outlineVariant, 0.75)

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

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Tokens.padding.extraLarge
                spacing: Tokens.spacing.medium

                // Clean Header: Search Pill (Left) + Counter & Pin/Clear Buttons (Right)
                RowLayout {
                    id: headerRow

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
                                text: "clip >"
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
                                    text: Tr.tr("Type to search clipboard")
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
                                    }

                                    onAccepted: {
                                        if (root.packedItems.length > 0 && root.selectedIndex >= 0 && root.selectedIndex < root.packedItems.length)
                                            root.copyAndClose(root.packedItems[root.selectedIndex]);
                                    }

                                    Keys.onEscapePressed: {
                                        if (root.clearConfirmOpen)
                                            root.clearConfirmOpen = false;
                                        else
                                            root.closeOverlay();
                                    }

                                    Keys.onPressed: event => {
                                        if (event.key === Qt.Key_Down || event.key === Qt.Key_Right || event.key === Qt.Key_Tab) {
                                            root.moveSelection(1);
                                            event.accepted = true;
                                        } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Left || event.key === Qt.Key_Backtab) {
                                            root.moveSelection(-1);
                                            event.accepted = true;
                                        } else if ((event.modifiers & Qt.AltModifier) && event.key === Qt.Key_P) {
                                            if (root.packedItems.length > 0)
                                                root.togglePinItem(root.packedItems[root.selectedIndex]);
                                            event.accepted = true;
                                        } else if (((event.modifiers & Qt.AltModifier) && event.key === Qt.Key_D) || (event.key === Qt.Key_Delete && searchInput.text.length === 0)) {
                                            if (root.packedItems.length > 0)
                                                root.deleteItem(root.packedItems[root.selectedIndex]);
                                            event.accepted = true;
                                        } else if ((event.modifiers & Qt.AltModifier) && event.key === Qt.Key_X) {
                                            if (root.allItems.length > 0)
                                                root.clearConfirmOpen = !root.clearConfirmOpen;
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

                    // Counter + Pin filter + Clear icons placed cleanly in top-right header
                    StyledRect {
                        implicitHeight: 38
                        implicitWidth: counterLbl.implicitWidth + Tokens.padding.large * 2
                        radius: Tokens.rounding.full
                        color: Colours.tPalette.m3surfaceContainerHigh

                        StyledText {
                            id: counterLbl

                            anchors.centerIn: parent
                            text: `${root.packedItems.length}/${root.allItems.length}`
                            color: Colours.palette.m3onSurfaceVariant
                            font: Tokens.font.label.medium
                        }
                    }

                    IconButton {
                        icon: "keep"
                        isToggle: true
                        type: IconButton.Tonal
                        checked: root.pinnedOnly
                        inactiveColour: Colours.tPalette.m3surfaceContainerHigh
                        inactiveOnColour: Colours.palette.m3onSurfaceVariant
                        onClicked: {
                            root.pinnedOnly = !root.pinnedOnly;
                            root.selectedIndex = 0;
                            searchInput.forceActiveFocus();
                        }
                    }

                    IconButton {
                        icon: "delete_sweep"
                        isToggle: true
                        type: IconButton.Tonal
                        checked: root.clearConfirmOpen
                        disabled: root.allItems.length === 0
                        inactiveColour: Colours.tPalette.m3surfaceContainerHigh
                        inactiveOnColour: Colours.palette.m3onSurfaceVariant
                        onClicked: {
                            root.clearConfirmOpen = !root.clearConfirmOpen;
                            searchInput.forceActiveFocus();
                        }
                    }
                }

                // Inline Clear confirmation strip (appears only when trash-sweep clicked or Alt+X)
                StyledRect {
                    visible: root.clearConfirmOpen
                    Layout.fillWidth: true
                    implicitHeight: clearConfirmRow.implicitHeight + Tokens.padding.medium * 2
                    radius: Tokens.rounding.large
                    color: Colours.tPalette.m3surfaceContainerHigh
                    border.width: 1
                    border.color: Qt.alpha(Colours.palette.m3outlineVariant, 0.5)

                    RowLayout {
                        id: clearConfirmRow

                        anchors.fill: parent
                        anchors.margins: Tokens.padding.medium
                        anchors.leftMargin: Tokens.padding.large
                        anchors.rightMargin: Tokens.padding.large
                        spacing: Tokens.spacing.small

                        MaterialIcon {
                            text: "delete_sweep"
                            color: Colours.palette.m3error
                            fontStyle: Tokens.font.icon.medium
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: root.pinnedCount > 0 ? Tr.tr("Clear clipboard history? (%1 pinned)").arg(root.pinnedCount) : Tr.tr("Clear all clipboard history?")
                            font: Tokens.font.body.small
                            elide: Text.ElideRight
                        }

                        TextButton {
                            visible: root.pinnedCount > 0
                            type: TextButton.Tonal
                            isRound: true
                            text: Tr.tr("Keep pinned")
                            onClicked: {
                                root.clearHistory("unpinned");
                                searchInput.forceActiveFocus();
                            }
                        }

                        TextButton {
                            type: TextButton.Text
                            isRound: true
                            inactiveOnColour: Colours.palette.m3error
                            text: root.pinnedCount > 0 ? Tr.tr("Clear all") : Tr.tr("Clear")
                            onClicked: {
                                root.clearHistory("all");
                                searchInput.forceActiveFocus();
                            }
                        }

                        TextButton {
                            type: TextButton.Text
                            isRound: true
                            text: Tr.trCtx("Cancel", "button")
                            onClicked: {
                                root.clearConfirmOpen = false;
                                searchInput.forceActiveFocus();
                            }
                        }
                    }
                }

                // Empty State
                StyledRect {
                    visible: root.packedItems.length === 0
                    Layout.fillWidth: true
                    implicitHeight: 200
                    radius: Tokens.rounding.large
                    color: Colours.tPalette.m3surfaceContainer

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: Tokens.spacing.small

                        MaterialIcon {
                            Layout.alignment: Qt.AlignHCenter
                            text: root.pinnedOnly ? "keep" : (root.searchText.length > 0 ? "search_off" : "content_paste")
                            color: Colours.palette.m3outline
                            fontStyle: Tokens.font.icon.extraLarge
                        }

                        StyledText {
                            Layout.alignment: Qt.AlignHCenter
                            text: {
                                if (root.loading && root.allItems.length === 0)
                                    return Tr.tr("Loading clipboard…");
                                if (root.pinnedOnly)
                                    return Tr.tr("No pinned clipboard items");
                                if (root.searchText.length > 0)
                                    return Tr.tr("No matching clips");
                                return Tr.tr("Clipboard history is empty");
                            }
                            color: Colours.palette.m3outline
                            font: Tokens.font.body.large
                        }
                    }
                }

                // Bento Grid Area
                StyledFlickable {
                    id: flick

                    visible: root.packedItems.length > 0
                    Layout.fillWidth: true
                    readonly property int maxBodyH: win.maxWinHeight - headerRow.implicitHeight - Tokens.padding.extraLarge * 2 - Tokens.spacing.medium * (root.clearConfirmOpen ? 2 : 1) - (root.clearConfirmOpen ? 64 : 0)
                    Layout.preferredHeight: Math.min(Math.max(120, flickContent.implicitHeight + Tokens.padding.extraSmall), Math.max(180, maxBodyH))
                    contentWidth: width
                    contentHeight: flickContent.implicitHeight
                    clip: true

                    StyledScrollBar.vertical: StyledScrollBar {
                        flickable: flick
                    }

                    ColumnLayout {
                        id: flickContent

                        width: flick.width
                        spacing: Tokens.spacing.medium

                        GridLayout {
                            id: bentoGrid

                            Layout.fillWidth: true
                            columns: 6
                            columnSpacing: Tokens.spacing.small
                            rowSpacing: Tokens.spacing.small

                            readonly property real unitColW: Math.max(40, Math.floor((width - columnSpacing * 5) / 6))

                            Repeater {
                                model: root.packedItems

                            delegate: StyledRect {
                                id: card

                                required property var modelData
                                readonly property int idx: modelData.flatIndex ?? 0
                                readonly property int spanCols: modelData.bentoSpan ?? 2
                                readonly property bool isSelected: root.selectedIndex === idx
                                readonly property bool isHovered: cardHover.hovered
                                readonly property bool showActions: isHovered || isSelected || (modelData.isPinned ?? false)

                                Layout.columnSpan: spanCols
                                Layout.fillWidth: true
                                Layout.preferredWidth: bentoGrid.unitColW * spanCols + bentoGrid.columnSpacing * (spanCols - 1)
                                Layout.preferredHeight: modelData.bentoHeight ?? 140

                                radius: Tokens.rounding.large
                                color: isSelected || isHovered ? Colours.tPalette.m3surfaceContainerHigh : Colours.tPalette.m3surfaceContainer
                                border.width: isSelected ? 2 : 1
                                border.color: isSelected ? Colours.palette.m3primary : (modelData.isPinned ? Qt.alpha(Colours.palette.m3primary, 0.5) : Qt.alpha(Colours.palette.m3outlineVariant, 0.45))

                                Behavior on color {
                                    CAnim {}
                                }

                                Behavior on border.color {
                                    CAnim {}
                                }

                                onIsSelectedChanged: {
                                    if (isSelected)
                                        root.ensureVisible(y, height);
                                }

                                HoverHandler {
                                    id: cardHover
                                }

                                // Visual Image Card
                                StyledClippingRect {
                                    visible: card.modelData.isImage ?? false
                                    anchors.fill: parent
                                    anchors.margins: card.border.width
                                    radius: Math.max(4, card.radius - card.border.width)
                                    color: Colours.tPalette.m3surfaceContainerLow

                                    Image {
                                        anchors.fill: parent
                                        source: (card.modelData.thumb ?? "") ? `file://${card.modelData.thumb}` : ""
                                        sourceSize: Qt.size(340, 220)
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                        cache: true
                                        smooth: true
                                        mipmap: false
                                    }

                                    // Bottom gradient label
                                    Rectangle {
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.bottom: parent.bottom
                                        height: 40
                                        gradient: Gradient {
                                            GradientStop {
                                                position: 0.0
                                                color: "transparent"
                                            }
                                            GradientStop {
                                                position: 1.0
                                                color: Qt.rgba(0, 0, 0, 0.72)
                                            }
                                        }

                                        StyledText {
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.bottom: parent.bottom
                                            anchors.margins: Tokens.padding.small
                                            anchors.leftMargin: Tokens.padding.medium
                                            anchors.rightMargin: Tokens.padding.medium
                                            text: card.modelData.badge ?? ""
                                            color: "#F5EDF2"
                                            font: Tokens.font.label.small
                                            elide: Text.ElideRight
                                        }
                                    }
                                }

                                // Text / URL / Code Card
                                ColumnLayout {
                                    visible: !(card.modelData.isImage ?? false)
                                    anchors.fill: parent
                                    anchors.margins: Tokens.padding.medium
                                    anchors.leftMargin: Tokens.padding.large
                                    anchors.rightMargin: Tokens.padding.large
                                    spacing: Tokens.spacing.extraSmall

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: Tokens.spacing.extraSmall

                                        MaterialIcon {
                                            text: {
                                                const ct = card.modelData.contentType ?? "text";
                                                if (ct === "url")
                                                    return "link";
                                                if (ct === "code")
                                                    return "code";
                                                return "notes";
                                            }
                                            color: card.isSelected ? Colours.palette.m3primary : Colours.palette.m3onSurfaceVariant
                                            fontStyle: Tokens.font.icon.small
                                        }

                                        StyledText {
                                            Layout.fillWidth: true
                                            text: card.modelData.badge ?? ""
                                            color: Colours.palette.m3outline
                                            font: Tokens.font.label.small
                                            elide: Text.ElideRight
                                        }
                                    }

                                    StyledText {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        text: card.modelData.snippet ?? card.modelData.label ?? ""
                                        color: Colours.palette.m3onSurface
                                        font: (card.modelData.contentType ?? "text") === "code" ? Tokens.font.mono.small : Tokens.font.body.small
                                        wrapMode: Text.Wrap
                                        maximumLineCount: card.spanCols >= 4 ? 3 : 4
                                        elide: Text.ElideRight
                                        verticalAlignment: Text.AlignTop
                                    }
                                }

                                // Primary click area to copy & close
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.selectedIndex = card.idx;
                                        root.copyAndClose(card.modelData);
                                    }
                                }

                                // Top-left Pinned indicator badge (always shown when pinned)
                                StyledRect {
                                    visible: card.modelData.isPinned ?? false
                                    z: 2
                                    anchors.left: parent.left
                                    anchors.top: parent.top
                                    anchors.margins: Tokens.padding.small
                                    implicitWidth: 24
                                    implicitHeight: 24
                                    radius: Tokens.rounding.full
                                    color: Colours.palette.m3primary

                                    MaterialIcon {
                                        anchors.centerIn: parent
                                        text: "keep"
                                        color: Colours.palette.m3onPrimary
                                        fontStyle: Tokens.font.icon.small
                                        fill: 1
                                    }
                                }

                                // Top-right quick Pin & Delete action pills (hover/selected)
                                StyledRect {
                                    z: 2
                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                    anchors.margins: Tokens.padding.small
                                    implicitWidth: cardActionsRow.implicitWidth + 6
                                    implicitHeight: 28
                                    radius: Tokens.rounding.full
                                    color: Qt.alpha(Colours.palette.m3surfaceContainerHighest, 0.9)
                                    border.width: 1
                                    border.color: Qt.alpha(Colours.palette.m3outlineVariant, 0.5)
                                    opacity: (card.isHovered || card.isSelected) ? 1 : 0
                                    visible: opacity > 0

                                    Behavior on opacity {
                                        Anim {
                                            type: Anim.DefaultEffects
                                        }
                                    }

                                    RowLayout {
                                        id: cardActionsRow

                                        anchors.centerIn: parent
                                        spacing: 2

                                        IconButton {
                                            icon: "keep"
                                            isToggle: true
                                            checked: card.modelData.isPinned ?? false
                                            type: IconButton.Text
                                            font: Tokens.font.icon.small
                                            padding: 4
                                            onClicked: {
                                                root.togglePinItem(card.modelData);
                                                searchInput.forceActiveFocus();
                                            }
                                        }

                                        IconButton {
                                            icon: "close"
                                            type: IconButton.Text
                                            font: Tokens.font.icon.small
                                            padding: 4
                                            inactiveOnColour: Colours.palette.m3error
                                            onClicked: {
                                                root.deleteItem(card.modelData);
                                                searchInput.forceActiveFocus();
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        }

                        TextButton {
                            visible: root.hiddenItemCount > 0
                            Layout.alignment: Qt.AlignHCenter
                            Layout.bottomMargin: Tokens.padding.small
                            type: TextButton.Tonal
                            text: Tr.tr("Show all %1 items (+%2 more)").arg(root.filteredItems.length).arg(root.hiddenItemCount)
                            onClicked: {
                                root.showAll = true;
                                searchInput.forceActiveFocus();
                            }
                        }
                    }
                }
            }
        }
    }
}
