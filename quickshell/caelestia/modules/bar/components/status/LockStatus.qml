import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services

GridLayout {
    id: root

    required property color colour
    required property int parentSpacing
    property bool horizontal: false

    property real gap: Hypr.capsLock && Hypr.numLock ? parentSpacing : 0
    property real capsSize: Hypr.capsLock ? (horizontal ? capslockIcon.implicitWidth : capslockIcon.implicitHeight) : 0
    property real numSize: Hypr.numLock ? (horizontal ? numlockIcon.implicitWidth : numlockIcon.implicitHeight) : 0

    rows: horizontal ? 1 : -1
    columns: horizontal ? -1 : 1
    rowSpacing: horizontal ? 0 : Math.round(gap)
    columnSpacing: horizontal ? Math.round(gap) : 0

    Behavior on gap {
        Anim {
            type: Anim.SlowEffects
        }
    }

    Behavior on capsSize {
        Anim {
            type: Anim.SlowEffects
        }
    }

    Behavior on numSize {
        Anim {
            type: Anim.SlowEffects
        }
    }

    Item {
        implicitWidth: root.horizontal ? Math.round(root.capsSize) : capslockIcon.implicitWidth
        implicitHeight: root.horizontal ? capslockIcon.implicitHeight : Math.round(root.capsSize)

        MaterialIcon {
            id: capslockIcon

            anchors.centerIn: parent

            scale: Hypr.capsLock ? 1 : 0.5
            opacity: Hypr.capsLock ? 1 : 0

            text: "keyboard_capslock_badge"
            color: root.colour
            fill: 1
            grade: 25

            Behavior on opacity {
                Anim {
                    type: Anim.DefaultEffects
                }
            }

            Behavior on scale {
                Anim {}
            }
        }
    }

    Item {
        implicitWidth: root.horizontal ? Math.round(root.numSize) : numlockIcon.implicitWidth
        implicitHeight: root.horizontal ? numlockIcon.implicitHeight : Math.round(root.numSize)

        MaterialIcon {
            id: numlockIcon

            anchors.centerIn: parent

            scale: Hypr.numLock ? 1 : 0.5
            opacity: Hypr.numLock ? 1 : 0

            text: "looks_one"
            color: root.colour
            fill: 1
            grade: 25

            Behavior on opacity {
                Anim {
                    type: Anim.DefaultEffects
                }
            }

            Behavior on scale {
                Anim {}
            }
        }
    }
}
