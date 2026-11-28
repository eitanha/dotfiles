// IPC for keybinds: open/close taskbar menus on the focused monitor.
//   qs ipc call startmenu toggle
//   qs ipc call taskbar toggle usage|network|calendar
// The widgets listen for these signals; the one on the focused monitor acts.

pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
    signal startMenuToggled()
    signal popupToggled(name: string)

    IpcHandler {
        target: "startmenu"
        function toggle(): void { startMenuToggled(); }
    }

    IpcHandler {
        target: "taskbar"
        function toggle(name: string): void { popupToggled(name); }
    }

    // true for the widget whose taskbar is on the focused monitor
    function onFocusedMonitor(item: var): bool {
        const window = item.QsWindow.window;
        return window !== null && Hyprland.focusedMonitor === Hyprland.monitorFor(window.screen);
    }
}
