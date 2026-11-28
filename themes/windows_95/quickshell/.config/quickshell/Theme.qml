// Win95 "Windows Standard" palette and the shell's metrics.

pragma Singleton

import Quickshell
import QtQuick

Singleton {
    // the 3D ladder every bevel is drawn from
    readonly property color white: "#ffffff"   // highlight
    readonly property color light: "#dfdfdf"   // light face edge
    readonly property color face: "#c0c0c0"    // button face
    readonly property color shadow: "#808080"
    readonly property color dark: "#000000"

    readonly property color text: "#000000"
    readonly property color textDisabled: "#808080"
    readonly property color selection: "#000080"     // highlighted menu item
    readonly property color selectionText: "#ffffff"
    readonly property color titleActive: "#000080"   // title bar gradient
    readonly property color titleActiveEnd: "#1084d0"
    readonly property color tooltip: "#ffffe1"
    readonly property color fieldBg: "#ffffff"

    // one Win95 pixel, in real pixels. Every bevel line and gap is a
    // multiple of it, so the look scales without going blurry.
    readonly property int u: 2

    readonly property string fontName: "W95FA"
    // the Start menu banner: heavy sans, like the original's Arial Black
    readonly property string bannerFontName: "Noto Sans"
    readonly property int fontSize: 18
    readonly property int fontSizeSmall: 16
    readonly property int fontSizeLarge: 28
    // Chicago95's icons are bitmaps at 16/24/32/48: 24 keeps them pixel-exact
    readonly property int iconSize: 12 * u

    // System Monitor graphs: Task Manager's green on black
    readonly property color graphBg: "#000000"
    readonly property color graphGrid: "#008040"
    readonly property color graphLine: "#00ff00"
    readonly property color warning: "#ffff00"
    readonly property color critical: "#ff0000"

    // a service's level (0 ok, 1 warning, 2 critical) as a meter color
    function levelColor(level: int): color {
        return [graphLine, warning, critical][level] ?? graphLine;
    }

    // Win95: a 28px bar = 2px top edge + 2px padding + 22px buttons + 2px
    readonly property int barHeight: 22 * u
    readonly property int buttonHeight: barHeight - 6 * u
    readonly property int taskButtonMaxWidth: 160 * u

    readonly property int tooltipDelayMs: 500
}
