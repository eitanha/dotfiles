"""gruvbox: stow packages + the quickshell bar + its wallpaper, and a
gruvbox-light poster login screen (_sddm/)."""

from pathlib import Path

from dotfiles import StowTheme, kill, remove_wallpaper, running, set_wallpaper, spawn

WALLPAPER = Path(__file__).parent / "cever.png"


class Theme(StowTheme):
    def install(self):
        super().install()
        if not running("quickshell"):
            spawn("quickshell")
        set_wallpaper(WALLPAPER)

    def uninstall(self):
        kill("quickshell")
        remove_wallpaper(WALLPAPER)
        super().uninstall()
