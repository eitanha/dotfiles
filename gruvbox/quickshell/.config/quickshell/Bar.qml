// Top bar: workspaces | clock (centered) | usage, network, power.

import Quickshell
import QtQuick
import qs.widgets

PanelWindow {
    required property ShellScreen modelData
    screen: modelData

    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: Theme.barHeight
    color: Theme.bg1

    Workspaces {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
    }

    ClockWidget {
        anchors.centerIn: parent
    }

    Row {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter

        UsageWidget {}
        BarSeparator {}
        NetworkWidget {}
        BarSeparator {}
        PowerWidget {}
    }
}
