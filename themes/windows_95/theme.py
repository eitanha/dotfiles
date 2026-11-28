"""windows_95: stow packages + the quickshell taskbar, wallpaper, fonts,
Chicago95 icons/cursor, hyprbars title bars, KDE/Qt (Dolphin) colors and style
and a "Welcome to Windows" login screen (_sddm/)."""

import configparser
import json
import subprocess
import sys
from pathlib import Path

from dotfiles import (HOME, STATE, StowTheme, have, in_hyprland, kill, remove_wallpaper, run,
                      set_wallpaper, spawn)

# title bars: building hyprbars, see _hyprbars/hyprbars.py
sys.path.insert(0, str(Path(__file__).parent / "_hyprbars"))
import hyprbars  # noqa: E402

WALLPAPER = Path(__file__).parent / "windows_95.png"
CURSOR_SIZE = "24"

# gsettings (org.gnome.desktop.interface) this theme sets. The values they
# had before are saved on install and put back on uninstall.
GSETTINGS = {
    "icon-theme": "Chicago95",
    "cursor-theme": "Chicago95",
    # W95FA is the taskbar's pixel font; it only covers basic Latin (no `,
    # no Cyrillic, ...) and is only crisp at its native size, so apps get
    # Liberation Sans: Arial's metrics, the face Win95 itself shipped
    "font-name": "Liberation Sans 10",
    "color-scheme": "prefer-light",
}
SAVED = STATE.parent / "windows_95-gsettings.json"

# KDE/Qt apps (Dolphin). With no Qt platform theme they read ~/.config/kdeglobals
# themselves: KStyleManager the widget style, KIconTheme the icons and
# KColorSchemeManager the colors. Qt's built-in "windows" style is the classic
# Win95 3D look. The colors are Windows95.colors' keys (the file is also stowed,
# so the scheme shows up in Dolphin's menu). Old values are saved like GSETTINGS.
COLOR_SCHEME = Path(__file__).parent / "kde/.local/share/color-schemes/Windows95.colors"
KDE_SETTINGS = {
    # KStyleManager reads [General], Plasma's own tools [KDE]
    ("General", "widgetStyle"): "windows",
    ("KDE", "widgetStyle"): "windows",
    ("Icons", "Theme"): "Chicago95",
    ("UiSettings", "ColorScheme"): "Windows95",
}
KDE_SAVED = STATE.parent / "windows_95-kdeglobals.json"


def gsettings(*args: str) -> str:
    if not have("gsettings"):
        return ""
    out = subprocess.run(["gsettings", *args[:1], "org.gnome.desktop.interface", *args[1:]],
                         capture_output=True, text=True)
    return out.stdout.strip()


def kde_settings() -> dict[tuple[str, str], str]:
    """KDE_SETTINGS plus every key in COLOR_SCHEME."""
    scheme = configparser.ConfigParser(interpolation=None)
    scheme.optionxform = str  # KDE keys are case-sensitive
    scheme.read(COLOR_SCHEME)
    settings = {(group, key): value for group in scheme.sections()
                for key, value in scheme[group].items()}
    return settings | KDE_SETTINGS


def kdeglobals(tool: str, group: str, key: str, *args: str) -> str:
    """Run kreadconfig6 / kwriteconfig6 on one kdeglobals key."""
    return subprocess.run([tool, "--file", "kdeglobals", "--group", group, "--key", key, *args],
                          capture_output=True, text=True).stdout.strip()


def set_cursor(name: str) -> None:
    if in_hyprland():
        subprocess.run(["hyprctl", "setcursor", name, CURSOR_SIZE], capture_output=True)


class Theme(StowTheme):
    def update(self):
        """Rebuild hyprbars if Hyprland changed (run at every login by
        theme.lua), and reload so the new build gets loaded."""
        current = hyprbars.HYPRBARS_CURRENT
        before = current.read_text() if current.exists() else None
        built = hyprbars.build_hyprbars()
        if not in_hyprland():
            return
        if not built:
            subprocess.run(["hyprctl", "notify", "0", "15000", "0",
                            "windows_95: title bars couldn't be built for this Hyprland. "
                            "Run `theme update` in a terminal to see why"], capture_output=True)
        elif current.read_text() != before:
            subprocess.run(["hyprctl", "reload"], capture_output=True)

    def install(self):
        # real dirs, so stow links our fonts / icon theme into them instead of
        # folding all of ~/.local/share/{fonts,icons} into the repo
        for shared in ("fonts", "icons"):
            (HOME / ".local/share" / shared).mkdir(parents=True, exist_ok=True)
        # before super().install(): its `hyprctl reload` loads the plugin
        hyprbars.build_hyprbars()
        super().install()
        if have("fc-cache"):
            run("fc-cache", "-f", check=False)  # pick up the stowed fonts/

        if have("gsettings"):
            if not SAVED.exists():  # a re-install must not save our own values
                SAVED.parent.mkdir(parents=True, exist_ok=True)
                SAVED.write_text(json.dumps({k: gsettings("get", k) for k in GSETTINGS}))
            for key, value in GSETTINGS.items():
                gsettings("set", key, value)
        set_cursor(GSETTINGS["cursor-theme"])

        if have("kwriteconfig6"):
            settings = kde_settings()
            if not KDE_SAVED.exists():  # a re-install must not save our own values
                KDE_SAVED.parent.mkdir(parents=True, exist_ok=True)
                KDE_SAVED.write_text(json.dumps(
                    [[group, key, kdeglobals("kreadconfig6", group, key)]
                     for group, key in settings]))
            for (group, key), value in settings.items():
                kdeglobals("kwriteconfig6", group, key, value)

        # always restart: a running quickshell may be another theme's bar
        kill("quickshell")
        # without Hyprland's workspace token (see theme.lua's autostart)
        spawn("env -u HL_INITIAL_WORKSPACE_TOKEN quickshell")
        set_wallpaper(WALLPAPER)

    def uninstall(self):
        # (hyprbars unloads itself: the next theme's theme.lua doesn't load it)
        kill("quickshell")
        if SAVED.exists():
            saved = json.loads(SAVED.read_text())
            for key, value in saved.items():
                # `get` prints GVariant text ('Adwaita'); `set` accepts it back as-is
                if value:
                    gsettings("set", key, value)
            set_cursor(saved.get("cursor-theme", "").strip("'") or "default")
            SAVED.unlink()
        if KDE_SAVED.exists():
            for group, key, value in json.loads(KDE_SAVED.read_text()):
                # "" was unset (or empty) before: remove it
                kdeglobals("kwriteconfig6", group, key, *([value] if value else ["--delete"]))
            KDE_SAVED.unlink()
        remove_wallpaper(WALLPAPER)
        super().uninstall()
