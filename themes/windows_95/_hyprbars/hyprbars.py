#!/usr/bin/env python3
"""hyprbars for the windows_95 theme: hyprland-plugins' hyprbars with
win95-buttons.patch (square 3D caption buttons with Win95's pixel glyphs, and a
hand cursor over them) and src/ (the 3D window frame), built against the
installed Hyprland's headers.

../theme.py calls build_hyprbars() (`theme set`, and `theme update` at every
login). The source is upstream/: a full clone of hyprland-plugins (gitignored;
cloned on the first build). It carries every commit, so it builds offline
too: copy the dotfiles folder to bring it to an airgapped machine.

Update: when there's no build for this Hyprland (and patch), rebuild for
the plugins commit it requires:
  1. hyprpm.toml's pin for this Hyprland commit, as hyprpm does, else
  2. upstream's release tag for this Hyprland: v<version>, else (upstream
     only tags minor releases, and stopped adding pins after 0.56.2; patch
     releases keep the plugin API) v<major>.<minor>.0, else
  3. upstream's HEAD (a Hyprland too new to be tagged yet).
If upstream/ has neither 1 nor 2 it's fetched first (offline: what it has).
That commit is checked out of upstream/ into a temp worktree, patched (a
3-way apply, so the patch merges onto code that moved on since it was made),
built and the copy deleted.

  python3 themes/windows_95/_hyprbars/hyprbars.py fetch

fetches upstream/ by hand (say, before taking the dotfiles to an airgap).

Hyprland only loads a plugin built for its exact commit, so a build is per
Hyprland.
"""

import argparse
import hashlib
import os
import re
import shutil
import subprocess
import sys
import tempfile
import tomllib
from pathlib import Path

HERE = Path(__file__).resolve().parent
# run directly: find lib/dotfiles.py (imported from theme.py it's already there)
sys.path.insert(0, str(HERE.parents[2] / "lib"))
from dotfiles import HOME, have, in_hyprland, run  # noqa: E402

PLUGINS_REPO = "https://github.com/hyprwm/hyprland-plugins"
# None: build the plugins commit hyprpm would. A SHA here overrides that: a
# temporary workaround for when that commit breaks the build. Clear it once
# fixed.
PLUGINS_COMMIT: str | None = None
# bump when the build changes how it builds, to force a rebuild
BUILD_REV = 4
PATCH = HERE / "win95-buttons.patch"
# new files, copied into hyprbars/ (CMake builds every *.cpp there)
EXTRA_SRC = sorted((HERE / "src").iterdir())

# full clone of PLUGINS_REPO (gitignored). Only fetched: builds check their
# commit out into a temp worktree, never into this one.
UPSTREAM = HERE / "upstream"

# the build's scratch dirs are made (and removed) in here
BUILD_CACHE = HOME / ".cache/dotfiles"
# where earlier versions kept a full clone
OLD_SRC = BUILD_CACHE / "hyprland-plugins"
# builds are hyprbars-<hash>.so (Hyprland won't reload a path it already has
# loaded, so a rebuild needs a new one), each with a .commit next to it: the
# plugins commit it was built from. CURRENT is read by theme.lua: line 1 the
# build's path, line 2 the Hyprland commit it was built for.
HYPRBARS_DIR = HOME / ".local/share/dotfiles/hyprbars"
HYPRBARS_CURRENT = HYPRBARS_DIR / "current"

# git never prompts (an unreachable or private URL fails instead of hanging)
GIT_ENV = os.environ | {"GIT_TERMINAL_PROMPT": "0"}


def say(msg: str) -> None:
    print(f"windows_95: {msg}", flush=True)


# --- Hyprland ----------------------------------------------------------------

def hyprland_version() -> str:
    """The installed Hyprland's version, e.g. 0.57.2."""
    return subprocess.run(["pkg-config", "--modversion", "hyprland"],
                          capture_output=True, text=True).stdout.strip()


def hyprland_commit() -> str:
    """The commit of the installed Hyprland headers (what hyprpm.toml pins
    against), or their version if version.h has no hash."""
    def pkg(*args: str) -> str:
        return subprocess.run(["pkg-config", *args, "hyprland"],
                              capture_output=True, text=True).stdout.strip()
    # hyprland.pc has no includedir variable: look in its -I dirs
    for flag in pkg("--cflags").split():
        header = Path(flag.removeprefix("-I"), "src/version.h")
        if flag.startswith("-I") and header.is_file():
            m = re.search(r'GIT_COMMIT_HASH\s+"([0-9a-f]{40})"', header.read_text())
            if m:
                return m.group(1)
    return pkg("--modversion")


def build_id() -> str:
    """Hash of what a build depends on: the Hyprland headers, our changes and
    any PLUGINS_COMMIT override."""
    deps = f"{hyprland_commit()} {PLUGINS_COMMIT} {BUILD_REV} ".encode() + PATCH.read_bytes()
    for f in EXTRA_SRC:
        deps += f.name.encode() + f.read_bytes()
    return hashlib.sha256(deps).hexdigest()[:12]


# --- upstream/ ---------------------------------------------------------------

def git(*args: str) -> str:
    return subprocess.run(["git", "-C", str(UPSTREAM), *args], capture_output=True, text=True,
                          check=True, env=GIT_ENV).stdout.strip()


def fetch() -> bool:
    """Clone upstream/ if it's missing, else fetch it. False if GitHub can't
    be reached (upstream/ is left as it was)."""
    try:
        if not (UPSTREAM / ".git").is_dir():
            say(f"cloning {PLUGINS_REPO} into {UPSTREAM}")
            shutil.rmtree(UPSTREAM, ignore_errors=True)
            subprocess.run(["git", "clone", "-q", PLUGINS_REPO, str(UPSTREAM)], check=True,
                           env=GIT_ENV, timeout=300)
        else:
            say("fetching upstream/")
            subprocess.run(["git", "-C", str(UPSTREAM), "fetch", "-q", "--tags", "origin"], check=True,
                           env=GIT_ENV, timeout=300)
            # follow upstream's default branch if it ever changes
            git("remote", "set-head", "origin", "--auto")
        return True
    except (subprocess.CalledProcessError, subprocess.TimeoutExpired) as e:
        say(f"couldn't reach {PLUGINS_REPO} ({e}), upstream/ left as it was")
        return False


def has_commit(commit: str) -> bool:
    return (UPSTREAM / ".git").is_dir() and subprocess.run(
        ["git", "-C", str(UPSTREAM), "cat-file", "-e", f"{commit}^{{commit}}"],
        capture_output=True).returncode == 0


def pinned(hyprland: str) -> str | None:
    """The plugins commit upstream/'s hyprpm.toml (at its HEAD) pins for
    `hyprland`, if it pins one."""
    try:
        manifest = tomllib.loads(git("show", "origin/HEAD:hyprpm.toml"))
    except (subprocess.CalledProcessError, tomllib.TOMLDecodeError):
        return None
    for pin in manifest.get("repository", {}).get("commit_pins", []):
        if len(pin) == 2 and pin[0] == hyprland:
            return pin[1]
    return None


def tagged(version: str) -> str | None:
    """The plugins commit upstream/ tags for Hyprland `version`: v<version> if
    upstream tagged that patch release, else its minor's v<major>.<minor>.0."""
    m = re.match(r"(\d+)\.(\d+)\.", version + ".")
    for tag in [f"v{version}"] + ([f"v{m[1]}.{m[2]}.0"] if m else []):
        try:
            return git("rev-parse", "-q", "--verify", f"refs/tags/{tag}^{{commit}}")
        except subprocess.CalledProcessError:
            pass
    return None


def required_commit(hyprland: str) -> str | None:
    """The plugins commit to build for `hyprland` (or PLUGINS_COMMIT): its pin,
    else its release tag, else HEAD. Fetches upstream/ first if it has
    neither the pin nor the tag. None if it can't be found."""
    if PLUGINS_COMMIT:
        if not has_commit(PLUGINS_COMMIT):
            fetch()
        return PLUGINS_COMMIT if has_commit(PLUGINS_COMMIT) else None

    version = hyprland_version()
    def lookup() -> str | None:
        if pin := pinned(hyprland):
            return pin
        if tag := tagged(version):
            say(f"hyprpm.toml has no pin for Hyprland {version}, using its release tag")
            return tag
        return None

    # neither in what upstream/ has: a pin or tag may have been added since,
    # and else it's HEAD, which should be upstream's latest
    commit = lookup()
    if not commit:
        fetch()
        commit = lookup()
    if not commit:
        try:
            commit = git("rev-parse", "origin/HEAD")
        except subprocess.CalledProcessError:
            return None
        say(f"no pin or release tag for Hyprland {version}, using upstream's HEAD")
    return commit if has_commit(commit) else None


# --- building ----------------------------------------------------------------

def unloadable(so: Path) -> bool:
    """False if `so` has STB_GNU_UNIQUE symbols: glibc never dlcloses such a
    library, so Hyprland's unload would leave the plugin's code and event
    listeners running on freed state (the patch builds with -fno-gnu-unique)."""
    if not have("readelf"):
        return True
    syms = subprocess.run(["readelf", "-W", "--dyn-syms", str(so)], capture_output=True, text=True).stdout
    return " UNIQUE " not in syms


def build(commit: str, out: Path) -> bool:
    """Check `commit` out of upstream/ into a temp worktree, patch it, build
    it into `out` and delete the copy."""
    what = f"hyprland-plugins {commit[:12]}"
    say(f"building {what}")
    BUILD_CACHE.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="hyprbars-build-", dir=BUILD_CACHE) as tmp:
        src = Path(tmp, "src")
        git("worktree", "add", "-q", "--detach", str(src), commit)
        try:
            built = build_tree(src, Path(tmp, "build"), what)
            if not built:
                return False
            out.parent.mkdir(parents=True, exist_ok=True)
            tmp_out = out.with_suffix(".tmp")
            tmp_out.write_bytes(built.read_bytes())
            tmp_out.replace(out)
        finally:
            git("worktree", "remove", "--force", str(src))
    out.with_suffix(".commit").write_text(commit + "\n")
    return True


def build_tree(src: Path, build_dir: Path, what: str) -> Path | None:
    """Patch the worktree `src` and build its hyprbars/ in `build_dir`. The
    built .so, or None."""
    # 3-way: the patch's base blobs are in upstream/, so it merges onto a
    # commit whose code has moved on from the one it was made against
    if subprocess.run(["git", "-C", str(src), "apply", "-3", str(PATCH)]).returncode != 0:
        say(f"{PATCH.name} doesn't merge onto {what}: rebase it (or set PLUGINS_COMMIT "
            "to a commit it applies to)")
        return None
    for f in EXTRA_SRC:
        shutil.copy(f, src / "hyprbars" / f.name)
    try:
        # outside hyprbars/: its CMakeLists globs *.cpp recursively, so a build
        # dir inside it would link CMake's own probe files into the .so
        run("cmake", "-S", str(src / "hyprbars"), "-B", str(build_dir), "-DCMAKE_BUILD_TYPE=Release")
        run("cmake", "--build", str(build_dir), "-j")
    except subprocess.CalledProcessError as e:
        say(f"hyprbars build failed at {what} ({e})")
        return None
    built = build_dir / "libhyprbars.so"
    if not unloadable(built):
        say(f"hyprbars build at {what} has STB_GNU_UNIQUE symbols, so Hyprland "
            "couldn't unload it (and would crash on a later reload)")
        return None
    return built


def build_hyprbars() -> bool:
    """Build the patched hyprbars for this Hyprland (once) and point
    HYPRBARS_CURRENT at it. False (and no title bars) if it can't be built."""
    missing = [p for p in ("git", "cmake", "pkg-config") if not have(p)]
    if missing:
        say(f"no title bars, missing {', '.join(missing)}")
        return False
    # earlier versions kept a full clone here
    shutil.rmtree(OLD_SRC, ignore_errors=True)
    if PLUGINS_COMMIT:
        say(f"PLUGINS_COMMIT override in effect ({PLUGINS_COMMIT[:12]}), "
            "hyprbars won't follow Hyprland updates until it's cleared")
    hyprland = hyprland_commit()
    so = HYPRBARS_DIR / f"hyprbars-{build_id()}.so"

    if not so.exists():
        say("building hyprbars (title bars)...")
        commit = required_commit(hyprland)
        if not commit or not build(commit, so):
            say(f"no title bars: hyprbars couldn't be built for Hyprland {hyprland[:12]}. "
                "Run `theme update` on a machine with network (rebasing the patch if "
                "needed) and bring the dotfiles folder over with upstream/")
            return False

    HYPRBARS_CURRENT.write_text(f"{so}\n{hyprland}\n")
    # older builds: unload before the reload that loads `so`, so the two are
    # never loaded at once. Deleting after is safe: the mapping outlives the file.
    for old in HYPRBARS_DIR.glob("hyprbars-*.so"):
        if old != so:
            if in_hyprland():
                subprocess.run(["hyprctl", "plugin", "unload", str(old)], capture_output=True)
            old.unlink()
            old.with_suffix(".commit").unlink(missing_ok=True)
    return True


def main() -> int:
    parser = argparse.ArgumentParser(description="windows_95's hyprbars")
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("fetch", help="clone or fetch upstream/ (needs network)")
    sub.add_parser("build", help="what `theme set` does: build for this Hyprland if needed")
    args = parser.parse_args()
    if args.command == "fetch":
        return 0 if fetch() else 1
    return 0 if build_hyprbars() else 1


if __name__ == "__main__":
    sys.exit(main())
