// In-depth usage popup, opened from the usage pill: a card with a
// 2-minute graph for each bar stat, then disks and top processes.
// Disks and processes are only sampled while the popup is open.

import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs
import qs.services

PopupWindow {
    id: popup

    // a rounded card with a small gray title; children stack below it
    component Panel: Rectangle {
        id: panel

        property string title
        default property alias content: body.data

        Layout.fillWidth: true
        implicitHeight: body.implicitHeight + 24
        color: Theme.bg1

        ColumnLayout {
            id: body
            anchors.fill: parent
            anchors.margins: 12
            spacing: 6

            Label { text: panel.title; color: Theme.gray }
        }
    }

    component Label: StyledText {
        font.pixelSize: Theme.fontSizeSmall
        elide: Text.ElideRight
    }

    // headline number + history graph + detail lines
    component Stat: Panel {
        id: stat

        property int value
        property string unit: "%"
        property list<real> history
        property list<string> details

        Layout.preferredWidth: 1      // equal-width grid columns

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            StyledText {
                Layout.preferredWidth: 96
                text: stat.value < 0 ? "--" : stat.value + stat.unit
                color: Theme.usageColor(stat.value)
                font.pixelSize: Theme.fontSizeLarge
            }

            Graph {
                Layout.fillWidth: true
                Layout.preferredHeight: 48
                values: stat.history
                color: Theme.usageColor(stat.value)
            }
        }

        Repeater {
            model: stat.details
            Label {
                required property string modelData
                Layout.fillWidth: true
                text: modelData
            }
        }
    }

    // horizontal fill bar, fraction 0-1
    component Meter: Rectangle {
        property real fraction
        property color fillColor: Theme.aqua

        implicitHeight: 8
        color: Theme.bg2

        Rectangle {
            width: parent.width * Math.min(parent.fraction, 1)
            height: parent.height
            color: parent.fillColor
        }
    }

    // hang centered below the pill, with a small gap
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    anchor.margins.bottom: -6
    grabFocus: true     // click outside to close
    visible: false

    implicitWidth: 640
    implicitHeight: content.implicitHeight + 32
    color: "transparent"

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

    Rectangle {
        anchors.fill: parent
        color: Theme.popupBg
        border.color: Theme.popupBorder

        ColumnLayout {
            id: content
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: 12
                rowSpacing: 12

                Stat {
                    title: "CPU"
                    value: CpuInfo.usage
                    history: CpuInfo.history
                    details: [CpuInfo.model,
                              `${CpuInfo.threads} threads · load ${CpuInfo.loadAvg}`]
                }

                Stat {
                    title: "Memory"
                    value: MemInfo.usage
                    history: MemInfo.history
                    details: [`${popup.gib(MemInfo.used)} / ${popup.gib(MemInfo.total)} GiB`,
                              MemInfo.swapTotal > 0
                                  ? `swap ${popup.gib(MemInfo.swapUsed)} / ${popup.gib(MemInfo.swapTotal)} GiB`
                                  : "no swap"]
                }

                Stat {
                    title: "GPU"
                    value: GpuInfo.usage
                    history: GpuInfo.history
                    details: GpuInfo.usage < 0
                        ? ["nvidia-smi unreachable"]
                        : [GpuInfo.name,
                           `VRAM ${popup.gib(GpuInfo.memUsed)} / ${popup.gib(GpuInfo.memTotal)} GiB · ${Math.round(GpuInfo.power)} W`]
                }

                Stat {
                    title: "Temperature"
                    value: TempInfo.temperature
                    unit: "°C"
                    history: TempInfo.history
                    details: ["CPU package",
                              GpuInfo.temperature < 0 ? "GPU --" : `GPU ${GpuInfo.temperature}°C`]
                }
            }

            Panel {
                title: "Disks"

                Repeater {
                    model: popup.disks

                    RowLayout {
                        required property var modelData
                        readonly property real fraction: modelData.used / modelData.size

                        Layout.fillWidth: true
                        spacing: 12

                        Label {
                            Layout.preferredWidth: 120
                            text: modelData.mount
                        }

                        Meter {
                            Layout.fillWidth: true
                            fraction: parent.fraction
                            fillColor: Theme.usageColor(100 * parent.fraction)
                        }

                        Label {
                            Layout.preferredWidth: 160
                            horizontalAlignment: Text.AlignRight
                            text: `${popup.gib(modelData.used)} / ${popup.gib(modelData.size)} GiB`
                        }
                    }
                }
            }

            Panel {
                title: "Processes"

                Repeater {
                    model: popup.processes

                    RowLayout {
                        required property var modelData

                        Layout.fillWidth: true
                        spacing: 12

                        Label {
                            Layout.fillWidth: true
                            text: modelData.name
                        }

                        Label {
                            Layout.preferredWidth: 90
                            horizontalAlignment: Text.AlignRight
                            text: `${modelData.cpu.toFixed(1)}% cpu`
                        }

                        Label {
                            Layout.preferredWidth: 90
                            horizontalAlignment: Text.AlignRight
                            text: `${modelData.mem.toFixed(1)}% mem`
                        }
                    }
                }
            }
        }
    }
}
