// Bottom taskbar: Start | workspaces | task buttons | tray + clock.

import Quickshell
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts
import qs.widgets

PanelWindow {
    id: bar

    required property ShellScreen modelData
    screen: modelData

    // the Hyprland monitor this bar sits on: its workspace's windows get buttons
    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(modelData)

    anchors {
        bottom: true
        left: true
        right: true
    }
    implicitHeight: Theme.barHeight
    color: Theme.face

    // the raised top edge: light, then white
    Rectangle {
        width: parent.width
        height: Theme.u
        color: Theme.light
    }
    Rectangle {
        y: Theme.u
        width: parent.width
        height: Theme.u
        color: Theme.white
    }

    RowLayout {
        anchors {
            fill: parent
            topMargin: 4 * Theme.u
            bottomMargin: 2 * Theme.u
            leftMargin: 2 * Theme.u
            rightMargin: 2 * Theme.u
        }
        spacing: 2 * Theme.u

        StartButton {
            Layout.preferredHeight: Theme.buttonHeight
        }

        Workspaces {
            Layout.preferredHeight: Theme.buttonHeight
            monitor: bar.monitor
        }

        TaskButtons {
            Layout.fillWidth: true
            Layout.preferredHeight: Theme.buttonHeight
            monitor: bar.monitor
        }

        Tray {
            Layout.preferredHeight: Theme.buttonHeight
        }
    }
}
