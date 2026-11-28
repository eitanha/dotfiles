// Workspace numbers: gray, green when focused, red when urgent.
//
// Moving to a new workspace arrives as "5 created" then "4 destroyed";
// rendering each event would flash a button in and out. So the row
// only refreshes its list once events have settled for a moment.

import Quickshell.Hyprland
import QtQuick
import qs

Row {
    id: root

    property var ids: []

    function refresh(): void {
        ids = Hyprland.workspaces.values.map(w => w.id).filter(id => id > 0);
    }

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

    Repeater {
        model: root.ids

        BarLabel {
            required property int modelData
            readonly property var ws: Hyprland.workspaces.values.find(w => w.id === modelData) ?? null

            padding: 12
            text: modelData
            color: ws?.urgent ? Theme.red : ws?.focused ? Theme.green : Theme.gray
            hoverColor: ws?.urgent ? Theme.redDark : ws?.focused ? Theme.greenBright : Theme.fg0
            // lua-config Hyprland takes Lua dispatch strings
            onClicked: Hyprland.dispatch(`hl.dsp.focus({ workspace = ${modelData} })`)
        }
    }
}
