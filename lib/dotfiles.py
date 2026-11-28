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
import os
import shutil
import subprocess
from abc import ABC, abstractmethod
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
COMMON = REPO / "common"
THEMES = REPO / "themes"
HOME = Path.home()
STATE = Path(os.environ.get("XDG_STATE_HOME", HOME / ".local/state")) / "dotfiles" / "theme"


# --- process helpers ---------------------------------------------------------

def have(program: str) -> bool:
    return shutil.which(program) is not None


def run(*cmd: str, check: bool = True) -> subprocess.CompletedProcess:
    return subprocess.run(cmd, check=check)


def running(name: str) -> bool:
    return subprocess.run(["pgrep", "-x", name], capture_output=True).returncode == 0


def kill(name: str, signal: str = "TERM") -> None:
    subprocess.run(["pkill", f"-{signal}", "-x", name], capture_output=True)


def in_hyprland() -> bool:
    return bool(os.environ.get("HYPRLAND_INSTANCE_SIGNATURE")) and have("hyprctl")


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
        subprocess.run(["hyprctl", "reload"], capture_output=True)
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


class StowTheme(BaseTheme):
    """BaseTheme implemented with stow: every subdirectory of the theme dir is a package."""

    @property
    def packages(self) -> list[str]:
        return package_dirs(self.dir)

    def install(self) -> None:
        unfold_shared(self.packages)
        stow(self.dir, self.packages)
        reload_desktop()

    def uninstall(self) -> None:
        stow(self.dir, self.packages, "-D")
