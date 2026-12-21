pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.utils

Singleton {
    id: root

    property alias level: props.level
    property alias lastLevel: props.lastLevel
    property alias warmMode: props.warmMode
    property bool suppressOsd: false
    property bool _autoActivated: false

    readonly property bool active: level > 0.005

    function _payloadLine(): string {
        return `${root.level.toFixed(2)} ${root.warmMode ? "warm" : "dim"}\n`;
    }

    function _syncCtm(): void {
        if (ctmProc.running && active)
            ctmProc.write(_payloadLine());
    }

    function setLevel(v: real): void {
        suppressOsd = false;
        _autoActivated = false;
        const clamped = Math.max(0, Math.min(1, Math.round(v * 100) / 100));
        if (clamped > 0.01)
            props.lastLevel = clamped;
        props.level = clamped;
    }

    function increment(): void {
        setLevel(props.level + 0.05);
    }

    function decrement(): void {
        setLevel(props.level - 0.05);
    }

    function toggle(): bool {
        suppressOsd = true;
        Qt.callLater(() => root.suppressOsd = false);
        _autoActivated = false;
        if (active) {
            props.level = 0;
            return false;
        }
        props.level = Math.max(0.20, props.lastLevel > 0.05 ? props.lastLevel : 0.45);
        return true;
    }

    // Quick Toggle: switch between Night Light (warm amber) and Neutral Screen Dimmer
    function toggleMode(): bool {
        suppressOsd = true;
        Qt.callLater(() => root.suppressOsd = false);
        const nextWarm = !props.warmMode;
        props.warmMode = nextWarm;
        if (nextWarm && props.level <= 0.005) {
            props.level = Math.max(0.25, props.lastLevel > 0.05 ? props.lastLevel : 0.45);
            _autoActivated = true;
        } else if (!nextWarm && _autoActivated) {
            props.level = 0;
            _autoActivated = false;
        }
        return nextWarm;
    }

    function setWarmMode(warm: bool): void {
        suppressOsd = true;
        Qt.callLater(() => root.suppressOsd = false);
        props.warmMode = warm;
    }

    onLevelChanged: _syncCtm()
    onWarmModeChanged: _syncCtm()

    PersistentProperties {
        id: props

        property real level: 0
        property real lastLevel: 0.45
        property bool warmMode: false

        reloadableId: "nightDim"
    }

    Process {
        id: ctmProc

        running: root.active
        stdinEnabled: true
        command: [`${Paths.home}/.local/bin/caelestia-bluelight`]

        onRunningChanged: {
            if (running && root.active)
                write(root._payloadLine());
        }
    }

    IpcHandler {
        function get(): real {
            return root.level;
        }

        function set(value: real): real {
            root.setLevel(value);
            return root.level;
        }

        function toggle(): bool {
            return root.toggle();
        }

        function toggleMode(): bool {
            return root.toggleMode();
        }

        function isWarm(): bool {
            return root.warmMode;
        }

        function off(): void {
            root._autoActivated = false;
            root.setLevel(0);
        }

        target: "nightDim"
    }
}
