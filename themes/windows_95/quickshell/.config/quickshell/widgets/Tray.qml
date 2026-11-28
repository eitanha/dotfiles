// The right end of the taskbar: system usage, network, the apps' tray icons
// and the clock, each a raised button (Win95 drew a flat, sunken tray, but
// here everything in it is clickable). Tray icons: left click activates,
// right click opens the app's menu.

import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import QtQuick
import qs

Row {
    spacing: 2 * Theme.u

    UsageWidget {
        height: parent.height
    }

    NetworkWidget {
        height: parent.height
    }

    Repeater {
        // nm-applet's icon would duplicate NetworkWidget, which opens its menu instead
        model: SystemTray.items.values.filter(i => i.id !== "nm-applet")

        WinButton {
            id: item
            required property SystemTrayItem modelData

            height: parent.height
            implicitWidth: Theme.iconSize + 2 * (inset + padding) + Theme.u
            checked: menu.visible

            onClicked: mouse => {
                if (mouse.button === Qt.RightButton || modelData.onlyMenu) {
                    if (modelData.hasMenu)
                        menu.open();
                } else {
                    modelData.activate();
                }
            }

            IconImage {
                anchors.centerIn: parent
                implicitSize: Theme.iconSize
                source: item.modelData.icon
            }

            QsMenuAnchor {
                id: menu
                menu: item.modelData.menu
                anchor.item: item
                anchor.edges: Edges.Top
                anchor.gravity: Edges.Top
            }

            Tooltip {
                anchor.item: item
                hovered: item.containsMouse && !menu.visible
                text: item.modelData.tooltipTitle || item.modelData.title
            }
        }
    }

    ClockWidget {
        height: parent.height
    }
}
