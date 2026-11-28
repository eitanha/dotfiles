// NVIDIA GPU stats via nvidia-smi; usage is -1 when unreachable.
// VRAM sizes are in bytes.

pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    property int usage: -1
    readonly property int level: usage >= 90 ? 2 : usage >= 70 ? 1 : 0
    property list<real> history: []

    property string name: ""
    property real memUsed: 0
    property real memTotal: 0
    property int temperature: -1
    property real power: -1     // watts

    Process {
        id: smi
        command: ["nvidia-smi",
                  "--query-gpu=name,utilization.gpu,memory.used,memory.total,temperature.gpu,power.draw",
                  "--format=csv,noheader,nounits"]
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim().split(/,\s*/);
                const num = s => isNaN(parseFloat(s)) ? -1 : parseFloat(s);   // "[N/A]" -> -1

                root.usage = f.length < 6 ? -1 : num(f[1]);
                if (root.usage < 0)
                    return;

                root.name = f[0];
                root.memUsed = num(f[2]) * 1024 * 1024;
                root.memTotal = num(f[3]) * 1024 * 1024;
                root.temperature = Math.round(num(f[4]));
                root.power = num(f[5]);
                root.history = [...root.history, root.usage].slice(-60);
            }
        }
    }

    Timer {
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: smi.running = true
    }
}
