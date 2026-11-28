// Gruvbox palette and shared metrics for the whole shell.
// Gray ladder: 1d2021 < 282828 (bg0) < 3c3836 (bg1) < 504945 (bg2) < 665c54

pragma Singleton

import Quickshell
import QtQuick

Singleton {
    // surfaces
    readonly property color bg0: "#282828"
    readonly property color bg1: "#3c3836"      // the bar
    readonly property color bg2: "#504945"      // hover fills
    readonly property color bg3: "#665c54"      // bar separators

    // foregrounds
    readonly property color fg: "#ebdbb2"
    readonly property color fg0: "#fbf1c7"      // hover raise
    readonly property color fg2: "#d5c4a1"      // resting power glyph
    readonly property color gray: "#928374"     // unfocused workspaces

    // accents
    readonly property color green: "#98971a"
    readonly property color greenBright: "#b8bb26"
    readonly property color red: "#fb4934"
    readonly property color redDark: "#cc241d"
    readonly property color yellow: "#fabd2f"
    readonly property color orange: "#fe8019"
    readonly property color aqua: "#8ec07c"
    readonly property color blue: "#83a598"
    readonly property color purple: "#d3869b"

    // popups
    readonly property color popupBg: bg0
    readonly property color popupBorder: bg2
    readonly property color popupHover: bg1

    // metrics
    // not the Mono variant: letters are identical, but icons keep their
    // natural width instead of being squeezed into one cell
    readonly property string fontName: "MesloLGS Nerd Font"
    readonly property int fontSize: 20
    readonly property int fontSizeSmall: 14
    readonly property int fontSizeLarge: 28
    readonly property int barHeight: 36
    readonly property int pillHeight: barHeight - 10    // hover capsules
    readonly property int hoverFadeMs: 150

    // a service's level (0 ok, 1 warning, 2 critical) as a color
    function levelColor(level: int, normal: color): color {
        return [normal, yellow, red][level];
    }

    // a 0-100 value as a color, blended along aqua > green > yellow > orange > red
    readonly property list<color> usageScale: [aqua, greenBright, yellow, orange, red]

    function usageColor(value: real): color {
        const t = Math.max(0, Math.min(value, 100)) / 100 * (usageScale.length - 1);
        const i = Math.min(Math.floor(t), usageScale.length - 2);
        const a = usageScale[i], b = usageScale[i + 1], f = t - i;
        return Qt.rgba(a.r + (b.r - a.r) * f, a.g + (b.g - a.g) * f, a.b + (b.b - a.b) * f, 1);
    }
}
