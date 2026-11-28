"""windows_95: stow packages + the quickshell taskbar, wallpaper, fonts,
Chicago95 icons/cursor and (when hyprpm has it) hyprbars title bars."""

import json
import subprocess

from dotfiles import HOME, STATE, StowTheme, have, in_hyprland, kill, run, spawn

WALLPAPER = HOME / ".local/share/wallpapers/windows_95.png"
CURSOR_SIZE = "24"

# gsettings (org.gnome.desktop.interface) this theme sets. The values they
# had before are saved on install and put back on uninstall.
GSETTINGS = {
    "icon-theme": "Chicago95",
    "cursor-theme": "Chicago95",
    "font-name": "W95FA 11",
    "color-scheme": "prefer-light",
}
SAVED = STATE.parent / "windows_95-gsettings.json"


def gsettings(*args: str) -> str:
    if not have("gsettings"):
        return ""
    out = subprocess.run(["gsettings", *args[:1], "org.gnome.desktop.interface", *args[1:]],
                         capture_output=True, text=True)
    return out.stdout.strip()


def set_cursor(name: str) -> None:
    if in_hyprland():
        subprocess.run(["hyprctl", "setcursor", name, CURSOR_SIZE], capture_output=True)


def hyprpm(*args: str) -> bool:
    if not (have("hyprpm") and in_hyprland()):
        return False
    return subprocess.run(["hyprpm", *args], capture_output=True).returncode == 0


class Theme(StowTheme):
    def install(self):
        # real dirs, so stow links our fonts / icon theme into them instead of
        # folding all of ~/.local/share/{fonts,icons} into the repo
        for shared in ("fonts", "icons"):
            (HOME / ".local/share" / shared).mkdir(parents=True, exist_ok=True)
        super().install()
        if have("fc-cache"):
            run("fc-cache", "-f", check=False)  # pick up the stowed fonts/

        if not (hyprpm("enable", "hyprbars") and hyprpm("reload", "-n")):
            print("windows_95: hyprbars unavailable (see themes/windows_95/README.md), no title bars")

        if have("gsettings"):
            if not SAVED.exists():  # a re-install must not save our own values
                SAVED.parent.mkdir(parents=True, exist_ok=True)
                SAVED.write_text(json.dumps({k: gsettings("get", k) for k in GSETTINGS}))
            for key, value in GSETTINGS.items():
                gsettings("set", key, value)
        set_cursor(GSETTINGS["cursor-theme"])

        # always restart: a running quickshell may be another theme's bar
        kill("quickshell")
        spawn("quickshell")
        if have("waypaper"):
            # also saved as waypaper's pick, so `waypaper --restore` keeps it at login
            spawn(f"waypaper --wallpaper {WALLPAPER}")

    def uninstall(self):
        kill("quickshell")
        hyprpm("disable", "hyprbars")
        if SAVED.exists():
            saved = json.loads(SAVED.read_text())
            for key, value in saved.items():
                # `get` prints GVariant text ('Adwaita'); `set` accepts it back as-is
                if value:
                    gsettings("set", key, value)
            set_cursor(saved.get("cursor-theme", "").strip("'") or "default")
            SAVED.unlink()
        super().uninstall()
