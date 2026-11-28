// Power glyph; click opens the power menu.

import Quickshell
import QtQuick
import qs

BarLabel {
    id: root
    text: ""
    color: Theme.fg2
    onClicked: menu.visible = !menu.visible

    PopupWindow {
        id: menu
        anchor.item: root
        anchor.edges: Edges.Bottom | Edges.Right
        anchor.gravity: Edges.Bottom | Edges.Left
        grabFocus: true     // click outside to close
        implicitWidth: 180
        implicitHeight: items.height
        color: Theme.popupBg

        Column {
            id: items
            width: parent.width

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
                        x: 24
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData[0]
                    }
                }
            }
        }
    }
}
