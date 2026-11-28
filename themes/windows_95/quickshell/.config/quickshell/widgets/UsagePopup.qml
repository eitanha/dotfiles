// "System Monitor": a group box per stat with a Task Manager graph, then
// disks as progress bars and the busiest processes as a details list.
// Disks and processes are only sampled while it's open.

import Quickshell.Io
import QtQuick
import QtQuick.Templates as T
import QtQuick.Layouts
import qs
import qs.services

WinPopup {
    id: popup

    title: "System Monitor"
    icon: "utilities-system-monitor"
    contentWidth: 300 * Theme.u

    property var disks: []          // { mount, used, size } in bytes
    property var processes: []      // { name, cpu, mem } in percent, as sampled
    property string sortKey: "cpu"  // "name", "cpu" or "mem"
    property bool sortDescending: true

    // clicking the sorted column flips its direction; a new column starts
    // descending for numbers, A-Z for names
    function sortBy(key: string) {
        if (sortKey === key) {
            sortDescending = !sortDescending;
        } else {
            sortKey = key;
            sortDescending = key !== "name";
        }
        updateProcessModel();
    }

    // sorted copy of `processes`, written into the ListModel row by row
    // so the list keeps its scroll position across samples
    function updateProcessModel() {
        const key = sortKey;
        const dir = sortDescending ? -1 : 1;
        const byName = (a, b) => a.name.localeCompare(b.name);
        const sorted = processes.slice().sort((a, b) =>
            dir * (key === "name" ? byName(a, b) : a[key] - b[key]) || byName(a, b));
        sorted.forEach((p, i) => {
            if (i < processModel.count)
                processModel.set(i, p);
            else
                processModel.append(p);
        });
        if (processModel.count > sorted.length)
            processModel.remove(sorted.length, processModel.count - sorted.length);
    }

    onProcessesChanged: updateProcessModel()

    ListModel {
        id: processModel
    }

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
    // start. Prints "%cpu %mem command" for every process.
    Process {
        id: top
        command: ["sh", "-c",
            "top -b -n 2 -d 1 -o %CPU -w 512 | awk '/^top -/ { n++ } " +
            "n == 2 && $1 ~ /^[0-9]+$/ && $12 != \"top\" { c = $12; for (i = 13; i <= NF; i++) c = c \" \" $i; print $9, $10, c }'"]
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

        // a details-view list: raised column headers over a sunken white
        // list, with a scroll bar down the right of both
        Bevel {
            id: details
            readonly property int rowHeight: 12 * Theme.u
            readonly property int numberWidth: 48 * Theme.u
            readonly property int listWidth: width - 2 * inset - scrollBar.width

            Layout.fillWidth: true
            implicitHeight: 2 * inset + header.height + 8 * rowHeight
            style: "sunken"
            face: Theme.fieldBg

            Column {
                width: details.listWidth

                Row {
                    id: header

                    Repeater {
                        model: [["Name", "name"], ["CPU", "cpu"], ["Memory", "mem"]]

                        Bevel {
                            id: column
                            required property var modelData
                            readonly property bool sorted: popup.sortKey === modelData[1]

                            width: modelData[1] === "name"
                                ? details.listWidth - 2 * details.numberWidth
                                : details.numberWidth
                            height: details.rowHeight
                            style: columnMouse.pressed && columnMouse.containsMouse ? "pressed" : "raised"
                            padding: 2 * Theme.u

                            Small {
                                anchors.fill: parent
                                anchors.rightMargin: column.sorted ? arrow.width + 2 * Theme.u : 0
                                // pressed buttons nudge their label down-right
                                anchors.leftMargin: column.style === "pressed" ? Theme.u : 0
                                anchors.topMargin: column.style === "pressed" ? Theme.u : 0
                                text: column.modelData[0]
                            }

                            // pixel triangle: points down when descending
                            Column {
                                id: arrow
                                visible: column.sorted
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter

                                Repeater {
                                    model: 4

                                    Rectangle {
                                        required property int index
                                        readonly property int half: popup.sortDescending ? 3 - index : index
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        width: (2 * half + 1) * Theme.u
                                        height: Theme.u
                                        color: Theme.text
                                    }
                                }
                            }

                            MouseArea {
                                id: columnMouse
                                anchors.fill: parent
                                onClicked: popup.sortBy(column.modelData[1])
                            }
                        }
                    }
                }

                ListView {
                    id: processList
                    width: details.listWidth
                    height: 8 * details.rowHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: processModel
                    T.ScrollBar.vertical: scrollBar

                    delegate: Row {
                        required property string name
                        required property real cpu
                        required property real mem

                        height: details.rowHeight

                        Small {
                            width: details.listWidth - 2 * details.numberWidth
                            leftPadding: 3 * Theme.u
                            text: name
                        }
                        Small {
                            width: details.numberWidth
                            rightPadding: 3 * Theme.u
                            horizontalAlignment: Text.AlignRight
                            text: cpu.toFixed(1) + "%"
                        }
                        Small {
                            width: details.numberWidth
                            rightPadding: 3 * Theme.u
                            horizontalAlignment: Text.AlignRight
                            text: mem.toFixed(1) + "%"
                        }
                    }
                }
            }

            // Win95 scroll bar: a light track with a raised thumb
            T.ScrollBar {
                id: scrollBar
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: 12 * Theme.u
                padding: 0
                policy: T.ScrollBar.AlwaysOn
                minimumSize: 0.1

                background: Rectangle {
                    color: Theme.light
                }
                contentItem: Bevel {
                    style: "raised"
                }
            }
        }
    }
}
