// Window actions for the task buttons, as Hyprland (Lua config) dispatches.
//
// Hyprland has no minimize, so "minimized" windows are parked on the
// special workspace `special:minimized` (never shown: nothing toggles it)
// and moved back to the current workspace when restored.

pragma Singleton

import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick

Singleton {
    readonly property string minimizedWorkspace: "special:minimized"

    // the focused window's address ("0x..."). Tracked here rather than read
    // from Hyprland.activeToplevel, which stays unset until the first focus
    // change after the bar starts (e.g. right after `theme set`).
    property string activeAddress: ""

    function isActive(t: HyprlandToplevel): bool {
        return selector(t) === `address:${activeAddress}`;
    }

    Process {
        running: true
        command: ["hyprctl", "activewindow", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { activeAddress = JSON.parse(text).address ?? ""; } catch (e) {}
            }
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event: HyprlandEvent): void {
            if (event.name === "activewindowv2")
                activeAddress = event.data ? (event.data.startsWith("0x") ? event.data : "0x" + event.data) : "";
        }
    }

    function selector(t: HyprlandToplevel): string {
        const a = t.address;
        return `address:${a.startsWith("0x") ? a : "0x" + a}`;
    }

    function isMinimized(t: HyprlandToplevel): bool {
        return t.workspace?.name === minimizedWorkspace;
    }

    function focus(t: HyprlandToplevel): void {
        Hyprland.dispatch(`hl.dsp.focus({ window = "${selector(t)}" })`);
    }

    function minimize(t: HyprlandToplevel): void {
        Hyprland.dispatch(`hl.dsp.window.move({ workspace = "${minimizedWorkspace}", follow = false, window = "${selector(t)}" })`);
    }

    // back onto `workspaceId` (the bar's monitor's current one), then focus it
    function restore(t: HyprlandToplevel, workspaceId: int): void {
        Hyprland.dispatch(`hl.dsp.window.move({ workspace = ${workspaceId}, follow = false, window = "${selector(t)}" })`);
        focus(t);
    }

    function close(t: HyprlandToplevel): void {
        Hyprland.dispatch(`hl.dsp.window.close({ window = "${selector(t)}" })`);
    }

    // the window's icon name (for AppIcon), from its desktop entry
    function iconName(t: HyprlandToplevel): string {
        const appId = t.wayland?.appId ?? t.lastIpcObject?.class ?? "";
        return DesktopEntries.heuristicLookup(appId)?.icon ?? appId;
    }
}
