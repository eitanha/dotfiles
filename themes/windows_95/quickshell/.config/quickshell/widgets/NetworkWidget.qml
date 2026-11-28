// The dial-up style network icon: its two little screens light up for
// download / upload traffic, gray when the cable is out. Click for status;
// right click for nm-applet's menu (its own tray icon is hidden).

import Quickshell
import Quickshell.Services.SystemTray
import QtQuick
import qs
import qs.services

WinButton {
    id: root

    // bytes/s that counts as "traffic" for the blinkenlights
    readonly property real threshold: 2e3
    readonly property bool rx: NetInfo.rxRate > threshold
    readonly property bool tx: NetInfo.txRate > threshold

    readonly property SystemTrayItem nmApplet: SystemTray.items.values.find(i => i.id === "nm-applet") ?? null

    implicitWidth: Theme.iconSize + 2 * (inset + padding) + Theme.u
    checked: popup.visible || nmMenu.visible
    onClicked: mouse => {
        if (mouse.button === Qt.RightButton) {
            if (nmApplet?.hasMenu)
                nmMenu.open();
        } else {
            popup.visible = !popup.visible;
        }
    }

    QsMenuAnchor {
        id: nmMenu
        menu: root.nmApplet?.menu ?? null
        anchor.item: root
        anchor.edges: Edges.Top
        anchor.gravity: Edges.Top
    }

    Connections {
        target: TaskbarIpc
        function onPopupToggled(name: string): void {
            if (name === "network" && TaskbarIpc.onFocusedMonitor(root))
                popup.visible = !popup.visible;
        }
    }

    AppIcon {
        anchors.centerIn: parent
        smooth: false
        name: !NetInfo.connected ? "network-offline"
            : root.rx && root.tx ? "network-transmit-receive"
            : root.rx ? "network-receive"
            : root.tx ? "network-transmit"
            : "network-idle"
    }

    Tooltip {
        anchor.item: root
        hovered: root.containsMouse && !popup.visible && !nmMenu.visible
        text: NetInfo.connected ? `${NetInfo.iface}: connected at ${NetInfo.speed} Mb/s` : `${NetInfo.iface}: cable unplugged`
    }

    NetworkPopup {
        id: popup
        anchorItem: root
    }
}
