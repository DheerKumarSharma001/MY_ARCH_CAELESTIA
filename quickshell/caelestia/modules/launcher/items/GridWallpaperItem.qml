import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services

Item {
    id: root

    required property var modelData
    required property ScreenState screenState
    required property int index

    readonly property bool isCurrent: GridView.isCurrentItem
    readonly property bool isApplied: modelData && (modelData.path === Wallpapers.activeMediaPath || modelData.path === Wallpapers.actualCurrent)
    readonly property string thumbSource: modelData?.thumbPath || (!modelData?.isVideo ? (modelData?.path ?? "") : "")

    width: GridView.view?.cellWidth ?? 248
    height: GridView.view?.cellHeight ?? 186

    StyledRect {
        id: card

        anchors.fill: parent
        anchors.margins: 5
        radius: Tokens.rounding.large
        color: root.isApplied || root.isCurrent || tileHover.hovered ? Colours.tPalette.m3surfaceContainerHigh : Colours.tPalette.m3surfaceContainerLow
        border.width: root.isApplied ? 2 : 1
        border.color: root.isApplied ? Colours.palette.m3primary : (root.isCurrent ? Qt.alpha(Colours.palette.m3onSurface, 0.28) : Qt.alpha(Colours.palette.m3outlineVariant, 0.28))

        Behavior on color {
            CAnim {}
        }

        Behavior on border.color {
            CAnim {}
        }

        HoverHandler {
            id: tileHover
        }

        StateLayer {
            radius: card.radius
            color: Colours.palette.m3onSurface
            onClicked: {
                const target = root.modelData.path;
                if (Colours.scheme === "dynamic" && target !== Wallpapers.actualCurrent)
                    Wallpapers.previewColourLock = true;
                Wallpapers.suppressNextPreviewStop = true;
                root.screenState.launcher = false;
                Qt.callLater(() => Wallpapers.applyMedia(target));
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 6
            spacing: 6

            StyledClippingRect {
                id: thumbWrap

                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Tokens.rounding.medium
                color: Colours.tPalette.m3surfaceContainer

                MaterialIcon {
                    anchors.centerIn: parent
                    text: root.modelData?.isVideo ? "movie" : "image"
                    color: Colours.tPalette.m3outline
                    fontStyle: Tokens.font.icon.extraLarge
                }

                Image {
                    anchors.fill: parent
                    visible: root.thumbSource.length > 0
                    source: root.thumbSource.length > 0 ? `file://${root.thumbSource}` : ""
                    asynchronous: true
                    cache: false
                    fillMode: Image.PreserveAspectCrop
                    smooth: !(root.GridView.view?.moving ?? false)
                    sourceSize: Qt.size(460, 290)
                }

                StyledRect {
                    visible: Boolean(root.modelData?.isAnimated) || tileHover.hovered || root.isCurrent
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.margins: 6
                    radius: Tokens.rounding.small
                    color: Qt.alpha("#000000", 0.65)
                    implicitWidth: fmtBadge.implicitWidth + 10
                    implicitHeight: fmtBadge.implicitHeight + 4

                    StyledText {
                        id: fmtBadge

                        anchors.centerIn: parent
                        text: root.modelData?.ext ?? ""
                        font: Tokens.font.label.small
                        color: "#ffffff"
                    }
                }

                StyledRect {
                    id: appliedChip

                    visible: root.isApplied
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.margins: 6
                    radius: Tokens.rounding.full
                    color: Colours.palette.m3primary
                    implicitWidth: 24
                    implicitHeight: 24

                    MaterialIcon {
                        anchors.centerIn: parent
                        text: "check"
                        color: Colours.palette.m3onPrimary
                        fontStyle: Tokens.font.icon.small
                        fill: 1
                    }
                }

                StyledRect {
                    id: trashChip

                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.margins: 6
                    anchors.rightMargin: root.isApplied ? 34 : 6
                    radius: Tokens.rounding.full
                    color: Qt.alpha("#000000", 0.65)
                    implicitWidth: 24
                    implicitHeight: 24
                    opacity: tileHover.hovered ? 0.95 : 0
                    visible: opacity > 0

                    Behavior on opacity {
                        Anim {
                            type: Anim.FastEffects
                        }
                    }

                    StateLayer {
                        radius: trashChip.radius
                        color: "#ffffff"
                        onClicked: Wallpapers.trashMedia(root.modelData.path)
                    }

                    MaterialIcon {
                        anchors.centerIn: parent
                        text: "delete_outline"
                        color: "#ffffff"
                        fontStyle: Tokens.font.icon.small
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 2
                Layout.rightMargin: 2
                spacing: 6

                StyledText {
                    Layout.fillWidth: true
                    text: root.modelData?.name ?? ""
                    font: Tokens.font.label.builders.medium.weight(root.isCurrent || root.isApplied ? Font.DemiBold : Font.Normal).build()
                    color: root.isApplied ? Colours.palette.m3primary : (root.isCurrent ? Colours.palette.m3onSurface : Colours.palette.m3onSurfaceVariant)
                    elide: Text.ElideRight
                }

                StyledText {
                    visible: text.length > 0
                    text: Wallpapers.folderKeyForRelPath(root.modelData?.relPath ?? "")
                    font: Tokens.font.label.small
                    color: Colours.palette.m3onSurfaceVariant
                    opacity: 0.7
                }
            }
        }
    }
}
