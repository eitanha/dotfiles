// Network popup, opened from the interface name: download and upload
// cards with a 2-minute graph, then the connection details. Addresses
// and routes are only looked up while the popup is open.

import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs
import qs.services

BarPopup {
    id: popup

    property var details: []        // [label, value] rows

    // 1.2 MB, 340 KB, ... (decimal units, like browsers and download tools)
    function bytes(n: real): string {
        const units = ["B", "KB", "MB", "GB", "TB"];
        let i = 0;
        for (; n >= 1000 && i < units.length - 1; i++)
            n /= 1000;
        return `${n.toFixed(i === 0 ? 0 : 1)} ${units[i]}`;
    }

    // a rate as a percent of link speed, for the color scale
    function linkPercent(rate: real): real {
        return NetInfo.speed > 0 ? 100 * rate * 8 / (NetInfo.speed * 1e6) : 0;
    }

    // `ip -j` prints one JSON line per command: addresses, then routes
    Process {
        id: ip
        command: ["sh", "-c",
            `ip -j addr show dev ${NetInfo.iface}; ip -j route show default dev ${NetInfo.iface}`]
        stdout: StdioCollector {
            onStreamFinished: {
                const [addrs, routes] = text.trim().split("\n").map(l => JSON.parse(l));
                const link = addrs[0];
                const ips = family => link.addr_info
                    .filter(a => a.family === family && a.scope === "global")
                    .map(a => `${a.local}/${a.prefixlen}`).join(", ") || "none";

                popup.details = [
                    ["Status", `${link.operstate.toLowerCase()} · ${NetInfo.speed} Mb/s · MTU ${link.mtu}`],
                    ["IPv4", ips("inet")],
                    ["IPv6", ips("inet6")],
                    ["Gateway", routes.length ? `${routes[0].gateway} (${routes[0].protocol})` : "none"],
                    ["DNS", resolv.text().match(/^nameserver\s+\S+/gm)?.map(l => l.split(/\s+/)[1]).join(", ") ?? "none"],
                    ["MAC", link.address],
                ];
            }
        }
    }

    FileView {
        id: resolv
        path: "/etc/resolv.conf"
    }

    Timer {
        interval: 5000
        running: popup.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            resolv.reload();
            ip.running = true;
        }
    }

    StatCard {
        title: "Download"
        value: popup.linkPercent(NetInfo.rxRate)
        text: popup.bytes(NetInfo.rxRate) + "/s"
        history: NetInfo.rxHistory
        graphMax: Math.max(...NetInfo.rxHistory, 100e3)
        details: [`peak ${popup.bytes(Math.max(...NetInfo.rxHistory, 0))}/s · ${popup.bytes(NetInfo.rxTotal)} since boot`]
    }

    StatCard {
        title: "Upload"
        value: popup.linkPercent(NetInfo.txRate)
        text: popup.bytes(NetInfo.txRate) + "/s"
        history: NetInfo.txHistory
        graphMax: Math.max(...NetInfo.txHistory, 100e3)
        details: [`peak ${popup.bytes(Math.max(...NetInfo.txHistory, 0))}/s · ${popup.bytes(NetInfo.txTotal)} since boot`]
    }

    Card {
        title: "Connection"

        Repeater {
            model: popup.details

            RowLayout {
                required property var modelData

                Layout.fillWidth: true
                spacing: 12

                SmallText {
                    Layout.preferredWidth: 80
                    text: modelData[0]
                    color: Theme.gray
                }

                SmallText {
                    Layout.fillWidth: true
                    text: modelData[1]
                }
            }
        }
    }
}
