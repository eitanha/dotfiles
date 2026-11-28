"""windows_95: stow packages + the quickshell taskbar, wallpaper, fonts,
Chicago95 icons/cursor, hyprbars title bars and KDE/Qt (Dolphin) colors and style."""

import configparser
import hashlib
import json
import shutil
import subprocess
from pathlib import Path

from dotfiles import (HOME, STATE, StowTheme, have, in_hyprland, kill, remove_wallpaper, run,
                      set_wallpaper, spawn)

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

# Title bars: hyprbars from hyprland-plugins, with _hyprbars/win95-buttons.patch
# (square 3D caption buttons with Win95's pixel glyphs). Built here against the
# installed Hyprland's headers, no hyprpm. theme.lua loads the .so with
# hl.plugin.load, so Hyprland unloads it by itself when another theme's
# theme.lua replaces ours. Bump PLUGINS_COMMIT when a Hyprland update breaks
# the build (hyprland-plugins' hyprpm.toml pins one per Hyprland release).
PLUGINS_REPO = "https://github.com/hyprwm/hyprland-plugins"
PLUGINS_COMMIT = "2e03a09a92ba8b0adcd2840a69d84ffc2174b886"
# bump when build_hyprbars() changes how it builds, to force a rebuild
BUILD_REV = 2
PATCH = Path(__file__).parent / "_hyprbars/win95-buttons.patch"
HYPRBARS_SRC = HOME / ".cache/dotfiles/hyprland-plugins"
# builds are hyprbars-<hash>.so (Hyprland won't reload a path it already has
# loaded, so a rebuild needs a new one); CURRENT holds the path for theme.lua
HYPRBARS_DIR = HOME / ".local/share/dotfiles/hyprbars"
HYPRBARS_CURRENT = HYPRBARS_DIR / "current"  # path also in theme.lua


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


def hyprbars_build_id() -> str:
    """Hash of what a build depends on: the Hyprland headers, the source, the patch."""
    version = subprocess.run(["pkg-config", "--modversion", "hyprland"],
                             capture_output=True, text=True).stdout.strip()
    deps = f"{version} {PLUGINS_COMMIT} {BUILD_REV} ".encode() + PATCH.read_bytes()
    return hashlib.sha256(deps).hexdigest()[:12]


def unloadable(so: Path) -> bool:
    """False if `so` has STB_GNU_UNIQUE symbols: glibc never dlcloses such a
    library, so Hyprland's unload would leave the plugin's code and event
    listeners running on freed state (the patch builds with -fno-gnu-unique)."""
    if not have("readelf"):
        return True
    syms = subprocess.run(["readelf", "-W", "--dyn-syms", str(so)], capture_output=True, text=True).stdout
    return " UNIQUE " not in syms


def build_hyprbars() -> bool:
    """Build the patched hyprbars for this Hyprland (once) and point
    HYPRBARS_CURRENT at it. False (and no title bars) if it can't be built."""
    missing = [p for p in ("git", "cmake", "pkg-config") if not have(p)]
    if missing:
        print(f"windows_95: no title bars, missing {', '.join(missing)}")
        return False
    so = HYPRBARS_DIR / f"hyprbars-{hyprbars_build_id()}.so"

    if not so.exists():
        print("windows_95: building hyprbars (title bars)...")
        src = str(HYPRBARS_SRC)
        # outside the source tree: hyprbars' CMakeLists globs *.cpp recursively,
        # so a build dir inside it would link CMake's own probe files into the .so
        build = f"{src}/build-hyprbars"
        try:
            if not (HYPRBARS_SRC / ".git").exists():
                HYPRBARS_SRC.parent.mkdir(parents=True, exist_ok=True)
                run("git", "clone", "-q", PLUGINS_REPO, src)
            if subprocess.run(["git", "-C", src, "cat-file", "-e", PLUGINS_COMMIT + "^{commit}"],
                              capture_output=True).returncode != 0:
                run("git", "-C", src, "fetch", "-q", "origin")
            run("git", "-C", src, "checkout", "-q", "--force", PLUGINS_COMMIT)
            run("git", "-C", src, "clean", "-q", "-fdx", "hyprbars")
            shutil.rmtree(build, ignore_errors=True)
            run("git", "-C", src, "apply", str(PATCH))
            run("cmake", "-S", f"{src}/hyprbars", "-B", build, "-DCMAKE_BUILD_TYPE=Release")
            run("cmake", "--build", build, "-j")
        except subprocess.CalledProcessError as e:
            print(f"windows_95: hyprbars build failed ({e}), no title bars")
            return False
        HYPRBARS_DIR.mkdir(parents=True, exist_ok=True)
        built = Path(build, "libhyprbars.so")
        if not unloadable(built):
            print("windows_95: hyprbars build has STB_GNU_UNIQUE symbols, so Hyprland "
                  "couldn't unload it (and would crash on a later reload); no title bars")
            return False
        tmp = so.with_suffix(".tmp")
        tmp.write_bytes(built.read_bytes())
        tmp.replace(so)

    HYPRBARS_CURRENT.write_text(str(so))
    # older builds: unload before the reload in super().install() loads `so`,
    # so the two are never loaded at once. Deleting after is safe: the mapping
    # outlives the file.
    for old in HYPRBARS_DIR.glob("hyprbars-*.so"):
        if old != so:
            if in_hyprland():
                subprocess.run(["hyprctl", "plugin", "unload", str(old)], capture_output=True)
            old.unlink()
    return True


class Theme(StowTheme):
    def install(self):
        # real dirs, so stow links our fonts / icon theme into them instead of
        # folding all of ~/.local/share/{fonts,icons} into the repo
        for shared in ("fonts", "icons"):
            (HOME / ".local/share" / shared).mkdir(parents=True, exist_ok=True)
        # before super().install(): its `hyprctl reload` loads the plugin
        build_hyprbars()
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
