# gtk

Gruvbox (original morhetz palette) theming for GTK 3 and GTK 4 apps.

## What's in here

- `.config/gtk-3.0/settings.ini` — GTK3 picks up `gtk-theme-name=Gruvbox-Dark`
- `.config/gtk-4.0/settings.ini` — same for GTK4 apps that don't use libadwaita
- `.config/gtk-4.0/gtk.css` — libadwaita apps **ignore `gtk-theme-name`**;
  this user stylesheet is the only thing that reaches them. It contains:
  1. a `window { --* }` custom-property block (the mechanism libadwaita
     >= 1.6 consumes; since libadwaita 1.9 / GTK 4.22 plain `@define-color`
     overrides are silently ignored), and
  2. the full Colloid gruvbox-dark libadwaita stylesheet appended after it
- `.themes/Gruvbox-Dark/` — the full theme (`gtk-3.0/` and `gtk-4.0/` only;
  Hyprland has no use for the gnome-shell/cinnamon/xfwm4/gtk-2.0 parts)

Stow with the rest of the modules:

```
cd ~/dotfiles/gruvbox && stow -t ~ gtk
```

gsettings (via `xdg-desktop-portal-gtk`) should already be:

```
gsettings set org.gnome.desktop.interface gtk-theme 'Gruvbox-Dark'
gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
```

## Provenance / rebuilding

The compiled CSS is vendored from
[Colloid-gtk-theme](https://github.com/vinceliuice/Colloid-gtk-theme)
(commit `fe11342`, 2026-08) — the maintained upstream of the old
Fausto-Korpsvart gruvbox fork (archived Oct 2026) — built with its
gruvbox colorscheme tweak. It is fetched and rebuilt like this:

```
git clone https://github.com/vinceliuice/Colloid-gtk-theme.git
cd Colloid-gtk-theme
./install.sh -d <outdir> -n Gruvbox -c dark --tweaks gruvbox
# -> <outdir>/Gruvbox-Dark-Gruvbox/ ; copy gtk-3.0/ and gtk-4.0/ into
#    .themes/Gruvbox-Dark/ (drop the DE-specific dirs), fix index.theme
#    Name=/GtkTheme= to Gruvbox-Dark, and copy gtk-4.0/assets next to
#    .config/gtk-4.0/gtk.css
```

Colors used: bg `#282524`, fg `#fbf1c7` (gruvbox fg0), accent `#83a598`,
destructive `#fb4934`, success `#b8bb26`, warning `#fabd2f` — matching the
kitty/ghostty/waybar gruvbox colors in the rest of these dotfiles.

For flatpak'd GTK apps, additionally grant the sandbox access:

```
flatpak override --user --filesystem=xdg-config/gtk-3.0
flatpak override --user --filesystem=xdg-config/gtk-4.0
```
