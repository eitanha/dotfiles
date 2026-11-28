// Power glyph; click opens the power menu.

import Quickshell
import QtQuick
import QtQuick.Layouts
import qs

BarPill {
    id: root

    active: menu.visible
    onClicked: menu.visible = !menu.visible

    PillLabel {
        text: ""      // nerd font power glyph
        color: Theme.fg2
    }

    BarPopup {
        id: menu
        anchor.item: root
        // right-aligned under the button, growing toward the screen center
        anchor.edges: Edges.Bottom | Edges.Right
        anchor.gravity: Edges.Bottom | Edges.Left
        implicitWidth: 212

        Column {
            Layout.fillWidth: true

            Repeater {
                model: [
                    ["Shutdown", ["systemctl", "poweroff"]],
                    ["Restart", ["systemctl", "reboot"]],
                    ["Lock", ["hyprlock"]],
                    ["Log out", ["uwsm", "stop"]],
                ]

                MouseArea {
                    required property var modelData
                    required property int index
                    width: parent.width
                    height: 40
                    hoverEnabled: true
                    onClicked: {
                        menu.visible = false;
                        Quickshell.execDetached(modelData[1]);
                    }

                    HoverFill {
                        anchors.fill: parent
                        hovered: parent.containsMouse
                        hoverColor: Theme.popupHover
                    }

                    // separator between the power and session items
                    Rectangle {
                        visible: index === 2
                        width: parent.width
                        height: 1
                        color: Theme.popupBorder
                    }

                    StyledText {
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData[0]
                    }
                }
            }
        }
    }
}
