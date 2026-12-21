pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.utils

Item {
    id: root

    required property var content
    required property ScreenState screenState
    required property var panels
    required property real maxWidth
    required property real maxHeight
    required property bool expanded
    required property SearchBar search
    required property int padding
    required property int rounding

    readonly property bool showWallpapers: search.text.startsWith(`${GlobalConfig.launcher.actionPrefix}wallpaper `)
    readonly property bool isCommandMode: search.text.startsWith(GlobalConfig.launcher.actionPrefix)
    readonly property bool useGrid: expanded && !showWallpapers && !isCommandMode
    readonly property real expandedWidth: Math.min(1120, Math.max(Tokens.sizes.launcher.itemWidth * 1.5, root.maxWidth))
    readonly property real maxExpandedHeight: Math.min(root.maxHeight, Math.round(root.maxHeight * 0.68))
    readonly property real maxExpandedWallpaperHeight: Math.min(root.maxHeight, Math.round(root.maxHeight * 0.78))
    readonly property real expandedHeight: Math.min(root.maxHeight, (appGrid.item as AppGrid)?.desiredHeight ?? maxExpandedHeight)
    readonly property real expandedWallpaperHeight: Math.min(root.maxHeight, (wallpaperGrid.item as WallpaperGrid)?.desiredHeight ?? maxExpandedWallpaperHeight)
    readonly property var currentList: showWallpapers ? (expanded ? wallpaperGrid.item : wallpaperList.item) : (useGrid ? appGrid.item : appList.item)
    readonly property string animState: showWallpapers ? (expanded ? "wallpapersExpanded" : "wallpapers") : (useGrid ? "appsExpanded" : "apps")
    property bool suppressResetAnim: false
    property bool _wpListWarmed: false
    property bool _wpGridWarmed: false

    onAnimStateChanged: {
        if (animState === "wallpapers")
            _wpListWarmed = true;
        else if (animState === "wallpapersExpanded")
            _wpGridWarmed = true;
    }

    onShowWallpapersChanged: {
        if (!showWallpapers)
            Wallpapers.stopPreview();
    }

    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: parent.bottom

    clip: true
    state: animState

    states: [
        State {
            name: "apps"

            PropertyChanges {
                root.implicitWidth: root.Tokens.sizes.launcher.itemWidth
                root.implicitHeight: Math.min(root.maxHeight, appList.implicitHeight > 0 ? appList.implicitHeight : empty.implicitHeight)
            }
        },
        State {
            name: "appsExpanded"

            PropertyChanges {
                root.implicitWidth: root.expandedWidth
                root.implicitHeight: root.expandedHeight
            }
        },
        State {
            name: "wallpapers"

            PropertyChanges {
                root.implicitWidth: Math.max(root.Tokens.sizes.launcher.itemWidth * 1.2, wallpaperList.implicitWidth)
                root.implicitHeight: Math.max(root.Tokens.sizes.launcher.wallpaperHeight, (wallpaperList.item as WallpaperList)?.currentItem?.implicitHeight ?? 210)
            }
        },
        State {
            name: "wallpapersExpanded"

            PropertyChanges {
                root.implicitWidth: root.expandedWidth
                root.implicitHeight: root.expandedWallpaperHeight
            }
        }
    ]

    Loader {
        id: appList

        active: true
        anchors.fill: parent
        opacity: root.animState === "apps" ? 1 : 0
        visible: opacity > 0

        Behavior on opacity {
            enabled: root.screenState.launcher && !root.suppressResetAnim

            Anim {
                type: Anim.DefaultEffects
            }
        }

        sourceComponent: AppList {
            objectName: "launcherAppList"

            search: root.search
            screenState: root.screenState
        }
    }

    Loader {
        id: appGrid

        active: true
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.expandedWidth
        opacity: root.animState === "appsExpanded" ? 1 : 0
        visible: opacity > 0

        Behavior on opacity {
            enabled: root.screenState.launcher && !root.suppressResetAnim

            Anim {
                type: Anim.DefaultEffects
            }
        }

        sourceComponent: AppGrid {
            objectName: "launcherAppGrid"

            search: root.search
            screenState: root.screenState
            maxAllowedHeight: root.maxExpandedHeight
            activeView: root.useGrid
        }
    }

    Loader {
        id: wallpaperList

        asynchronous: false
        active: root._wpListWarmed || root.animState === "wallpapers"
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        opacity: root.animState === "wallpapers" ? 1 : 0
        visible: opacity > 0

        Behavior on opacity {
            enabled: root.screenState.launcher && !root.suppressResetAnim

            Anim {
                type: Anim.DefaultEffects
            }
        }

        sourceComponent: WallpaperList {
            objectName: "launcherWallpaperList"

            search: root.search
            screenState: root.screenState
            panels: root.panels
            content: root.content
            isCurrentView: root.screenState.launcher && root.animState === "wallpapers"
        }
    }

    Loader {
        id: wallpaperGrid

        asynchronous: false
        active: root._wpGridWarmed || root.animState === "wallpapersExpanded"
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.expandedWidth
        opacity: root.animState === "wallpapersExpanded" ? 1 : 0
        visible: opacity > 0

        Behavior on opacity {
            enabled: root.screenState.launcher && !root.suppressResetAnim

            Anim {
                type: Anim.DefaultEffects
            }
        }

        sourceComponent: WallpaperGrid {
            objectName: "launcherWallpaperGrid"

            search: root.search
            screenState: root.screenState
            maxAllowedHeight: root.maxExpandedWallpaperHeight
            isCurrentView: root.screenState.launcher && root.animState === "wallpapersExpanded"
        }
    }

    Row {
        id: empty

        readonly property bool suppressPinnedEmpty: root.useGrid && root.search.text.trim().length === 0 && appGrid.item?.categoryFilter === "pinned"

        opacity: !suppressPinnedEmpty && (root.currentList?.count ?? 1) === 0 ? 1 : 0
        scale: opacity > 0 ? 1 : 0.5

        spacing: Tokens.spacing.medium
        padding: Tokens.padding.large

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter

        MaterialIcon {
            text: root.showWallpapers ? "wallpaper_slideshow" : "manage_search"
            color: Colours.palette.m3onSurfaceVariant
            fontStyle: Tokens.font.icon.extraLarge

            anchors.verticalCenter: parent.verticalCenter
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter

            StyledText {
                text: root.showWallpapers ? Tr.tr("No wallpapers found") : Tr.tr("No results")
                color: Colours.palette.m3onSurfaceVariant
                font: Tokens.font.body.builders.large.weight(Font.Medium).build()
            }

            StyledText {
                text: root.showWallpapers && Wallpapers.mediaItems.length === 0 ? Tr.tr("Try putting some wallpapers in %1").arg(Paths.shortenHome(Paths.wallsdir)) : Tr.tr("Try searching for something else")
                color: Colours.palette.m3onSurfaceVariant
                font: Tokens.font.body.medium
            }
        }

        Behavior on opacity {
            enabled: root.screenState.launcher && !root.suppressResetAnim

            Anim {
                type: Anim.DefaultEffects
            }
        }

        Behavior on scale {
            Anim {}
        }
    }

    Behavior on implicitWidth {
        enabled: root.screenState.launcher && !root.suppressResetAnim

        Anim {
            type: Anim.FastSpatial
        }
    }

    Behavior on implicitHeight {
        enabled: root.screenState.launcher && !root.suppressResetAnim

        Anim {
            type: Anim.FastSpatial
        }
    }
}
