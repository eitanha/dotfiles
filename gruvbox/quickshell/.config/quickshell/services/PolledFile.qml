// A FileView that re-reads itself every `interval` ms, since /proc and
// /sys files never notify on change. Idle while `path` is empty.

import Quickshell.Io
import QtQuick

FileView {
    id: root

    property int interval: 2000

    printErrors: false

    property Timer poll: Timer {
        interval: root.interval
        running: root.path != ""
        repeat: true
        onTriggered: root.reload()
    }
}
