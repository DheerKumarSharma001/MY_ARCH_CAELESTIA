pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Caelestia
import qs.components
import qs.modules.bar as Bar
import qs.modules.bar.popouts // Need to import this module so the Wrapper type is the same as others

Item {
    id: root

    required property ShellScreen screen
    required property real borderThickness
    required property Bar.BarWrapper bar

    readonly property alias content: content
    readonly property string barPos: bar.position
    readonly property bool isHorizontal: bar.isHorizontal
    readonly property real panelInsetX: barPos === "left" ? bar.implicitWidth : borderThickness
    readonly property real panelInsetY: barPos === "top" ? bar.implicitHeight : borderThickness

    property real offsetScale: content.isDetached || content.hasCurrent ? 0 : 1

    visible: width > 0 && height > 0
    clip: true

    implicitWidth: content.isDetached || isHorizontal ? content.implicitWidth : content.implicitWidth * (1 - offsetScale)
    implicitHeight: content.isDetached || !isHorizontal ? content.implicitHeight : content.implicitHeight * (1 - offsetScale)

    x: {
        if (content.isDetached)
            return (parent.width - content.nonAnimWidth) / 2;
        if (barPos === "right")
            return parent.width - implicitWidth;
        if (isHorizontal) {
            const off = content.currentCenter - panelInsetX - content.nonAnimWidth / 2;
            const maxOff = Math.max(0, parent.width - content.nonAnimWidth);
            return CUtils.clamp(off, 0, maxOff);
        }
        return 0;
    }

    y: {
        if (content.isDetached)
            return (parent.height - content.nonAnimHeight) / 2;
        if (barPos === "bottom")
            return parent.height - implicitHeight;
        if (!isHorizontal) {
            const off = content.currentCenter - panelInsetY - content.nonAnimHeight / 2;
            const maxOff = Math.max(0, parent.height - content.nonAnimHeight);
            return CUtils.clamp(off, 0, maxOff);
        }
        return 0;
    }

    Behavior on offsetScale {
        Anim {}
    }

    Behavior on x {
        enabled: root.isHorizontal || root.content.isDetached || root.barPos === "right"

        Anim {
            duration: content.animLength
            easing: content.animCurve
        }
    }

    Behavior on y {
        enabled: !root.isHorizontal || root.offsetScale < 1

        Anim {
            duration: content.animLength
            easing: content.animCurve
        }
    }

    Wrapper {
        id: content

        screen: root.screen
        offsetScale: root.offsetScale

        x: root.barPos === "left"
            ? (-implicitWidth - 5) * root.offsetScale
            : root.barPos === "right"
                ? (parent.width - implicitWidth + (implicitWidth + 5) * root.offsetScale)
                : (parent.width - width) / 2
        y: root.barPos === "top"
            ? (-implicitHeight - 5) * root.offsetScale
            : root.barPos === "bottom"
                ? (parent.height - implicitHeight + (implicitHeight + 5) * root.offsetScale)
                : (parent.height - height) / 2
    }
}
