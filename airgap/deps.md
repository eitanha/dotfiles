# Dependencies

Everything the dotfiles need on a fresh Arch install, beyond `base`. `airgap/build.py`
reads this file. One package per bullet: the first word of the bullet, in backticks,
is the package name, and the rest is a note for humans.

There's no need to say where a package comes from. `build.py` checks the official repos first,
then `airgap/pkgbuilds/`, then the AUR, and pulls in AUR-only dependencies on its own.
Don't list build tools: they are worked out from the PKGBUILDs.

## Desktop (Hyprland)

- `hyprland` — compositor
- `hyprpaper` — wallpaper daemon
- `hypridle` — idle → lock
- `hyprlock` — lock screen
- `hyprpolkitagent` — polkit prompts
- `hyprlauncher` — `menu` in hyprland.lua
- `uwsm` — session (`uwsm stop` to log out)
- `xdg-desktop-portal-hyprland` — screen sharing, file pickers
- `quickshell` — the bar / taskbar of both themes
- `waypaper` — wallpaper picker, `waypaper --restore` at login
- `network-manager-applet` — `nm-applet` tray icon
- `dex` — XDG autostart
- `grim` — screenshots
- `slurp` — screenshot region
- `wl-clipboard` — `wl-copy`
- `brightnessctl` — brightness keys
- `libpulse` — `pactl` volume keys
- `pipewire-pulse` — audio server for pactl
- `kitty` — terminal
- `ghostty` — terminal (themed too)
- `wofi` — gruvbox launcher
- `dolphin` — file manager
- `kconfig` — `kwriteconfig6` (windows_95 sets Dolphin's colors)
- `glib2` — `gsettings`
- `zathura` — PDF viewer (themed)
- `zathura-pdf-mupdf` — zathura's PDF backend

## Login screen (SDDM)

- `sddm` — display manager
- `sddm-astronaut-theme` — base of the gruvbox login screen
- `qt6-svg` — SDDM themes
- `qt6-virtualkeyboard` — astronaut's on-screen keyboard

## windows_95 title bars (hyprbars, built at `theme set` / login)

- `git` — builds from the bundled hyprland-plugins clone
- `cmake` — build
- `pkgconf` — finds Hyprland's headers
- `base-devel` — compiler
- `binutils` — `readelf` (checks the build can be unloaded)

## Fonts

- `ttf-meslo-nerd` — terminal font (gruvbox)
- `ttf-liberation` — windows_95 UI font
- `ttf-opensans` — gruvbox login screen
- `fontconfig` — `fc-cache`

## Shell

- `zsh` — shell
- `oh-my-zsh-git` — .zshrc is an Oh My Zsh config
- `zsh-syntax-highlighting` — OMZ plugin
- `zsh-autosuggestions` — OMZ plugin
- `zsh-vi-mode` — OMZ plugin
- `fzf-tab` — OMZ plugin
- `fzf` — fuzzy finder
- `eza` — `ls` alias
- `bat` — previews, `cbat`
- `starship` — prompt
- `fastfetch` — runs at shell start
- `pokeget` — the pokefetch card's sprites
- `herdr-bin` — herdr, autostarted by .zshrc
- `jq` — Claude Code statusline
- `opencode` — `vibe` alias
- `stow` — install.sh / `theme`
- `python` — `theme`, pokefetch

## Neovim

- `neovim` — editor
- `dotfiles-nvim-bundle` — plugins, parsers and LSP servers for offline use (airgap/pkgbuilds)
- `ripgrep` — telescope
- `fd` — telescope
- `tree-sitter-cli` — nvim-treesitter (main) compiles parsers with it
- `nodejs` — pyright
- `npm` — Mason
- `unzip` — Mason
- `go` — gopls
- `jre-openjdk` — ltex
- `dotnet-runtime` — omnisharp

## Mason (extra LSP servers for the nvim bundle)

Mason packages, not pacman packages. The bundle already gets every server in
`lua/plugins/config/languages.lua`'s `servers`. Add others here.

- `clangd`
- `cmake-language-server`
- `marksman`

## Ignored commands

Commands the configs run that `build.py check` should skip: they're optional or don't exist on Linux.

- `nvidia-smi` — GPU widget, only on NVIDIA machines (nvidia-utils)
- `pbcopy` — macOS clipboard, in the `glf` alias
