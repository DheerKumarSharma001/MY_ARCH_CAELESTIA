pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.utils

Singleton {
    id: root

    readonly property alias position: adapter.position
    readonly property bool isHorizontal: adapter.position === "top" || adapter.position === "bottom"
    readonly property bool isVertical: !isHorizontal

    readonly property alias horizontalSize: adapter.horizontalSize
    readonly property alias verticalSize: adapter.verticalSize
    readonly property alias horizontalPadding: adapter.horizontalPadding
    readonly property alias verticalPadding: adapter.verticalPadding
    readonly property alias itemSpacing: adapter.itemSpacing
    readonly property alias edgePadding: adapter.edgePadding
    readonly property alias titleMaxWidth: adapter.titleMaxWidth

    readonly property int barSize: isHorizontal ? adapter.horizontalSize : adapter.verticalSize
    readonly property int barPadding: isHorizontal ? adapter.horizontalPadding : adapter.verticalPadding
    readonly property int totalSize: barSize + barPadding * 2
    readonly property real contentScale: Math.max(0.65, Math.min(1.4, barSize / 40.0))

    function _clampInt(val: real, lo: int, hi: int): int {
        return Math.max(lo, Math.min(hi, Math.round(val)));
    }

    function setPosition(pos: string): void {
        if (pos !== "left" && pos !== "top" && pos !== "right" && pos !== "bottom")
            return;
        if (adapter.position === pos)
            return;
        adapter.position = pos;
        fileView.writeAdapter();
    }

    function setBarSize(val: real): void {
        const clamped = _clampInt(val, 22, 64);
        if (isHorizontal) {
            if (adapter.horizontalSize === clamped)
                return;
            adapter.horizontalSize = clamped;
        } else {
            if (adapter.verticalSize === clamped)
                return;
            adapter.verticalSize = clamped;
        }
        fileView.writeAdapter();
    }

    function setBarPadding(val: real): void {
        const clamped = _clampInt(val, 0, 16);
        if (isHorizontal) {
            if (adapter.horizontalPadding === clamped)
                return;
            adapter.horizontalPadding = clamped;
        } else {
            if (adapter.verticalPadding === clamped)
                return;
            adapter.verticalPadding = clamped;
        }
        fileView.writeAdapter();
    }

    function setItemSpacing(val: real): void {
        const clamped = _clampInt(val, 2, 24);
        if (adapter.itemSpacing === clamped)
            return;
        adapter.itemSpacing = clamped;
        fileView.writeAdapter();
    }

    function setEdgePadding(val: real): void {
        const clamped = _clampInt(val, 0, 32);
        if (adapter.edgePadding === clamped)
            return;
        adapter.edgePadding = clamped;
        fileView.writeAdapter();
    }

    function setTitleMaxWidth(val: real): void {
        const clamped = _clampInt(val, 80, 640);
        if (adapter.titleMaxWidth === clamped)
            return;
        adapter.titleMaxWidth = clamped;
        fileView.writeAdapter();
    }

    function resetSizes(): void {
        adapter.horizontalSize = 30;
        adapter.verticalSize = 40;
        adapter.horizontalPadding = 4;
        adapter.verticalPadding = 6;
        adapter.itemSpacing = 10;
        adapter.edgePadding = 10;
        adapter.titleMaxWidth = 280;
        fileView.writeAdapter();
    }

    FileView {
        id: fileView

        path: `${Paths.state}/bar-prefs.json`
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoadFailed: err => {
            if (err === FileViewError.FileNotFound)
                writeAdapter();
        }

        JsonAdapter {
            id: adapter

            property string position: "top"
            property int horizontalSize: 30
            property int verticalSize: 40
            property int horizontalPadding: 4
            property int verticalPadding: 6
            property int itemSpacing: 10
            property int edgePadding: 10
            property int titleMaxWidth: 280
        }
    }
}
