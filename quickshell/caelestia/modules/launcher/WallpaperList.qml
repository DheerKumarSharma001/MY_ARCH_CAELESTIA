pragma ComponentBehavior: Bound

import "items"
import QtQuick
import Quickshell
import Caelestia.Config
import qs.components.controls
import qs.services

PathView {
    id: root

    required property SearchBar search
    required property var screenState
    required property var panels
    required property var content
    property bool isCurrentView: true

    onIsCurrentViewChanged: {
        if (isCurrentView) {
            if (!scriptModel.search) {
                const active = Wallpapers.lastBrowserPath || Wallpapers.activeMediaPath || Wallpapers.actualCurrent;
                const idx = scriptModel.values.findIndex(w => w.path === active);
                if (idx >= 0)
                    currentIndex = idx;
            }
            if (selectedPath)
                Wallpapers.preview(selectedPath);
        } else if (selectedPath && !scriptModel.search) {
            Wallpapers.saveBrowserState(selectedPath, Wallpapers.lastCategoryFilter, Wallpapers.lastFolderFilter, Wallpapers.lastSortMode);
        }
    }

    function moveUp(): void {
        decrementCurrentIndex();
    }

    function moveDown(): void {
        incrementCurrentIndex();
    }

    function moveLeft(): void {
        decrementCurrentIndex();
    }

    function moveRight(): void {
        incrementCurrentIndex();
    }

    function trashCurrent(): void {
        const entry = (currentItem as WallpaperItem)?.modelData;
        if (entry?.path)
            Wallpapers.trashMedia(entry.path);
    }

    function applyRandom(): void {
        const picked = Wallpapers.setRandom("all");
        if (!picked)
            return;
        const idx = scriptModel.values.findIndex(w => w.path === picked);
        if (idx >= 0)
            root.currentIndex = idx;
    }

    readonly property int itemWidth: Tokens.sizes.launcher.wallpaperWidth * 0.8 + Tokens.padding.medium * 2

    readonly property int numItems: {
        const screen = (QsWindow.window as QsWindow)?.screen;
        if (!screen)
            return 0;

        const barMargins = panels.bar.isHorizontal ? Config.border.thickness : Math.max(Config.border.thickness, panels.bar.implicitWidth);
        let outerMargins = 0;
        if (!panels.bar.isHorizontal && panels.popouts.hasCurrent && panels.popouts.currentCenter + panels.popouts.nonAnimHeight / 2 > screen.height - content.implicitHeight - Config.border.thickness * 2)
            outerMargins = panels.popouts.nonAnimWidth;
        if ((screenState.utilities || screenState.sidebar) && panels.utilities.implicitWidth > outerMargins)
            outerMargins = panels.utilities.implicitWidth;
        const maxWidth = screen.width - Config.border.rounding * 4 - (barMargins + outerMargins) * 2;

        if (maxWidth <= 0)
            return 0;

        const maxItemsOnScreen = Math.floor(maxWidth / itemWidth);
        const visible = Math.min(maxItemsOnScreen, Config.launcher.maxWallpapers, scriptModel.values.length);

        if (visible === 2)
            return 1;
        if (visible > 1 && visible % 2 === 0)
            return visible - 1;
        return visible;
    }

    model: ScriptModel {
        id: scriptModel

        readonly property string search: {
            const prefix = `${GlobalConfig.launcher.actionPrefix}wallpaper `;
            const t = root.search.text;
            return t.startsWith(prefix) ? t.slice(prefix.length) : t.split(" ").slice(1).join(" ");
        }

        values: {
            const _ = Wallpapers.mediaItems;
            const list = Wallpapers.queryMedia(search, Wallpapers.lastCategoryFilter, Wallpapers.lastSortMode, Wallpapers.lastFolderFilter);
            const target = Wallpapers.lastBrowserPath || Wallpapers.activeMediaPath || Wallpapers.actualCurrent;
            const idx = target ? list.findIndex(w => w.path === target) : -1;
            if (idx >= 80 && list.length > 0) {
                const start = Math.max(0, idx - 39);
                return list.slice(start, Math.min(list.length, start + 80));
            }
            return list.slice(0, 80);
        }
        onValuesChanged: {
            if (search)
                root.currentIndex = 0;
            else {
                const active = Wallpapers.lastBrowserPath || Wallpapers.activeMediaPath || Wallpapers.actualCurrent;
                const idx = values.findIndex(w => w.path === active);
                root.currentIndex = idx >= 0 ? idx : 0;
            }
        }
    }

    Component.onCompleted: {
        if (!Wallpapers.mediaLoaded)
            Wallpapers.refreshMedia();
        const active = Wallpapers.lastBrowserPath || Wallpapers.activeMediaPath || Wallpapers.actualCurrent;
        const idx = scriptModel.values.findIndex(w => w.path === active);
        if (idx >= 0)
            currentIndex = idx;
    }

    readonly property string selectedPath: (currentItem as WallpaperItem)?.modelData?.path ?? ""

    onSelectedPathChanged: {
        if (selectedPath && isCurrentView) {
            Wallpapers.preview(selectedPath);
            if (!scriptModel.search)
                Wallpapers.saveBrowserState(selectedPath, Wallpapers.lastCategoryFilter, Wallpapers.lastFolderFilter, Wallpapers.lastSortMode);
        }
    }

    visible: count > 0
    implicitWidth: Math.min(numItems, count) * itemWidth
    pathItemCount: Math.max(1, numItems)
    cacheItemCount: 4

    snapMode: PathView.SnapToItem
    preferredHighlightBegin: 0.5
    preferredHighlightEnd: 0.5
    highlightRangeMode: PathView.StrictlyEnforceRange

    delegate: WallpaperItem {
        screenState: root.screenState
    }

    path: Path {
        startY: root.height / 2

        PathAttribute {
            name: "z"
            value: 0
        }
        PathLine {
            x: root.width / 2
            relativeY: 0
        }
        PathAttribute {
            name: "z"
            value: 1
        }
        PathLine {
            x: root.width
            relativeY: 0
        }
    }

    CustomMouseArea {
        function onWheel(event: WheelEvent): void {
            if (event.angleDelta.y > 0)
                root.decrementCurrentIndex();
            else if (event.angleDelta.y < 0)
                root.incrementCurrentIndex();
        }

        anchors.fill: parent
    }
}
