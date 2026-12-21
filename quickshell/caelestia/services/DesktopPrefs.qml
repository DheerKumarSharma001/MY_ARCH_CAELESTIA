pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.Config
import qs.utils

Singleton {
    id: root

    // Aurora visualiser preferences
    readonly property alias auroraStyle: adapter.auroraStyle
    readonly property alias auroraPosition: adapter.auroraPosition
    readonly property alias auroraPalette: adapter.auroraPalette
    readonly property alias auroraHeight: adapter.auroraHeight
    readonly property alias auroraIntensity: adapter.auroraIntensity
    readonly property alias auroraReactivity: adapter.auroraReactivity
    readonly property alias auroraSpeed: adapter.auroraSpeed
    readonly property alias auroraLayers: adapter.auroraLayers
    readonly property alias auroraAmbient: adapter.auroraAmbient
    readonly property alias auroraMirror: adapter.auroraMirror
    readonly property alias wallpaperReact: adapter.wallpaperReact
    readonly property alias wallpaperReactMode: adapter.wallpaperReactMode
    readonly property alias wallpaperReactStrength: adapter.wallpaperReactStrength
    readonly property alias wallpaperReactBeat: adapter.wallpaperReactBeat

    // Desktop clock preferences
    readonly property alias clockStyle: adapter.clockStyle
    readonly property alias clockFormat: adapter.clockFormat
    readonly property alias clockShowSeconds: adapter.clockShowSeconds
    readonly property alias clockShowDate: adapter.clockShowDate
    readonly property alias clockDateFormat: adapter.clockDateFormat
    readonly property alias clockShowWeather: adapter.clockShowWeather
    readonly property alias clockShowGreeting: adapter.clockShowGreeting
    readonly property alias clockCustomLabel: adapter.clockCustomLabel
    readonly property alias clockFont: adapter.clockFont
    readonly property alias clockWeight: adapter.clockWeight
    readonly property alias clockLetterSpacing: adapter.clockLetterSpacing
    readonly property alias clockOpacity: adapter.clockOpacity
    readonly property alias clockRadius: adapter.clockRadius
    readonly property alias clockShowBorder: adapter.clockShowBorder
    readonly property alias clockColorMode: adapter.clockColorMode
    readonly property alias clockAutoHide: adapter.clockAutoHide
    readonly property alias clockOffsetX: adapter.clockOffsetX
    readonly property alias clockOffsetY: adapter.clockOffsetY

    readonly property var auroraColors: {
        switch (adapter.auroraPalette) {
        case "borealis":
            return ["#2de2a6", "#38bdf8", "#a855f7"];
        case "sunset":
            return ["#fb923c", "#f43f5e", "#c084fc"];
        case "nebula":
            return ["#6366f1", "#3b82f6", "#22d3ee"];
        case "crimson":
            return ["#ef4444", "#f97316", "#facc15"];
        case "monochrome":
            return ["#f8fafc", "#cbd5e1", "#94a3b8"];
        case "theme":
        default:
            return [Colours.palette.m3primary, Colours.palette.m3tertiary, Colours.palette.m3secondary];
        }
    }

    function _clamp(val: real, lo: real, hi: real): real {
        return Math.max(lo, Math.min(hi, val));
    }

    function _save(): void {
        saveTimer.restart();
    }

    // Aurora setters
    function setAuroraStyle(val: string): void {
        if (["aurora", "hybrid", "wave", "bars"].includes(val) && adapter.auroraStyle !== val) {
            adapter.auroraStyle = val;
            _save();
        }
    }

    function setAuroraPosition(val: string): void {
        if (["bottom", "top", "center", "full"].includes(val) && adapter.auroraPosition !== val) {
            adapter.auroraPosition = val;
            _save();
        }
    }

    function setAuroraPalette(val: string): void {
        if (["theme", "borealis", "sunset", "nebula", "crimson", "monochrome"].includes(val) && adapter.auroraPalette !== val) {
            adapter.auroraPalette = val;
            _save();
        }
    }

    function setAuroraHeight(val: real): void {
        adapter.auroraHeight = Math.round(_clamp(val, 0.18, 1.0) * 100) / 100;
        _save();
    }

    function setAuroraIntensity(val: real): void {
        adapter.auroraIntensity = Math.round(_clamp(val, 0.15, 1.0) * 100) / 100;
        _save();
    }

    function setAuroraReactivity(val: real): void {
        adapter.auroraReactivity = Math.round(_clamp(val, 0.3, 2.5) * 100) / 100;
        _save();
    }

    function setAuroraSpeed(val: real): void {
        adapter.auroraSpeed = Math.round(_clamp(val, 0.2, 2.5) * 100) / 100;
        _save();
    }

    function setAuroraLayers(val: real): void {
        adapter.auroraLayers = Math.round(_clamp(val, 2, 5));
        _save();
    }

    function setAuroraAmbient(val: bool): void {
        adapter.auroraAmbient = val;
        _save();
    }

    function setAuroraMirror(val: bool): void {
        adapter.auroraMirror = val;
        _save();
    }

    function setWallpaperReact(val: bool): void {
        adapter.wallpaperReact = val;
        _save();
    }

    function setWallpaperReactMode(val: string): void {
        if (["pulse", "bloom", "drift", "immersive"].includes(val) && adapter.wallpaperReactMode !== val) {
            adapter.wallpaperReactMode = val;
            _save();
        }
    }

    function setWallpaperReactStrength(val: real): void {
        adapter.wallpaperReactStrength = Math.round(_clamp(val, 0.2, 2.0) * 100) / 100;
        _save();
    }

    function setWallpaperReactBeat(val: bool): void {
        adapter.wallpaperReactBeat = val;
        _save();
    }

    // Clock setters
    function setClockStyle(val: string): void {
        if (["modern", "stacked", "split", "minimal", "compact"].includes(val) && adapter.clockStyle !== val) {
            adapter.clockStyle = val;
            _save();
        }
    }

    function setClockFormat(val: string): void {
        if (["auto", "24h", "12h"].includes(val) && adapter.clockFormat !== val) {
            adapter.clockFormat = val;
            _save();
        }
    }

    function setClockShowSeconds(val: bool): void {
        adapter.clockShowSeconds = val;
        _save();
    }

    function setClockShowDate(val: bool): void {
        adapter.clockShowDate = val;
        _save();
    }

    function setClockDateFormat(val: string): void {
        if (["editorial", "full", "short", "numeric"].includes(val) && adapter.clockDateFormat !== val) {
            adapter.clockDateFormat = val;
            _save();
        }
    }

    function setClockShowWeather(val: bool): void {
        adapter.clockShowWeather = val;
        _save();
    }

    function setClockShowGreeting(val: bool): void {
        adapter.clockShowGreeting = val;
        _save();
    }

    function setClockCustomLabel(val: string): void {
        if (adapter.clockCustomLabel !== val) {
            adapter.clockCustomLabel = val;
            _save();
        }
    }

    function setClockFont(val: string): void {
        if (adapter.clockFont !== val) {
            adapter.clockFont = val;
            _save();
        }
    }

    function setClockWeight(val: int): void {
        adapter.clockWeight = Math.round(_clamp(val, 200, 900));
        _save();
    }

    function setClockLetterSpacing(val: real): void {
        adapter.clockLetterSpacing = Math.round(_clamp(val, -2, 12) * 10) / 10;
        _save();
    }

    function setClockOpacity(val: real): void {
        adapter.clockOpacity = Math.round(_clamp(val, 0.2, 1.0) * 100) / 100;
        _save();
    }

    function setClockRadius(val: real): void {
        adapter.clockRadius = Math.round(_clamp(val, 0, 48));
        _save();
    }

    function setClockShowBorder(val: bool): void {
        adapter.clockShowBorder = val;
        _save();
    }

    function setClockColorMode(val: string): void {
        if (["theme", "inverted", "aurora", "white", "charcoal", "primary"].includes(val) && adapter.clockColorMode !== val) {
            adapter.clockColorMode = val;
            _save();
        }
    }

    function setClockAutoHide(val: bool): void {
        adapter.clockAutoHide = val;
        _save();
    }

    function setClockOffsetX(val: real): void {
        adapter.clockOffsetX = Math.round(_clamp(val, -320, 320));
        _save();
    }

    function setClockOffsetY(val: real): void {
        adapter.clockOffsetY = Math.round(_clamp(val, -320, 320));
        _save();
    }

    function applyPreset(name: string): void {
        if (name === "northern") {
            GlobalConfig.background.visualiser.enabled = true;
            GlobalConfig.background.visualiser.blur = true;
            GlobalConfig.background.visualiser.autoHide = true;
            GlobalConfig.background.desktopClock.enabled = true;
            GlobalConfig.background.desktopClock.position = "middle-center";
            GlobalConfig.background.desktopClock.scale = 1.15;
            GlobalConfig.background.desktopClock.background.enabled = false;
            GlobalConfig.background.desktopClock.shadow.enabled = true;
            adapter.auroraStyle = "aurora";
            adapter.auroraPosition = "bottom";
            adapter.auroraPalette = "borealis";
            adapter.auroraHeight = 0.48;
            adapter.auroraIntensity = 0.78;
            adapter.auroraLayers = 4;
            adapter.auroraAmbient = true;
            adapter.clockStyle = "stacked";
            adapter.clockColorMode = "aurora";
            adapter.clockShowDate = true;
            adapter.clockDateFormat = "full";
            adapter.clockShowWeather = true;
            adapter.clockOffsetX = 0;
            adapter.clockOffsetY = -40;
        } else if (name === "editorial") {
            GlobalConfig.background.visualiser.enabled = true;
            GlobalConfig.background.visualiser.blur = true;
            GlobalConfig.background.desktopClock.enabled = true;
            GlobalConfig.background.desktopClock.position = "top-left";
            GlobalConfig.background.desktopClock.scale = 1.0;
            GlobalConfig.background.desktopClock.background.enabled = true;
            GlobalConfig.background.desktopClock.background.blur = true;
            GlobalConfig.background.desktopClock.background.opacity = 0.45;
            GlobalConfig.background.desktopClock.shadow.enabled = true;
            adapter.auroraStyle = "hybrid";
            adapter.auroraPosition = "bottom";
            adapter.auroraPalette = "theme";
            adapter.auroraHeight = 0.36;
            adapter.auroraIntensity = 0.65;
            adapter.auroraLayers = 3;
            adapter.clockStyle = "modern";
            adapter.clockColorMode = "theme";
            adapter.clockDateFormat = "editorial";
            adapter.clockShowWeather = true;
            adapter.clockShowBorder = true;
            adapter.clockOffsetX = 0;
            adapter.clockOffsetY = 0;
        } else if (name === "minimal") {
            GlobalConfig.background.visualiser.enabled = true;
            GlobalConfig.background.visualiser.blur = true;
            GlobalConfig.background.desktopClock.enabled = true;
            GlobalConfig.background.desktopClock.position = "middle-center";
            GlobalConfig.background.desktopClock.scale = 1.25;
            GlobalConfig.background.desktopClock.background.enabled = false;
            GlobalConfig.background.desktopClock.shadow.enabled = true;
            adapter.auroraStyle = "wave";
            adapter.auroraPosition = "center";
            adapter.auroraPalette = "monochrome";
            adapter.auroraHeight = 0.34;
            adapter.auroraIntensity = 0.55;
            adapter.auroraMirror = true;
            adapter.clockStyle = "minimal";
            adapter.clockColorMode = "white";
            adapter.clockDateFormat = "short";
            adapter.clockShowSeconds = false;
            adapter.clockOffsetX = 0;
            adapter.clockOffsetY = 0;
        } else if (name === "cyber") {
            GlobalConfig.background.visualiser.enabled = true;
            GlobalConfig.background.visualiser.blur = true;
            GlobalConfig.background.desktopClock.enabled = true;
            GlobalConfig.background.desktopClock.position = "bottom-right";
            GlobalConfig.background.desktopClock.scale = 1.05;
            GlobalConfig.background.desktopClock.background.enabled = true;
            GlobalConfig.background.desktopClock.background.blur = true;
            GlobalConfig.background.desktopClock.background.opacity = 0.55;
            adapter.auroraStyle = "aurora";
            adapter.auroraPosition = "full";
            adapter.auroraPalette = "sunset";
            adapter.auroraHeight = 0.65;
            adapter.auroraIntensity = 0.72;
            adapter.auroraLayers = 4;
            adapter.clockStyle = "split";
            adapter.clockFont = "JetBrainsMono NF";
            adapter.clockColorMode = "aurora";
            adapter.clockShowSeconds = true;
            adapter.clockDateFormat = "numeric";
            adapter.clockOffsetX = 0;
            adapter.clockOffsetY = 0;
        }
        _save();
    }

    function resetDefaults(): void {
        GlobalConfig.background.visualiser.autoHide = true;
        GlobalConfig.background.visualiser.blur = true;
        GlobalConfig.background.visualiser.rounding = 1.0;
        GlobalConfig.background.visualiser.spacing = 1.0;
        GlobalConfig.background.desktopClock.scale = 1.0;
        GlobalConfig.background.desktopClock.position = "bottom-right";
        GlobalConfig.background.desktopClock.invertColors = false;
        GlobalConfig.background.desktopClock.background.enabled = false;
        GlobalConfig.background.desktopClock.background.opacity = 0.65;
        GlobalConfig.background.desktopClock.background.blur = true;
        GlobalConfig.background.desktopClock.shadow.enabled = true;
        GlobalConfig.background.desktopClock.shadow.opacity = 0.65;
        GlobalConfig.background.desktopClock.shadow.blur = 0.5;

        adapter.auroraStyle = "aurora";
        adapter.auroraPosition = "bottom";
        adapter.auroraPalette = "theme";
        adapter.auroraHeight = 0.42;
        adapter.auroraIntensity = 0.72;
        adapter.auroraReactivity = 1.2;
        adapter.auroraSpeed = 1.0;
        adapter.auroraLayers = 3;
        adapter.auroraAmbient = true;
        adapter.auroraMirror = false;
        adapter.wallpaperReact = true;
        adapter.wallpaperReactMode = "pulse";
        adapter.wallpaperReactStrength = 1.0;
        adapter.wallpaperReactBeat = true;

        adapter.clockStyle = "modern";
        adapter.clockFormat = "auto";
        adapter.clockShowSeconds = false;
        adapter.clockShowDate = true;
        adapter.clockDateFormat = "editorial";
        adapter.clockShowWeather = false;
        adapter.clockShowGreeting = false;
        adapter.clockCustomLabel = "";
        adapter.clockFont = "Rubik";
        adapter.clockWeight = 700;
        adapter.clockLetterSpacing = 0;
        adapter.clockOpacity = 1.0;
        adapter.clockRadius = 24;
        adapter.clockShowBorder = true;
        adapter.clockColorMode = "theme";
        adapter.clockAutoHide = false;
        adapter.clockOffsetX = 0;
        adapter.clockOffsetY = 0;
        _save();
    }

    Timer {
        id: saveTimer

        interval: 120
        onTriggered: fileView.writeAdapter()
    }

    FileView {
        id: fileView

        path: `${Paths.state}/desktop-prefs.json`
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoadFailed: err => {
            if (err === FileViewError.FileNotFound)
                writeAdapter();
        }

        JsonAdapter {
            id: adapter

            property string auroraStyle: "aurora"
            property string auroraPosition: "bottom"
            property string auroraPalette: "theme"
            property real auroraHeight: 0.42
            property real auroraIntensity: 0.72
            property real auroraReactivity: 1.2
            property real auroraSpeed: 1.0
            property int auroraLayers: 3
            property bool auroraAmbient: true
            property bool auroraMirror: false
            property bool wallpaperReact: true
            property string wallpaperReactMode: "pulse"
            property real wallpaperReactStrength: 1.0
            property bool wallpaperReactBeat: true

            property string clockStyle: "modern"
            property string clockFormat: "auto"
            property bool clockShowSeconds: false
            property bool clockShowDate: true
            property string clockDateFormat: "editorial"
            property bool clockShowWeather: false
            property bool clockShowGreeting: false
            property string clockCustomLabel: ""
            property string clockFont: "Rubik"
            property int clockWeight: 700
            property real clockLetterSpacing: 0
            property real clockOpacity: 1.0
            property int clockRadius: 24
            property bool clockShowBorder: true
            property string clockColorMode: "theme"
            property bool clockAutoHide: false
            property int clockOffsetX: 0
            property int clockOffsetY: 0
        }
    }

    IpcHandler {
        function toggleAurora(): bool {
            GlobalConfig.background.visualiser.enabled = !GlobalConfig.background.visualiser.enabled;
            return GlobalConfig.background.visualiser.enabled;
        }

        function toggleWallpaperReact(): bool {
            root.setWallpaperReact(!root.wallpaperReact);
            return root.wallpaperReact;
        }

        function toggleClock(): bool {
            GlobalConfig.background.desktopClock.enabled = !GlobalConfig.background.desktopClock.enabled;
            return GlobalConfig.background.desktopClock.enabled;
        }

        function preset(name: string): void {
            root.applyPreset(name);
        }

        function reset(): void {
            root.resetDefaults();
        }

        target: "desktopOverlay"
    }
}
