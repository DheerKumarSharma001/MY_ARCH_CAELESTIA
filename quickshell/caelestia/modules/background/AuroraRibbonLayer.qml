pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Components
import Caelestia.Config
import qs.components
import qs.services

Item {
    id: root

    property bool active: true
    property var values: []
    property string style: DesktopPrefs.auroraStyle
    property string position: DesktopPrefs.auroraPosition
    property var colors: DesktopPrefs.auroraColors
    property real heightRatio: DesktopPrefs.auroraHeight
    property real intensity: DesktopPrefs.auroraIntensity
    property real reactivity: DesktopPrefs.auroraReactivity
    property real speed: DesktopPrefs.auroraSpeed
    property int layerCount: DesktopPrefs.auroraLayers
    property bool ambient: DesktopPrefs.auroraAmbient
    property bool mirror: DesktopPrefs.auroraMirror
    property bool blurEnabled: Config.background.visualiser.blur
    property real barRounding: Config.background.visualiser.rounding
    property real barSpacing: Config.background.visualiser.spacing
    property real barPadLeft: Config.border.thickness
    property real barPadRight: Config.border.thickness
    property real barPadTop: Config.border.thickness
    property real barPadBottom: Config.border.thickness
    property bool previewMode: false

    property real _phase: 0
    property real _energy: 0
    property var _bands: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    property vector4d _b0: Qt.vector4d(0, 0, 0, 0)
    property vector4d _b1: Qt.vector4d(0, 0, 0, 0)
    property vector4d _b2: Qt.vector4d(0, 0, 0, 0)
    property vector4d _b3: Qt.vector4d(0, 0, 0, 0)

    readonly property bool showAurora: style !== "bars"
    readonly property bool showBars: style === "bars" || style === "hybrid"

    function stepFrame(): void {
        const vals = root.values || [];
        const n = vals.length;
        const prev = root._bands;
        let hasInput = false;
        if (n > 0) {
            for (let i = 0; i < n; i += Math.max(1, Math.floor(n / 8))) {
                if (Number(vals[i] || 0) > 0.012) {
                    hasInput = true;
                    break;
                }
            }
        }

        if (hasInput || root._energy > 0.004) {
            const binCount = 16;
            const nextBands = [];
            let sum = 0;
            for (let i = 0; i < binCount; i++) {
                const p = prev[i] || 0;
                let sample = 0;
                if (n > 0) {
                    const pos = (i / (binCount - 1)) * (n - 1);
                    const lo = Math.floor(pos);
                    const hi = Math.min(n - 1, lo + 1);
                    const frac = pos - lo;
                    sample = Number(vals[lo] || 0) * (1 - frac) + Number(vals[hi] || 0) * frac;
                }
                const smoothFactor = sample > p ? 0.36 : 0.14;
                const v = p + (sample - p) * smoothFactor;
                nextBands.push(v);
                sum += v;
            }
            const avg = sum / binCount;
            root._bands = nextBands;
            root._energy = avg < 0.003 && !hasInput ? 0 : (root._energy * 0.8 + avg * 0.2);
            root._b0 = Qt.vector4d(nextBands[0], nextBands[1], nextBands[2], nextBands[3]);
            root._b1 = Qt.vector4d(nextBands[4], nextBands[5], nextBands[6], nextBands[7]);
            root._b2 = Qt.vector4d(nextBands[8], nextBands[9], nextBands[10], nextBands[11]);
            root._b3 = Qt.vector4d(nextBands[12], nextBands[13], nextBands[14], nextBands[15]);
        } else {
            root._energy = 0;
        }

        const dt = (root._energy > 0.012 || root.previewMode) ? 0.028 : 0.042;
        root._phase = (root._phase + dt * root.speed * (0.85 + root._energy * 1.4)) % (Math.PI * 200);
    }

    onValuesChanged: {
        if (active && showAurora && !ambient && !animTimer.running) {
            const vals = root.values || [];
            for (let i = 0; i < vals.length; i += Math.max(1, Math.floor(vals.length / 8))) {
                if (Number(vals[i] || 0) > 0.015) {
                    _energy = Math.max(_energy, 0.02);
                    break;
                }
            }
        }
    }

    Timer {
        id: animTimer

        interval: (root._energy > 0.012 || root.previewMode) ? 28 : 42
        repeat: true
        running: root.active && root.visible && root.showAurora && (root.ambient || root._energy > 0.012 || root.previewMode)
        onTriggered: root.stepFrame()
    }

    Item {
        id: auroraHolder

        anchors.fill: parent
        visible: root.showAurora
        opacity: (root.ambient || root._energy > 0.012 || root.previewMode) ? 1 : 0

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }

        ShaderEffect {
            id: auroraShader

            anchors.fill: parent
            fragmentShader: Qt.resolvedUrl("aurora.frag.qsb")

            readonly property color u_col0: Qt.color(root.colors[0] ?? "#2de2a6")
            readonly property color u_col1: Qt.color(root.colors[1] ?? "#38bdf8")
            readonly property color u_col2: Qt.color(root.colors[2] ?? "#a855f7")

            readonly property vector4d u_params0: Qt.vector4d(
                root.style === "wave" ? 1.0 : 0.0,
                root.position === "top" ? 1.0 : root.position === "center" ? 2.0 : root.position === "full" ? 3.0 : 0.0,
                root.layerCount,
                root.heightRatio
            )
            readonly property vector4d u_params1: Qt.vector4d(
                root.intensity,
                root.reactivity,
                root._phase,
                root.ambient ? 1.0 : 0.0
            )
            readonly property vector4d u_params2: Qt.vector4d(
                (root.previewMode && root._energy < 0.015) ? 0.22 : 0.0,
                root.blurEnabled ? (root.previewMode ? 0.65 : 0.92) : 0.22,
                root.mirror ? 1.0 : 0.0,
                0.0
            )
            readonly property vector4d u_safe: root.previewMode
                ? Qt.vector4d(0.0, 0.0, 0.01, 0.01)
                : Qt.vector4d(
                    root.barPadLeft / Math.max(1, root.width),
                    root.barPadRight / Math.max(1, root.width),
                    root.barPadTop / Math.max(1, root.height),
                    root.barPadBottom / Math.max(1, root.height)
                )
            readonly property vector4d u_bands0: root._b0
            readonly property vector4d u_bands1: root._b1
            readonly property vector4d u_bands2: root._b2
            readonly property vector4d u_bands3: root._b3
        }
    }

    Loader {
        anchors.fill: parent
        active: root.showBars

        sourceComponent: Item {
            readonly property color barPrimary: Qt.alpha(root.colors[0] ?? Colours.palette.m3primary, root.style === "hybrid" ? root.intensity * 0.55 : root.intensity * 0.85)
            readonly property color barSecondary: Qt.alpha(root.colors[1] ?? Colours.palette.m3inversePrimary, root.style === "hybrid" ? root.intensity * 0.45 : root.intensity * 0.75)

            VisualiserBars {
                id: bars

                anchors.fill: parent
                anchors.leftMargin: root.barPadLeft
                anchors.rightMargin: root.barPadRight
                anchors.topMargin: root.barPadTop
                anchors.bottomMargin: root.barPadBottom

                values: root.values
                primaryColor: barPrimary
                secondaryColor: barSecondary
                rounding: Tokens.rounding.medium * root.barRounding
                spacing: Tokens.spacing.extraSmall * root.barSpacing
                animationDuration: Tokens.anim.durations.normal
            }

            FrameAnimation {
                running: root.active && root.visible && root.showBars && !bars.settled
                onTriggered: bars.advance(frameTime)
            }
        }
    }
}
