#!/usr/bin/env python3
"""Put the dotfiles and every package they need onto a drive (or any dir)
for an airgapped Arch machine.

  airgap/build.py build <dest>    fill (or update) <dest>: dotfiles/, packages/, README.md
  airgap/build.py check           which commands the configs run that deps.toml doesn't cover

What goes in comes from airgap/deps.toml. Each listed package is one of:
  official   in the official repos (the airgap's mirror has it): only listed
             in the README and in the dotfiles-deps meta-package
  custom     airgap/pkgbuilds/<name>/ (dotfiles-nvim-bundle)
  AUR        cloned from the AUR, along with the AUR-only packages it depends on

Each custom/AUR package becomes packages/<name>-<ver>.src.tar.gz
(`makepkg --allsource`): PKGBUILD, .SRCINFO and every source file, so it
builds offline. Packages whose build downloads more (cargo crates, Go modules,
npm packages) are built once here and that download is bundled in too. Then
each tarball is test-built inside a network namespace with no network. A
package that fails that test is reported.

Work is cached in ~/.cache/dotfiles-airgap: an unchanged package isn't
repacked. <dest>/packages/UPLOAD.txt lists what changed since the last run
against that dest, which is what to upload to the internal AUR.
"""

from __future__ import annotations

import argparse
import datetime
import hashlib
import json
import os
import re
import shlex
import shutil
import subprocess
import sys
import tarfile
import tempfile
import tomllib
import urllib.parse
import urllib.request
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parent
DEPS = HERE / "deps.toml"
PKGBUILDS = HERE / "pkgbuilds"
CACHE = Path(os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache")) / "dotfiles-airgap"
STATE = CACHE / "state.json"
AUR = "https://aur.archlinux.org"
META = "dotfiles-deps"
NVIM_BUNDLE = "dotfiles-nvim-bundle"
HYPRBARS = REPO / "themes/windows_95/_hyprbars"
NVIM_CONFIG = REPO / "common/nvim/.config/nvim"
# makedepends that mean the build downloads things makepkg doesn't know about
FETCHERS = {"cargo", "rust", "go", "npm", "nodejs", "yarn", "pnpm", "bun"}
SUMS = ["md5sums", "sha1sums", "sha224sums", "sha256sums", "sha384sums", "sha512sums", "b2sums", "cksums"]


def say(msg: str) -> None:
    print(f"airgap: {msg}", flush=True)


def die(msg: str) -> None:
    sys.exit(f"airgap: {msg}")


def run(cmd: list[str], **kw) -> subprocess.CompletedProcess:
    return subprocess.run(cmd, check=True, **kw)


def out(cmd: list[str], **kw) -> str:
    return subprocess.run(cmd, check=True, capture_output=True, text=True, **kw).stdout.strip()


def sha256(path: Path) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def rmtree(path: Path) -> None:
    """rm -rf, including Go's read-only module cache."""
    if path.exists():
        subprocess.run(["chmod", "-R", "u+w", str(path)], capture_output=True)
        shutil.rmtree(path)


# --- deps.toml ----------------------------------------------------------------

def read_deps() -> tuple[list[str], list[str], set[str]]:
    """deps.toml's (pacman packages, extra Mason packages as name or
    name@version, commands `check` ignores). Anything it doesn't expect is an
    error, so a typo can't silently change what a line means."""
    try:
        data = tomllib.loads(DEPS.read_text())
    except tomllib.TOMLDecodeError as e:
        die(f"{DEPS.name}: {e}")

    def table(value, where: str) -> dict:
        if not isinstance(value, dict):
            die(f"{DEPS.name}: [{where}] must be a table")
        return value

    if unknown := set(data) - {"packages", "mason", "ignore"}:
        die(f"{DEPS.name}: unknown section(s) {', '.join(sorted(unknown))} "
            "(expected [packages.<group>], [mason], [ignore])")
    pkgs: list[str] = []
    for group, entries in table(data.get("packages", {}), "packages").items():
        for name, note in table(entries, f"packages.{group}").items():
            if not isinstance(note, str):
                die(f"{DEPS.name}: [packages.{group}] {name} must be a note string, "
                    f"not {type(note).__name__} (a group can't hold groups)")
            if name in pkgs:
                die(f"{DEPS.name}: {name} is listed twice")
            pkgs.append(name)
    mason: list[str] = []
    for name, spec in table(data.get("mason", {}), "mason").items():
        if isinstance(spec, str):
            mason.append(name)
        elif isinstance(spec, dict) and set(spec) <= {"version", "note"} and isinstance(spec.get("version", ""), str):
            mason.append(f"{name}@{spec['version']}" if spec.get("version") else name)
        else:
            die(f'{DEPS.name}: [mason] {name} must be "note" or {{ version = "...", note = "..." }}')
    ignored = set(table(data.get("ignore", {}), "ignore"))
    return pkgs, mason, ignored


# --- resolving: official / custom / AUR --------------------------------------

def bare(dep: str) -> str:
    """'java-runtime>=11' -> 'java-runtime'"""
    return re.split(r"[<>=:]", dep, maxsplit=1)[0].strip()


_official: dict[str, str | None] = {}


def official(dep: str) -> str | None:
    """The official package that satisfies `dep` (a name, a provide, with or
    without a version constraint), or None."""
    if dep not in _official:
        r = subprocess.run(["pacman", "-Sddp", "--print-format", "%n", dep], capture_output=True, text=True)
        names = r.stdout.split()
        _official[dep] = names[0] if r.returncode == 0 and names else None
        if not _official[dep] and subprocess.run(["pacman", "-Sg", dep], capture_output=True).returncode == 0:
            _official[dep] = dep  # a group (base-devel)
    return _official[dep]


def aur_rpc(path: str, params: list[tuple[str, str]] | None = None) -> list[dict]:
    url = f"{AUR}/rpc/v5/{path}" + ("?" + urllib.parse.urlencode(params) if params else "")
    with urllib.request.urlopen(url, timeout=60) as r:
        data = json.load(r)
    if data.get("type") == "error":
        die(f"AUR: {data.get('error')}")
    return data["results"]


def aur_lookup(names: list[str]) -> dict[str, dict]:
    """name -> AUR package info, found by name or else by what it provides."""
    found: dict[str, dict] = {}
    for i in range(0, len(names), 100):
        for info in aur_rpc("info", [("arg[]", n) for n in names[i:i + 100]]):
            found[info["Name"]] = info
    for name in names:
        if name in found:
            continue
        providers = aur_rpc(f"search/{urllib.parse.quote(name)}", [("by", "provides")])
        if providers:
            best = max(providers, key=lambda p: p.get("NumVotes", 0))
            say(f"{name} isn't an AUR package, using {best['Name']} which provides it")
            found[name] = aur_rpc("info", [("arg[]", best["Name"])])[0]
    return found


def srcinfo(pkgbuild_dir: Path) -> dict[str, list[str]]:
    """The .SRCINFO keys of a PKGBUILD dir (makepkg --printsrcinfo)."""
    text = out(["makepkg", "--printsrcinfo"], cwd=pkgbuild_dir)
    info: dict[str, list[str]] = {}
    for line in text.splitlines():
        if " = " in line:
            k, v = line.strip().split(" = ", 1)
            info.setdefault(k, []).append(v)
    return info


class Plan:
    """What to put on the drive."""

    def __init__(self):
        self.listed: list[str] = []           # deps.toml, in order
        self.official: set[str] = set()       # needed at runtime
        self.build_tools: set[str] = set()    # official, only to build custom/AUR
        self.custom: dict[str, list[str]] = {}  # name -> its custom/AUR deps
        self.aur: dict[str, dict] = {}        # pkgbase -> info (+ "_needs": custom/AUR deps)
        self.name_to_base: dict[str, str] = {}

    def order(self) -> list[str]:
        """custom + AUR pkgbases, dependencies first."""
        needs = {b: info["_needs"] for b, info in self.aur.items()} | self.custom
        done: list[str] = []

        def visit(b: str, stack: tuple = ()):
            if b in done or b in stack:
                return
            for n in needs.get(b, []):
                visit(self.name_to_base.get(n, n), stack + (b,))
            done.append(b)

        for b in sorted(needs):
            visit(b)
        return done


def resolve(names: list[str]) -> Plan:
    """Sort deps.toml's packages, and everything custom/AUR ones depend on,
    into official / custom / AUR, breadth-first (one AUR query per level)."""
    plan = Plan()
    plan.listed = names
    custom = {d.name for d in PKGBUILDS.iterdir() if (d / "PKGBUILD").is_file()} if PKGBUILDS.is_dir() else set()
    # (dep, needed at runtime?, pkgbase that needs it or None for deps.toml)
    level: list[tuple[str, bool, str | None]] = [(n, True, None) for n in names]
    unresolved: list[str] = []

    def needs(parent: str | None, name: str) -> None:
        if parent:
            (plan.custom[parent] if parent in plan.custom else plan.aur[parent]["_needs"]).append(name)

    while level:
        following: list[tuple[str, bool, str | None]] = []
        to_aur: dict[str, list[tuple[bool, str | None]]] = {}
        for dep, runtime, parent in level:
            name = bare(dep)
            if name in plan.name_to_base:  # custom/AUR, already planned
                needs(parent, name)
            elif name in custom:
                info = srcinfo(PKGBUILDS / name)
                plan.custom[name] = []
                plan.name_to_base[name] = name
                needs(parent, name)
                following += [(d, True, name) for d in info.get("depends", [])]
                following += [(d, False, name) for d in info.get("makedepends", []) + info.get("checkdepends", [])]
            elif pkg := official(dep):
                (plan.official if runtime else plan.build_tools).add(pkg)
            else:
                to_aur.setdefault(name, []).append((runtime, parent))

        found = aur_lookup(list(to_aur)) if to_aur else {}
        for name, wanted_by in to_aur.items():
            info = found.get(name)
            if not info:
                parents = sorted({p for _, p in wanted_by if p})
                unresolved.append(name + (f" (needed by {', '.join(parents)})" if parents else ""))
                continue
            base = info["PackageBase"]
            new = base not in plan.aur
            if new:
                info["_needs"] = []
                plan.aur[base] = info
                following += [(d, True, base) for d in info.get("Depends", [])]
                following += [(d, False, base) for d in info.get("MakeDepends", []) + info.get("CheckDepends", [])]
            for n in [name, info["Name"], *map(bare, info.get("Provides", []))]:
                plan.name_to_base.setdefault(n, base)
            for _, parent in wanted_by:
                needs(parent, name)
        level = following

    if unresolved:
        die("not in the official repos, airgap/pkgbuilds or the AUR: " + ", ".join(unresolved))
    plan.build_tools -= plan.official
    return plan


# --- cache state --------------------------------------------------------------

def load_state() -> dict:
    return json.loads(STATE.read_text()) if STATE.exists() else {}


def save_state(state: dict) -> None:
    STATE.parent.mkdir(parents=True, exist_ok=True)
    STATE.write_text(json.dumps(state, indent=1, sort_keys=True))


def cached(state: dict, name: str, key: str) -> Path | None:
    entry = state.get(name)
    if entry and entry.get("key") == key and Path(entry["file"]).is_file():
        return Path(entry["file"])
    return None


def dated_version(state: dict, name: str, key: str) -> tuple[str, int]:
    """(pkgver, pkgrel) for a generated package: today's date, and a pkgrel
    that goes up when its contents change more than once a day."""
    today = datetime.date.today().strftime("%Y.%m.%d")
    entry = state.get(name, {})
    if entry.get("pkgver") == today:
        rel = entry.get("pkgrel", 1) + (entry.get("key") != key)
        return today, rel
    return today, 1


# --- packing -------------------------------------------------------------------

def makepkg_env(work: Path, **extra: str) -> dict[str, str]:
    """makepkg with every output dir inside `work`, whatever makepkg.conf says."""
    env = os.environ | {
        "SRCDEST": str(work), "SRCPKGDEST": str(work / "_out"), "PKGDEST": str(work / "_pkgs"),
        "BUILDDIR": str(work / "_build"), "LOGDEST": str(work / "_logs"),
    }
    for d in ("_out", "_pkgs", "_build", "_logs"):
        (work / d).mkdir(parents=True, exist_ok=True)
    return env | extra


def makepkg(work: Path, args: list[str], log: Path, env: dict[str, str], netns: bool = False) -> bool:
    cmd = ["makepkg", *args]
    if netns:  # no network: the airgap
        cmd = ["unshare", "-Un", "--map-current-user", *cmd]
    with open(log, "a") as f:
        f.write(f"\n$ {shlex.join(cmd)}\n")
        f.flush()
        r = subprocess.run(cmd, cwd=work, env=env, stdout=f, stderr=subprocess.STDOUT)
    return r.returncode == 0


OFFLINE_SNIPPET = r'''
# --- added by the dotfiles' airgap/build.py: build offline -------------------
# What this package's build would download (cargo crates, Go modules, npm
# packages) is bundled in airgap-fetch-cache.tar.gz; point the tools at it.
source+=("airgap-fetch-cache.tar.gz")
@SUMS@
_airgap_offline() {
  export CARGO_HOME="$srcdir/airgap-fetch-cache/cargo" CARGO_NET_OFFLINE=true
  export GOMODCACHE="$srcdir/airgap-fetch-cache/gomod" GOPROXY=off GOTOOLCHAIN=local
  export npm_config_cache="$srcdir/airgap-fetch-cache/npm" npm_config_offline=true
}
for _airgap_f in prepare build check package; do
  if declare -F "$_airgap_f" >/dev/null; then
    eval "_airgap_orig_$(declare -f "$_airgap_f")"
    eval "$_airgap_f() { _airgap_offline; _airgap_orig_$_airgap_f \"\$@\"; }"
  fi
done
unset _airgap_f
'''


def add_fetch_cache(work: Path, fetch: Path, log: Path) -> None:
    """Bundle `fetch` (what the online build downloaded) into the PKGBUILD."""
    tarball = work / "airgap-fetch-cache.tar.gz"
    with tarfile.open(tarball, "w:gz") as tar:
        tar.add(fetch, arcname="airgap-fetch-cache")
    info = srcinfo(work)
    present = [a for a in SUMS if a in info]
    data = tarball.read_bytes()
    algos = {"md5sums": "md5", "sha1sums": "sha1", "sha224sums": "sha224", "sha256sums": "sha256",
             "sha384sums": "sha384", "sha512sums": "sha512", "b2sums": "blake2b"}
    lines = [f"{a}+=('{hashlib.new(algos[a], data).hexdigest() if a in algos else 'SKIP'}')"
             for a in (present or ["sha256sums"])]
    snippet = OFFLINE_SNIPPET.replace("@SUMS@", "\n".join(lines))
    with open(work / "PKGBUILD", "a") as f:
        f.write(snippet)
    with open(log, "a") as f:
        f.write(f"\nbundled {tarball.name} ({len(data) >> 20} MiB)\n")


def pack(name: str, src: Path, key: str, state: dict, verify: bool, fetchers: bool) -> Path | None:
    """`src` (a PKGBUILD dir) -> a tested offline source tarball. None on failure."""
    if hit := cached(state, name, key):
        say(f"{name}: unchanged ({hit.name})")
        return hit
    say(f"{name}: packing")
    work = CACHE / "work" / name
    rmtree(work)
    shutil.copytree(src, work, ignore=shutil.ignore_patterns(".git"))
    log = CACHE / "logs" / f"{name}.log"
    log.parent.mkdir(parents=True, exist_ok=True)
    log.write_text("")

    if fetchers:
        # build once online, with the download caches inside `fetch`
        fetch = work / "_fetch"
        env = makepkg_env(work, CARGO_HOME=str(fetch / "cargo"), GOMODCACHE=str(fetch / "gomod"),
                          GOPATH=str(fetch / "gopath"), npm_config_cache=str(fetch / "npm"))
        if not makepkg(work, ["-f", "--nodeps", "--noconfirm"], log, env):
            say(f"{name}: FAILED to build (online). Missing makedepends here? See {log}")
            return None
        rmtree(fetch / "gopath")
        if any(p.is_dir() and any(p.iterdir()) for p in fetch.iterdir()):
            add_fetch_cache(work, fetch, log)
        rmtree(fetch)
        for d in ("_build", "_pkgs"):
            rmtree(work / d)

    (work / ".SRCINFO").write_text(out(["makepkg", "--printsrcinfo"], cwd=work) + "\n")
    if not makepkg(work, ["--allsource", "-f"], log, makepkg_env(work)):
        say(f"{name}: FAILED to make the source package. See {log}")
        return None
    tarball = next((work / "_out").glob("*.src.tar.gz"))

    if verify:
        with tempfile.TemporaryDirectory(prefix=f"verify-{name}-", dir=CACHE) as tmp:
            with tarfile.open(tarball) as tar:
                tar.extractall(tmp, filter="tar")
            vdir = next(p for p in Path(tmp).iterdir() if p.is_dir())
            empty = Path(tmp, "_empty")
            # a fresh machine: no cargo/go/npm caches to fall back on
            env = makepkg_env(vdir, CARGO_HOME=str(empty / "cargo"), GOMODCACHE=str(empty / "gomod"),
                              GOPATH=str(empty / "gopath"), npm_config_cache=str(empty / "npm"))
            if not makepkg(vdir, ["-f", "--nodeps", "--noconfirm"], log, env, netns=True):
                say(f"{name}: FAILED to build offline. See {log}")
                rmtree(empty)
                return None
            rmtree(empty)

    dest = CACHE / "out" / tarball.name
    dest.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy(tarball, dest)
    old = state.get(name, {}).get("file")
    if old and Path(old) != dest:
        Path(old).unlink(missing_ok=True)
    state[name] = state.get(name, {}) | {"key": key, "file": str(dest)}
    save_state(state)
    rmtree(work)
    say(f"{name}: ok ({dest.name})")
    return dest


def pack_aur(base: str, info: dict, state: dict, verify: bool, refresh_vcs: bool) -> Path | None:
    repo = CACHE / "aur" / base
    if (repo / ".git").is_dir():
        run(["git", "-C", str(repo), "pull", "-q", "--ff-only"])
    else:
        repo.parent.mkdir(parents=True, exist_ok=True)
        run(["git", "clone", "-q", f"{AUR}/{base}.git", str(repo)])
    key = "aur:" + out(["git", "-C", str(repo), "rev-parse", "HEAD"])
    if re.search(r"-(git|hg|svn|bzr|fossil)$", base) and refresh_vcs:
        key += ":" + datetime.date.today().isoformat()
    makedeps = {bare(d) for d in info.get("MakeDepends", [])}
    return pack(base, repo, key, state, verify, fetchers=bool(makedeps & FETCHERS))


# --- generated packages --------------------------------------------------------

def tree_hash(paths: list[Path], extra: str = "") -> str:
    h = hashlib.sha256(extra.encode())
    for p in paths:
        files = sorted(f for f in p.rglob("*") if f.is_file()) if p.is_dir() else [p]
        for f in files:
            h.update(str(f.relative_to(REPO)).encode() + f.read_bytes())
    return h.hexdigest()


def treesitter_parsers() -> list[str]:
    """The `local parsers = { ... }` list in lua/plugins/treesitter.lua."""
    text = (NVIM_CONFIG / "lua/plugins/treesitter.lua").read_text()
    m = re.search(r"local\s+parsers\s*=\s*\{(.*?)\}", text, re.S)
    if not m:
        die("couldn't find `local parsers = { ... }` in lua/plugins/treesitter.lua")
    return re.findall(r'"([^"]+)"', m[1])


def theme_nvim_dirs() -> list[Path]:
    return sorted(p for p in (REPO / "themes").glob("*/nvim/.config/nvim") if p.is_dir())


def build_nvim_data(dest: Path, mason_extra: list[str]) -> bool:
    """Fill `dest`/nvim (plugins, parsers, Mason) with a headless nvim run on
    throwaway XDG dirs, once per theme (each brings its own plugins)."""
    root = dest.parent
    data = root / "data"
    for theme in theme_nvim_dirs():
        config = root / "config"
        rmtree(config)
        shutil.copytree(NVIM_CONFIG, config / "nvim", symlinks=True)
        shutil.copytree(theme, config / "nvim", dirs_exist_ok=True, symlinks=True)
        env = os.environ | {
            "XDG_CONFIG_HOME": str(config), "XDG_DATA_HOME": str(data),
            "XDG_STATE_HOME": str(root / "state"), "XDG_CACHE_HOME": str(root / "cache"),
            "AIRGAP_PARSERS": ",".join(treesitter_parsers()), "AIRGAP_MASON_EXTRA": ",".join(mason_extra),
        }
        say(f"{NVIM_BUNDLE}: installing plugins for the {theme.parents[2].name} theme (headless nvim)")
        r = subprocess.run(["nvim", "--headless", "-c", f"luafile {HERE / 'nvim-bundle.lua'}"],
                           env=env, stdin=subprocess.DEVNULL, timeout=3600)
        print(flush=True)
        if r.returncode != 0:
            mason_log = root / "state/nvim/mason.log"
            if mason_log.is_file():
                say(f"{NVIM_BUNDLE}: last lines of Mason's log:")
                print("\n".join(mason_log.read_text().splitlines()[-25:]), flush=True)
            return False
    nvim = data / "nvim"
    for junk in ("mason/staging", "lazy/readme", "log"):
        rmtree(nvim / junk)
    for log in nvim.rglob("*.log"):
        log.unlink()
    # absolute links into the build dir -> relative
    for link in nvim.rglob("*"):
        if link.is_symlink() and str(t := Path(os.readlink(link))).startswith(str(nvim)):
            link.unlink()
            link.symlink_to(os.path.relpath(t, link.parent))
    (nvim / ".prefix").write_text(str(nvim))
    shutil.move(nvim, dest)
    return True


def pack_nvim_bundle(state: dict, mason_extra: list[str], verify: bool) -> Path | None:
    inputs = [NVIM_CONFIG, *theme_nvim_dirs(), PKGBUILDS / NVIM_BUNDLE, HERE / "nvim-bundle.lua"]
    key = "nvim:" + tree_hash(inputs, ",".join(mason_extra))
    if hit := cached(state, NVIM_BUNDLE, key):
        say(f"{NVIM_BUNDLE}: unchanged ({hit.name})")
        return hit
    pkgver, pkgrel = dated_version(state, NVIM_BUNDLE, key)
    with tempfile.TemporaryDirectory(prefix="nvim-bundle-", dir=CACHE) as tmp:
        src = Path(tmp, "pkg")
        shutil.copytree(PKGBUILDS / NVIM_BUNDLE, src)
        if not build_nvim_data(Path(tmp, "nvim"), mason_extra):
            say(f"{NVIM_BUNDLE}: FAILED (headless nvim, output above)")
            return None
        say(f"{NVIM_BUNDLE}: compressing")
        with tarfile.open(src / "nvim-data.tar.gz", "w:gz") as tar:
            tar.add(Path(tmp, "nvim"), arcname="nvim")
        rmtree(Path(tmp, "nvim"))
        sums = f"sha256sums=('{sha256(src / 'nvim-data.tar.gz')}' '{sha256(src / 'dotfiles-nvim-bundle-install')}')"
        pkgbuild = (src / "PKGBUILD").read_text()
        pkgbuild = re.sub(r"(?m)^pkgver=.*$", f"pkgver={pkgver}", pkgbuild)
        pkgbuild = re.sub(r"(?m)^pkgrel=.*$", f"pkgrel={pkgrel}", pkgbuild)
        pkgbuild = re.sub(r"(?m)^sha256sums=.*$", sums, pkgbuild)
        (src / "PKGBUILD").write_text(pkgbuild)
        got = pack(NVIM_BUNDLE, src, key, state, verify, fetchers=False)
    if got:
        state[NVIM_BUNDLE] |= {"pkgver": pkgver, "pkgrel": pkgrel}
        save_state(state)
    return got


META_PKGBUILD = """\
# Meta-package: everything the dotfiles need (airgap/deps.toml). Generated by
# airgap/build.py; edit deps.toml, not this.
pkgname={name}
pkgver={pkgver}
pkgrel={pkgrel}
pkgdesc="Everything the dotfiles need (generated from airgap/deps.toml)"
arch=('any')
license=('custom')
depends=({depends})

package() {{
  :
}}
"""


def pack_meta(plan: Plan, state: dict, verify: bool) -> Path | None:
    depends = "\n         ".join(f"'{d}'" for d in plan.listed)
    key = "meta:" + hashlib.sha256(depends.encode()).hexdigest()
    if hit := cached(state, META, key):
        say(f"{META}: unchanged ({hit.name})")
        return hit
    pkgver, pkgrel = dated_version(state, META, key)
    with tempfile.TemporaryDirectory(prefix="meta-", dir=CACHE) as tmp:
        Path(tmp, "PKGBUILD").write_text(META_PKGBUILD.format(
            name=META, pkgver=pkgver, pkgrel=pkgrel, depends=depends))
        got = pack(META, Path(tmp), key, state, verify, fetchers=False)
    if got:
        state[META] |= {"pkgver": pkgver, "pkgrel": pkgrel}
        save_state(state)
    return got


# --- the drive -------------------------------------------------------------------

def copy_dotfiles(dest: Path) -> None:
    """rsync the repo (working tree + .git + the hyprbars clone, minus what
    git ignores) to dest/dotfiles."""
    ignored = out(["git", "-C", str(REPO), "ls-files", "-oi", "--exclude-standard", "--directory"]).splitlines()
    keep = str((HYPRBARS / "upstream").relative_to(REPO))
    excludes = ["/" + p for p in ignored if not p.startswith(keep)]
    with tempfile.NamedTemporaryFile("w", suffix=".exclude") as f:
        f.write("\n".join(excludes) + "\n")
        f.flush()
        run(["rsync", "-a", "--delete", "--delete-excluded", f"--exclude-from={f.name}",
             f"{REPO}/", f"{dest / 'dotfiles'}/"])
    dirty = out(["git", "-C", str(REPO), "status", "--porcelain"])
    if dirty:
        say(f"note: {len(dirty.splitlines())} uncommitted change(s) were copied as files. "
            "On the airgap, `git pull` from the drive only brings commits")


def update_packages(dest: Path, tarballs: list[Path]) -> list[str]:
    """Sync dest/packages to `tarballs`. The file names that are new there."""
    pkgdir = dest / "packages"
    pkgdir.mkdir(parents=True, exist_ok=True)
    manifest = pkgdir / "MANIFEST.txt"
    before = {}
    if manifest.exists():
        for line in manifest.read_text().splitlines():
            parts = line.split()
            if len(parts) == 2:
                before[parts[1]] = parts[0]
    lines, new = [], []
    wanted = {t.name for t in tarballs}
    for old in pkgdir.glob("*.src.tar.gz"):
        if old.name not in wanted:
            old.unlink()
    for t in tarballs:
        target = pkgdir / t.name
        digest = sha256(t)
        if not target.exists() or sha256(target) != digest:
            shutil.copy(t, target)
        if before.get(t.name) != digest:
            new.append(t.name)
        lines.append(f"{digest}  {t.name}")
    manifest.write_text("\n".join(lines) + "\n")
    (pkgdir / "UPLOAD.txt").write_text(
        "# changed since the previous `airgap/build.py build` to this drive:\n"
        "# upload these to the internal AUR\n" + "".join(f"{n}\n" for n in new))
    return new


README = """\
# Dotfiles airgap bundle

Generated by `airgap/build.py` on {date}. Edit `airgap/deps.toml` and the script, not this file.

```
dotfiles/   the dotfiles repo (with .git and the hyprland-plugins clone the
            windows_95 title bars build from)
packages/   one *.src.tar.gz per package (PKGBUILD + .SRCINFO + every source), each one tested to build offline
  UPLOAD.txt    what changed since the last update of this drive
  MANIFEST.txt  sha256 of every tarball
```

## First install

### 1. Build tools (official repos)

Only needed to build the packages in `packages/`:

```sh
sudo pacman -S --needed {build_tools}
```

### 2. The packages in `packages/`

Upload them to the internal AUR and install `{meta}`. It depends on everything,
official and AUR. Or build them by hand, in this order (dependencies first):

```sh
cd /path/to/drive/packages
for p in {order}; do
    mkdir -p ~/build && tar xzf $p-*.src.tar.gz -C ~/build
    (cd ~/build/$p && makepkg -si --noconfirm)
done
```

| Package | |
|---|---|
{table}

`{meta}` pulls in these official packages too:

```
{official}
```

For `-git` packages, makepkg may warn that it couldn't update the git clone.
That's expected offline: it builds from the bundled clone.

### 3. The dotfiles

```sh
# a copy, not a clone: it keeps .git and the git-ignored hyprland-plugins clone
# (themes/windows_95/_hyprbars/upstream) the windows_95 title bars build from
cp -a /path/to/drive/dotfiles ~/dotfiles       # must be ~/dotfiles
cd ~/dotfiles && ./install.sh                  # or ./install.sh windows_95
```

### 4. Per-user setup the packages can't do

```sh
# Oh My Zsh: .zshrc expects it in ~/.oh-my-zsh, with the plugins in custom/plugins
cp -r /usr/share/oh-my-zsh ~/.oh-my-zsh
for p in zsh-vi-mode fzf-tab zsh-syntax-highlighting zsh-autosuggestions; do
    d=~/.oh-my-zsh/custom/plugins/$p; rm -rf $d; mkdir -p $d
    for f in /usr/share/zsh/plugins/$p/*; do ln -s $f $d/; done
    [ -e $d/$p.plugin.zsh ] || ln -s /usr/share/zsh/plugins/$p/$p.zsh $d/$p.plugin.zsh
done

# herdr: .zshrc only autostarts ~/.local/bin/herdr
mkdir -p ~/.local/bin && ln -sf /usr/bin/herdr ~/.local/bin/herdr
# pokefetch looks for pokeget in ~/.cargo/bin
mkdir -p ~/.cargo/bin && ln -sf /usr/bin/pokeget ~/.cargo/bin/pokeget

# Neovim plugins / parsers / LSP servers -> ~/.local/share/nvim
dotfiles-nvim-bundle-install

sudo systemctl enable sddm
```

Optional: `sudo ~/.config/hypr/scripts/apply-waypaper-patch.sh` (waypaper search speed-up).

## Updating

1. Upload the files in `packages/UPLOAD.txt` to the internal AUR and upgrade
   (or rebuild just those by hand, as above).
2. Dotfiles: pull the commits (your local changes stay) and replace the hyprland-plugins
   clone, which git doesn't track:

   ```sh
   cd ~/dotfiles && git pull /path/to/drive/dotfiles
   u=themes/windows_95/_hyprbars/upstream; rm -rf $u && cp -a /path/to/drive/dotfiles/$u $u
   theme set $(theme current)
   ```
3. If `{nvim}` changed: `dotfiles-nvim-bundle-install --force`.

## Notes

- windows_95 title bars are compiled at `theme set` / login from
  `dotfiles/themes/windows_95/_hyprbars/upstream/`. It covers Hyprland up to {hyprland}
  (the version on the machine that made this drive).
- Things that need the internet anyway: supermaven-nvim, opencode, Claude Code,
  lazy.nvim's update checker and Mason's registry refresh (the last two fail quietly).
"""


def write_readme(dest: Path, plan: Plan, built: dict[str, Path]) -> None:
    order = plan.order() + [META]
    rows = []
    for b in order:
        if b == META:
            why = "meta-package: depends on everything in airgap/deps.toml"
        elif b in plan.aur:
            why = plan.aur[b].get("Description", "")
            if b not in plan.listed and plan.aur[b]["Name"] not in plan.listed:
                why = "(dependency) " + why
        else:
            why = "custom (airgap/pkgbuilds)"
        rows.append(f"| `{built[b].name if b in built else b}` | {why} |")
    hyprland = subprocess.run(["pkg-config", "--modversion", "hyprland"], capture_output=True,
                              text=True).stdout.strip() or "?"
    (dest / "README.md").write_text(README.format(
        date=datetime.date.today().isoformat(), meta=META, nvim=NVIM_BUNDLE,
        build_tools=" ".join(sorted(plan.build_tools | {"base-devel"})),
        order=" ".join(order), table="\n".join(rows),
        official=" ".join(sorted(plan.official)), hyprland=hyprland))


def cmd_build(args) -> None:
    dest = Path(args.dest).resolve()
    if not dest.is_dir():
        die(f"{dest} isn't a directory (mount the drive first)")
    CACHE.mkdir(parents=True, exist_ok=True)
    names, mason_extra, ignored = read_deps()
    say(f"resolving {len(names)} packages from deps.toml")
    plan = resolve(names)
    say(f"{len(plan.official)} official, {len(plan.aur)} AUR, {len(plan.custom)} custom, "
        f"{len(plan.build_tools)} build-only")
    report_uncovered(plan, ignored)

    say("refreshing the hyprland-plugins clone (windows_95 title bars)")
    if subprocess.run([sys.executable, str(HYPRBARS / "hyprbars.py"), "fetch"]).returncode != 0:
        say("warning: couldn't fetch hyprland-plugins, the drive gets what upstream/ has")

    state = load_state()
    built: dict[str, Path] = {}
    failed: list[str] = []
    for base in plan.order():
        if base == NVIM_BUNDLE:
            got = pack_nvim_bundle(state, mason_extra, not args.no_verify)
        elif base in plan.custom:
            key = "custom:" + tree_hash([PKGBUILDS / base])
            got = pack(base, PKGBUILDS / base, key, state, not args.no_verify, fetchers=bool(
                {bare(d) for d in srcinfo(PKGBUILDS / base).get("makedepends", [])} & FETCHERS))
        else:
            got = pack_aur(base, plan.aur[base], state, not args.no_verify, args.refresh_vcs)
        if got:
            built[base] = got
        else:
            failed.append(base)
    if got := pack_meta(plan, state, not args.no_verify):
        built[META] = got
    else:
        failed.append(META)

    say(f"copying the dotfiles to {dest / 'dotfiles'}")
    copy_dotfiles(dest)
    new = update_packages(dest, list(built.values()))
    write_readme(dest, plan, built)
    run(["sync"])

    print()
    if new:
        say("new / changed packages (also in packages/UPLOAD.txt):")
        for n in new:
            print(f"  {n}")
    else:
        say("no package changed since the last run against this drive")
    if failed:
        die(f"FAILED: {', '.join(failed)} (logs in {CACHE / 'logs'}). Their old tarballs, if any, were removed")
    say(f"done: {dest}")


# --- check: commands the configs run ---------------------------------------------

SKIP_WORDS = {"sh", "bash", "env", "exec", "sudo", "cd", "echo", "test", "[", "true", "false", "source",
              "eval", "export", "if", "then", "fi", "for", "do", "done", "while", "set", "printf", "read"}


def first_words(command: str) -> list[str]:
    """The programs a shell command line runs (roughly)."""
    words = []
    for seg in re.split(r"\|\||&&|[|;&]|\$\(|`|<\(", command):
        toks = seg.strip().split()
        while toks and (re.match(r"^\w+=", toks[0]) or toks[0] in {"env", "sudo", "exec", "-u"}
                        or (toks[0].startswith("-") and len(toks) > 1)):
            if toks[0] == "-u" and len(toks) > 1:
                toks = toks[1:]
            toks = toks[1:]
        if toks:
            w = toks[0].strip("'\"()")
            if w and w not in SKIP_WORDS and re.match(r"^[a-zA-Z][\w.+-]*$", w):
                words.append(w)
    return words


def config_commands() -> dict[str, set[str]]:
    """command -> files that run it."""
    found: dict[str, set[str]] = {}
    patterns = {
        "*.lua": [r'exec_cmd\(\s*"((?:[^"\\]|\\.)*)"', r"exec_cmd\(\s*\[\[(.*?)\]\]", r'exec_cmd\(\s*"([^"]+)"\s*\.\.'],
        "*.qml": [r'command:\s*\[\s*"([^"]+)"', r'\[\s*"sh",\s*"-c",\s*"([^"]+)"', r'\[\s*"sh",\s*"-c",\s*`([^`]+)`',
                  r'execDetached\(\s*\[\s*"([^"]+)"', r'\[\s*"[^"]*",\s*"[^"]*",\s*\[\s*"([^"]+)"'],
        "*.py": [r'spawn\(\s*f?"([^"]+)"', r'have\(\s*"([^"]+)"\)', r'run\(\s*"([^"]+)"', r'\[\s*"([a-z][\w.-]+)",\s*"'],
        "*.conf": [r"^\s*(?:lock_cmd|on-timeout|before_sleep|after_sleep|on-resume)\s*=\s*(.+)$", r"cmd\[[^\]]*\]\s*(.+)$"],
        ".zshrc": [r"^alias\s+\w+=['\"](.+)['\"]", r'eval\s+"\$\((.+)\)"', r"source\s+<\((.+)\)"],
        "*.sh": [],
    }
    files = out(["git", "-C", str(REPO), "ls-files", "common", "themes", "lib", "install.sh"]).splitlines()
    for rel in files:
        path = REPO / rel
        if not path.is_file():  # deleted, not yet committed
            continue
        for glob, pats in patterns.items():
            if not Path(rel).match(glob):
                continue
            text = path.read_text(errors="ignore")
            for pat in pats:
                for m in re.finditer(pat, text, re.M):
                    for w in first_words(m[1]):
                        found.setdefault(w, set()).add(rel)
    return found


def report_uncovered(plan: Plan, ignored: set[str]) -> list[str]:
    """Warn about commands the configs run that no package in the plan
    (or base) provides, except deps.toml's ignored ones. Returns them."""
    closure: set[str] = set()
    roots = sorted(plan.official | {"base"})
    for root in roots:
        r = subprocess.run(["pactree", "-slu", root], capture_output=True, text=True)
        closure.update(r.stdout.split())
    ours = set(plan.name_to_base)  # custom/AUR names and what they provide
    have_files_db = any(Path("/var/lib/pacman/sync").glob("*.files"))
    bad = []
    for cmd, where in sorted(config_commands().items()):
        if cmd in ignored:
            continue
        path = shutil.which(cmd)
        owner = subprocess.run(["pacman", "-Qoq", path], capture_output=True, text=True).stdout.strip() if path else ""
        if not owner and have_files_db:
            # not installed here (or not by pacman): which official package ships it?
            r = subprocess.run(["pacman", "-Fq", f"/usr/bin/{cmd}"], capture_output=True, text=True)
            owner = r.stdout.split()[0].split("/")[-1] if r.stdout.strip() else ""
        # last resort: a package named after the command (bat, starship, ...)
        candidates = [owner] if owner else [cmd, official(cmd) or ""]
        if any(c and (c in closure or c in ours) for c in candidates):
            continue
        how = f"from {owner}" if owner else ("not from a package" if path else "not installed here")
        bad.append(cmd)
        say(f"warning: `{cmd}` ({how}) is run by {', '.join(sorted(where))} but deps.toml doesn't cover it")
    if bad and not have_files_db:
        say("(for better matches of commands that aren't installed here: sudo pacman -Fy)")
    return bad


def cmd_check(_args) -> None:
    names, _, ignored = read_deps()
    plan = resolve(names)
    bad = report_uncovered(plan, ignored)
    say("every command the configs run is covered" if not bad else f"{len(bad)} uncovered command(s)")


def main() -> None:
    parser = argparse.ArgumentParser(prog="airgap/build.py", description=__doc__.split("\n\n")[0])
    sub = parser.add_subparsers(dest="command", required=True)
    p = sub.add_parser("build", help="fill or update <dest> (a mounted drive)")
    p.add_argument("dest")
    p.add_argument("--no-verify", action="store_true", help="skip the offline test build of each package")
    p.add_argument("--refresh-vcs", action="store_true",
                   help="repack -git packages even if their AUR PKGBUILD didn't change (newer upstream code)")
    p.set_defaults(func=cmd_build)
    sub.add_parser("check", help="commands the configs run that deps.toml doesn't cover").set_defaults(func=cmd_check)
    args = parser.parse_args()
    args.func(args)


if __name__ == "__main__":
    main()
