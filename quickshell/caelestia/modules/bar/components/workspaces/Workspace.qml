pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import M3Shapes
import Caelestia.Components
import Caelestia.Config
import qs.components
import qs.services
import qs.utils

Item {
    id: root

    required property int modelData
    required property int index
    required property int activeWsId
    required property int ws
    required property HyprlandMonitor monitor

    required property int displayType
    required property bool showWindows
    required property var iconRules
    property bool horizontal: false
    property string activeLabel
    property string occupiedLabel
    property string label

    readonly property list<HyprlandToplevel> toplevels: Hypr.toplevelsForWs(ws, GlobalConfig.bar.workspaces.ignoredTags)
    readonly property bool isOccupied: toplevels.length > 0
    readonly property bool hasWindows: isOccupied && showWindows && Config.bar.workspaces.maxWindowIcons > 0
    readonly property bool focused: activeWsId === ws
    readonly property list<int> focusedShapeList: [MaterialShape.Slanted, MaterialShape.Oval, MaterialShape.Pill, MaterialShape.Triangle, MaterialShape.Arrow, MaterialShape.Diamond, MaterialShape.Pentagon, MaterialShape.Gem, MaterialShape.VerySunny, MaterialShape.Sunny, MaterialShape.Cookie4Sided, MaterialShape.Cookie6Sided, MaterialShape.Cookie7Sided, MaterialShape.Cookie9Sided, MaterialShape.Cookie12Sided, MaterialShape.Clover4Leaf, MaterialShape.SoftBurst, MaterialShape.Ghostish]

    property color offMonitorColour: Colours.palette.m3outlineVariant
    readonly property bool onOtherMonitor: {
        if (Config.bar.workspaces.perMonitor)
            return false;
        const mon = Hypr.workspaces.values.find(w => w.id === ws)?.monitor;
        return mon && mon !== monitor;
    }
    readonly property color fgColour: {
        if (onOtherMonitor)
            return offMonitorColour;
        if (focused || isOccupied || Config.bar.workspaces.occupiedBg)
            return Colours.palette.m3onSurface;
        return Colours.layer(Colours.palette.m3outlineVariant, 2);
    }

    function updateShape(): void {
        const shape = indicator.item as MaterialShape;
        if (!shape)
            return;

        if (focused)
            shape.shape = focusedShapeList[Math.floor(Math.random() * focusedShapeList.length)];
        else
            shape.shape = Qt.binding(() => isOccupied ? MaterialShape.Square : MaterialShape.Circle);
    }

    readonly property int innerMargin: Math.max(2, Math.round(BarPrefs.barSize * 0.1))
    readonly property int indicatorSize: Math.max(14, BarPrefs.barSize - innerMargin * 2)
    readonly property int winMargin: Math.max(4, Math.round(BarPrefs.barSize * 0.18))

    anchors.horizontalCenter: !horizontal && parent ? parent.horizontalCenter : undefined
    anchors.verticalCenter: horizontal && parent ? parent.verticalCenter : undefined
    implicitWidth: horizontal ? (layout.implicitWidth + (hasWindows ? winMargin : 0)) : indicatorSize
    implicitHeight: horizontal ? indicatorSize : LazyListView.visibleHeight
    LazyListView.preferredHeight: LazyListView.removing ? 0 : layout.implicitHeight + (hasWindows ? Tokens.padding.extraSmall : 0)
    LazyListView.visibleHeight: LazyListView.preferredHeight

    opacity: !horizontal && (LazyListView.removing || LazyListView.adding) ? 0 : 1

    onFocusedChanged: updateShape()
    Component.onCompleted: updateShape()

    Behavior on LazyListView.visibleHeight {
        enabled: !root.horizontal

        Anim {}
    }

    Behavior on implicitWidth {
        enabled: root.horizontal

        Anim {}
    }

    Behavior on y {
        enabled: !root.horizontal && root.LazyListView.ready

        Anim {}
    }

    Behavior on x {
        enabled: root.horizontal

        Anim {}
    }

    Behavior on opacity {
        Anim {
            type: Anim.DefaultEffects
        }
    }

    Component {
        id: shapeComponent

        MaterialShape {
            implicitSize: Math.max(12, root.indicatorSize - 2)

            color: root.fgColour
            scale: root.focused ? 2 / 3 : root.isOccupied ? 1 / 3 : 1 / 4

            animationEasing: Tokens.anim.expressiveDefaultSpatial
            animationDuration: Tokens.anim.durations.expressiveDefaultSpatial * Tokens.anim.durations.scale

            Behavior on color {
                CAnim {}
            }

            Behavior on scale {
                Anim {}
            }
        }
    }

    Component {
        id: textComponent

        StyledText {
            animate: true
            text: {
                if (root.focused) {
                    const label = root.activeLabel;
                    if (label)
                        return label;
                }

                if (root.focused || root.isOccupied) {
                    const label = root.occupiedLabel;
                    if (label)
                        return label;
                }

                const label = root.label;
                if (label)
                    return label;

                const ws = Hypr.workspaces.values.find(w => w.id === root.ws);
                const wsName = !ws || ws.name == root.ws ? root.ws : Hypr.trimWsName(ws.name)[0];

                const capitalisation = Config.bar.workspaces.capitalisation;
                if (capitalisation === BarWorkspaceCapitalisation.Upper)
                    return String(wsName).toUpperCase();
                else if (capitalisation === BarWorkspaceCapitalisation.Lower)
                    return String(wsName).toLowerCase();
                return wsName;
            }
            color: root.fgColour
            verticalAlignment: Qt.AlignVCenter
            horizontalAlignment: Qt.AlignHCenter
            font.family: Tokens.font.workspaces
        }
    }

    Component {
        id: iconComponent

        MaterialIcon {
            fill: root.focused || root.isOccupied ? 1 : 0
            grade: 25
            text: iconCacher.icon
            color: root.fgColour
            verticalAlignment: Qt.AlignVCenter
            horizontalAlignment: Text.AlignHCenter

            WsIconCacher {
                id: iconCacher
            }
        }
    }

    Component {
        id: iconLoaderComponent

        Loader {
            sourceComponent: loaderIconCacher.icon ? iconComponent : textComponent

            WsIconCacher {
                id: loaderIconCacher
            }
        }
    }

    GridLayout {
        id: layout

        anchors.fill: parent
        rows: root.horizontal ? 1 : -1
        columns: root.horizontal ? -1 : 1
        rowSpacing: 0
        columnSpacing: 0

        Loader {
            id: indicator

            Layout.alignment: root.horizontal ? (Qt.AlignVCenter | Qt.AlignLeft) : (Qt.AlignHCenter | Qt.AlignTop)
            Layout.preferredWidth: root.horizontal ? root.indicatorSize : -1
            Layout.preferredHeight: root.horizontal ? -1 : root.indicatorSize
            sourceComponent: {
                if (root.displayType === BarWorkspaceDisplay.Icons)
                    return root.isOccupied ? iconLoaderComponent : shapeComponent;
                if (root.displayType === BarWorkspaceDisplay.Text)
                    return textComponent;
                return shapeComponent;
            }

            onItemChanged: root.updateShape()
        }

        Loader {
            id: windows

            asynchronous: true

            Layout.fillWidth: !root.horizontal
            Layout.fillHeight: root.horizontal
            Layout.topMargin: root.horizontal ? 0 : -Tokens.spacing.extraSmall / 2
            Layout.leftMargin: root.horizontal ? -Tokens.spacing.extraSmall / 2 : 0
            Layout.preferredWidth: root.horizontal ? (root.hasWindows && item ? item.implicitWidth : 0) : -1
            Layout.preferredHeight: !root.horizontal ? (root.hasWindows && item ? (item as LazyListView).layoutHeight : 0) : -1

            visible: active
            active: !root.horizontal && root.showWindows && Config.bar.workspaces.maxWindowIcons > 0

            sourceComponent: LazyListView {
                spacing: 0
                implicitHeight: contentHeight
                cullDelegates: false
                removeDuration: Tokens.anim.durations.expressiveDefaultEffects

                model: ScriptModel {
                    values: {
                        const list = root.toplevels;
                        const maxIcons = root.Config.bar.workspaces.maxWindowIcons;
                        return maxIcons > 0 ? list.slice(0, maxIcons) : list;
                    }
                }

                delegate: MaterialIcon {
                    id: win

                    required property var modelData
                    required property int index // Needed, LazyListView will fail to set it if it doesn't exist

                    grade: 0
                    horizontalAlignment: Text.AlignHCenter
                    fontStyle: Tokens.font.icon.builders.small.scale(Math.max(0.75, Math.min(1.15, BarPrefs.barSize / 34.0))).build()
                    text: Icons.getAppCategoryIcon(modelData.lastIpcObject.class, "terminal")
                    color: root.onOtherMonitor ? root.offMonitorColour : Colours.palette.m3onSurfaceVariant

                    opacity: LazyListView.adding || LazyListView.removing ? 0 : 1

                    Behavior on opacity {
                        Anim {
                            type: Anim.DefaultEffects
                        }
                    }

                    Behavior on y {
                        Anim {}
                    }
                }
            }
        }

        Loader {
            id: windowsH

            asynchronous: true

            Layout.fillHeight: true
            Layout.leftMargin: -Tokens.spacing.extraSmall / 2
            Layout.preferredWidth: root.hasWindows && item ? item.implicitWidth : 0

            visible: active
            active: root.horizontal && root.showWindows && Config.bar.workspaces.maxWindowIcons > 0

            sourceComponent: Row {
                spacing: 2

                Repeater {
                    model: ScriptModel {
                        values: {
                            const list = root.toplevels;
                            const maxIcons = root.Config.bar.workspaces.maxWindowIcons;
                            return maxIcons > 0 ? list.slice(0, maxIcons) : list;
                        }
                    }

                    delegate: MaterialIcon {
                        required property var modelData

                        anchors.verticalCenter: parent?.verticalCenter
                        grade: 0
                        verticalAlignment: Text.AlignVCenter
                        fontStyle: Tokens.font.icon.builders.small.scale(Math.max(0.75, Math.min(1.15, BarPrefs.barSize / 34.0))).build()
                        text: Icons.getAppCategoryIcon(modelData.lastIpcObject.class, "terminal")
                        color: root.onOtherMonitor ? root.offMonitorColour : Colours.palette.m3onSurfaceVariant
                    }
                }
            }
        }
    }

    component WsIconCacher: QtObject {
        id: cacher

        property string name
        readonly property string icon: Icons.matchIconRuleList(Hypr.trimWsName(name), root.iconRules)
        readonly property HyprlandWorkspace wsObj: Hypr.workspaces.values.find(w => w.id === root.ws) ?? null

        readonly property Connections conn: Connections {
            function onNameChanged(): void {
                cacher.updateName();
            }

            target: cacher.wsObj
        }

        function updateName(): void {
            name = wsObj ? wsObj.name : String(root.ws);
        }

        onWsObjChanged: updateName()
        Component.onCompleted: updateName()

        readonly property Connections wsIdConn: Connections {
            function onWsChanged(): void {
                cacher.updateName();
            }

            target: root
        }
    }
}
