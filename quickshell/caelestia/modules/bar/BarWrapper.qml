pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Caelestia.Config
import qs.components
import qs.services
import qs.utils
import qs.modules.bar.popouts as BarPopouts

Item {
    id: root

    required property ShellScreen screen
    required property ScreenState screenState
    required property BarPopouts.Wrapper popouts
    required property bool fullscreen

    readonly property string position: BarPrefs.position
    readonly property bool isHorizontal: BarPrefs.isHorizontal
    readonly property bool disabled: Strings.testRegexList(Config.bar.excludedScreens, screen.name)

    readonly property int padding: BarPrefs.barPadding
    readonly property int contentSize: BarPrefs.totalSize
    readonly property int contentWidth: contentSize
    readonly property int clampedWidth: Math.max(Config.border.minThickness, implicitWidth)
    readonly property int clampedHeight: Math.max(Config.border.minThickness, implicitHeight)
    readonly property int exclusiveZone: !disabled && (Config.bar.persistent || screenState.bar) ? contentSize : Config.border.thickness
    readonly property bool shouldBeVisible: !fullscreen && !disabled && (Config.bar.persistent || screenState.bar || isHovered)
    property real barSize: fullscreen ? 0 : Config.border.thickness
    property bool isHovered

    function closeTray(): void {
        (content.item as Bar)?.closeTray();
    }

    function checkPopout(x: real, y: real): void {
        (content.item as Bar)?.checkPopout(x, y);
    }

    function handleWheel(x: real, y: real, angleDelta: point): void {
        (content.item as Bar)?.handleWheel(x, y, angleDelta);
    }

    x: position === "right" ? ((parent?.width ?? screen.width) - width) : 0
    y: position === "bottom" ? ((parent?.height ?? screen.height) - height) : 0
    width: isHorizontal ? (parent?.width ?? screen.width) : barSize
    height: isHorizontal ? barSize : (parent?.height ?? screen.height)
    implicitWidth: width
    implicitHeight: height

    clip: true
    visible: !fullscreen && !disabled && (shouldBeVisible || (isHorizontal ? height : width) > Config.border.thickness)

    states: State {
        name: "visible"
        when: root.shouldBeVisible

        PropertyChanges {
            root.barSize: root.contentSize
        }
    }

    transitions: [
        Transition {
            from: ""
            to: "visible"

            Anim {
                target: root
                property: "barSize"
            }
        },
        Transition {
            from: "visible"
            to: ""

            Anim {
                target: root
                property: "barSize"
                type: Anim.Emphasized
            }
        }
    ]

    Loader {
        id: content

        x: root.position === "left" ? (root.width - width) : 0
        y: root.position === "top" ? (root.height - height) : 0
        width: root.isHorizontal ? root.width : root.contentSize
        height: root.isHorizontal ? root.contentSize : root.height

        active: root.shouldBeVisible

        sourceComponent: Bar {
            width: root.isHorizontal ? root.width : root.contentSize
            height: root.isHorizontal ? root.contentSize : root.height
            horizontal: root.isHorizontal
            screen: root.screen
            screenState: root.screenState
            popouts: root.popouts // qmllint disable incompatible-type
            fullscreen: root.fullscreen
        }
    }
}
