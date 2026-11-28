// In-depth usage popup, opened from the usage pill: a card with a
// 2-minute graph for each bar stat, then disks and top processes.
// Disks and processes are only sampled while the popup is open.

import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs
import qs.services

BarPopup {
    id: popup

    // horizontal fill bar, fraction 0-1
    component Meter: Rectangle {
        property real fraction

        implicitHeight: 8
        color: Theme.bg2

        Rectangle {
            width: parent.width * Math.min(parent.fraction, 1)
            height: parent.height
            color: Theme.usageColor(100 * parent.fraction)
        }
    }

    property var disks: []          // { mount, used, size } in bytes
    property var processes: []      // { name, cpu, mem } in percent

    function gib(bytes: real): string {
        return (bytes / 2 ** 30).toFixed(1);
    }

    Process {
        id: df
        // real devices only, each once (btrfs subvolumes share a device)
        command: ["sh", "-c",
            "df -B1 --output=source,used,size,target | awk '$1 ~ /^\\/dev\\// && !seen[$1]++'"]
        stdout: StdioCollector {
            onStreamFinished: {
                popup.disks = text.trim().split("\n").filter(l => l).map(l => {
                    const f = l.trim().split(/\s+/);
                    return { used: +f[1], size: +f[2], mount: f.slice(3).join(" ") };
                });
            }
        }
    }

    // top's second frame: %CPU over the last second, not since process
    // start. Prints "%cpu %mem command" for the six busiest processes.
    Process {
        id: top
        command: ["sh", "-c",
            "top -b -n 2 -d 1 -o %CPU -w 512 | awk '/^top -/ { n++ } " +
            "n == 2 && $1 ~ /^[0-9]+$/ && $12 != \"top\" { c = $12; for (i = 13; i <= NF; i++) c = c \" \" $i; print $9, $10, c }' | head -n 6"]
        stdout: StdioCollector {
            onStreamFinished: {
                popup.processes = text.trim().split("\n").filter(l => l).map(l => {
                    const f = l.trim().split(/\s+/);
                    return { cpu: +f[0], mem: +f[1], name: f.slice(2).join(" ") };
                });
            }
        }
    }

    Timer {
        interval: 2000
        running: popup.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            df.running = true;
            top.running = true;
        }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 2
        columnSpacing: 12
        rowSpacing: 12

        StatCard {
            title: "CPU"
            value: CpuInfo.usage
            history: CpuInfo.history
            details: [CpuInfo.model,
                      `${CpuInfo.threads} threads · load ${CpuInfo.loadAvg}`]
        }

        StatCard {
            title: "Memory"
            value: MemInfo.usage
            history: MemInfo.history
            details: [`${popup.gib(MemInfo.used)} / ${popup.gib(MemInfo.total)} GiB`,
                      MemInfo.swapTotal > 0
                          ? `swap ${popup.gib(MemInfo.swapUsed)} / ${popup.gib(MemInfo.swapTotal)} GiB`
                          : "no swap"]
        }

        StatCard {
            title: "GPU"
            value: GpuInfo.usage
            history: GpuInfo.history
            details: GpuInfo.usage < 0
                ? ["nvidia-smi unreachable"]
                : [GpuInfo.name,
                   `VRAM ${popup.gib(GpuInfo.memUsed)} / ${popup.gib(GpuInfo.memTotal)} GiB · ${Math.round(GpuInfo.power)} W`]
        }

        StatCard {
            title: "Temperature"
            value: TempInfo.temperature
            text: value < 0 ? "--" : value + "°C"
            history: TempInfo.history
            details: ["CPU package",
                      GpuInfo.temperature < 0 ? "GPU --" : `GPU ${GpuInfo.temperature}°C`]
        }
    }

    Card {
        title: "Disks"

        Repeater {
            model: popup.disks

            RowLayout {
                required property var modelData

                Layout.fillWidth: true
                spacing: 12

                SmallText {
                    Layout.preferredWidth: 120
                    text: modelData.mount
                }

                Meter {
                    Layout.fillWidth: true
                    fraction: modelData.used / modelData.size
                }

                SmallText {
                    Layout.preferredWidth: 160
                    horizontalAlignment: Text.AlignRight
                    text: `${popup.gib(modelData.used)} / ${popup.gib(modelData.size)} GiB`
                }
            }
        }
    }

    Card {
        title: "Processes"

        Repeater {
            model: popup.processes

            RowLayout {
                required property var modelData

                Layout.fillWidth: true
                spacing: 12

                SmallText {
                    Layout.fillWidth: true
                    text: modelData.name
                }

                SmallText {
                    Layout.preferredWidth: 90
                    horizontalAlignment: Text.AlignRight
                    text: `${modelData.cpu.toFixed(1)}% cpu`
                }

                SmallText {
                    Layout.preferredWidth: 90
                    horizontalAlignment: Text.AlignRight
                    text: `${modelData.mem.toFixed(1)}% mem`
                }
            }
        }
    }
}
