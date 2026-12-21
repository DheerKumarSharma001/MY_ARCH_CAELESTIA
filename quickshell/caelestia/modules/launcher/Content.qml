pragma ComponentBehavior: Bound

import QtQuick
import Caelestia
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Services
import qs.components
import qs.components.controls
import qs.services
import qs.utils
import qs.modules.launcher.services

Item {
    id: root

    required property ScreenState screenState
    required property var panels
    required property real maxWidth
    required property real maxHeight
    property bool expanded: false
    signal setExpandedRequested(bool value)

    readonly property int padding: Tokens.padding.large
    readonly property int rounding: Tokens.rounding.extraLarge
    readonly property bool showWallpapers: list.showWallpapers
    readonly property bool commandMode: GlobalConfig.launcher.actionPrefix.length > 0 && search.text.startsWith(GlobalConfig.launcher.actionPrefix)
    readonly property bool canExpand: showWallpapers || !commandMode
    readonly property bool wallpaperQueryEmpty: showWallpapers && search.text.slice(`${GlobalConfig.launcher.actionPrefix}wallpaper `.length).trim().length === 0

    function toggleExpanded(): void {
        setExpandedRequested(!expanded);
    }

    function openWallpapers(): void {
        search.text = `${GlobalConfig.launcher.actionPrefix}wallpaper `;
        search.forceActiveFocus();
    }

    function toggleWallpaperMode(): void {
        if (showWallpapers)
            search.text = "";
        else
            search.text = `${GlobalConfig.launcher.actionPrefix}wallpaper `;
        search.forceActiveFocus();
    }

    function resetToDefault(instant = false): void {
        if (instant) {
            list.suppressResetAnim = true;
            search.text = "";
            Qt.callLater(() => {
                list.suppressResetAnim = false;
            });
        } else {
            search.text = "";
        }
    }

    function selectCategory(id: string): void {
        if (list.currentList)
            list.currentList.categoryFilter = id;
    }

    function navUp(): void {
        if (list.currentList?.moveUp)
            list.currentList.moveUp();
        else
            list.currentList?.decrementCurrentIndex();
    }

    function togglePinCurrent(): void {
        if (list.showWallpapers || search.text.startsWith(GlobalConfig.launcher.actionPrefix))
            return;
        const entry = list.currentList?.currentItem?.modelData;
        if (!entry?.id)
            return;
        const cur = GlobalConfig.launcher.favouriteApps;
        const isFav = Strings.testRegexList(cur, entry.id);
        GlobalConfig.launcher.favouriteApps = isFav ? cur.filter(a => a !== entry.id) : [...cur, entry.id];
        Toaster.toast(isFav ? Tr.tr("Unpinned %1").arg(entry.name) : Tr.tr("Pinned %1").arg(entry.name), "", isFav ? "keep_off" : "keep");
    }

    implicitWidth: listWrapper.width + padding * 2
    implicitHeight: search.height + listWrapper.height + padding + search.anchors.bottomMargin

    Item {
        id: listWrapper

        implicitWidth: list.width
        implicitHeight: list.height + root.padding

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: search.top
        anchors.bottomMargin: root.padding

        ContentList {
            id: list

            content: root
            screenState: root.screenState
            panels: root.panels
            maxWidth: root.maxWidth - root.padding * 2
            maxHeight: root.maxHeight - search.implicitHeight - root.padding * 3
            expanded: root.expanded
            search: search
            padding: root.padding
            rounding: root.rounding
        }
    }

    SearchBar {
        id: search

        objectName: "launcherSearch"

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: root.padding
        anchors.rightMargin: root.padding
        anchors.bottomMargin: CUtils.clamp(root.padding - Config.border.thickness, 0, root.padding)

        rightPadding: clearIcon.width + (!root.canExpand ? Tokens.padding.medium : expandBtn.width + wallpaperBtn.width + Tokens.padding.small * 4)

        topPadding: Math.round((Tokens.padding.medium + Tokens.padding.large) / 2)
        bottomPadding: Math.round((Tokens.padding.medium + Tokens.padding.large) / 2)

        placeholderText: root.showWallpapers ? Tr.tr("Search wallpapers") : (root.expanded && !root.commandMode ? Tr.tr("Search apps") : Tr.tr("Type \"%1\" for commands").arg(GlobalConfig.launcher.actionPrefix))

        IconButton {
            id: wallpaperBtn

            anchors.right: expandBtn.left
            anchors.verticalCenter: parent.verticalCenter
            anchors.rightMargin: Tokens.padding.extraSmall

            icon: "wallpaper_slideshow"
            type: IconButton.Text
            isToggle: true
            checked: root.showWallpapers
            activeColour: Qt.alpha(Colours.palette.m3primary, 0.14)
            inactiveColour: "transparent"
            activeOnColour: Colours.palette.m3primary
            inactiveOnColour: Colours.palette.m3onSurfaceVariant
            radius: Tokens.rounding.full
            radiusMorph: true
            padding: Tokens.padding.small
            font: Tokens.font.icon.builders.medium.scale(0.9).build()
            opacity: root.canExpand ? 1 : 0
            visible: opacity > 0
            enabled: root.canExpand
            onClicked: {
                root.toggleWallpaperMode();
                search.forceActiveFocus();
            }

            Behavior on opacity {
                Anim {
                    type: Anim.FastEffects
                }
            }
        }

        IconButton {
            id: expandBtn

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.rightMargin: Tokens.padding.small

            icon: root.expanded ? "close_fullscreen" : "open_in_full"
            type: IconButton.Text
            isToggle: true
            checked: root.expanded
            activeColour: Qt.alpha(Colours.palette.m3onSurface, 0.08)
            inactiveColour: "transparent"
            activeOnColour: Colours.palette.m3onSurface
            inactiveOnColour: Colours.palette.m3onSurfaceVariant
            radius: Tokens.rounding.full
            radiusMorph: true
            padding: Tokens.padding.small
            font: Tokens.font.icon.builders.medium.scale(0.9).build()
            opacity: root.canExpand ? 1 : 0
            visible: opacity > 0
            enabled: root.canExpand
            onClicked: {
                root.toggleExpanded();
                search.forceActiveFocus();
            }

            Behavior on opacity {
                Anim {
                    type: Anim.FastEffects
                }
            }
        }

        onAccepted: {
            const currentItem = list.currentList?.currentItem;
            if (currentItem) {
                if (list.showWallpapers) {
                    const p = currentItem?.modelData?.path;
                    if (!p)
                        return;
                    if (Colours.scheme === "dynamic" && p !== Wallpapers.actualCurrent)
                        Wallpapers.previewColourLock = true;
                    Wallpapers.suppressNextPreviewStop = true;
                    root.screenState.launcher = false;
                    Qt.callLater(() => Wallpapers.applyMedia(p));
                } else if (text.startsWith(GlobalConfig.launcher.actionPrefix)) {
                    if (text.startsWith(`${GlobalConfig.launcher.actionPrefix}calc `))
                        currentItem.onClicked();
                    else
                        currentItem.modelData.onClicked(list.currentList);
                } else {
                    Apps.launch(currentItem.modelData);
                    root.screenState.launcher = false;
                }
            }
        }

        Keys.onUpPressed: event => {
            if (event.modifiers & Qt.ControlModifier) {
                if (root.canExpand)
                    root.setExpandedRequested(true);
                event.accepted = true;
                return;
            }
            if (list.currentList?.moveUp)
                list.currentList.moveUp();
            else
                list.currentList?.decrementCurrentIndex();
            event.accepted = true;
        }
        Keys.onDownPressed: event => {
            if (event.modifiers & Qt.ControlModifier) {
                root.setExpandedRequested(false);
                event.accepted = true;
                return;
            }
            if (list.currentList?.moveDown)
                list.currentList.moveDown();
            else
                list.currentList?.incrementCurrentIndex();
            event.accepted = true;
        }
        Keys.onLeftPressed: event => {
            if (event.modifiers & Qt.ControlModifier) {
                if (root.expanded && list.currentList?.stepCategory) {
                    list.currentList.stepCategory(-1);
                    event.accepted = true;
                }
                return;
            }
            if ((event.modifiers & Qt.AltModifier) && root.expanded && list.currentList?.stepFolder) {
                list.currentList.stepFolder(-1);
                event.accepted = true;
                return;
            }
            if (((list.animState === "appsExpanded" && search.text.length === 0) || (list.showWallpapers && root.wallpaperQueryEmpty)) && list.currentList?.moveLeft) {
                list.currentList.moveLeft();
                event.accepted = true;
            }
        }
        Keys.onRightPressed: event => {
            if (event.modifiers & Qt.ControlModifier) {
                if (root.expanded && list.currentList?.stepCategory) {
                    list.currentList.stepCategory(1);
                    event.accepted = true;
                }
                return;
            }
            if ((event.modifiers & Qt.AltModifier) && root.expanded && list.currentList?.stepFolder) {
                list.currentList.stepFolder(1);
                event.accepted = true;
                return;
            }
            if (((list.animState === "appsExpanded" && search.text.length === 0) || (list.showWallpapers && root.wallpaperQueryEmpty)) && list.currentList?.moveRight) {
                list.currentList.moveRight();
                event.accepted = true;
            }
        }

        Keys.onEscapePressed: root.screenState.launcher = false

        Keys.onPressed: event => {
            if (((event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) && event.key === Qt.Key_E) || event.key === Qt.Key_F11) {
                if (root.canExpand)
                    root.toggleExpanded();
                event.accepted = true;
                return;
            }

            if ((event.modifiers & (Qt.AltModifier | Qt.ControlModifier | Qt.MetaModifier)) && event.key === Qt.Key_W) {
                root.toggleWallpaperMode();
                event.accepted = true;
                return;
            }

            if (list.showWallpapers && ((event.modifiers & Qt.ControlModifier) || (event.modifiers & Qt.ShiftModifier)) && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)) {
                const cur = list.currentList?.currentItem?.modelData;
                if (cur?.path)
                    Wallpapers.applyMedia(cur.path);
                event.accepted = true;
                return;
            }

            if (list.showWallpapers && (event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_R) {
                list.currentList?.applyRandom?.();
                event.accepted = true;
                return;
            }

            if (list.showWallpapers && (event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_M) {
                Wallpapers.toggleMute();
                event.accepted = true;
                return;
            }

            if (list.showWallpapers && (event.modifiers & Qt.AltModifier) && event.key === Qt.Key_Space) {
                Wallpapers.togglePause();
                event.accepted = true;
                return;
            }

            if (list.showWallpapers && event.key === Qt.Key_Delete && (root.wallpaperQueryEmpty || (event.modifiers & Qt.ShiftModifier))) {
                list.currentList?.trashCurrent?.();
                event.accepted = true;
                return;
            }

            if (root.expanded && (event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_S) {
                list.currentList?.cycleSortMode?.();
                event.accepted = true;
                return;
            }

            if ((event.modifiers & Qt.AltModifier) && event.key >= Qt.Key_1 && event.key <= Qt.Key_6) {
                if (!root.expanded && root.canExpand)
                    root.setExpandedRequested(true);
                list.currentList?.selectCategoryIndex?.(event.key - Qt.Key_1);
                event.accepted = true;
                return;
            }

            if ((event.modifiers & Qt.AltModifier) && event.key === Qt.Key_P) {
                root.togglePinCurrent();
                event.accepted = true;
                return;
            }

            if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_P) {
                if (!GlobalConfig.launcher.vimKeybinds) {
                    root.togglePinCurrent();
                    event.accepted = true;
                    return;
                }
            }

            if ((event.modifiers & Qt.ControlModifier) && (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab)) {
                if (root.expanded && list.currentList?.stepCategory) {
                    list.currentList.stepCategory((event.key === Qt.Key_Backtab || (event.modifiers & Qt.ShiftModifier)) ? -1 : 1);
                    event.accepted = true;
                    return;
                }
            }

            if (event.key === Qt.Key_PageUp) {
                if (list.currentList?.movePageUp)
                    list.currentList.movePageUp();
                else
                    for (let i = 0; i < 4; i++) list.currentList?.decrementCurrentIndex();
                event.accepted = true;
                return;
            } else if (event.key === Qt.Key_PageDown) {
                if (list.currentList?.movePageDown)
                    list.currentList.movePageDown();
                else
                    for (let i = 0; i < 4; i++) list.currentList?.incrementCurrentIndex();
                event.accepted = true;
                return;
            } else if ((search.text.length === 0 || root.wallpaperQueryEmpty) && event.key === Qt.Key_Home && list.currentList?.moveFirst) {
                list.currentList.moveFirst();
                event.accepted = true;
                return;
            } else if ((search.text.length === 0 || root.wallpaperQueryEmpty) && event.key === Qt.Key_End && list.currentList?.moveLast) {
                list.currentList.moveLast();
                event.accepted = true;
                return;
            }

            if (event.key === Qt.Key_Tab) {
                list.currentList?.incrementCurrentIndex();
                event.accepted = true;
                return;
            } else if (event.key === Qt.Key_Backtab || (event.key === Qt.Key_Tab && (event.modifiers & Qt.ShiftModifier))) {
                list.currentList?.decrementCurrentIndex();
                event.accepted = true;
                return;
            }

            if (!GlobalConfig.launcher.vimKeybinds)
                return;

            if (event.modifiers & Qt.ControlModifier) {
                if (event.key === Qt.Key_J || event.key === Qt.Key_N) {
                    list.currentList?.incrementCurrentIndex();
                    event.accepted = true;
                } else if (event.key === Qt.Key_K || event.key === Qt.Key_P) {
                    list.currentList?.decrementCurrentIndex();
                    event.accepted = true;
                }
            }
        }

        Component.onCompleted: {
            clearIcon.anchors.rightMargin = Qt.binding(() => !root.canExpand ? Tokens.padding.medium : expandBtn.width + wallpaperBtn.width + Tokens.padding.small * 3);
            forceActiveFocus();
        }

        Connections {
            function onLauncherChanged(): void {
                if (root.screenState.launcher)
                    search.forceActiveFocus();
            }

            function onSessionChanged(): void {
                if (!root.screenState.session && root.screenState.launcher)
                    search.forceActiveFocus();
            }

            target: root.screenState
        }
    }
}
