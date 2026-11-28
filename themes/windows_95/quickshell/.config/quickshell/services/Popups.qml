// The taskbar's popups (and the Start menu) share one Hyprland focus grab,
// held here: it covers whichever one is open plus its taskbar, so a click
// anywhere else closes it, while the taskbar's buttons can still toggle it.
// One grab, not one per popup: releasing one grab and taking another right
// after raced, and the old grab's "cleared" closed the newly opened popup.
// Opening a popup also closes the previous one.
//
// The grab's `active` is set imperatively, not bound: the grab writes
// `active = false` itself when cleared, which would break a binding.
// A clear caused by slurp (the region screenshot overlay) doesn't close the
// popup: the grab is retaken once slurp exits.

pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick

Singleton {
    id: root

    property var current: null      // the open (or last opened) popup window
    property var bar: null          // the taskbar it hangs from

    // grab only once the popup's surface is mapped: a grab taken before
    // that doesn't cover it, so clicks inside would count as outside
    readonly property bool wanted: current !== null && current.visible === true
        && current.backingWindowVisible === true
    onWantedChanged: sync()

    function opened(window: var, taskbar: var): void {
        bar = taskbar;
        current = window;
        sync();
    }

    function sync(): void {
        grab.active = wanted && !slurpWait.running;
    }

    HyprlandFocusGrab {
        id: grab
        windows: root.current === null ? [] : root.bar === null ? [root.current] : [root.current, root.bar]
        onCleared: {
            // released by us (popup closed): nothing to do
            if (!root.wanted)
                return;
            slurpCheck.popup = root.current;
            slurpCheck.running = true;
        }
    }

    // cleared: close the popup, unless a screenshot selection is under way
    Process {
        id: slurpCheck
        property var popup: null    // the popup whose grab was cleared
        command: ["pidof", "slurp"]
        onExited: code => {
            if (code === 0)
                slurpWait.start();
            else if (popup)
                popup.visible = false;
        }
    }

    // poll until slurp is gone, then take the grab back
    Timer {
        id: slurpWait
        interval: 250
        repeat: true
        onTriggered: slurpPoll.running = true
        onRunningChanged: if (!running) root.sync()
    }

    Process {
        id: slurpPoll
        command: ["pidof", "slurp"]
        onExited: code => { if (code !== 0) slurpWait.stop(); }
    }
}
