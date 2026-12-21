import QtQuick
import Quickshell
import Caelestia.Config
import qs.components
import qs.components.effects
import qs.services

Item {
    id: root

    required property var modelData
    required property ScreenState screenState

    readonly property string thumbSource: modelData?.thumbPath || (!modelData?.isVideo ? (modelData?.path ?? "") : "")

    scale: 0.5
    opacity: 0
    z: PathView.z ?? 0 // qmllint disable missing-property

    Component.onCompleted: {
        scale = Qt.binding(() => PathView.isCurrentItem ? 1 : PathView.onPath ? 0.8 : 0);
        opacity = Qt.binding(() => PathView.onPath ? 1 : 0);
    }

    implicitWidth: image.width + Tokens.padding.medium * 2
    implicitHeight: image.height + label.height + Tokens.spacing.extraSmall + Tokens.padding.large + Tokens.padding.medium

    StateLayer {
        radius: Tokens.rounding.large
        onClicked: {
            Wallpapers.suppressNextPreviewStop = true;
            Wallpapers.applyMedia(root.modelData.path);
            root.screenState.launcher = false;
        }
    }

    Elevation {
        anchors.fill: image
        radius: image.radius
        opacity: root.PathView.isCurrentItem ? 1 : 0
        level: 4

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }
    }

    StyledClippingRect {
        id: image

        anchors.horizontalCenter: parent.horizontalCenter
        y: Tokens.padding.large
        color: Colours.tPalette.m3surfaceContainer
        radius: Tokens.rounding.large

        implicitWidth: Tokens.sizes.launcher.wallpaperWidth
        implicitHeight: implicitWidth / 16 * 9

        MaterialIcon {
            anchors.centerIn: parent
            text: root.modelData?.isVideo ? "movie" : "image"
            color: Colours.tPalette.m3outline
            fontStyle: Tokens.font.icon.builders.extraLarge.scale(2).weight(Font.DemiBold).build()
        }

        Image {
            anchors.fill: parent
            visible: root.thumbSource.length > 0
            source: root.thumbSource.length > 0 ? `file://${root.thumbSource}` : ""
            asynchronous: true
            cache: true
            fillMode: Image.PreserveAspectCrop
            smooth: !root.PathView.view.moving
            sourceSize: Qt.size(440, 276)
        }

        StyledRect {
            visible: Boolean(root.modelData?.isAnimated)
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: Tokens.spacing.small
            radius: Tokens.rounding.small
            color: Qt.alpha("#000000", 0.62)
            implicitWidth: badgeTxt.implicitWidth + Tokens.padding.small * 2
            implicitHeight: badgeTxt.implicitHeight + 4

            StyledText {
                id: badgeTxt

                anchors.centerIn: parent
                text: root.modelData?.ext ?? ""
                font: Tokens.font.label.small
                color: "#ffffff"
            }
        }
    }

    StyledText {
        id: label

        anchors.top: image.bottom
        anchors.topMargin: Tokens.spacing.extraSmall
        anchors.horizontalCenter: parent.horizontalCenter

        width: image.width - Tokens.padding.medium * 2
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        renderType: Text.QtRendering
        text: root.modelData?.relPath ?? ""
        font: Tokens.font.label.medium
    }

    Behavior on scale {
        Anim {}
    }

    Behavior on opacity {
        Anim {
            type: Anim.DefaultEffects
        }
    }
}
