"""gruvbox: stow packages + the quickshell bar + its wallpaper, and a login
screen (_sddm/: its config and wallpaper on top of sddm-astronaut-theme)."""

from pathlib import Path

from dotfiles import SDDM_THEMES, StowTheme, kill, remove_wallpaper, running, set_wallpaper, spawn

WALLPAPER = Path(__file__).parent / "cever.png"


class Theme(StowTheme):
    sddm_base = SDDM_THEMES / "sddm-astronaut-theme"
    # astronaut has its own on-screen keyboard toggle
    sddm_virtual_keyboard = True

    def install(self):
        super().install()
        if not running("quickshell"):
            spawn("quickshell")
        set_wallpaper(WALLPAPER)

    def uninstall(self):
        kill("quickshell")
        remove_wallpaper(WALLPAPER)
        super().uninstall()
