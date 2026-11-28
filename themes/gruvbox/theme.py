"""gruvbox: stow packages + the quickshell bar + its wallpaper."""

from dotfiles import HOME, StowTheme, have, kill, running, spawn

WALLPAPER = HOME / ".local/share/wallpapers/gruvbox.png"


class Theme(StowTheme):
    def install(self):
        super().install()
        if not running("quickshell"):
            spawn("quickshell")
        if have("waypaper"):
            # also saved as waypaper's pick, so `waypaper --restore` keeps it at login
            spawn(f"waypaper --wallpaper {WALLPAPER}")

    def uninstall(self):
        kill("quickshell")
        super().uninstall()
