import "performance"
import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Quickshell.Services.UPower
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Services
import qs.components
import qs.services

Item {
    id: root

    readonly property bool showGpu: Config.dashboard.performance.showGpu

    implicitWidth: placeholder.active ? Tokens.sizes.dashboard.perfPlaceholderWidth : content.implicitWidth
    implicitHeight: placeholder.active ? placeholder.implicitHeight + Tokens.padding.extraLarge * 2 : content.implicitHeight

    QtObject {
        id: gpuMetrics

        property string amdBusyPath: ""
        property string amdTempPath: ""
        property string nvPowerPath: ""
        property string nvName: ""
        property real amdUsage: 0
        property real amdTemp: 0
        property bool nvAwake: false
        property real nvUsage: 0
        property real nvTemp: 0

        readonly property bool preferNvidia: nvAwake && (nvUsage > 0 || amdBusyPath === "")
        readonly property string subLabel: {
            const igpu = Gpu.name && !Gpu.name.toLowerCase().includes("nvidia") ? Gpu.name : "Integrated GPU";
            const dgpu = nvName || (Gpu.name && Gpu.name.toLowerCase().includes("nvidia") ? Gpu.name : "NVIDIA GPU");
            if (preferNvidia)
                return amdBusyPath ? `${dgpu} · iGPU ${Math.round(amdUsage * 100)}%` : dgpu;
            if (nvPowerPath)
                return nvAwake ? `${igpu} · dGPU idle` : `${igpu} · dGPU asleep`;
            return Gpu.name || igpu;
        }
        readonly property real usage: preferNvidia ? nvUsage : amdUsage
        readonly property real temperature: preferNvidia && nvTemp > 0 ? nvTemp : amdTemp

        function refresh(): void {
            if (amdBusyPath)
                amdBusyFile.reload();
            if (amdTempPath)
                amdTempFile.reload();
            if (nvPowerPath)
                nvPowerFile.reload();
        }
    }

    Process {
        id: gpuDiscoverProc

        running: root.showGpu
        command: [
            "sh",
            "-c",
            "for d in /sys/class/drm/card[0-9]/device; do " +
            "[ -r \"$d/vendor\" ] || continue; " +
            "read -r v < \"$d/vendor\"; " +
            "case \"$v\" in " +
            "0x1002) " +
            "[ -r \"$d/gpu_busy_percent\" ] && printf 'amd_busy=%s\\n' \"$d/gpu_busy_percent\"; " +
            "for h in \"$d\"/hwmon/hwmon*/temp1_input; do [ -r \"$h\" ] && printf 'amd_temp=%s\\n' \"$h\" && break; done ;; " +
            "0x10de) " +
            "[ -r \"$d/power/runtime_status\" ] && printf 'nv_pwr=%s\\n' \"$d/power/runtime_status\" ;; " +
            "esac; done"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                for (const line of text.split("\n")) {
                    const eq = line.indexOf("=");
                    if (eq <= 0)
                        continue;
                    const key = line.slice(0, eq).trim();
                    const val = line.slice(eq + 1).trim();
                    if (key === "amd_busy")
                        gpuMetrics.amdBusyPath = val;
                    else if (key === "amd_temp")
                        gpuMetrics.amdTempPath = val;
                    else if (key === "nv_pwr")
                        gpuMetrics.nvPowerPath = val;
                }
                gpuMetrics.refresh();
            }
        }
    }

    FileView {
        id: amdBusyFile

        printErrors: false
        path: gpuMetrics.amdBusyPath
        onLoaded: {
            const v = parseFloat(text().trim());
            if (!isNaN(v))
                gpuMetrics.amdUsage = Math.max(0, Math.min(1, v / 100));
        }
    }

    FileView {
        id: amdTempFile

        printErrors: false
        path: gpuMetrics.amdTempPath
        onLoaded: {
            const v = parseFloat(text().trim());
            if (!isNaN(v))
                gpuMetrics.amdTemp = v > 1000 ? v / 1000 : v;
        }
    }

    FileView {
        id: nvPowerFile

        printErrors: false
        path: gpuMetrics.nvPowerPath
        onLoaded: {
            const awake = text().trim() === "active";
            gpuMetrics.nvAwake = awake;
            if (awake) {
                if (!nvSmiProc.running)
                    nvSmiProc.running = true;
            } else {
                gpuMetrics.nvUsage = 0;
                gpuMetrics.nvTemp = 0;
            }
        }
    }

    Process {
        id: nvSmiProc

        command: ["nvidia-smi", "--query-gpu=name,utilization.gpu,temperature.gpu", "--format=csv,noheader,nounits"]
        stdout: StdioCollector {
            onStreamFinished: {
                const first = text.trim().split("\n")[0] ?? "";
                const parts = first.split(",");
                if (parts.length >= 3) {
                    const name = parts[0].trim().replace(/^NVIDIA GeForce /, "").replace(/ Laptop GPU$/, "");
                    const u = parseFloat(parts[1].trim());
                    const t = parseFloat(parts[2].trim());
                    if (name.length > 0)
                        gpuMetrics.nvName = name;
                    if (!isNaN(u))
                        gpuMetrics.nvUsage = Math.max(0, Math.min(1, u / 100));
                    if (!isNaN(t))
                        gpuMetrics.nvTemp = t;
                }
            }
        }
    }

    Timer {
        interval: GlobalConfig.dashboard.resourceUpdateInterval
        repeat: true
        running: root.showGpu
        onTriggered: gpuMetrics.refresh()
    }

    Loader {
        id: placeholder

        anchors.centerIn: parent
        active: !Config.dashboard.performance.showCpu && !Config.dashboard.performance.showGpu && !Config.dashboard.performance.showMemory && !Config.dashboard.performance.showStorage && !Config.dashboard.performance.showNetwork && !(UPower.displayDevice.isLaptopBattery && Config.dashboard.performance.showBattery)
        asynchronous: true

        sourceComponent: ColumnLayout {
            spacing: Tokens.spacing.medium

            MaterialIcon {
                Layout.alignment: Qt.AlignHCenter
                text: "tune"
                fontStyle: Tokens.font.icon.builders.extraLarge.scale(2).build()
                color: Colours.palette.m3onSurfaceVariant
            }

            StyledText {
                Layout.topMargin: -Tokens.spacing.small
                Layout.alignment: Qt.AlignHCenter
                text: Tr.tr("No widgets enabled")
                font: Tokens.font.title.large
                color: Colours.palette.m3onSurface
            }

            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: Tr.tr("Enable widgets in the dashboard settings")
                font: Tokens.font.body.small
                color: Colours.palette.m3onSurfaceVariant
            }
        }
    }

    RowLayout {
        id: content

        anchors.left: parent.left
        anchors.right: parent.right
        spacing: Tokens.spacing.medium
        visible: !placeholder.active

        ColumnLayout {
            id: mainColumn

            Layout.fillWidth: true
            spacing: Tokens.spacing.medium

            RowLayout {
                spacing: Tokens.spacing.medium
                visible: cpuCard.active || gpuCard.active

                WrappedLoader {
                    id: cpuCard

                    active: Config.dashboard.performance.showCpu

                    sourceComponent: HeroCard {
                        icon: "memory"
                        label: Tr.tr("CPU")
                        subLabel: Cpu.name
                        usage: Cpu.percentage
                        temperature: Cpu.temperature
                        accent: Colours.palette.m3primary

                        ServiceRef {
                            service: Cpu
                        }
                    }
                }

                WrappedLoader {
                    id: gpuCard

                    active: Config.dashboard.performance.showGpu

                    sourceComponent: HeroCard {
                        icon: "desktop_windows"
                        label: Tr.tr("GPU")
                        subLabel: gpuMetrics.subLabel
                        usage: gpuMetrics.usage
                        temperature: gpuMetrics.temperature
                        accent: Colours.palette.m3secondary
                    }
                }
            }

            RowLayout {
                spacing: Tokens.spacing.medium
                visible: storageCard.active || networkCard.active || memoryCard.active

                WrappedLoader {
                    id: storageCard

                    active: Config.dashboard.performance.showStorage
                    sourceComponent: StorageCard {}
                }

                WrappedLoader {
                    id: networkCard

                    active: Config.dashboard.performance.showNetwork
                    sourceComponent: NetworkCard {}
                }

                WrappedLoader {
                    id: memoryCard

                    active: Config.dashboard.performance.showMemory
                    sourceComponent: MemoryCard {}
                }
            }
        }

        WrappedLoader {
            Layout.fillWidth: false
            active: UPower.displayDevice.isLaptopBattery && Config.dashboard.performance.showBattery
            sourceComponent: BatteryTank {}
        }
    }

    component WrappedLoader: Loader {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: active
    }
}
