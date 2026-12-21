pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Caelestia.Config
import Caelestia.Services
import qs.components
import qs.services

Item {
    id: root

    default property alias content: stage.data

    property bool active: false
    property var values: Audio.cava.values
    property string mode: DesktopPrefs.wallpaperReactMode
    property real strength: DesktopPrefs.wallpaperReactStrength
    property bool beatPunch: DesktopPrefs.wallpaperReactBeat
    property color accentColor: Qt.color(DesktopPrefs.auroraColors[0] ?? Colours.palette.m3primary)
    property bool previewMode: false

    property real _bass: 0
    property real _mid: 0
    property real _beatKick: 0
    property real _beatTarget: 0
    property real _driftPhase: 0
    property bool _hasAudio: false

    readonly property real _driftLimit: (root.mode === "drift" || root.mode === "immersive") && root.active ? (0.018 * root.strength) : 0
    readonly property real _pulseScale: root.active ? Math.min(0.14, (root._bass * 0.044 + root._beatKick * 0.024) * root.strength) : 0
    readonly property real _targetScale: 1.0 + root._driftLimit + root._pulseScale
    readonly property real _panX: (root.mode === "drift" || root.mode === "immersive") && root.active
        ? Math.sin(root._driftPhase) * root.width * root._driftLimit * 0.34 * (0.35 + root._mid * 0.85)
        : 0
    readonly property real _panY: (root.mode === "drift" || root.mode === "immersive") && root.active
        ? Math.cos(root._driftPhase * 0.73) * root.height * root._driftLimit * 0.34 * (0.35 + root._bass * 0.85)
        : 0
    readonly property bool _colorEffectsActive: root.active && (root.mode === "bloom" || root.mode === "immersive") && (root._bass > 0.008 || root._beatKick > 0.008)

    function _sampleAudio(): void {
        const vals = root.values || [];
        const n = vals.length;
        let bassSum = 0;
        let bassCount = 0;
        let midSum = 0;
        let midCount = 0;
        let peak = 0;

        if (n > 0) {
            const bassEnd = Math.max(1, Math.floor(n * 0.24));
            const midEnd = Math.max(bassEnd + 1, Math.floor(n * 0.65));
            for (let i = 0; i < n; i++) {
                const v = Number(vals[i] || 0);
                if (v > peak)
                    peak = v;
                if (i < bassEnd) {
                    bassSum += v;
                    bassCount++;
                } else if (i < midEnd) {
                    midSum += v;
                    midCount++;
                }
            }
        }

        const rawBass = bassCount > 0 ? bassSum / bassCount : 0;
        const rawMid = midCount > 0 ? midSum / midCount : 0;
        root._hasAudio = peak > 0.012;

        let targetBass = rawBass;
        let targetMid = rawMid;
        if (root.previewMode && !root._hasAudio && root.active) {
            const beatWave = Math.pow(Math.max(0, Math.sin(root._driftPhase * 3.1)), 4);
            targetBass = 0.12 + beatWave * 0.52;
            targetMid = 0.18 + Math.abs(Math.sin(root._driftPhase * 1.7)) * 0.32;
            if (beatWave > 0.85 && root.beatPunch)
                root._beatTarget = Math.max(root._beatTarget, 0.75);
        }

        const bassAlpha = targetBass > root._bass ? 0.42 : 0.14;
        const midAlpha = targetMid > root._mid ? 0.32 : 0.12;
        root._bass = root._bass + (targetBass - root._bass) * bassAlpha;
        root._mid = root._mid + (targetMid - root._mid) * midAlpha;

        if (root._beatTarget > root._beatKick)
            root._beatKick = root._beatKick + (root._beatTarget - root._beatKick) * 0.55;
        else
            root._beatKick = root._beatKick * 0.82;
        root._beatTarget = root._beatTarget * 0.65;

        if (root._bass < 0.002 && !root._hasAudio && !root.previewMode)
            root._bass = 0;
        if (root._mid < 0.002 && !root._hasAudio && !root.previewMode)
            root._mid = 0;
        if (root._beatKick < 0.002)
            root._beatKick = 0;

        if (root.active && (root._hasAudio || root.previewMode))
            root._driftPhase = (root._driftPhase + 0.025 * (0.7 + root._mid * 1.5)) % (Math.PI * 200);
    }

    onValuesChanged: {
        if (active && !timer.running) {
            const vals = root.values || [];
            for (let i = 0; i < vals.length; i += Math.max(1, Math.floor(vals.length / 8))) {
                if (Number(vals[i] || 0) > 0.018) {
                    _hasAudio = true;
                    break;
                }
            }
        }
    }

    onActiveChanged: {
        if (!active) {
            _bass = 0;
            _mid = 0;
            _beatKick = 0;
            _beatTarget = 0;
            _hasAudio = false;
        }
    }

    clip: true

    Loader {
        active: root.active && !root.previewMode
        sourceComponent: Item {
            ServiceRef {
                service: Audio.cava
            }

            ServiceRef {
                service: Audio.beatTracker
            }
        }
    }

    Connections {
        target: Audio.beatTracker
        enabled: root.active && root.beatPunch

        function onBeat(): void {
            root._beatTarget = 1.0;
        }
    }

    Timer {
        id: timer

        interval: 32
        repeat: true
        running: root.active && root.visible && (root._hasAudio || root._bass > 0.002 || root._beatKick > 0.002 || root._beatTarget > 0.002 || root.previewMode)
        onTriggered: root._sampleAudio()
    }

    Item {
        id: stage

        anchors.fill: parent
        transform: [
            Scale {
                origin.x: stage.width / 2
                origin.y: stage.height / 2
                xScale: root._targetScale
                yScale: root._targetScale
            },
            Translate {
                x: root._panX
                y: root._panY
            }
        ]

        layer.enabled: root._colorEffectsActive
        layer.effect: MultiEffect {
            brightness: Math.min(0.32, (root._bass * 0.14 + root._beatKick * 0.10) * root.strength)
            saturation: Math.min(0.85, (root._bass * 0.44 + root._beatKick * 0.24) * root.strength)
            contrast: Math.min(0.22, root._beatKick * 0.10 * root.strength)
            blurEnabled: root.mode === "bloom"
            blur: root.mode === "bloom" ? Math.min(0.32, (root._beatKick * 0.18 + root._bass * 0.06) * root.strength) : 0
            blurMax: 16
            autoPaddingEnabled: false
        }
    }

    // Subtle pulsing radial aurora glow along perimeter in Immersive mode
    Rectangle {
        anchors.fill: parent
        visible: root.active && root.mode === "immersive" && opacity > 0.005
        opacity: Math.min(0.55, (root._bass * 0.34 + root._beatKick * 0.24) * root.strength)
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.alpha(root.accentColor, 0.38) }
            GradientStop { position: 0.32; color: "transparent" }
            GradientStop { position: 0.68; color: "transparent" }
            GradientStop { position: 1.0; color: Qt.alpha(root.accentColor, 0.45) }
        }
    }
}
