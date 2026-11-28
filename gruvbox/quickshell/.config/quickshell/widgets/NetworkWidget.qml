// Ethernet icon and interface name, or a gray icon and an em dash when
// the cable is out. Click for details.

import qs
import qs.services

BarPill {
    id: root

    active: popup.visible
    onClicked: popup.visible = !popup.visible

    PillLabel {
        icon: "\u{f0200}"       // ethernet port
        iconColor: NetInfo.connected ? Theme.aqua : Theme.gray
        text: NetInfo.connected ? NetInfo.iface : "—"
        color: NetInfo.connected ? Theme.fg : Theme.gray
    }

    NetworkPopup {
        id: popup
        anchor.item: root
    }
}
