// The Start button: a pixel Tux and a bold "Start". Opens the Start menu,
// also on `qs ipc call startmenu toggle` when this bar is on the focused monitor.

import Quickshell
import QtQuick
import qs
import qs.services

WinButton {
    id: root

    checked: menu.visible
    implicitWidth: row.implicitWidth + 2 * padding + 4 * Theme.u

    onClicked: menu.visible = !menu.visible

    Connections {
        target: TaskbarIpc
        function onStartMenuToggled(): void {
            if (TaskbarIpc.onFocusedMonitor(root))
                menu.visible = !menu.visible;
        }
    }

    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2 * Theme.u

        // pixel Tux (assets/), drawn at its native 24px so every pixel stays sharp
        Image {
            anchors.verticalCenter: parent.verticalCenter
            width: 12 * Theme.u
            height: 12 * Theme.u
            smooth: false
            source: Qt.resolvedUrl("../assets/tux.png")
        }

        WinText {
            anchors.verticalCenter: parent.verticalCenter
            text: "Start"
            font.bold: true
        }
    }

    StartMenu {
        id: menu
        barWindow: root.QsWindow.window
    }
}
