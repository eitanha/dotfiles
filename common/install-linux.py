#!/usr/bin/env python3
"""common/install-linux.py: the Linux install, run by ./install.sh.

Stows every common/ package except the Mac-only ones, then activates a theme.

  ./install.sh [theme]     (default: gruvbox)
"""

import argparse
import os
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "lib"))
from dotfiles import COMMON, HOME, WALLPAPERS, have, package_dirs, stow  # noqa: E402

# the macOS desktop (common/install-mac.py stows these)
MAC_ONLY = ["aerospace", "borders", "sketchybar"]
THEME_CMD = COMMON / "bin/.local/bin/theme"


def main() -> None:
    parser = argparse.ArgumentParser(prog="install.sh", description=__doc__.split("\n\n")[1])
    parser.add_argument("theme", nargs="?", default="gruvbox", help="theme to activate (default: gruvbox)")
    args = parser.parse_args()

    if not have("stow"):
        sys.exit("install.sh: GNU stow is required")

    # where each theme links its wallpaper (waypaper's folder), and real dirs
    # so stow links into them: on a fresh home it would otherwise fold all of
    # ~/.local (or ~/.config) into the repo as one symlink, and everything
    # apps write there would land in common/
    for d in (WALLPAPERS, HOME / ".config", HOME / ".local/bin", HOME / ".local/share", HOME / ".local/state"):
        d.mkdir(parents=True, exist_ok=True)

    pkgs = [p for p in package_dirs(COMMON) if p not in MAC_ONLY]
    stow(COMMON, pkgs)
    print(f"stowed common: {' '.join(pkgs)}")

    os.execv(str(THEME_CMD), [str(THEME_CMD), "set", args.theme])


if __name__ == "__main__":
    main()
