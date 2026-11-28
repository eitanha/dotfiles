// "Network Status": download and upload graphs, then the connection
// details. Addresses and routes are only looked up while it's open.

import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs
import qs.services

WinPopup {
    id: popup

    title: `${NetInfo.iface} Status`
    icon: "network-wired"
    contentWidth: 220 * Theme.u

    property var details: []        // [label, value] rows

    // 1.2 MB, 340 KB, ... (decimal units, like browsers and download tools)
    function bytes(n: real): string {
        const units = ["B", "KB", "MB", "GB", "TB"];
        let i = 0;
        for (; n >= 1000 && i < units.length - 1; i++)
            n /= 1000;
        return `${n.toFixed(i === 0 ? 0 : 1)} ${units[i]}`;
    }

    component Small: WinText {
        font.pixelSize: Theme.fontSizeSmall
    }

    component RateBox: GroupBox {
        id: box
        property real rate
        property list<real> history
        property real total

        RowLayout {
            Layout.fillWidth: true
            spacing: 4 * Theme.u

            WinText {
                Layout.minimumWidth: 56 * Theme.u
                text: popup.bytes(box.rate) + "/s"
                font.pixelSize: Theme.fontSizeLarge
            }

            MonitorGraph {
                Layout.fillWidth: true
                Layout.preferredHeight: 24 * Theme.u
                values: box.history
                max: Math.max(...box.history, 100e3)
            }
        }

        Small {
            Layout.fillWidth: true
            text: `Peak ${popup.bytes(Math.max(...box.history, 0))}/s, ${popup.bytes(box.total)} since boot`
        }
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
                    .map(a => `${a.local}/${a.prefixlen}`).join(", ") || "None";

                popup.details = [
                    ["Status", `${link.operstate === "UP" ? "Connected" : "Disconnected"}, ${NetInfo.speed} Mb/s, MTU ${link.mtu}`],
                    ["IPv4", ips("inet")],
                    ["IPv6", ips("inet6")],
                    ["Gateway", routes.length ? `${routes[0].gateway} (${routes[0].protocol})` : "None"],
                    ["DNS", resolv.text().match(/^nameserver\s+\S+/gm)?.map(l => l.split(/\s+/)[1]).join(", ") ?? "None"],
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

    RateBox {
        title: "Received"
        rate: NetInfo.rxRate
        history: NetInfo.rxHistory
        total: NetInfo.rxTotal
    }

    RateBox {
        title: "Sent"
        rate: NetInfo.txRate
        history: NetInfo.txHistory
        total: NetInfo.txTotal
    }

    GroupBox {
        title: "Connection"

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: 4 * Theme.u
            rowSpacing: Theme.u

            Repeater {
                model: popup.details.reduce((all, row) => all.concat(row), [])

                Small {
                    required property string modelData
                    required property int index
                    Layout.fillWidth: index % 2 === 1
                    Layout.preferredWidth: index % 2 === 0 ? 34 * Theme.u : -1
                    text: index % 2 === 0 ? modelData + ":" : modelData
                    elide: Text.ElideRight
                }
            }
        }
    }
}
