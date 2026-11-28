// The wired NIC (pinned by name, never auto-detected): carrier state,
// link speed, and download/upload rates from /proc/net/dev.

pragma Singleton

import Quickshell
import QtQuick

Singleton {
    id: root

    readonly property string iface: "eno1"
    property bool connected: false
    property int speed: 0           // link speed, Mb/s

    // bytes per second, and bytes since boot
    property real rxRate: 0
    property real txRate: 0
    property real rxTotal: 0
    property real txTotal: 0
    property list<real> rxHistory: []
    property list<real> txHistory: []

    property real lastSample: 0     // ms timestamp of the previous read

    PolledFile {
        path: `/sys/class/net/${root.iface}/operstate`
        onLoaded: root.connected = text().trim() === "up"
    }

    PolledFile {
        path: `/sys/class/net/${root.iface}/speed`
        onLoaded: root.speed = Math.max(parseInt(text()), 0)    // -1 while down
    }

    PolledFile {
        path: "/proc/net/dev"
        onLoaded: root.sample(text())
    }

    function sample(text: string): void {
        // "  eno1: rxBytes rxPackets ... (8 rx fields) txBytes ..."
        const line = text.split("\n").find(l => l.trim().startsWith(iface + ":"));
        if (!line)
            return;
        const f = line.split(":")[1].trim().split(/\s+/).map(Number);
        const now = Date.now();

        if (lastSample > 0) {
            const seconds = (now - lastSample) / 1000;
            rxRate = (f[0] - rxTotal) / seconds;
            txRate = (f[8] - txTotal) / seconds;
            rxHistory = [...rxHistory, rxRate].slice(-60);
            txHistory = [...txHistory, txRate].slice(-60);
        }

        rxTotal = f[0];
        txTotal = f[8];
        lastSample = now;
    }
}
