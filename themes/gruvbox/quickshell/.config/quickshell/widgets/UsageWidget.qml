// CPU / RAM / GPU / TEMP row in one capsule, each behind a nerd font
// icon. Click for details.

import qs
import qs.services

BarPill {
    id: root

    // value -1 means "not known yet" and renders as "--"
    component Stat: PillLabel {
        required property int value
        required property int level
        property string unit: "%"

        padding: 4
        text: value < 0 ? "--" : value + unit
        widthText: "100" + unit
        color: Theme.levelColor(level, Theme.fg)
        hoverColor: level > 0 ? color : Theme.fg0   // warning colors stay put
    }

    active: popup.visible
    onClicked: popup.visible = !popup.visible

    // chip, memory stick, graphics card, thermometer
    Stat { icon: "";    iconColor: Theme.blue;        value: CpuInfo.usage; level: CpuInfo.level }
    Stat { icon: "";    iconColor: Theme.purple;      value: MemInfo.usage; level: MemInfo.level }
    Stat { icon: "\u{f08ae}"; iconColor: Theme.greenBright; value: GpuInfo.usage; level: GpuInfo.level }
    Stat { icon: "";    iconColor: Theme.orange;      value: TempInfo.temperature; level: TempInfo.level; unit: "°C" }

    UsagePopup {
        id: popup
        anchor.item: root
    }
}
