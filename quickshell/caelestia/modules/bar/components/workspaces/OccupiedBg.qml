pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Caelestia.Components
import Caelestia.Config
import qs.components
import qs.services

Item {
    id: root

    required property var workspaces
    required property int wsSpacing
    property bool horizontal: false

    readonly property color colour: Colours.layer(Colours.palette.m3surfaceContainerHighest, 2)
    property color colourAnimated: colour

    Behavior on colourAnimated {
        CAnim {}
    }

    // Item wrappers because `layer.enabled` clips the content, and the rects extend 1px outside the parent
    Item {
        anchors.fill: parent
        anchors.margins: -1

        opacity: root.colourAnimated.a
        layer.enabled: opacity < 1 // Forces opacity to apply to children as a single layer

        Item {
            anchors.fill: parent
            anchors.margins: 1

            AnimatedRepeater {
                model: ScriptModel {
                    values: root.workspaces
                }

                removeDuration: Tokens.anim.durations.expressiveDefaultEffects

                OccupiedRect {}
            }
        }
    }

    component OccupiedRect: StyledRect {
        required property int index
        required property Workspace modelData

        readonly property real crossSize: root.horizontal ? height : width
        property real leadRadius: ifAdjacent(0, -1, 0, crossSize / 2)
        property real trailRadius: ifAdjacent(root.workspaces.length - 1, 1, 0, crossSize / 2)
        property real leadPadding: ifAdjacent(0, -1, root.wsSpacing, 0)
        property real trailPadding: ifAdjacent(root.workspaces.length - 1, 1, root.wsSpacing, 0)

        function ifAdjacent(exclIdx: int, adj: int, yes: real, no: real): real {
            if (AnimatedRepeater.adding || AnimatedRepeater.removing || !modelData?.isOccupied || index === exclIdx)
                return no;
            return root.workspaces[index + adj]?.isOccupied ? yes : no;
        }

        x: root.horizontal ? (modelData ? modelData.x + -1 - leadPadding : 0) : -1
        y: root.horizontal ? -1 : (modelData ? modelData.y + -1 - leadPadding : 0)
        width: root.horizontal
            ? (modelData ? Math.max(0, modelData.width + 2 + leadPadding + trailPadding) : 0)
            : (parent ? parent.width + 2 : 0)
        height: root.horizontal
            ? (parent ? parent.height + 2 : 0)
            : (modelData ? Math.max(0, modelData.LazyListView.visibleHeight + 2 + leadPadding + trailPadding) : 0)
        implicitWidth: width
        implicitHeight: height

        color: Qt.alpha(root.colour, 1)
        topLeftRadius: leadRadius
        topRightRadius: root.horizontal ? trailRadius : leadRadius
        bottomLeftRadius: root.horizontal ? leadRadius : trailRadius
        bottomRightRadius: trailRadius

        opacity: modelData?.isOccupied ? 1 : 0

        Behavior on leadRadius {
            Anim {
                type: Anim.DefaultEffects
            }
        }

        Behavior on trailRadius {
            Anim {
                type: Anim.DefaultEffects
            }
        }

        Behavior on leadPadding {
            Anim {
                type: Anim.DefaultEffects
            }
        }

        Behavior on trailPadding {
            Anim {
                type: Anim.DefaultEffects
            }
        }

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }
    }
}
