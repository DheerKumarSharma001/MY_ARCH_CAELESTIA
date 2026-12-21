import QtQuick
import Caelestia.Config
import qs.components
import qs.services

Text {
    id: root

    property var owner
    property real basePt: 14
    property int extraWeight: 0
    property real extraSpacing: 0

    renderType: Text.NativeRendering
    textFormat: Text.PlainText
    color: Colours.palette.m3onSurface
    font.family: owner?.fontFamily ?? "Rubik"
    font.pointSize: Math.max(6, basePt * (owner?.clockScale ?? 1.0))
    font.weight: extraWeight > 0 ? extraWeight : (owner?.fontWeight ?? Font.Bold)
    font.letterSpacing: (owner?.letterGap ?? 0) + extraSpacing

    Behavior on color {
        CAnim {}
    }
}
