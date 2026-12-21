pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Caelestia.Config
import qs.components.containers
import qs.modules.bar as Bar
import qs.services

Scope {
    id: root

    required property ShellScreen screen
    required property Bar.BarWrapper bar

    ExclusionZone {
        edge: "left"
        anchors.left: true
    }

    ExclusionZone {
        edge: "top"
        anchors.top: true
    }

    ExclusionZone {
        edge: "right"
        anchors.right: true
    }

    ExclusionZone {
        edge: "bottom"
        anchors.bottom: true
    }

    component ExclusionZone: StyledWindow {
        required property string edge

        screen: root.screen
        name: "border-exclusion"
        exclusiveZone: BarPrefs.position === edge ? root.bar.exclusiveZone : contentItem.Config.border.thickness
        mask: Region {}
        implicitWidth: 1
        implicitHeight: 1
    }
}
