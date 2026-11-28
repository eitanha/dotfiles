"""Shared helpers for the `theme` switcher and the themes' theme.py installers.

A theme is a directory themes/<name>/ with a theme.py that defines
`class Theme`, a BaseTheme (abstract: install() / uninstall()). Most themes
subclass StowTheme, the stow implementation, which stows every package
directory in the theme and reloads the desktop. They add their own steps
(start a bar, set a wallpaper, build something) around super().install() /
super().uninstall(). A theme that doesn't fit stow subclasses BaseTheme directly.
"""

from __future__ import annotations

import configparser
import json
import os
import shlex
import shutil
import subprocess
from abc import ABC, abstractmethod
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
COMMON = REPO / "common"
THEMES = REPO / "themes"
HOME = Path.home()
WALLPAPERS = HOME / "Pictures/Wallpapers"  # waypaper's folder
STATE = Path(os.environ.get("XDG_STATE_HOME", HOME / ".local/state")) / "dotfiles" / "theme"
HERDR_BASE = COMMON / "herdr/.config/herdr/base.toml"
HERDR_CONFIG = HOME / ".config/herdr/config.toml"


# --- process helpers ---------------------------------------------------------

def have(program: str) -> bool:
    return shutil.which(program) is not None


def run(*cmd: str, check: bool = True) -> subprocess.CompletedProcess:
    return subprocess.run(cmd, check=check)


def running(name: str) -> bool:
    return subprocess.run(["pgrep", "-x", name], capture_output=True).returncode == 0


def kill(name: str, signal: str = "TERM") -> None:
    subprocess.run(["pkill", f"-{signal}", "-x", name], capture_output=True)


def hyprland_instance() -> str | None:
    """The running Hyprland's instance signature, or None.

    HYPRLAND_INSTANCE_SIGNATURE can't be trusted: a shell that outlives a
    Hyprland session (herdr's server, tmux) keeps the dead one's, and hyprctl
    then talks to a socket nobody listens on. So ask hyprctl which instances
    are running: the inherited one if it's among them, else the newest.
    """
    if not have("hyprctl"):
        return None
    out = subprocess.run(["hyprctl", "instances", "-j"], capture_output=True, text=True).stdout
    try:
        instances = json.loads(out)
    except json.JSONDecodeError:
        return None
    live = [i["instance"] for i in sorted(instances, key=lambda i: i.get("time", 0), reverse=True)]
    if not live:
        return None
    inherited = os.environ.get("HYPRLAND_INSTANCE_SIGNATURE")
    return inherited if inherited in live else live[0]


def in_hyprland() -> bool:
    """True if Hyprland is running. Points HYPRLAND_INSTANCE_SIGNATURE at it,
    so every hyprctl (and anything else) started after this reaches it."""
    instance = hyprland_instance()
    if instance:
        os.environ["HYPRLAND_INSTANCE_SIGNATURE"] = instance
    return instance is not None


def spawn(cmd: str) -> None:
    """Start a long-running program detached from us.

    Under Hyprland it's launched by the compositor (like a login autostart),
    so it doesn't die with this process or inherit its environment.
    """
    if in_hyprland():
        lua = 'hl.dsp.exec_cmd("%s")' % cmd.replace("\\", "\\\\").replace('"', '\\"')
        if subprocess.run(["hyprctl", "-q", "dispatch", lua], capture_output=True).returncode == 0:
            return
    subprocess.Popen(cmd, shell=True, start_new_session=True,
                     stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


# --- wallpaper ---------------------------------------------------------------

def set_wallpaper(image: Path) -> None:
    """Link a theme's wallpaper into WALLPAPERS and make it waypaper's pick.

    waypaper shows it now and saves it, so `waypaper --restore` re-applies it
    at login. A real file already there under that name is left alone (and
    is what gets shown).
    """
    link = WALLPAPERS / image.name
    WALLPAPERS.mkdir(parents=True, exist_ok=True)
    if link.is_symlink():
        link.unlink()
    if link.exists():
        print(f"theme: {link} is not a link, leaving it as it is")
    else:
        link.symlink_to(image)
    if have("waypaper"):
        spawn(f"waypaper --wallpaper {shlex.quote(str(link))}")


def remove_wallpaper(image: Path) -> None:
    """Remove the link set_wallpaper() made."""
    link = WALLPAPERS / image.name
    if link.is_symlink() and link.readlink() == image:
        link.unlink()


# --- stow --------------------------------------------------------------------

def stow(stow_dir: Path, packages: list[str], *flags: str) -> None:
    if packages:
        run("stow", "-d", str(stow_dir), "-t", str(HOME), *flags, *packages)


def package_dirs(directory: Path) -> list[str]:
    """Every subdirectory is a stow package, except __pycache__ and dot/underscore dirs."""
    return sorted(
        d.name for d in directory.iterdir()
        if d.is_dir() and not d.name.startswith((".", "_"))
    )


def unfold_shared(packages: list[str]) -> None:
    """Restow common/ packages that share a name with these theme packages.

    Apps split across common/ and a theme (hypr: hyprland.lua from common,
    theme.lua from the theme) share a target dir. Stow can't unfold a link
    owned by another stow dir, so the common side is restowed with
    --no-folding: its dirs become real dirs both sides can link into.
    """
    shared = [p for p in packages if (COMMON / p).is_dir()]
    if shared:
        stow(COMMON, shared, "--no-folding", "-R")


# --- desktop reloads ---------------------------------------------------------

def reload_desktop() -> None:
    """Make running apps re-read their (just swapped) configs."""
    if in_hyprland():
        reload = subprocess.run(["hyprctl", "reload"], capture_output=True, text=True)
        if reload.returncode != 0 or reload.stdout.strip() != "ok":
            print(f"theme: hyprctl reload failed: {(reload.stdout + reload.stderr).strip()}")
    kill("kitty", "USR1")    # kitty: reload config
    kill("ghostty", "USR2")  # ghostty: reload config
    apply_gtk_theme()


def apply_gtk_theme() -> None:
    """GTK apps that are already running follow gsettings, not settings.ini."""
    ini = HOME / ".config/gtk-3.0/settings.ini"
    if not (ini.is_file() and have("gsettings")):
        return
    cfg = configparser.ConfigParser()
    cfg.read(ini)
    name = cfg.get("Settings", "gtk-theme-name", fallback=None)
    if name:
        subprocess.run(["gsettings", "set", "org.gnome.desktop.interface", "gtk-theme", name])


# --- generated configs -------------------------------------------------------

def write_herdr_config(theme_dir: Path | None) -> None:
    """herdr reads one config.toml with no include, so build it from parts:
    common/herdr's base.toml + the theme's herdr.toml ([theme] section).

    theme_dir=None writes the base alone (herdr falls back to its default
    theme). herdr.toml sits at the theme root, not in a package dir, so it
    isn't stowed. Running herdr servers reload it.
    """
    if not HERDR_BASE.is_file():
        return
    parts = [HERDR_BASE.read_text()]
    themed = theme_dir / "herdr.toml" if theme_dir else None
    if themed and themed.is_file():
        parts.append(themed.read_text())
    header = "# GENERATED by `theme set` from base.toml + the theme's herdr.toml; edits here are lost.\n\n"
    HERDR_CONFIG.parent.mkdir(parents=True, exist_ok=True)
    HERDR_CONFIG.write_text(header + "\n".join(parts))
    if have("herdr"):
        subprocess.run(["herdr", "server", "reload-config"], capture_output=True)


# --- theme classes -----------------------------------------------------------

class BaseTheme(ABC):
    """What the `theme` switcher sees: something that can install and uninstall itself.

    themes/<name>/theme.py must define `class Theme(BaseTheme)`, directly or
    through an implementation such as StowTheme. install() should raise on
    failure (the switcher then rolls back to the previous theme), and
    uninstall() must undo whatever install() did.
    """

    def __init__(self, directory: Path):
        self.dir = directory
        self.name = directory.name

    @abstractmethod
    def install(self) -> None: ...

    @abstractmethod
    def uninstall(self) -> None: ...

    def update(self) -> None:
        """Bring the installed theme up to date with the system (`theme update`,
        e.g. rebuild a plugin for an updated Hyprland). Nothing by default."""


class StowTheme(BaseTheme):
    """BaseTheme implemented with stow: every subdirectory of the theme dir is a
    package. Also writes the herdr config from the theme's herdr.toml."""

    @property
    def packages(self) -> list[str]:
        return package_dirs(self.dir)

    def install(self) -> None:
        unfold_shared(self.packages)
        stow(self.dir, self.packages)
        write_herdr_config(self.dir)
        reload_desktop()

    def uninstall(self) -> None:
        stow(self.dir, self.packages, "-D")
        write_herdr_config(None)
