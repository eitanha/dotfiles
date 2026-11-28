//@ pragma IconTheme Chicago95

// Entry point: one Taskbar per screen, added/removed as monitors come and go.

import Quickshell

ShellRoot {
    Variants {
        model: Quickshell.screens
        Taskbar {}
    }
}
