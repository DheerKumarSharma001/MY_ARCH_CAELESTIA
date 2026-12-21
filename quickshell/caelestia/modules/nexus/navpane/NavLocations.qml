pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.containers
import qs.services
import qs.modules.nexus

VerticalFadeFlickable {
    id: root

    required property NexusState nState

    readonly property string normalizedQuery: nState.searchQuery.trim().toLowerCase()
    readonly property bool isSearching: normalizedQuery.length > 0
    readonly property var searchResults: {
        if (!isSearching)
            return [];
        const terms = normalizedQuery.split(/\s+/).filter(t => t.length > 0);
        return PageRegistry.searchEntries.filter(entry => {
            const hay = `${entry.label} ${entry.description} ${entry.keywords ?? ""}`.toLowerCase();
            return terms.every(t => hay.includes(t));
        });
    }
    readonly property var topMatch: searchResults.length > 0 ? searchResults[0] : null
    readonly property var activeListModel: isSearching ? searchResults : PageRegistry.pages

    topMargin: Tokens.padding.large
    bottomMargin: Tokens.padding.large
    contentHeight: content.implicitHeight

    TapHandler {
        onTapped: root.focus = true
    }

    ColumnLayout {
        id: content

        anchors.left: parent.left
        anchors.right: parent.right
        spacing: Tokens.spacing.extraSmall

        Repeater {
            id: list

            model: root.activeListModel

            StyledRect {
                id: item

                required property var modelData
                required property int index

                readonly property int targetPageIdx: root.isSearching ? (modelData.pageIdx ?? 0) : index
                readonly property int targetSubPageIdx: root.isSearching ? (modelData.subPageIdx ?? -1) : -1
                readonly property bool isCurrentPage: {
                    if (targetPageIdx !== root.nState.currentPageIdx)
                        return false;
                    if (!root.isSearching)
                        return true;
                    const stack = root.nState.subPageIdxStack;
                    const activeSub = stack.length > 0 ? stack[stack.length - 1] : -1;
                    return targetSubPageIdx === activeSub;
                }
                readonly property bool isCategoryStart: root.isSearching ? index === 0 : (index === 0 || PageRegistry.pages[index - 1].category !== modelData.category)
                readonly property bool isCategoryEnd: root.isSearching ? index === list.model.length - 1 : (index === list.model.length - 1 || PageRegistry.pages[index + 1].category !== modelData.category)

                Layout.fillWidth: true
                Layout.topMargin: !root.isSearching && index !== 0 && isCategoryStart ? Tokens.spacing.medium : 0
                implicitHeight: {
                    const h = layout.implicitHeight + layout.anchors.margins * 2;
                    return h % 2 === 0 ? h : h + 1;
                }

                color: isCurrentPage ? Colours.palette.m3secondaryContainer : Colours.layer(Colours.palette.m3surfaceContainerHigh, 2)

                topLeftRadius: stateLayer.pressed ? Tokens.rounding.medium : isCurrentPage ? Tokens.rounding.extraLargeIncreased : isCategoryStart ? Tokens.rounding.extraLarge : Tokens.rounding.extraSmall
                topRightRadius: stateLayer.pressed ? Tokens.rounding.medium : isCurrentPage ? Tokens.rounding.extraLargeIncreased : isCategoryStart ? Tokens.rounding.extraLarge : Tokens.rounding.extraSmall
                bottomLeftRadius: stateLayer.pressed ? Tokens.rounding.medium : isCurrentPage ? Tokens.rounding.extraLargeIncreased : isCategoryEnd ? Tokens.rounding.extraLarge : Tokens.rounding.extraSmall
                bottomRightRadius: stateLayer.pressed ? Tokens.rounding.medium : isCurrentPage ? Tokens.rounding.extraLargeIncreased : isCategoryEnd ? Tokens.rounding.extraLarge : Tokens.rounding.extraSmall

                RadiusBehavior on topLeftRadius {}
                RadiusBehavior on topRightRadius {}
                RadiusBehavior on bottomLeftRadius {}
                RadiusBehavior on bottomRightRadius {}

                StateLayer {
                    id: stateLayer

                    anchors.fill: parent
                    topLeftRadius: parent.topLeftRadius
                    topRightRadius: parent.topRightRadius
                    bottomLeftRadius: parent.bottomLeftRadius
                    bottomRightRadius: parent.bottomRightRadius

                    onClicked: root.nState.navigateTo(item.targetPageIdx, item.targetSubPageIdx)
                }

                RowLayout {
                    id: layout

                    anchors.fill: parent
                    anchors.margins: Tokens.padding.large
                    spacing: Tokens.spacing.medium

                    StyledRect {
                        Layout.fillHeight: true
                        Layout.topMargin: -1
                        Layout.bottomMargin: -1
                        implicitWidth: height

                        radius: Tokens.rounding.full
                        color: item.isCurrentPage ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                        MaterialIcon {
                            anchors.centerIn: parent
                            anchors.verticalCenterOffset: 1

                            text: item.modelData.icon
                            color: item.isCurrentPage ? Colours.palette.m3onPrimary : Colours.palette.m3onSecondaryContainer
                            fontStyle: Tokens.font.icon.builders.medium.weight(Font.Medium).build()
                            grade: 25
                            fill: item.modelData.noFill ? 0 : 1
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        StyledText {
                            Layout.fillWidth: true
                            text: item.modelData.label
                            font: Tokens.font.body.medium
                            elide: Text.ElideRight
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: item.modelData.description
                            color: Colours.palette.m3onSurfaceVariant
                            font: Tokens.font.label.small
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.padding.extraLarge
            visible: root.isSearching && root.searchResults.length === 0
            spacing: Tokens.spacing.small

            MaterialIcon {
                Layout.alignment: Qt.AlignHCenter
                text: "search_off"
                color: Colours.palette.m3outlineVariant
                fontStyle: Tokens.font.icon.extraLarge
            }

            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: Tr.tr("No matching settings")
                font: Tokens.font.title.medium
                color: Colours.palette.m3onSurfaceVariant
            }
        }
    }

    component RadiusBehavior: Behavior {
        Anim {
            type: Anim.DefaultEffects
        }
    }
}
