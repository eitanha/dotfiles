// Workspace buttons in a shallow well next to Start: the monitor's
// current workspace is held down. Win95 had no workspaces; this is the
// closest native-looking thing.
//
// Moving to a new workspace arrives as "5 created" then "4 destroyed";
// rendering each event would flash a button in and out, so the list only
// refreshes once events have settled for a moment.

import Quickshell.Hyprland
import QtQuick
import qs

Bevel {
    id: root

    required property HyprlandMonitor monitor
    property var ids: []

    function refresh(): void {
        ids = Hyprland.workspaces.values.map(w => w.id).filter(id => id > 0).sort((a, b) => a - b);
    }

    style: "status"
    padding: Theme.u
    implicitWidth: row.implicitWidth + 2 * (inset + padding)

    Component.onCompleted: refresh()

    Connections {
        target: Hyprland.workspaces
        function onValuesChanged(): void { settle.restart(); }
    }

    Timer {
        id: settle
        interval: 80
        onTriggered: root.refresh()
    }

    Row {
        id: row
        height: parent.height
        spacing: Theme.u

        Repeater {
            model: root.ids

            WinButton {
                id: btn
                required property int modelData
                readonly property var ws: Hyprland.workspaces.values.find(w => w.id === modelData) ?? null

                height: parent.height
                implicitWidth: height
                padding: 0
                checked: root.monitor?.activeWorkspace?.id === modelData
                dithered: true
                onClicked: Hyprland.dispatch(`hl.dsp.focus({ workspace = ${modelData} })`)

                WinText {
                    anchors.centerIn: parent
                    text: btn.modelData
                    color: btn.ws?.urgent ? Theme.titleActive : Theme.text
                    font.bold: btn.ws?.urgent ?? false
                }
            }
        }
    }
}
