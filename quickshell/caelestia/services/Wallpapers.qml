pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Models
import Caelestia.Services
import qs.services
import qs.utils

Searcher {
    id: root

    readonly property string wallctlPath: `${Paths.home}/.local/bin/caelestia-wallctl`
    readonly property string currentNamePath: `${Paths.state}/wallpaper/path.txt`
    readonly property string activeJsonPath: `${Paths.state}/wallpaper/active.json`
    readonly property string browserStatePath: `${Paths.state}/wallpaper/browser-state.json`
    readonly property list<string> smartArg: GlobalConfig.services.smartScheme ? [] : ["--no-smart"]
    readonly property string fallback: Quickshell.shellPath("assets/wallpaper.webp")

    property string lastBrowserPath: ""
    property string lastCategoryFilter: "all"
    property string lastFolderFilter: "all"
    property string lastSortMode: "newest"
    property bool browserStateLoaded: false
    property var folderOptions: [{ id: "all", label: "All Folders", count: 0 }]

    property bool showPreview: false
    property bool previewIsVideo: false
    property bool suppressNextPreviewStop: false
    property string livePreviewMedia: ""
    property string _pendingMediaPath: ""
    property string _pendingDesktopPreview: ""
    property string _pendingColourPreview: ""
    readonly property string current: showPreview ? previewPath : actualCurrent
    property string previewPath
    property string colourPreviewPath
    property string actualCurrent
    property bool previewColourLock
    property bool pendingPreviewClear

    property bool isVideoActive: false
    property string activeMediaPath: ""
    property bool videoSound: false
    property bool videoPaused: false
    property var mediaItems: []
    property var mediaCounts: ({ all: 0, jpg: 0, png: 0, gif: 0, mp4: 0, other: 0 })
    property bool mediaLoaded: false
    property var _thumbMap: ({})
    property var _posterMap: ({})

    function isVideoFileOnly(path: string): bool {
        if (!path)
            return false;
        const lower = path.toLowerCase();
        const exts = [".mp4", ".m4v", ".mov", ".mkv", ".webm", ".avi", ".ogv", ".flv", ".wmv", ".mpg", ".mpeg", ".m2ts", ".gifv"];
        for (const ext of exts) {
            if (lower.endsWith(ext))
                return true;
        }
        return false;
    }

    function isVideoOrAnimatedPath(path: string): bool {
        if (!path)
            return false;
        return isVideoFileOnly(path) || path.toLowerCase().endsWith(".gif");
    }

    function fullResPreviewForPath(path: string): string {
        if (!path)
            return "";
        if (!isVideoFileOnly(path))
            return path;
        const poster = _posterMap[path];
        if (poster && poster.length > 0)
            return poster;
        return _thumbMap[path] ?? "";
    }

    function refreshMedia(): void {
        if (!scanProc.running)
            scanProc.running = true;
    }

    function folderKeyForRelPath(relPath: string): string {
        const rel = relPath || "";
        if (rel.startsWith("Wallpapers/")) {
            const rest = rel.slice("Wallpapers/".length);
            const slash = rest.indexOf("/");
            const sub = slash > 0 ? rest.slice(0, slash) : rest;
            if (sub === "Sci-Fi-Fantasy")
                return "Sci-Fi";
            if (sub === "Vehicles-Transport")
                return "Vehicles";
            return sub || "Wallpapers";
        }
        if (rel.startsWith("wallpaper/"))
            return "Classic";
        if (rel.startsWith("aesthetic-wallpapers/"))
            return "Aesthetic";
        const slash = rel.indexOf("/");
        return slash > 0 ? rel.slice(0, slash) : "Other";
    }

    function _flushBrowserState(): void {
        browserStateFile.setText(JSON.stringify({
            lastPath: root.lastBrowserPath,
            category: root.lastCategoryFilter,
            folder: root.lastFolderFilter,
            sort: root.lastSortMode
        }, null, 2) + "\n");
    }

    function saveBrowserState(path: string, category: string, folder: string, sort: string, immediate = false): void {
        if (path !== undefined && path !== null && path.length > 0)
            lastBrowserPath = path;
        if (category && category.length > 0)
            lastCategoryFilter = category;
        if (folder && folder.length > 0)
            lastFolderFilter = folder;
        if (sort && sort.length > 0)
            lastSortMode = sort;
        if (immediate) {
            saveBrowserTimer.stop();
            _flushBrowserState();
        } else {
            saveBrowserTimer.restart();
        }
    }

    function _rebuildFolderOptions(items: var): void {
        const counts = {};
        for (let i = 0; i < items.length; i++) {
            const fk = folderKeyForRelPath(items[i].relPath);
            counts[fk] = (counts[fk] || 0) + 1;
        }
        const preferred = ["Animated", "Curated", "Nature", "Sci-Fi", "Vehicles", "Classic", "Aesthetic"];
        const opts = [{ id: "all", label: Tr.tr("All Folders"), count: items.length }];
        for (let i = 0; i < preferred.length; i++) {
            const k = preferred[i];
            if (counts[k] > 0)
                opts.push({ id: k, label: k, count: counts[k] });
        }
        const extras = Object.keys(counts).filter(k => !preferred.includes(k)).sort();
        for (let i = 0; i < extras.length; i++) {
            const k = extras[i];
            opts.push({ id: k, label: k, count: counts[k] });
        }
        folderOptions = opts;
    }

    function queryMedia(searchText: string, formatFilter: string, sortMode: string, folderFilter = "all"): var {
        const fmt = formatFilter || "all";
        const fld = folderFilter || "all";
        const mode = sortMode || "newest";
        const tokens = (searchText ?? "").trim().toLowerCase().split(/\s+/).filter(t => t.length > 0);

        let filtered = [];
        for (let i = 0; i < mediaItems.length; i++) {
            const it = mediaItems[i];
            if (fmt !== "all" && it.format !== fmt)
                continue;
            if (fld !== "all" && folderKeyForRelPath(it.relPath) !== fld)
                continue;
            if (tokens.length > 0) {
                const hay = `${it.relPath} ${it.ext}`.toLowerCase();
                let ok = true;
                for (let j = 0; j < tokens.length; j++) {
                    if (!hay.includes(tokens[j])) {
                        ok = false;
                        break;
                    }
                }
                if (!ok)
                    continue;
            }
            filtered.push(it);
        }

        if (mode === "az") {
            filtered.sort((a, b) => a.name.localeCompare(b.name, undefined, { sensitivity: "base" }));
        } else if (mode === "za") {
            filtered.sort((a, b) => b.name.localeCompare(a.name, undefined, { sensitivity: "base" }));
        } else if (mode === "format") {
            const order = { mp4: 0, gif: 1, jpg: 2, png: 3, other: 4 };
            filtered.sort((a, b) => {
                const oa = order[a.format] ?? 9;
                const ob = order[b.format] ?? 9;
                if (oa !== ob)
                    return oa - ob;
                return a.name.localeCompare(b.name, undefined, { sensitivity: "base" });
            });
        }

        return filtered;
    }

    function getCategoryFor(w: FileSystemEntry): string {
        let category = w.parentDir.slice(Paths.wallsdir.length + 1);
        if (category.includes("/"))
            category = category.slice(0, category.indexOf("/"));
        return category;
    }

    function setRandom(formatFilter: string, folderFilter = "all"): string {
        const fmt = formatFilter || "all";
        const fld = folderFilter || "all";
        const pool = mediaItems.filter(it => (fmt === "all" || it.format === fmt) && (fld === "all" || folderKeyForRelPath(it.relPath) === fld));
        if (pool.length === 0) {
            Quickshell.execDetached(["caelestia", "wallpaper", "-r", ...smartArg]);
            return "";
        }
        const cur = activeMediaPath || actualCurrent;
        const candidates = pool.length > 1 ? pool.filter(it => it.path !== cur) : pool;
        const pick = candidates[Math.floor(Math.random() * candidates.length)];
        if (pick?.path) {
            saveBrowserState(pick.path, fmt, fld, lastSortMode);
            suppressNextPreviewStop = true;
            applyMedia(pick.path);
            if (showPreview) {
                const p = fullResPreviewForPath(pick.path);
                if (p)
                    previewPath = p;
                livePreviewMedia = pick.path;
                previewIsVideo = isVideoOrAnimatedPath(pick.path);
                if (Colours.scheme === "dynamic") {
                    const tc = _thumbMap[pick.path] || p;
                    if (tc) {
                        colourPreviewPath = tc;
                        if (!getPreviewColoursProc.running)
                            getPreviewColoursProc.running = true;
                    }
                }
            }
            Toaster.toast(Tr.tr("Random wallpaper"), pick.name, pick.isVideo ? "movie" : "wallpaper");
            return pick.path;
        }
        return "";
    }

    function setWallpaper(path: string): void {
        applyMedia(path);
    }

    function applyMedia(path: string): void {
        if (!path)
            return;
        desktopPreviewTimer.stop();
        colourPreviewTimer.stop();
        _pendingMediaPath = "";
        _pendingDesktopPreview = "";
        _pendingColourPreview = "";
        const anim = isVideoOrAnimatedPath(path);
        const poster = fullResPreviewForPath(path);
        previewIsVideo = anim;
        activeMediaPath = path;
        isVideoActive = anim;
        videoPaused = false;
        if (!anim)
            actualCurrent = path;
        else if (poster)
            actualCurrent = poster;
        showPreview = false;
        livePreviewMedia = "";
        saveBrowserState(path, lastCategoryFilter, lastFolderFilter, lastSortMode);
        Quickshell.execDetached([wallctlPath, "apply", path, ...smartArg]);
        refreshActiveTimer.restart();
    }

    function toggleMute(): void {
        videoSound = !videoSound;
        if (!muteProc.running)
            muteProc.running = true;
    }

    function togglePause(): void {
        videoPaused = !videoPaused;
        if (!pauseProc.running)
            pauseProc.running = true;
    }

    function trashMedia(path: string): void {
        if (!path || trashProc.running)
            return;
        trashProc.targetPath = path;
        trashProc.running = true;
    }

    function preview(path: string): void {
        if (!path)
            return;
        suppressNextPreviewStop = false;
        const anim = isVideoOrAnimatedPath(path);
        previewIsVideo = anim;
        const p = fullResPreviewForPath(path);
        const thumbForColours = _thumbMap[path] || p;

        if (!showPreview) {
            showPreview = true;
            if (p)
                previewPath = p;
            livePreviewMedia = path;
        } else {
            _pendingMediaPath = path;
            if (p)
                _pendingDesktopPreview = p;
            desktopPreviewTimer.restart();
        }

        if (Colours.scheme === "dynamic" && thumbForColours) {
            _pendingColourPreview = thumbForColours;
            colourPreviewTimer.restart();
        }
    }

    function stopPreview(): void {
        desktopPreviewTimer.stop();
        colourPreviewTimer.stop();
        _pendingMediaPath = "";
        _pendingDesktopPreview = "";
        _pendingColourPreview = "";
        if (suppressNextPreviewStop) {
            suppressNextPreviewStop = false;
            return;
        }
        livePreviewMedia = "";
        previewIsVideo = false;
        showPreview = false;

        if (previewColourLock)
            pendingPreviewClear = true;
        else
            Colours.showPreview = false;
    }

    onPreviewColourLockChanged: {
        if (!previewColourLock && pendingPreviewClear)
            Colours.showPreview = false;
    }

    Component.onCompleted: {
        restoreProc.running = true;
        refreshMedia();
    }

    list: wallpapers.entries
    key: "relativePath"
    useFuzzy: GlobalConfig.launcher.useFuzzy.wallpapers
    extraOpts: useFuzzy ? ({}) : ({
            forward: false
        })

    IpcHandler {
        function get(): string {
            return root.activeMediaPath || root.actualCurrent;
        }

        function set(path: string): void {
            root.setWallpaper(path);
        }

        function list(): string {
            if (root.mediaItems.length > 0)
                return root.mediaItems.map(m => m.path).join("\n");
            return root.list.map(w => w.path).join("\n");
        }

        function refresh(): void {
            root.refreshMedia();
        }

        function random(): void {
            root.setRandom("all");
        }

        target: "wallpaper"
    }

    Timer {
        id: desktopPreviewTimer

        interval: 130
        repeat: false
        onTriggered: {
            if (root.showPreview) {
                if (root._pendingDesktopPreview)
                    root.previewPath = root._pendingDesktopPreview;
                if (root._pendingMediaPath)
                    root.livePreviewMedia = root._pendingMediaPath;
            }
        }
    }

    Timer {
        id: colourPreviewTimer

        interval: 230
        repeat: false
        onTriggered: {
            if (root.showPreview && root._pendingColourPreview && Colours.scheme === "dynamic") {
                root.colourPreviewPath = root._pendingColourPreview;
                if (!getPreviewColoursProc.running)
                    getPreviewColoursProc.running = true;
            }
        }
    }

    Timer {
        id: refreshActiveTimer

        interval: 250
        repeat: false
        onTriggered: activeView.reload()
    }

    Timer {
        id: saveBrowserTimer

        interval: 250
        repeat: false
        onTriggered: root._flushBrowserState()
    }

    FileView {
        id: browserStateFile

        path: root.browserStatePath
        printErrors: false
        onLoaded: {
            try {
                const d = JSON.parse(text());
                if (typeof d.lastPath === "string" && d.lastPath.length > 0)
                    root.lastBrowserPath = d.lastPath;
                if (typeof d.category === "string" && d.category.length > 0)
                    root.lastCategoryFilter = d.category;
                if (typeof d.folder === "string" && d.folder.length > 0)
                    root.lastFolderFilter = d.folder;
                if (typeof d.sort === "string" && d.sort.length > 0)
                    root.lastSortMode = d.sort;
            } catch (e) {}
            root.browserStateLoaded = true;
        }
        onLoadFailed: root.browserStateLoaded = true
    }

    FileView {
        id: activeView

        path: root.activeJsonPath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const data = JSON.parse(text());
                root.isVideoActive = Boolean(data.isVideo);
                root.activeMediaPath = data.path ?? "";
                root.videoSound = Boolean(data.sound);
                root.videoPaused = Boolean(data.paused);
            } catch (e) {}
        }
    }

    FileView {
        path: root.currentNamePath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            let wall = text().trim();
            if (!wall) {
                wall = root.fallback;
                Quickshell.execDetached(["caelestia", "wallpaper", "-f", root.fallback, ...root.smartArg]);
            }
            root.actualCurrent = wall;
            root.previewColourLock = false;
        }
        onLoadFailed: {
            root.actualCurrent = root.fallback;
            root.previewColourLock = false;
            Quickshell.execDetached(["caelestia", "wallpaper", "-f", root.fallback, ...root.smartArg]);
        }
    }

    FileSystemModel {
        id: wallpapers

        recursive: true
        path: Paths.wallsdir
        filter: FileSystemModel.Images
    }

    Process {
        id: restoreProc

        command: [root.wallctlPath, "restore"]
        stdout: StdioCollector {
            onStreamFinished: activeView.reload()
        }
    }

    Process {
        id: scanProc

        command: [root.wallctlPath, "scan"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text);
                    const items = data.items ?? [];
                    const tmap = {};
                    const pmap = {};
                    let needThumbs = false;
                    for (let i = 0; i < items.length; i++) {
                        const it = items[i];
                        if (it.thumbPath)
                            tmap[it.path] = it.thumbPath;
                        else if (it.isAnimated)
                            needThumbs = true;
                        if (it.posterPath)
                            pmap[it.path] = it.posterPath;
                        else if (it.isVideo)
                            needThumbs = true;
                    }
                    root._thumbMap = tmap;
                    root._posterMap = pmap;
                    root.mediaItems = items;
                    root.mediaCounts = data.counts ?? ({ all: items.length, jpg: 0, png: 0, gif: 0, mp4: 0, other: 0 });
                    root._rebuildFolderOptions(items);
                    root.mediaLoaded = true;
                    if (needThumbs && !thumbProc.running)
                        thumbProc.running = true;
                } catch (e) {}
            }
        }
    }

    Process {
        id: thumbProc

        command: [root.wallctlPath, "thumb", "--all-animated"]
        stdout: StdioCollector {
            onStreamFinished: root.refreshMedia()
        }
    }

    Process {
        id: muteProc

        command: [root.wallctlPath, "mute"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text);
                    root.videoSound = Boolean(d.sound);
                    Toaster.toast(d.sound ? "Wallpaper sound unmuted" : "Wallpaper sound muted", "", d.sound ? "volume_up" : "volume_off");
                } catch (e) {}
            }
        }
    }

    Process {
        id: pauseProc

        command: [root.wallctlPath, "pause"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text);
                    root.videoPaused = Boolean(d.paused);
                    Toaster.toast(d.paused ? "Wallpaper paused" : "Wallpaper resumed", "", d.paused ? "pause" : "play_arrow");
                } catch (e) {}
            }
        }
    }

    Process {
        id: trashProc

        property string targetPath: ""

        command: [root.wallctlPath, "trash", targetPath]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text);
                    if (d.ok) {
                        const p = trashProc.targetPath;
                        root.mediaItems = root.mediaItems.filter(it => it.path !== p);
                        Toaster.toast("Moved to Trash", p.split("/").pop(), "delete");
                        root.refreshMedia();
                    }
                } catch (e) {}
            }
        }
    }

    Process {
        id: getPreviewColoursProc

        command: ["caelestia", "wallpaper", "-p", root.colourPreviewPath || root.previewPath, ...root.smartArg]
        stdout: StdioCollector {
            onStreamFinished: {
                Colours.load(text, true);
                Colours.showPreview = true;
            }
        }
    }
}
