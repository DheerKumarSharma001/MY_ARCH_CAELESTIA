import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services
import qs.utils
import qs.modules.launcher.services

Item {
    id: root

    required property DesktopEntry modelData
    required property ScreenState screenState
    required property int index

    readonly property bool isFavourite: modelData ? Strings.testRegexList(GlobalConfig.launcher.favouriteApps, modelData.id) : false
    readonly property bool isCurrent: GridView.isCurrentItem

    function toggleFavourite(): void {
        if (!modelData?.id)
            return;
        const apps = GlobalConfig.launcher.favouriteApps;
        GlobalConfig.launcher.favouriteApps = isFavourite ? apps.filter(a => a !== modelData.id) : [...apps, modelData.id];
    }

    width: GridView.view?.cellWidth ?? 276
    height: GridView.view?.cellHeight ?? 62

    Item {
        id: card

        anchors.fill: parent
        anchors.margins: 2

        HoverHandler {
            id: tileHover
        }

        StateLayer {
            radius: Tokens.rounding.large
            color: Colours.palette.m3onSurface
            onClicked: {
                Apps.launch(root.modelData);
                root.screenState.launcher = false;
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Tokens.padding.medium
            anchors.rightMargin: Tokens.padding.small
            spacing: Tokens.spacing.medium

            IconImage {
                Layout.alignment: Qt.AlignVCenter
                asynchronous: true
                source: Quickshell.iconPath(root.modelData?.icon, "image-missing")
                implicitSize: 36
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 0

                StyledText {
                    Layout.fillWidth: true
                    text: root.modelData?.name ?? ""
                    font: Tokens.font.body.medium
                    color: Colours.palette.m3onSurface
                    elide: Text.ElideRight
                }

                StyledText {
                    Layout.fillWidth: true
                    text: (root.modelData?.genericName || root.modelData?.comment || "Application")
                    font: Tokens.font.body.small
                    color: Colours.palette.m3outline
                    elide: Text.ElideRight
                }
            }

            IconButton {
                id: pinBtn

                Layout.alignment: Qt.AlignVCenter
                icon: "keep"
                type: IconButton.Text
                isToggle: true
                checked: root.isFavourite
                radius: Tokens.rounding.full
                radiusMorph: false
                padding: Tokens.padding.extraSmall
                font: Tokens.font.icon.builders.small.scale(0.9).build()
                activeColour: "transparent"
                inactiveColour: "transparent"
                activeOnColour: Colours.palette.m3primary
                inactiveOnColour: Colours.palette.m3onSurfaceVariant
                opacity: root.isFavourite ? 0.85 : (tileHover.hovered ? 0.65 : 0)
                visible: opacity > 0
                onClicked: root.toggleFavourite()

                Behavior on opacity {
                    Anim {
                        type: Anim.FastEffects
                    }
                }
            }
        }
    }
}
