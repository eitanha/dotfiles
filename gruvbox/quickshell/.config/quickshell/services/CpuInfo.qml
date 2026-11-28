// Whole-system CPU usage, from the delta between two /proc/stat samples,
// plus the model name, thread count and load average.

pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    property int usage: -1      // -1 until two samples exist
    readonly property int level: usage >= 90 ? 2 : usage >= 70 ? 1 : 0
    property list<real> history: []

    property string model: ""
    property int threads: 0
    property string loadAvg: ""

    property real prevTotal: 0
    property real prevIdle: 0

    PolledFile {
        path: "/proc/stat"
        onLoaded: root.sample(text())
    }

    PolledFile {
        path: "/proc/loadavg"
        onLoaded: root.loadAvg = text().split(" ").slice(0, 3).join(" ")
    }

    FileView {
        path: "/proc/cpuinfo"
        onLoaded: root.model = text().match(/model name\s*:\s*(.*)/)[1]
            .replace(/\((R|TM)\)/g, "").replace(/ CPU.*/, "")
    }

    function sample(text: string): void {
        const lines = text.split("\n");
        threads = lines.filter(l => /^cpu\d/.test(l)).length;

        // "cpu user nice system idle iowait irq softirq steal guest ..."
        // guest is already counted in user, so stop at steal
        const cols = lines[0].trim().split(/\s+/).slice(1, 9).map(Number);
        const idle = cols[3] + cols[4];
        const total = cols.reduce((a, b) => a + b, 0);

        const dTotal = total - prevTotal;
        if (prevTotal > 0 && dTotal > 0) {
            usage = Math.round(100 * (dTotal - (idle - prevIdle)) / dTotal);
            history = [...history, usage].slice(-60);
        }

        prevTotal = total;
        prevIdle = idle;
    }
}
