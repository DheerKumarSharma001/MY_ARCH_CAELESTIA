import QtQuick
import QtQuick.Layouts
import Caelestia
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.effects
import qs.services
import qs.utils

StyledRect {
    id: root

    required property Toast modelData
    property bool hovered: false
    readonly property bool isScreenshotToast: modelData.icon === "screenshot_monitor" || modelData.title === Tr.tr("Screenshot")
    readonly property bool hasOverflow: compactTitle.truncated || compactBody.truncated

    readonly property int padV: Tokens.padding.small + Math.round(Tokens.padding.large / 2)
    readonly property real compactHeight: Math.max(iconBox.implicitHeight, compactCol.implicitHeight) + padV * 2
    readonly property real expandedHeight: Math.max(iconBox.implicitHeight, expandedCol.implicitHeight) + padV * 2

    readonly property color fgColor: {
        if (root.modelData.type === Toast.Success)
            return Colours.palette.m3onSuccessContainer;
        if (root.modelData.type === Toast.Warning)
            return Colours.palette.m3onSecondary;
        if (root.modelData.type === Toast.Error)
            return Colours.palette.m3onErrorContainer;
        return Colours.palette.m3onSurface;
    }

    anchors.left: parent.left
    anchors.right: parent.right
    implicitHeight: root.hovered ? expandedHeight : compactHeight

    radius: Tokens.rounding.large
    color: {
        if (root.modelData.type === Toast.Success)
            return Colours.palette.m3successContainer;
        if (root.modelData.type === Toast.Warning)
            return Colours.palette.m3secondary;
        if (root.modelData.type === Toast.Error)
            return Colours.palette.m3errorContainer;
        return root.hovered ? Colours.palette.m3surfaceContainerHigh : Colours.palette.m3surface;
    }

    border.width: 1
    border.color: {
        let colour = Colours.palette.m3outlineVariant;
        if (root.modelData.type === Toast.Success)
            colour = Colours.palette.m3success;
        if (root.modelData.type === Toast.Warning)
            colour = Colours.palette.m3secondaryContainer;
        if (root.modelData.type === Toast.Error)
            colour = Colours.palette.m3error;
        return Qt.alpha(colour, root.hovered ? 0.45 : 0.3);
    }

    Elevation {
        anchors.fill: parent
        radius: parent.radius
        opacity: parent.opacity
        z: -1
        level: root.hovered ? 4 : 3
    }

    StyledClippingRect {
        anchors.fill: parent
        anchors.margins: root.border.width
        radius: Math.max(4, root.radius - root.border.width)
        color: "transparent"

        StyledRect {
            id: iconBox

            anchors.left: parent.left
            anchors.top: parent.top
            anchors.leftMargin: Tokens.padding.medium - root.border.width
            anchors.topMargin: root.padV - root.border.width

            radius: Tokens.rounding.large
            color: {
                if (root.modelData.type === Toast.Success)
                    return Colours.palette.m3success;
                if (root.modelData.type === Toast.Warning)
                    return Colours.palette.m3secondaryContainer;
                if (root.modelData.type === Toast.Error)
                    return Colours.palette.m3error;
                return Colours.palette.m3surfaceContainerHigh;
            }

            implicitWidth: implicitHeight
            implicitHeight: icon.implicitHeight + Tokens.padding.large

            MaterialIcon {
                id: icon

                anchors.centerIn: parent
                visible: !(root.isScreenshotToast && thumbPreview.status === Image.Ready)
                text: root.modelData.icon
                color: {
                    if (root.modelData.type === Toast.Success)
                        return Colours.palette.m3onSuccess;
                    if (root.modelData.type === Toast.Warning)
                        return Colours.palette.m3onSecondaryContainer;
                    if (root.modelData.type === Toast.Error)
                        return Colours.palette.m3onError;
                    return Colours.palette.m3onSurfaceVariant;
                }
                fontStyle: Tokens.font.icon.builders.large.scale(1.2).build()
            }

            StyledClippingRect {
                anchors.fill: parent
                radius: iconBox.radius
                color: "transparent"
                visible: root.isScreenshotToast && thumbPreview.status === Image.Ready

                Image {
                    id: thumbPreview

                    anchors.fill: parent
                    source: root.isScreenshotToast ? `file://${Paths.state}/last-screenshot.png` : ""
                    asynchronous: true
                    cache: false
                    fillMode: Image.PreserveAspectCrop
                    sourceSize: Qt.size(96, 96)
                }
            }
        }

        Item {
            id: textArea

            anchors.left: iconBox.right
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.leftMargin: Tokens.spacing.medium
            anchors.rightMargin: Tokens.padding.medium - root.border.width
            anchors.topMargin: root.padV - root.border.width

            MaterialIcon {
                id: actionHint

                anchors.top: parent.top
                anchors.right: parent.right
                anchors.topMargin: 2
                visible: root.hovered || root.hasOverflow
                text: root.hovered ? (root.isScreenshotToast ? "edit" : "close") : "more_horiz"
                fontStyle: Tokens.font.icon.small
                opacity: root.hovered ? 0.72 : 0.45
                color: root.fgColor

                Behavior on opacity {
                    Anim {
                        type: Anim.FastEffects
                    }
                }
            }

            // Compact 1-line summary (shown at rest)
            Column {
                id: compactCol

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                spacing: 2
                opacity: root.hovered ? 0 : 1

                StyledText {
                    id: compactTitle

                    width: parent.width - (actionHint.visible ? actionHint.implicitWidth + Tokens.spacing.small : 0)
                    text: Tr.trMarked(root.modelData.title)
                    color: root.fgColor
                    font: Tokens.font.title.small
                    wrapMode: Text.NoWrap
                    maximumLineCount: 1
                    elide: Text.ElideRight
                }

                StyledText {
                    id: compactBody

                    width: parent.width
                    textFormat: Text.StyledText
                    text: Tr.trMarked(root.modelData.message)
                    color: root.fgColor
                    opacity: 0.8
                    wrapMode: Text.NoWrap
                    maximumLineCount: 1
                    elide: Text.ElideRight
                }

                Behavior on opacity {
                    Anim {
                        type: Anim.FastEffects
                    }
                }
            }

            // Full wrapped text (dynamically unclipped and revealed on hover)
            Column {
                id: expandedCol

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                spacing: 2
                opacity: root.hovered ? 1 : 0

                transform: Translate {
                    y: root.hovered ? 0 : -4

                    Behavior on y {
                        Anim {
                            type: Anim.DefaultSpatial
                        }
                    }
                }

                StyledText {
                    width: parent.width - actionHint.implicitWidth - Tokens.spacing.small
                    text: Tr.trMarked(root.modelData.title)
                    color: root.fgColor
                    font: Tokens.font.title.small
                    wrapMode: Text.Wrap
                    maximumLineCount: 6
                    elide: Text.ElideNone
                }

                StyledText {
                    width: parent.width
                    textFormat: Text.StyledText
                    text: Tr.trMarked(root.modelData.message)
                    color: root.fgColor
                    opacity: 0.92
                    wrapMode: Text.Wrap
                    maximumLineCount: 16
                    elide: Text.ElideNone
                }

                Behavior on opacity {
                    Anim {
                        type: Anim.FastEffects
                    }
                }
            }
        }
    }

    Behavior on implicitHeight {
        Anim {
            type: Anim.DefaultSpatial
        }
    }

    Behavior on color {
        CAnim {}
    }

    Behavior on border.color {
        CAnim {}
    }
}
