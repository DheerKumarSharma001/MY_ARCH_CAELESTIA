pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Services
import qs.components
import qs.components.controls
import qs.services
import qs.modules.launcher.items

Item {
    id: root

    required property SearchBar search
    required property ScreenState screenState
    property real maxAllowedHeight: 680
    property int minRows: 2
    property int maxRowsCap: 4
    property bool isCurrentView: true

    onIsCurrentViewChanged: {
        if (isCurrentView) {
            const nextCat = Wallpapers.lastCategoryFilter || "all";
            const nextFolder = Wallpapers.lastFolderFilter || "all";
            const nextSort = Wallpapers.lastSortMode || "newest";
            _restoringPosition = true;
            if (categoryFilter !== nextCat)
                categoryFilter = nextCat;
            if (folderFilter !== nextFolder)
                folderFilter = nextFolder;
            if (sortMode !== nextSort)
                sortMode = nextSort;
            restoreInitialSelection();
            if (grid.selectedPath)
                Wallpapers.preview(grid.selectedPath);
        } else if (searchQuery.trim().length === 0) {
            Wallpapers.saveBrowserState(grid.selectedPath || Wallpapers.lastBrowserPath, root.categoryFilter, root.folderFilter, root.sortMode, true);
        }
    }

    readonly property alias count: grid.count
    readonly property alias currentItem: grid.currentItem
    readonly property int headerHeight: headerBar.height + Tokens.spacing.small
    readonly property int pageSize: 32
    property int loadedLimit: 32
    property int _navEpoch: 0
    property int _appliedEpoch: -1
    property bool _restoringPosition: true

    property string categoryFilter: Wallpapers.lastCategoryFilter || "all"
    property string folderFilter: Wallpapers.lastFolderFilter || "all"
    property string sortMode: Wallpapers.lastSortMode || "newest"

    readonly property var allFiltered: {
        const _ = Wallpapers.mediaItems;
        return Wallpapers.queryMedia(root.searchQuery, root.categoryFilter, root.sortMode, root.folderFilter);
    }
    readonly property var visibleItems: allFiltered.slice(0, Math.min(allFiltered.length, loadedLimit))

    readonly property int maxRows: Math.max(minRows, Math.min(maxRowsCap, Math.floor((maxAllowedHeight - headerHeight) / grid.cellHeight)))
    readonly property int visibleRows: Math.max(minRows, Math.min(maxRows, Math.max(1, Math.ceil(Math.max(1, allFiltered.length) / Math.max(1, grid.columns)))))
    readonly property real desiredHeight: Math.min(maxAllowedHeight, headerHeight + visibleRows * grid.cellHeight)

    readonly property var selectedData: (grid.currentItem as GridWallpaperItem)?.modelData ?? null
    readonly property string selectedSizeLabel: {
        const sz = Number(selectedData?.size ?? 0);
        if (sz <= 0)
            return "";
        if (sz >= 1024 * 1024)
            return `${(sz / (1024 * 1024)).toFixed(1)} MB`;
        return `${Math.round(sz / 1024)} KB`;
    }

    function targetRestoreIndex(list: var): int {
        if (!list || list.length === 0)
            return 0;
        const target = Wallpapers.lastBrowserPath || Wallpapers.activeMediaPath || Wallpapers.actualCurrent;
        if (target) {
            const idx = list.findIndex(w => w.path === target);
            if (idx >= 0)
                return idx;
        }
        return 0;
    }

    function restoreInitialSelection(): void {
        if (!allFiltered || allFiltered.length === 0)
            return;
        const idx = searchQuery.trim().length > 0 ? 0 : targetRestoreIndex(allFiltered);
        const needed = Math.max(pageSize, Math.min(allFiltered.length, idx + pageSize));
        if (loadedLimit < needed)
            loadedLimit = needed;
        grid.currentIndex = idx;
        _appliedEpoch = _navEpoch;
        _restoringPosition = false;
        Qt.callLater(() => {
            if (idx >= 0 && idx < grid.count)
                grid.positionViewAtIndex(idx, GridView.Center);
        });
    }

    function resetPaging(): void {
        if (_restoringPosition)
            return;
        loadedLimit = pageSize;
        _navEpoch += 1;
        grid.contentY = 0;
        if (searchQuery.trim().length === 0)
            Wallpapers.saveBrowserState(grid.selectedPath, categoryFilter, folderFilter, sortMode);
    }

    function ensureIndexLoaded(idx: int): void {
        if (idx >= loadedLimit - grid.columns * 2 && loadedLimit < allFiltered.length) {
            const nextLimit = Math.min(allFiltered.length, Math.max(loadedLimit + pageSize, idx + pageSize));
            Qt.callLater(() => {
                if (nextLimit > root.loadedLimit)
                    root.loadedLimit = Math.min(root.allFiltered.length, nextLimit);
            });
        }
    }

    function maybeLoadMoreFromScroll(): void {
        if (loadedLimit >= allFiltered.length || grid.contentHeight <= 0)
            return;
        if (grid.contentY + grid.height >= grid.contentHeight - grid.cellHeight * 2.5) {
            Qt.callLater(() => {
                if (root.loadedLimit < root.allFiltered.length)
                    root.loadedLimit = Math.min(root.allFiltered.length, root.loadedLimit + root.pageSize);
            });
        }
    }

    onCategoryFilterChanged: resetPaging()
    onFolderFilterChanged: resetPaging()
    onSortModeChanged: resetPaging()
    onSearchQueryChanged: {
        _restoringPosition = false;
        resetPaging();
    }

    readonly property var sortOptions: [
        { id: "newest", label: Tr.tr("Newest"), icon: "schedule" },
        { id: "az", label: Tr.tr("A – Z"), icon: "sort_by_alpha" },
        { id: "za", label: Tr.tr("Z – A"), icon: "sort_by_alpha" },
        { id: "format", label: Tr.tr("Format"), icon: "category" }
    ]

    readonly property var categoryOptions: [
        { id: "all", label: Tr.tr("All"), countKey: "all" },
        { id: "jpg", label: "JPG", countKey: "jpg" },
        { id: "png", label: "PNG", countKey: "png" },
        { id: "gif", label: "GIF", countKey: "gif" },
        { id: "mp4", label: "MP4", countKey: "mp4" },
        { id: "other", label: Tr.tr("Other"), countKey: "other" }
    ]

    readonly property var activeSortMeta: {
        for (const opt of sortOptions)
            if (opt.id === sortMode)
                return opt;
        return sortOptions[0];
    }

    readonly property string searchQuery: {
        const prefix = `${GlobalConfig.launcher.actionPrefix}wallpaper `;
        const t = root.search.text;
        return t.startsWith(prefix) ? t.slice(prefix.length) : "";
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

    function stepFolder(delta: int): void {
        const opts = Wallpapers.folderOptions;
        if (!opts || opts.length === 0)
            return;
        let idx = 0;
        for (let i = 0; i < opts.length; i++) {
            if (opts[i].id === folderFilter) {
                idx = i;
                break;
            }
        }
        const next = (idx + delta + opts.length) % opts.length;
        folderFilter = opts[next].id;
    }

    function selectCategoryIndex(idx: int): void {
        if (idx >= 0 && idx < categoryOptions.length)
            categoryFilter = categoryOptions[idx].id;
    }

    function applyRandom(): void {
        const picked = Wallpapers.setRandom(root.categoryFilter, root.folderFilter);
        if (!picked)
            return;
        const idx = allFiltered.findIndex(w => w.path === picked);
        if (idx >= 0) {
            const needed = Math.max(loadedLimit, Math.min(allFiltered.length, idx + pageSize));
            if (loadedLimit < needed)
                loadedLimit = needed;
            grid.currentIndex = idx;
            Qt.callLater(() => grid.positionViewAtIndex(idx, GridView.Center));
        }
    }

    function trashCurrent(): void {
        const entry = (grid.currentItem as GridWallpaperItem)?.modelData;
        if (entry?.path)
            Wallpapers.trashMedia(entry.path);
    }

    function incrementCurrentIndex(): void {
        if (grid.count <= 0)
            return;
        ensureIndexLoaded(grid.currentIndex + 1);
        grid.currentIndex = (grid.currentIndex + 1) % grid.count;
    }

    function decrementCurrentIndex(): void {
        if (grid.count <= 0)
            return;
        grid.currentIndex = (grid.currentIndex - 1 + grid.count) % grid.count;
    }

    function moveLeft(): void {
        decrementCurrentIndex();
    }

    function moveRight(): void {
        incrementCurrentIndex();
    }

    function moveUp(): void {
        if (grid.count <= 0)
            return;
        const cols = Math.max(1, grid.columns);
        if (grid.currentIndex - cols >= 0) {
            grid.currentIndex -= cols;
            return;
        }
        const col = grid.currentIndex % cols;
        const lastRowBase = Math.floor((grid.count - 1) / cols) * cols;
        let target = lastRowBase + col;
        if (target >= grid.count)
            target = Math.max(0, target - cols);
        grid.currentIndex = target;
    }

    function moveDown(): void {
        if (grid.count <= 0)
            return;
        const cols = Math.max(1, grid.columns);
        ensureIndexLoaded(grid.currentIndex + cols);
        if (grid.currentIndex + cols < grid.count)
            grid.currentIndex += cols;
        else
            grid.currentIndex = grid.currentIndex % cols;
    }

    function movePageUp(): void {
        if (grid.count <= 0)
            return;
        const cols = Math.max(1, grid.columns);
        grid.currentIndex = Math.max(0, grid.currentIndex - cols * 2);
    }

    function movePageDown(): void {
        if (grid.count <= 0)
            return;
        const cols = Math.max(1, grid.columns);
        ensureIndexLoaded(grid.currentIndex + cols * 2);
        grid.currentIndex = Math.min(grid.count - 1, grid.currentIndex + cols * 2);
    }

    function moveFirst(): void {
        if (grid.count > 0)
            grid.currentIndex = 0;
    }

    function moveLast(): void {
        if (allFiltered.length > loadedLimit)
            loadedLimit = allFiltered.length;
        if (grid.count > 0)
            grid.currentIndex = grid.count - 1;
    }

    Component.onCompleted: {
        if (!Wallpapers.mediaLoaded)
            Wallpapers.refreshMedia();
        restoreInitialSelection();
    }

    Component.onDestruction: {
        if (searchQuery.trim().length === 0)
            Wallpapers.saveBrowserState(grid.selectedPath || Wallpapers.lastBrowserPath, root.categoryFilter, root.folderFilter, root.sortMode, true);
    }

    Connections {
        target: Wallpapers
        function onMediaLoadedChanged(): void {
            if (Wallpapers.mediaLoaded && root._restoringPosition)
                root.restoreInitialSelection();
        }
    }

    StyledRect {
        id: headerBar

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 4
        anchors.rightMargin: 4
        height: 82
        radius: Tokens.rounding.large
        color: Colours.tPalette.m3surfaceContainer
        border.width: 1
        border.color: Qt.alpha(Colours.palette.m3outlineVariant, 0.25)

        ColumnLayout {
            anchors.fill: parent
            anchors.leftMargin: Tokens.padding.small
            anchors.rightMargin: Tokens.padding.small
            anchors.topMargin: 6
            anchors.bottomMargin: 6
            spacing: 6

            // Row 1: Format filters + studio actions
            RowLayout {
                Layout.fillWidth: true
                spacing: Tokens.spacing.extraSmall

                RowLayout {
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 4

                    Repeater {
                        model: root.categoryOptions

                        delegate: StyledRect {
                            id: catChip

                            required property var modelData
                            readonly property bool selected: root.categoryFilter === modelData.id
                            readonly property int itemCount: Number(Wallpapers.mediaCounts?.[modelData.countKey] ?? 0)

                            radius: Tokens.rounding.full
                            color: selected ? Colours.palette.m3primary : "transparent"
                            implicitWidth: catRow.implicitWidth + 16
                            implicitHeight: 28

                            Behavior on color {
                                CAnim {}
                            }

                            StateLayer {
                                radius: catChip.radius
                                color: catChip.selected ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                                onClicked: {
                                    root._restoringPosition = false;
                                    root.categoryFilter = catChip.modelData.id;
                                    root.search.forceActiveFocus();
                                }
                            }

                            RowLayout {
                                id: catRow

                                anchors.centerIn: parent
                                spacing: 4

                                StyledText {
                                    text: catChip.modelData.label
                                    font: Tokens.font.label.builders.medium.weight(catChip.selected ? Font.DemiBold : Font.Normal).build()
                                    color: catChip.selected ? Colours.palette.m3onPrimary : Colours.palette.m3onSurfaceVariant
                                }

                                StyledText {
                                    visible: catChip.itemCount > 0
                                    text: String(catChip.itemCount)
                                    font: Tokens.font.label.small
                                    color: catChip.selected ? Colours.palette.m3onPrimary : Colours.palette.m3onSurfaceVariant
                                    opacity: catChip.selected ? 0.9 : 0.6
                                }
                            }
                        }
                    }
                }

                Item {
                    Layout.fillWidth: true
                }

                RowLayout {
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 4

                    IconButton {
                        visible: Wallpapers.isVideoActive
                        icon: Wallpapers.videoPaused ? "play_arrow" : "pause"
                        type: IconButton.Text
                        activeColour: "transparent"
                        inactiveColour: "transparent"
                        inactiveOnColour: Colours.palette.m3onSurfaceVariant
                        padding: Tokens.padding.extraSmall
                        onClicked: {
                            Wallpapers.togglePause();
                            root.search.forceActiveFocus();
                        }
                    }

                    IconButton {
                        visible: Wallpapers.isVideoActive
                        icon: Wallpapers.videoSound ? "volume_up" : "volume_off"
                        type: IconButton.Text
                        activeColour: "transparent"
                        inactiveColour: "transparent"
                        inactiveOnColour: Colours.palette.m3onSurfaceVariant
                        padding: Tokens.padding.extraSmall
                        onClicked: {
                            Wallpapers.toggleMute();
                            root.search.forceActiveFocus();
                        }
                    }

                    IconButton {
                        icon: "shuffle"
                        type: IconButton.Text
                        activeColour: "transparent"
                        inactiveColour: "transparent"
                        inactiveOnColour: Colours.palette.m3onSurfaceVariant
                        padding: Tokens.padding.extraSmall
                        onClicked: {
                            root.applyRandom();
                            root.search.forceActiveFocus();
                        }
                    }

                    IconButton {
                        icon: "refresh"
                        type: IconButton.Text
                        activeColour: "transparent"
                        inactiveColour: "transparent"
                        inactiveOnColour: Colours.palette.m3onSurfaceVariant
                        padding: Tokens.padding.extraSmall
                        onClicked: {
                            Wallpapers.refreshMedia();
                            Toaster.toast(Tr.tr("Refreshing wallpapers"), "", "refresh");
                            root.search.forceActiveFocus();
                        }
                    }

                    StyledRect {
                        id: sortBtn

                        radius: Tokens.rounding.full
                        color: Colours.tPalette.m3surfaceContainerHigh
                        implicitWidth: sortRow.implicitWidth + 16
                        implicitHeight: 28

                        StateLayer {
                            radius: sortBtn.radius
                            color: Colours.palette.m3onSurface
                            onClicked: {
                                root._restoringPosition = false;
                                root.cycleSortMode();
                                root.search.forceActiveFocus();
                            }
                        }

                        RowLayout {
                            id: sortRow

                            anchors.centerIn: parent
                            spacing: 4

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
            }

            // Row 2: Folder collections + live selected wallpaper inspector/actions
            RowLayout {
                Layout.fillWidth: true
                spacing: Tokens.spacing.small

                ListView {
                    id: folderStrip

                    Layout.fillWidth: true
                    Layout.preferredHeight: 28
                    orientation: ListView.Horizontal
                    spacing: 4
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: Wallpapers.folderOptions

                    delegate: StyledRect {
                        id: fldChip

                        required property var modelData
                        readonly property bool selected: root.folderFilter === modelData.id

                        radius: Tokens.rounding.full
                        color: selected ? Colours.palette.m3secondaryContainer : "transparent"
                        border.width: selected ? 0 : 1
                        border.color: Qt.alpha(Colours.palette.m3outlineVariant, 0.25)
                        implicitWidth: fldLbl.implicitWidth + 16
                        implicitHeight: 26
                        anchors.verticalCenter: parent?.verticalCenter

                        Behavior on color {
                            CAnim {}
                        }

                        StateLayer {
                            radius: fldChip.radius
                            color: fldChip.selected ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurface
                            onClicked: {
                                root._restoringPosition = false;
                                root.folderFilter = fldChip.modelData.id;
                                root.search.forceActiveFocus();
                            }
                        }

                        StyledText {
                            id: fldLbl

                            anchors.centerIn: parent
                            text: `${fldChip.modelData.label}`
                            font: Tokens.font.label.builders.small.weight(fldChip.selected ? Font.DemiBold : Font.Normal).build()
                            color: fldChip.selected ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurfaceVariant
                        }
                    }
                }

                StyledRect {
                    visible: Boolean(root.selectedData)
                    radius: Tokens.rounding.full
                    color: Colours.tPalette.m3surfaceContainerHigh
                    implicitWidth: inspRow.implicitWidth + 14
                    implicitHeight: 28

                    RowLayout {
                        id: inspRow

                        anchors.centerIn: parent
                        spacing: 6

                        StyledText {
                            text: {
                                const ext = root.selectedData?.ext ?? "";
                                const sz = root.selectedSizeLabel;
                                return sz ? `${ext} · ${sz}` : ext;
                            }
                            font: Tokens.font.label.small
                            color: Colours.palette.m3onSurfaceVariant
                        }

                        StyledRect {
                            radius: Tokens.rounding.full
                            color: Colours.palette.m3primary
                            implicitWidth: applyRow.implicitWidth + 12
                            implicitHeight: 22

                            StateLayer {
                                radius: parent.radius
                                color: Colours.palette.m3onPrimary
                                onClicked: {
                                    const target = root.selectedData?.path;
                                    if (!target)
                                        return;
                                    if (Colours.scheme === "dynamic" && target !== Wallpapers.actualCurrent)
                                        Wallpapers.previewColourLock = true;
                                    Wallpapers.suppressNextPreviewStop = true;
                                    root.screenState.launcher = false;
                                    Qt.callLater(() => Wallpapers.applyMedia(target));
                                }
                            }

                            RowLayout {
                                id: applyRow

                                anchors.centerIn: parent
                                spacing: 3

                                MaterialIcon {
                                    text: "check"
                                    fontStyle: Tokens.font.icon.small
                                    color: Colours.palette.m3onPrimary
                                }

                                StyledText {
                                    text: Tr.tr("Apply")
                                    font: Tokens.font.label.small
                                    color: Colours.palette.m3onPrimary
                                }
                            }
                        }

                        IconButton {
                            icon: "delete_outline"
                            type: IconButton.Text
                            activeColour: "transparent"
                            inactiveColour: "transparent"
                            inactiveOnColour: Colours.palette.m3error
                            padding: 2
                            onClicked: {
                                root.trashCurrent();
                                root.search.forceActiveFocus();
                            }
                        }
                    }
                }
            }
        }
    }

    GridView {
        id: grid

        anchors.top: headerBar.bottom
        anchors.topMargin: Tokens.spacing.small
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom

        readonly property int columns: Math.max(2, Math.min(4, Math.floor(Math.max(1, width) / 250)))

        cellWidth: Math.floor(Math.max(1, width) / columns)
        cellHeight: Math.round(cellWidth * 0.62) + 34
        cacheBuffer: 280
        clip: true
        snapMode: GridView.NoSnap
        boundsBehavior: Flickable.DragAndOvershootBounds
        flickDeceleration: 1600
        maximumFlickVelocity: 3600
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

        onContentYChanged: maybeLoadMoreFromScroll()

        onCurrentIndexChanged: {
            ensureIndexLoaded(currentIndex);
            Qt.callLater(() => {
                if (currentIndex >= 0 && currentIndex < count)
                    positionViewAtIndex(currentIndex, GridView.Contain);
            });
        }

        readonly property string selectedPath: (currentItem as GridWallpaperItem)?.modelData?.path ?? ""

        onSelectedPathChanged: {
            if (selectedPath && root.isCurrentView) {
                Wallpapers.preview(selectedPath);
                if (!root._restoringPosition && root.searchQuery.trim().length === 0)
                    Wallpapers.saveBrowserState(selectedPath, root.categoryFilter, root.folderFilter, root.sortMode);
            }
        }

        model: ScriptModel {
            id: scriptModel

            values: root.visibleItems
            onValuesChanged: {
                if (grid.count === 0)
                    return;
                if (root._restoringPosition) {
                    root.restoreInitialSelection();
                    return;
                }
                if (root._appliedEpoch === root._navEpoch) {
                    if (grid.currentIndex >= grid.count)
                        grid.currentIndex = grid.count - 1;
                    return;
                }
                root._appliedEpoch = root._navEpoch;
                if (root.searchQuery.trim().length > 0) {
                    grid.currentIndex = 0;
                    return;
                }
                const target = Wallpapers.activeMediaPath || Wallpapers.actualCurrent;
                const idx = target ? values.findIndex(w => w.path === target) : -1;
                grid.currentIndex = idx >= 0 ? idx : 0;
            }
        }

        delegate: GridWallpaperItem {
            screenState: root.screenState
        }

        ScrollBar.vertical: StyledScrollBar {
            flickable: grid
        }
    }
}
