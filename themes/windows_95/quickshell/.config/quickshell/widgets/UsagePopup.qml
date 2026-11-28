// "System Monitor": a group box per stat with a Task Manager graph, then
// disks as progress bars and the busiest processes as a details list.
// Disks and processes are only sampled while it's open.

import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs
import qs.services

WinPopup {
    id: popup

    title: "System Monitor"
    icon: "utilities-system-monitor"
    contentWidth: 300 * Theme.u

    property var disks: []          // { mount, used, size } in bytes
    property var processes: []      // { name, cpu, mem } in percent

    function gib(bytes: real): string {
        return (bytes / 2 ** 30).toFixed(1);
    }

    component Small: WinText {
        font.pixelSize: Theme.fontSizeSmall
        Layout.fillWidth: true
    }

    // a group box with the value, a graph and detail lines
    component StatBox: GroupBox {
        id: box
        property real value             // -1 = unknown
        property string text: value < 0 ? "--" : Math.round(value) + "%"
        property list<real> history
        property real graphMax: 100
        property list<string> details

        Layout.preferredWidth: 1        // equal widths side by side

        RowLayout {
            Layout.fillWidth: true
            spacing: 4 * Theme.u

            WinText {
                Layout.minimumWidth: 36 * Theme.u
                text: box.text
                font.pixelSize: Theme.fontSizeLarge
            }

            MonitorGraph {
                Layout.fillWidth: true
                Layout.preferredHeight: 28 * Theme.u
                values: box.history
                max: box.graphMax
            }
        }

        Repeater {
            model: box.details
            Small {
                required property string modelData
                text: modelData
            }
        }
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
        columnSpacing: 3 * Theme.u
        rowSpacing: 3 * Theme.u

        StatBox {
            title: "CPU"
            value: CpuInfo.usage
            history: CpuInfo.history
            details: [CpuInfo.model, `${CpuInfo.threads} threads, load ${CpuInfo.loadAvg}`]
        }

        StatBox {
            title: "Memory"
            value: MemInfo.usage
            history: MemInfo.history
            details: [`${popup.gib(MemInfo.used)} / ${popup.gib(MemInfo.total)} GiB`,
                      MemInfo.swapTotal > 0
                          ? `Swap ${popup.gib(MemInfo.swapUsed)} / ${popup.gib(MemInfo.swapTotal)} GiB`
                          : "No swap"]
        }

        StatBox {
            title: "GPU"
            value: GpuInfo.usage
            history: GpuInfo.history
            details: GpuInfo.usage < 0
                ? ["nvidia-smi unreachable"]
                : [GpuInfo.name,
                   `VRAM ${popup.gib(GpuInfo.memUsed)} / ${popup.gib(GpuInfo.memTotal)} GiB, ${Math.round(GpuInfo.power)} W`]
        }

        StatBox {
            title: "Temperature"
            value: TempInfo.temperature
            text: value < 0 ? "--" : value + "°C"
            history: TempInfo.history
            details: ["CPU package",
                      GpuInfo.temperature < 0 ? "GPU --" : `GPU ${GpuInfo.temperature}°C`]
        }
    }

    GroupBox {
        title: "Disks"

        Repeater {
            model: popup.disks

            RowLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: 4 * Theme.u

                Small {
                    Layout.fillWidth: false
                    Layout.preferredWidth: 50 * Theme.u
                    text: modelData.mount
                }

                ProgressBar {
                    Layout.fillWidth: true
                    fraction: modelData.used / modelData.size
                }

                Small {
                    Layout.fillWidth: false
                    Layout.preferredWidth: 70 * Theme.u
                    horizontalAlignment: Text.AlignRight
                    text: `${popup.gib(modelData.used)} / ${popup.gib(modelData.size)} GiB`
                }
            }
        }
    }

    GroupBox {
        title: "Processes"

        // a details-view list: raised column headers over a sunken white list
        Bevel {
            Layout.fillWidth: true
            implicitHeight: 2 * inset + header.height + 6 * 12 * Theme.u
            style: "sunken"
            face: Theme.fieldBg

            Column {
                width: parent.width

                Row {
                    id: header

                    Repeater {
                        model: [["Name", header.parent.width - 2 * 40 * Theme.u],
                                ["CPU", 40 * Theme.u], ["Memory", 40 * Theme.u]]

                        Bevel {
                            id: column
                            required property var modelData
                            width: modelData[1]
                            height: 12 * Theme.u
                            style: "raised"
                            padding: 2 * Theme.u

                            Small {
                                anchors.fill: parent
                                text: column.modelData[0]
                            }
                        }
                    }
                }

                Repeater {
                    model: popup.processes

                    Row {
                        id: proc
                        required property var modelData
                        height: 12 * Theme.u

                        Small {
                            width: header.parent.width - 2 * 40 * Theme.u
                            leftPadding: 3 * Theme.u
                            text: proc.modelData.name
                        }
                        Small {
                            width: 40 * Theme.u
                            rightPadding: 3 * Theme.u
                            horizontalAlignment: Text.AlignRight
                            text: proc.modelData.cpu.toFixed(1) + "%"
                        }
                        Small {
                            width: 40 * Theme.u
                            rightPadding: 3 * Theme.u
                            horizontalAlignment: Text.AlignRight
                            text: proc.modelData.mem.toFixed(1) + "%"
                        }
                    }
                }
            }
        }
    }
}
