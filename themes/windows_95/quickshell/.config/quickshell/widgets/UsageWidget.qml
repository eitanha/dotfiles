// CPU / RAM / GPU / TEMP on one button: a label, the value and an LED
// meter for each. Click for the System Monitor.

import QtQuick
import qs
import qs.services

WinButton {
    id: root

    // value -1 means "not known yet" and renders as "--"
    component Stat: Row {
        id: stat
        required property string label
        required property int value
        required property int level
        property string unit: "%"
        property real meter: value      // 0-100 fill (temperature maps its own)

        height: parent.height
        spacing: 2 * Theme.u

        WinText {
            anchors.verticalCenter: parent.verticalCenter
            text: stat.label
            color: Theme.shadow
            font.pixelSize: Theme.fontSizeSmall
        }

        WinText {
            anchors.verticalCenter: parent.verticalCenter
            // fixed width, so the tray doesn't shift as numbers change
            width: widest.width
            text: stat.value < 0 ? "--" : stat.value + stat.unit
            horizontalAlignment: Text.AlignRight

            TextMetrics {
                id: widest
                font.family: Theme.fontName
                font.pixelSize: Theme.fontSize
                text: "100" + stat.unit
            }
        }

        LedMeter {
            anchors.verticalCenter: parent.verticalCenter
            value: stat.meter
            level: stat.level
        }
    }

    implicitWidth: row.implicitWidth + 2 * (inset + padding) + Theme.u
    checked: popup.visible
    onClicked: popup.visible = !popup.visible

    Connections {
        target: TaskbarIpc
        function onPopupToggled(name: string): void {
            if (name === "usage" && TaskbarIpc.onFocusedMonitor(root))
                popup.visible = !popup.visible;
        }
    }

    Row {
        id: row
        height: parent.height
        spacing: 5 * Theme.u

        Stat { label: "CPU"; value: CpuInfo.usage; level: CpuInfo.level }
        Stat { label: "RAM"; value: MemInfo.usage; level: MemInfo.level }
        Stat { label: "GPU"; value: GpuInfo.usage; level: GpuInfo.level }
        // 30-100°C across the meter
        Stat { label: "TMP"; value: TempInfo.temperature; level: TempInfo.level; unit: "°C"
               meter: (TempInfo.temperature - 30) / 70 * 100 }
    }

    Tooltip {
        anchor.item: root
        hovered: root.containsMouse && !popup.visible
        text: "System Monitor"
    }

    UsagePopup {
        id: popup
        anchorItem: root
    }
}
