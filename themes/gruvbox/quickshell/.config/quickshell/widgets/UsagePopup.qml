// In-depth usage popup, opened from the usage pill: a card with a
// 2-minute graph for each bar stat, then disks and top processes.
// Disks and processes are only sampled while the popup is open.

import Quickshell.Io
import QtQuick
import QtQuick.Templates as T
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

        RowLayout {
            Layout.fillWidth: true
            Layout.rightMargin: processList.scrollWidth
            spacing: 12

            Repeater {
                model: [["Name", "name"], ["CPU", "cpu"], ["Memory", "mem"]]

                SmallText {
                    id: heading
                    required property var modelData
                    readonly property bool sorted: popup.sortKey === modelData[1]

                    Layout.fillWidth: modelData[1] === "name"
                    Layout.preferredWidth: modelData[1] === "name" ? -1 : 90
                    horizontalAlignment: modelData[1] === "name" ? Text.AlignLeft : Text.AlignRight
                    text: modelData[0] + (sorted ? (popup.sortDescending ? " ▾" : " ▴") : "")
                    color: headingMouse.containsMouse || sorted ? Theme.fg : Theme.gray

                    MouseArea {
                        id: headingMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: popup.sortBy(heading.modelData[1])
                    }
                }
            }
        }

        ListView {
            id: processList
            readonly property int scrollWidth: scrollBar.visible ? scrollBar.width + 4 : 0

            Layout.fillWidth: true
            Layout.preferredHeight: 10 * 22
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: processModel

            T.ScrollBar.vertical: T.ScrollBar {
                id: scrollBar
                // the bare template doesn't size itself from its parts
                implicitWidth: 6
                policy: T.ScrollBar.AlwaysOn
                minimumSize: 0.1
                visible: processList.contentHeight > processList.height
                contentItem: Rectangle {
                    implicitWidth: 6
                    color: scrollBar.pressed ? Theme.fg2 : Theme.gray
                }
                background: Rectangle {
                    implicitWidth: 6
                    color: Theme.bg2
                }

                HoverHandler {
                    cursorShape: Qt.PointingHandCursor
                }
            }

            delegate: RowLayout {
                required property string name
                required property real cpu
                required property real mem

                width: processList.width - processList.scrollWidth
                height: 22
                spacing: 12

                SmallText {
                    Layout.fillWidth: true
                    text: name
                }

                SmallText {
                    Layout.preferredWidth: 90
                    horizontalAlignment: Text.AlignRight
                    text: `${cpu.toFixed(1)}%`
                }

                SmallText {
                    Layout.preferredWidth: 90
                    horizontalAlignment: Text.AlignRight
                    text: `${mem.toFixed(1)}%`
                }
            }
        }
    }
}
