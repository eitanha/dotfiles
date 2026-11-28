// Interface name, or an em dash when the cable is out.

import qs.services

BarLabel {
    text: NetInfo.connected ? NetInfo.iface : "—"
}
