// Carrier state of the wired NIC (pinned by name, never auto-detected).

pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    readonly property string iface: "eno1"
    property bool connected: false

    PolledFile {
        path: `/sys/class/net/${root.iface}/operstate`
        onLoaded: root.connected = text().trim() === "up"
    }
}
