#!/usr/bin/env python3
"""hyprbars for the windows_95 theme: hyprland-plugins' hyprbars with
win95-buttons.patch (square 3D caption buttons with Win95's pixel glyphs) and
src/ (the 3D window frame), built against the installed Hyprland's headers.

../theme.py calls build_hyprbars() (`theme set`, and `theme update` at every
login). The source is always vendor/: upstream's hyprbars/ at one commit,
kept in this repo so machines that get Hyprland updates as packages only (an
airgap) can build too. When a build is needed and GitHub is reachable, the
build first refreshes vendor/ (vendor --build): it fetches the commit hyprpm
would pick for this Hyprland, and only if the patch applies and it builds
does that source replace vendor/ (and that build gets installed). Offline,
or when the fresh source doesn't build, it builds the vendor/ already there.
Commit vendor/ when it changes, to bring it along.

  python3 themes/windows_95/_hyprbars/hyprbars.py vendor [--build]

refreshes vendor/ by hand (--build: only if it also builds here).

Hyprland only loads a plugin built for its exact commit, so a build is per
Hyprland; vendor/ keeps building as long as the plugin API it uses hasn't
changed. All source and build dirs are temp dirs, deleted afterwards.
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
# None: build the plugins commit hyprpm would. A SHA here overrides that for
# the online source: a temporary workaround for when that commit breaks the
# build. Clear it once fixed.
PLUGINS_COMMIT: str | None = None
# bump when the build changes how it builds, to force a rebuild
BUILD_REV = 3
PATCH = HERE / "win95-buttons.patch"
# new files, copied into hyprbars/ (CMake builds every *.cpp there)
EXTRA_SRC = sorted((HERE / "src").iterdir())

VENDOR = HERE / "vendor"
VENDOR_SRC = VENDOR / "hyprbars"   # upstream's hyprbars/, untouched
VENDOR_COMMIT = VENDOR / "COMMIT"  # the hyprland-plugins commit it's from

# the build's scratch dirs are made (and removed) in here
BUILD_CACHE = HOME / ".cache/dotfiles"
# where earlier versions kept a full clone
OLD_SRC = BUILD_CACHE / "hyprland-plugins"
# builds are hyprbars-<hash>.so (Hyprland won't reload a path it already has
# loaded, so a rebuild needs a new one). CURRENT is read by theme.lua: line 1
# the build's path, line 2 the Hyprland commit it was built for.
HYPRBARS_DIR = HOME / ".local/share/dotfiles/hyprbars"
HYPRBARS_CURRENT = HYPRBARS_DIR / "current"

# git never prompts (an unreachable or private URL fails instead of hanging)
GIT_ENV = os.environ | {"GIT_TERMINAL_PROMPT": "0"}


def say(msg: str) -> None:
    print(f"windows_95: {msg}", flush=True)


# --- Hyprland ----------------------------------------------------------------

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
    any PLUGINS_COMMIT override. Not the plugins commit picked: that's only
    resolved when there's no build for this id (so no network otherwise)."""
    deps = f"{hyprland_commit()} {PLUGINS_COMMIT} {BUILD_REV} ".encode() + PATCH.read_bytes()
    for f in EXTRA_SRC:
        deps += f.name.encode() + f.read_bytes()
    return hashlib.sha256(deps).hexdigest()[:12]


def pick_commit(manifest: str, head: str, hyprland: str) -> str:
    """What hyprpm does: the plugins commit `manifest` (hyprpm.toml) pins for
    `hyprland`, else `head`, which is newer than every pinned Hyprland."""
    for pin in tomllib.loads(manifest).get("repository", {}).get("commit_pins", []):
        if len(pin) == 2 and pin[0] == hyprland:
            return pin[1]
    return head


# --- fetching ----------------------------------------------------------------

def online() -> bool:
    """Whether PLUGINS_REPO answers, quickly: in an airgap, don't hang on it."""
    try:
        return subprocess.run(["git", "ls-remote", "--exit-code", PLUGINS_REPO, "HEAD"],
                              capture_output=True, env=GIT_ENV, timeout=10).returncode == 0
    except subprocess.TimeoutExpired:
        return False


def git(src: Path, *args: str) -> str:
    return subprocess.run(["git", "-C", str(src), *args], capture_output=True, text=True,
                          check=True, env=GIT_ENV).stdout.strip()


def sparse_repo(src: Path) -> None:
    """An empty repo at `src` that checks out just hyprbars/ (and root files)."""
    run("git", "init", "-q", str(src))
    git(src, "remote", "add", "origin", PLUGINS_REPO)
    git(src, "sparse-checkout", "set", "hyprbars")


def fetch_commit(src: Path, commit: str) -> None:
    """Check out `commit` in sparse_repo `src`: that one commit, no history."""
    git(src, "fetch", "-q", "--depth", "1", "--filter=blob:none", "origin", commit)
    git(src, "checkout", "-q", "FETCH_HEAD")


def fetch_manifest(src: Path) -> tuple[str, str]:
    """(HEAD's hyprpm.toml, HEAD's commit), fetched into sparse_repo `src`:
    pick_commit's first two arguments."""
    git(src, "fetch", "-q", "--depth", "1", "--filter=blob:none", "origin", "HEAD")
    return git(src, "show", "FETCH_HEAD:hyprpm.toml"), git(src, "rev-parse", "FETCH_HEAD")


# --- building ----------------------------------------------------------------

def patch_applies(src: Path, check: bool = False) -> bool:
    """Apply PATCH to the checkout at `src` (only test it, with check)."""
    return subprocess.run(["git", "-C", str(src), "apply", *(["--check"] if check else []),
                           str(PATCH)], capture_output=check).returncode == 0


def unloadable(so: Path) -> bool:
    """False if `so` has STB_GNU_UNIQUE symbols: glibc never dlcloses such a
    library, so Hyprland's unload would leave the plugin's code and event
    listeners running on freed state (the patch builds with -fno-gnu-unique)."""
    if not have("readelf"):
        return True
    syms = subprocess.run(["readelf", "-W", "--dyn-syms", str(so)], capture_output=True, text=True).stdout
    return " UNIQUE " not in syms


def build_tree(src: Path, build: Path, out: Path, what: str) -> bool:
    """Patch the pristine hyprbars checkout in `src` (a git repo with hyprbars/
    in it), build it in `build` and copy the result to `out`. `what` names the
    source in messages."""
    if not patch_applies(src):
        say(f"{PATCH.name} doesn't apply to {what}")
        return False
    for f in EXTRA_SRC:
        shutil.copy(f, src / "hyprbars" / f.name)
    try:
        # outside hyprbars/: its CMakeLists globs *.cpp recursively, so a build
        # dir inside it would link CMake's own probe files into the .so
        run("cmake", "-S", str(src / "hyprbars"), "-B", str(build), "-DCMAKE_BUILD_TYPE=Release")
        run("cmake", "--build", str(build), "-j")
    except subprocess.CalledProcessError as e:
        say(f"hyprbars build failed at {what} ({e})")
        return False
    built = build / "libhyprbars.so"
    if not unloadable(built):
        say(f"hyprbars build at {what} has STB_GNU_UNIQUE symbols, so Hyprland "
            "couldn't unload it (and would crash on a later reload)")
        return False
    out.parent.mkdir(parents=True, exist_ok=True)
    tmp = out.with_suffix(".tmp")
    tmp.write_bytes(built.read_bytes())
    tmp.replace(out)
    return True


def scratch() -> tempfile.TemporaryDirectory:
    """A temp dir for one source + build; deleted on exit, built or not."""
    BUILD_CACHE.mkdir(parents=True, exist_ok=True)
    return tempfile.TemporaryDirectory(prefix="hyprbars-build-", dir=BUILD_CACHE)


def build_from(snapshot: Path, out: Path, what: str) -> bool:
    """Build a pristine hyprbars/ dir `snapshot` into `out` (see build_tree)."""
    with scratch() as tmp:
        src = Path(tmp, "src")
        run("git", "init", "-q", str(src))  # for git apply
        shutil.copytree(snapshot, src / "hyprbars")
        return build_tree(src, Path(tmp, "build"), out, what)


def vendor(out: Path | None = None) -> str | None:
    """Refresh vendor/ from GitHub: hyprbars/ at the commit hyprpm would pick
    for this Hyprland (or PLUGINS_COMMIT). With `out`, also build it into
    `out`. vendor/ is only replaced once the patch applies (and it built).
    The commit vendored, or None (vendor/ left as it was)."""
    if not online():
        say("hyprland-plugins unreachable, vendor/ left as it was")
        return None
    with scratch() as tmp:
        src = Path(tmp, "src")
        try:
            sparse_repo(src)
            commit = PLUGINS_COMMIT or pick_commit(*fetch_manifest(src), hyprland_commit())
            fetch_commit(src, commit)
        except (subprocess.CalledProcessError, tomllib.TOMLDecodeError) as e:
            say(f"couldn't fetch hyprland-plugins ({e}), vendor/ left as it was")
            return None
        what = f"hyprland-plugins {commit[:12]}"
        if not patch_applies(src, check=True):
            say(f"{PATCH.name} doesn't apply to {what}; rebase it (or set PLUGINS_COMMIT "
                "to a commit it applies to). vendor/ left as it was")
            return None
        if out and not build_from(src / "hyprbars", out, what):
            say("vendor/ left as it was")
            return None
        if vendored_commit() != commit:
            say(f"vendored {what}; commit {VENDOR}/ to bring it along")
        shutil.rmtree(VENDOR, ignore_errors=True)
        shutil.copytree(src / "hyprbars", VENDOR_SRC)
        VENDOR_COMMIT.write_text(commit + "\n")
    return commit


def vendored_commit() -> str | None:
    try:
        return VENDOR_COMMIT.read_text().strip() if VENDOR_SRC.is_dir() else None
    except OSError:
        return None


def build_vendored(so: Path) -> str | None:
    """Build vendor/ as it is into `so`. Its commit, or None."""
    commit = vendored_commit()
    if not commit:
        say(f"no vendored hyprbars source in {VENDOR}")
        return None
    say(f"building the vendored hyprland-plugins {commit[:12]}")
    return commit if build_from(VENDOR_SRC, so, f"vendored hyprland-plugins {commit[:12]}") else None


def build_hyprbars() -> bool:
    """Build the patched hyprbars for this Hyprland (once) and point
    HYPRBARS_CURRENT at it. False (and no title bars) if it can't be built."""
    missing = [p for p in ("git", "cmake", "pkg-config") if not have(p)]
    if missing:
        say(f"no title bars, missing {', '.join(missing)}")
        return False
    # earlier versions kept a full clone here; builds no longer keep any source
    shutil.rmtree(OLD_SRC, ignore_errors=True)
    if PLUGINS_COMMIT:
        say(f"PLUGINS_COMMIT override in effect ({PLUGINS_COMMIT[:12]}), "
            "hyprbars won't follow Hyprland updates until it's cleared")
    hyprland = hyprland_commit()
    so = HYPRBARS_DIR / f"hyprbars-{build_id()}.so"

    if not so.exists():
        say("building hyprbars (title bars)...")
        # refresh vendor/ and build it in one go; else build what vendor/ has
        commit = vendor(so) or build_vendored(so)
        if not commit:
            say(f"no title bars: hyprbars couldn't be built for Hyprland {hyprland[:12]}. "
                "On a machine with network (rebasing the patch if needed), run `theme update`, "
                "commit vendor/ and bring the dotfiles over")
            return False
        # which upstream commit this build is, for when it misbehaves
        so.with_suffix(".commit").write_text(commit + "\n")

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
    p = sub.add_parser("vendor", help="refresh vendor/ from GitHub (needs network)")
    p.add_argument("--build", action="store_true", help="only if it also builds here")
    sub.add_parser("build", help="what `theme set` does: build for this Hyprland if needed")
    args = parser.parse_args()
    if args.command == "vendor":
        if not args.build:
            return 0 if vendor() else 1
        with scratch() as tmp:
            return 0 if vendor(Path(tmp, "test.so")) else 1
    return 0 if build_hyprbars() else 1


if __name__ == "__main__":
    sys.exit(main())
