pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import M3Shapes
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.utils
import qs.modules.launcher.items
import qs.modules.launcher.services

Item {
    id: root

    required property SearchBar search
    required property ScreenState screenState
    property bool activeView: true
    property real maxAllowedHeight: 600
    property int minRows: 2
    property int maxRowsCap: 6

    readonly property alias count: grid.count
    readonly property alias currentItem: grid.currentItem
    readonly property int headerHeight: headerBar.height + Tokens.spacing.small + 2
    readonly property int effectiveMinRows: (grid.count === 0 && root.categoryFilter === "pinned" && root.search.text.trim().length === 0) ? Math.max(minRows, 3) : minRows
    readonly property int maxRows: Math.max(effectiveMinRows, Math.min(maxRowsCap, Math.floor((maxAllowedHeight - headerHeight) / grid.cellHeight)))
    readonly property int visibleRows: Math.max(effectiveMinRows, Math.min(maxRows, Math.max(1, Math.ceil(grid.count / Math.max(1, grid.columns)))))
    readonly property real desiredHeight: Math.min(maxAllowedHeight, headerHeight + visibleRows * grid.cellHeight)

    property string sortMode: "az" // "az" | "za" | "favorites" | "frequent"
    property string categoryFilter: "pinned" // "pinned" | "all" | "web" | "dev" | "media" | "system"

    readonly property var sortOptions: [
        { id: "az", label: Tr.tr("A – Z"), icon: "sort_by_alpha" },
        { id: "za", label: Tr.tr("Z – A"), icon: "sort_by_alpha" },
        { id: "favorites", label: Tr.tr("Pinned"), icon: "keep" },
        { id: "frequent", label: Tr.tr("Most used"), icon: "trending_up" }
    ]

    readonly property var categoryOptions: [
        { id: "pinned", label: Tr.tr("Pinned") },
        { id: "all", label: Tr.tr("All") },
        { id: "web", label: Tr.tr("Web") },
        { id: "dev", label: Tr.tr("Dev") },
        { id: "media", label: Tr.tr("Media") },
        { id: "system", label: Tr.tr("System") }
    ]

    readonly property var activeSortMeta: {
        for (const opt of sortOptions)
            if (opt.id === sortMode)
                return opt;
        return sortOptions[0];
    }

    function cycleSortMode(): void {
        let idx = 0;
        for (let i = 0; i < sortOptions.length; i++) {
            if (sortOptions[i].id === sortMode) {
                idx = (i + 1) % sortOptions.length;
                break;
            }
        }
        sortMode = sortOptions[idx].id;
        sortFile.setText(JSON.stringify({ mode: sortMode }, null, 2) + "\n");
    }

    function stepCategory(delta: int): void {
        let idx = 0;
        for (let i = 0; i < categoryOptions.length; i++) {
            if (categoryOptions[i].id === categoryFilter) {
                idx = i;
                break;
            }
        }
        const next = (idx + delta + categoryOptions.length) % categoryOptions.length;
        categoryFilter = categoryOptions[next].id;
    }

    function selectCategoryIndex(idx: int): void {
        if (idx >= 0 && idx < categoryOptions.length)
            categoryFilter = categoryOptions[idx].id;
    }

    function matchesCategory(entry: var, favs: var): bool {
        if (!entry || categoryFilter === "all")
            return true;
        if (categoryFilter === "pinned")
            return Strings.testRegexList(favs, entry.id);

        const cats = String(entry.categories ?? "").toLowerCase();
        const desc = `${entry.genericName ?? ""} ${entry.comment ?? ""} ${entry.name ?? ""}`.toLowerCase();
        if (categoryFilter === "web")
            return cats.includes("network") || cats.includes("webbrowser") || cats.includes("email") || desc.includes("browser");
        if (categoryFilter === "dev")
            return cats.includes("development") || cats.includes("ide") || cats.includes("texteditor") || cats.includes("terminalemulator");
        if (categoryFilter === "media")
            return cats.includes("audiovideo") || cats.includes("audio") || cats.includes("video") || cats.includes("graphics");
        if (categoryFilter === "system")
            return cats.includes("system") || cats.includes("settings") || cats.includes("utility");
        return true;
    }

    function computeModel(): var {
        if (!root.activeView)
            return [];
        const favs = GlobalConfig.launcher.favouriteApps; // Reactive dependency for live pinning
        const q = root.search.text.trim();
        const searched = Apps.search(root.search.text);
        const items = (q.length > 0 || categoryFilter === "all") ? [...searched] : searched.filter(e => matchesCategory(e, favs));
        if (sortMode === "frequent")
            return items;
        if (sortMode === "za")
            return items.sort((a, b) => (b?.name ?? "").localeCompare(a?.name ?? "", undefined, { sensitivity: "base" }));
        if (sortMode === "favorites") {
            return items.sort((a, b) => {
                const af = a && Strings.testRegexList(favs, a.id) ? 0 : 1;
                const bf = b && Strings.testRegexList(favs, b.id) ? 0 : 1;
                if (af !== bf)
                    return af - bf;
                return (a?.name ?? "").localeCompare(b?.name ?? "", undefined, { sensitivity: "base" });
            });
        }
        return items.sort((a, b) => (a?.name ?? "").localeCompare(b?.name ?? "", undefined, { sensitivity: "base" }));
    }

    function moveUp(): void {
        if (grid.count <= 0)
            return;
        const cols = Math.max(1, grid.columns);
        if (grid.currentIndex - cols >= 0) {
            grid.currentIndex -= cols;
        } else {
            const col = grid.currentIndex % cols;
            const lastRowStart = Math.floor((grid.count - 1) / cols) * cols;
            grid.currentIndex = Math.min(grid.count - 1, lastRowStart + col);
        }
    }

    function moveDown(): void {
        if (grid.count <= 0)
            return;
        const cols = Math.max(1, grid.columns);
        if (grid.currentIndex + cols < grid.count) {
            grid.currentIndex += cols;
        } else {
            grid.currentIndex = grid.currentIndex % cols;
        }
    }

    function moveLeft(): void {
        if (grid.count > 0)
            grid.currentIndex = (grid.currentIndex - 1 + grid.count) % grid.count;
    }

    function moveRight(): void {
        if (grid.count > 0)
            grid.currentIndex = (grid.currentIndex + 1) % grid.count;
    }

    function movePageUp(): void {
        if (grid.count > 0)
            grid.currentIndex = Math.max(0, grid.currentIndex - grid.columns * 3);
    }

    function movePageDown(): void {
        if (grid.count > 0)
            grid.currentIndex = Math.min(grid.count - 1, grid.currentIndex + grid.columns * 3);
    }

    function moveFirst(): void {
        if (grid.count > 0)
            grid.currentIndex = 0;
    }

    function moveLast(): void {
        if (grid.count > 0)
            grid.currentIndex = grid.count - 1;
    }

    function incrementCurrentIndex(): void {
        if (grid.count > 0)
            grid.currentIndex = (grid.currentIndex + 1) % grid.count;
    }

    function decrementCurrentIndex(): void {
        if (grid.count > 0)
            grid.currentIndex = (grid.currentIndex - 1 + grid.count) % grid.count;
    }

    FileView {
        id: sortFile

        printErrors: false
        path: `${Paths.config}/launcher-sort.json`
        onLoaded: {
            try {
                const data = JSON.parse(text());
                const m = String(data?.mode ?? "");
                if (["az", "za", "favorites", "frequent"].includes(m))
                    root.sortMode = m;
            } catch (e) {}
        }
        onLoadFailed: err => {
            if (err === FileViewError.FileNotFound)
                Qt.callLater(() => setText(JSON.stringify({ mode: root.sortMode }, null, 2) + "\n"));
        }
    }

    Connections {
        function onLauncherChanged(): void {
            if (!root.screenState.launcher)
                root.categoryFilter = "pinned";
        }

        target: root.screenState
    }

    Item {
        id: headerBar

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 40

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Tokens.padding.small
            anchors.rightMargin: Tokens.padding.small
            anchors.bottomMargin: Tokens.spacing.extraSmall
            spacing: Tokens.spacing.small

            RowLayout {
                Layout.alignment: Qt.AlignVCenter
                spacing: Tokens.spacing.extraSmall

                Repeater {
                    model: root.categoryOptions

                    delegate: StyledRect {
                        id: catChip

                        required property var modelData
                        readonly property bool selected: root.search.text.trim().length === 0 ? root.categoryFilter === modelData.id : modelData.id === "all"

                        radius: Tokens.rounding.full
                        color: selected ? Qt.alpha(Colours.palette.m3onSurface, 0.1) : "transparent"
                        implicitWidth: catLbl.implicitWidth + Tokens.padding.medium * 2
                        implicitHeight: 30

                        Behavior on color {
                            Anim {
                                type: Anim.DefaultEffects
                            }
                        }

                        StateLayer {
                            radius: catChip.radius
                            color: Colours.palette.m3onSurface
                            onClicked: {
                                root.categoryFilter = catChip.modelData.id;
                                root.search.forceActiveFocus();
                            }
                        }

                        StyledText {
                            id: catLbl

                            anchors.centerIn: parent
                            text: catChip.modelData.label
                            font: Tokens.font.label.builders.medium.weight(catChip.selected ? Font.DemiBold : Font.Normal).build()
                            color: catChip.selected ? Colours.palette.m3onSurface : Colours.palette.m3onSurfaceVariant
                            opacity: catChip.selected ? 1 : 0.72
                        }
                    }
                }
            }

            Item {
                Layout.fillWidth: true
            }

            StyledRect {
                id: sortBtn

                Layout.alignment: Qt.AlignVCenter
                radius: Tokens.rounding.full
                color: "transparent"
                implicitWidth: sortRow.implicitWidth + Tokens.padding.medium * 2
                implicitHeight: 30

                StateLayer {
                    radius: sortBtn.radius
                    color: Colours.palette.m3onSurface
                    onClicked: {
                        root.cycleSortMode();
                        root.search.forceActiveFocus();
                    }
                }

                RowLayout {
                    id: sortRow

                    anchors.centerIn: parent
                    spacing: Tokens.spacing.small - 2

                    MaterialIcon {
                        text: root.activeSortMeta.icon
                        fontStyle: Tokens.font.icon.small
                        color: Colours.palette.m3onSurfaceVariant
                    }

                    StyledText {
                        text: root.activeSortMeta.label
                        font: Tokens.font.label.medium
                        color: Colours.palette.m3onSurfaceVariant
                    }
                }
            }
        }

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: Tokens.padding.small
            anchors.rightMargin: Tokens.padding.small
            height: 1
            color: Qt.alpha(Colours.palette.m3outlineVariant, 0.25)
        }
    }

    GridView {
        id: grid

        anchors.top: headerBar.bottom
        anchors.topMargin: Tokens.spacing.small
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom

        readonly property int columns: Math.max(2, Math.min(3, Math.floor(Math.max(1, width) / 300)))
        property bool doneFakeFlick: false

        cellWidth: Math.floor(Math.max(1, width) / columns)
        cellHeight: 62
        cacheBuffer: 180
        clip: true
        snapMode: GridView.NoSnap
        boundsBehavior: Flickable.DragAndOvershootBounds
        flickDeceleration: 1400
        maximumFlickVelocity: 3000
        keyNavigationEnabled: false
        keyNavigationWraps: true
        highlightMoveDuration: Tokens.anim.durations.expressiveFastSpatial
        currentIndex: 0

        preferredHighlightBegin: 0
        preferredHighlightEnd: height
        highlightRangeMode: GridView.ApplyRange
        highlightFollowsCurrentItem: true
        highlight: Item {
            width: grid.cellWidth
            height: grid.cellHeight
        }

        StyledRect {
            id: glidingSelection

            parent: grid.contentItem
            z: -1
            radius: Tokens.rounding.large
            color: Colours.palette.m3onSurface
            opacity: grid.count > 0 ? 0.08 : 0

            x: (grid.currentIndex % Math.max(1, grid.columns)) * grid.cellWidth + 2
            y: Math.floor(grid.currentIndex / Math.max(1, grid.columns)) * grid.cellHeight + 2
            width: Math.max(0, grid.cellWidth - 4)
            height: Math.max(0, grid.cellHeight - 4)

            Behavior on x {
                Anim {
                    type: Anim.FastSpatial
                }
            }

            Behavior on y {
                Anim {
                    type: Anim.FastSpatial
                }
            }

            Behavior on opacity {
                Anim {
                    type: Anim.DefaultEffects
                }
            }
        }

        onCurrentIndexChanged: Qt.callLater(() => {
            if (currentIndex >= 0 && currentIndex < count)
                positionViewAtIndex(currentIndex, GridView.Contain);
        })

        model: ScriptModel {
            values: root.computeModel()
            onValuesChanged: {
                if (grid.currentIndex >= grid.count)
                    grid.currentIndex = Math.max(0, grid.count - 1);
                if (root.search.text.trim().length > 0 && grid.count > 0)
                    grid.currentIndex = 0;
            }
        }

        delegate: GridAppItem {
            screenState: root.screenState
        }

        ScrollBar.vertical: StyledScrollBar {
            flickable: grid
        }

        rebound: Transition {
            onRunningChanged: {
                if (!running && !grid.doneFakeFlick) {
                    grid.doneFakeFlick = true;
                    grid.flick(1, 1);
                    grid.flick(-1, -1);
                    Qt.callLater(() => grid.cancelFlick());
                }
            }

            Anim {
                properties: "x,y"
            }
        }

        Timer {
            running: grid.doneFakeFlick
            interval: 10
            onTriggered: grid.doneFakeFlick = false
        }

        ColumnLayout {
            anchors.centerIn: parent
            opacity: grid.count === 0 && root.categoryFilter === "pinned" && root.search.text.trim().length === 0 ? 1 : 0
            scale: opacity > 0 ? 1 : 0.9
            visible: opacity > 0
            spacing: Tokens.spacing.medium

            Behavior on opacity {
                Anim {
                    type: Anim.DefaultEffects
                }
            }

            Behavior on scale {
                Anim {}
            }

            MaterialShape {
                Layout.alignment: Qt.AlignHCenter
                implicitSize: 56
                shape: MaterialShape.Cookie4Sided
                color: Colours.tPalette.m3surfaceContainerHigh

                MaterialIcon {
                    anchors.centerIn: parent
                    text: "keep"
                    color: Colours.palette.m3primary
                    fontStyle: Tokens.font.icon.large
                }
            }

            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: Tr.tr("No pinned apps yet")
                font: Tokens.font.title.medium
                color: Colours.palette.m3onSurface
            }

            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: Tr.tr("Press Ctrl+→ for All apps, then press Ctrl+P or click the pin icon on any app")
                font: Tokens.font.body.small
                color: Colours.palette.m3onSurfaceVariant
            }

            IconTextButton {
                Layout.alignment: Qt.AlignHCenter
                type: IconTextButton.Tonal
                icon: "apps"
                text: Tr.tr("Browse All Apps")
                radius: Tokens.rounding.full
                onClicked: {
                    root.categoryFilter = "all";
                    root.search.forceActiveFocus();
                }
            }
        }
    }
}
