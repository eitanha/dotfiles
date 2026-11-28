// RAM and swap usage from /proc/meminfo. Used RAM is
// MemTotal - MemAvailable. Sizes are in bytes.

pragma Singleton

import Quickshell
import QtQuick

Singleton {
    id: root

    property int usage: -1
    readonly property int level: usage >= 90 ? 2 : usage >= 75 ? 1 : 0
    property list<real> history: []

    property real total: 0
    property real used: 0
    property real swapTotal: 0
    property real swapUsed: 0

    PolledFile {
        path: "/proc/meminfo"
        onLoaded: {
            const bytes = name => 1024 * parseInt(text().match(new RegExp(name + ":\\s+(\\d+)"))[1]);

            root.total = bytes("MemTotal");
            root.used = root.total - bytes("MemAvailable");
            root.swapTotal = bytes("SwapTotal");
            root.swapUsed = root.swapTotal - bytes("SwapFree");

            root.usage = Math.round(100 * root.used / root.total);
            root.history = [...root.history, root.usage].slice(-60);
        }
    }
}
