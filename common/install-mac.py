#!/usr/bin/env python3
"""common/install-mac.py: the macOS install, run by ./install.sh on a Mac.

Only the terminal setup, always in gruvbox: nvim, kitty, zsh, Claude Code,
herdr, fastfetch and bat. No Hyprland, quickshell, GTK, SDDM or `theme`
switcher. Dependencies come from airgap/deps.toml's [mac.*] tables.

  ./install.sh [--no-brew] [--dry-run]

  --no-brew   don't install dependencies, only link the configs
  --dry-run   print what would change, change nothing
"""

import argparse
import shutil
import subprocess
import sys
import time
import tomllib
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "lib"))
from dotfiles import (COMMON, HERDR_CONFIG, HOME, REPO, THEMES, have, kill, package_dirs,  # noqa: E402
                      stow, unfold_shared, write_herdr_config)

MAC_COMMON = ["bat", "claude", "fastfetch", "herdr", "kitty", "nvim", "zsh"]
THEME = THEMES / "gruvbox"
THEME_PACKAGES = [p for p in package_dirs(THEME) if p in MAC_COMMON]
STOW_DIRS = [COMMON / p for p in MAC_COMMON] + [THEME / p for p in THEME_PACKAGES]
DEPS = REPO / "airgap/deps.toml"
STAMP = time.strftime("%Y%m%d-%H%M%S")

dry_run = False
_done: set[str] = set()


def act(msg: str, fn=None) -> None:
    """Print a change, and make it unless this is a dry run (then only once)."""
    if msg in _done:
        return
    _done.add(msg)
    print(("would " if dry_run else "") + msg)
    if fn and not dry_run:
        fn()


# --- dependencies ------------------------------------------------------------

def brew_install(flag: str, name: str) -> None:
    """A failed install (e.g. a font already in ~/Library/Fonts) is reported, not fatal."""
    if subprocess.run(["brew", "install", flag, name]).returncode != 0:
        print(f"install-mac: brew install {name} failed, carrying on")


def install_deps() -> None:
    mac = tomllib.loads(DEPS.read_text()).get("mac", {})
    if not have("brew"):
        print("install-mac: Homebrew not found, skipping dependencies (https://brew.sh)")
    else:
        for kind, flag in (("brew", "--formula"), ("cask", "--cask")):
            installed = set(subprocess.run(["brew", "list", flag, "-1"],
                                           capture_output=True, text=True).stdout.split())
            for name in mac.get(kind, {}):
                # python is installed as python@3.x
                if name in installed or any(i.startswith(name + "@") for i in installed):
                    continue
                act(f"brew install {flag} {name}", lambda: brew_install(flag, name))
    for path, url in mac.get("git", {}).items():
        target = HOME / path
        if not target.exists():
            act(f"git clone {url} ~/{path}",
                lambda: subprocess.run(["git", "clone", "--depth", "1", url, str(target)], check=True))
    for crate in mac.get("cargo", {}):
        if have(crate) or (HOME / ".cargo/bin" / crate).exists():
            continue
        if have("cargo"):
            act(f"cargo install {crate}",
                lambda: subprocess.run(["cargo", "install", crate], check=True))
        else:
            print(f"install-mac: {crate} needs cargo (install rustup), skipping")
    for name, note in mac.get("manual", {}).items():
        if not have(name) and not (HOME / ".local/bin" / name).exists():
            print(f"install-mac: {name} isn't installed: {note}")


# --- clearing the way for stow -----------------------------------------------

def ours(path: Path) -> bool:
    """Whether `path` resolves into one of the packages we stow."""
    real = path.resolve()
    return any(real == d or d in real.parents for d in STOW_DIRS)


def stale(link: Path) -> bool:
    """A symlink into a dotfiles checkout that isn't one of our packages:
    left over from the old layout (~/.dotfiles/gruvbox/<app>) or dangling."""
    if not link.is_symlink():
        return False
    if ours(link):
        return False
    real = link.resolve()
    return not real.exists() or REPO in real.parents or ".dotfiles" in real.parts


def back_up(path: Path) -> None:
    dest = path.with_name(f"{path.name}.pre-dotfiles-{STAMP}")
    act(f"move {path} to {dest.name} (in the way)", lambda: path.rename(dest))


def clear_targets() -> None:
    # old-layout links directly in ~ and ~/.config (~/.zshrc, ~/.config/nvim, ~/.config/zellij, ...)
    for parent in (HOME, HOME / ".config"):
        if parent.is_dir():
            for child in sorted(parent.iterdir()):
                if stale(child):
                    act(f"remove old link {child} -> {child.readlink()}", child.unlink)

    # every file a package places: stale links on its way, real files in its spot
    for pkg in STOW_DIRS:
        for src in sorted(pkg.rglob("*")):
            if src.is_dir():
                continue
            rel = src.relative_to(pkg)
            target = HOME / rel
            way = [*reversed(target.parents[:len(rel.parts) - 1]), target]
            old = next((p for p in way if stale(p)), None)
            if old:  # e.g. ~/.config/kitty -> ~/.dotfiles/gruvbox/kitty/...
                act(f"remove old link {old} -> {old.readlink()}", old.unlink)
            elif (target.is_symlink() or target.exists()) and not ours(target):
                back_up(target)

    # herdr's config.toml is generated, not stowed: a link there would be written through
    if HERDR_CONFIG.is_symlink():
        act(f"remove old link {HERDR_CONFIG} -> {HERDR_CONFIG.readlink()}", HERDR_CONFIG.unlink)
    elif HERDR_CONFIG.is_file() and "GENERATED by" not in HERDR_CONFIG.read_text():
        back_up(HERDR_CONFIG)


# --- main --------------------------------------------------------------------

def main() -> None:
    global dry_run
    parser = argparse.ArgumentParser(prog="install.sh", description=__doc__.split("\n\n")[1])
    parser.add_argument("--no-brew", action="store_true", help="don't install dependencies")
    parser.add_argument("--dry-run", action="store_true", help="print what would change, change nothing")
    args = parser.parse_args()
    dry_run = args.dry_run

    if not args.no_brew:
        install_deps()
    if not have("stow"):
        sys.exit("install-mac: GNU stow is required (brew install stow)")

    # real dirs, so stow links into them instead of folding all of ~/.config into the repo
    for d in (".config", ".local/bin", ".local/share", ".local/state"):
        if not (HOME / d).is_dir():
            act(f"mkdir ~/{d}", lambda d=d: (HOME / d).mkdir(parents=True, exist_ok=True))

    clear_targets()

    if dry_run:
        print("\nstow dry run (conflicts above would be cleared first):")
        for stow_dir, pkgs in ((COMMON, MAC_COMMON), (THEME, THEME_PACKAGES)):
            subprocess.run(["stow", "-n", "-v", "-d", str(stow_dir), "-t", str(HOME), *pkgs])
        return

    stow(COMMON, MAC_COMMON)
    unfold_shared(THEME_PACKAGES)  # kitty, nvim, ...: real dirs both sides link into
    stow(THEME, THEME_PACKAGES)
    print(f"stowed common: {' '.join(MAC_COMMON)}; gruvbox: {' '.join(THEME_PACKAGES)}")

    write_herdr_config(THEME)
    kill("kitty", "USR1")  # reload kitty's config
    print("install-mac: done (open shells and nvim pick it up when restarted)")


if __name__ == "__main__":
    main()
