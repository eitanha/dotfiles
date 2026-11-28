// One button per window on this monitor's current workspace, plus the
// minimized ones. They share the row evenly, up to Win95's max width.
//
//   click the focused window's button  minimize it
//   click a minimized window's button  restore it here and focus it
//   click any other button             focus it
//   middle click                       close it

import Quickshell
import Quickshell.Hyprland
import QtQuick
import qs
import qs.services

Item {
    id: root

    required property HyprlandMonitor monitor

    readonly property var windows: Hyprland.toplevels.values.filter(t =>
        t.workspace && (t.workspace.id === monitor?.activeWorkspace?.id || Windows.isMinimized(t)))

    readonly property int spacing: 2 * Theme.u
    readonly property int buttonWidth: windows.length === 0 ? 0
        : Math.min(Theme.taskButtonMaxWidth, Math.floor((width - spacing * (windows.length - 1)) / windows.length))

    Row {
        height: parent.height
        spacing: root.spacing

        Repeater {
            model: root.windows

            WinButton {
                id: btn
                required property HyprlandToplevel modelData
                readonly property bool minimized: Windows.isMinimized(modelData)

                width: root.buttonWidth
                height: parent.height
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                hoverEnabled: true
                checked: Windows.isActive(modelData) && !minimized
                dithered: true

                onClicked: mouse => {
                    if (mouse.button === Qt.MiddleButton)
                        Windows.close(modelData);
                    else if (minimized)
                        Windows.restore(modelData, root.monitor.activeWorkspace.id);
                    else if (checked)
                        Windows.minimize(modelData);
                    else
                        Windows.focus(modelData);
                }

                Row {
                    anchors.fill: parent
                    spacing: 2 * Theme.u

                    AppIcon {
                        id: icon
                        anchors.verticalCenter: parent.verticalCenter
                        name: Windows.iconName(btn.modelData)
                    }

                    WinText {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - icon.width - parent.spacing
                        text: btn.modelData.title
                        font.bold: btn.checked
                    }
                }

                Tooltip {
                    anchor.item: btn
                    hovered: btn.containsMouse
                    text: btn.modelData.title
                }
            }
        }
    }
}
