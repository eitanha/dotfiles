-- windows_95 theme: everything about how Hyprland *looks*.
-- Loaded at the end of the common hyprland.lua (behavior: binds, input,
-- rules). Stowed from themes/windows_95/hypr; swapped by `theme set`.
--
-- Palette (Win95 "Windows Standard" scheme):
--   face #c0c0c0  highlight #ffffff  shadow #808080  dark #000000
--   active title #000080  inactive title #808080  desktop #008080

-- theme-specific autostart (on login only; `theme set` starts/stops
-- these itself from theme.py when switching live)
hl.on("hyprland.start", function ()
    -- the windows_95 taskbar. Hyprland tags what it execs with
    -- HL_INITIAL_WORKSPACE_TOKEN, sending that process's first window to the
    -- workspace it was started on; apps the Start menu launches inherit it,
    -- so without the unset the first one opened lands on workspace 1.
    hl.exec_cmd("env -u HL_INITIAL_WORKSPACE_TOKEN quickshell")
    -- rebuild the title bars if Hyprland was updated (a no-op otherwise);
    -- it reloads the config once there's a build to load
    hl.exec_cmd("mkdir -p ~/.local/state/dotfiles && ~/.local/bin/theme update"
        .. " > ~/.local/state/dotfiles/theme-update.log 2>&1")
end)

-- launcher: the taskbar's Start menu (common hyprland.lua leaves it to the theme)
hl.bind("SUPER + space", hl.dsp.exec_cmd("qs ipc call startmenu toggle"))

hl.env("XCURSOR_THEME", "Chicago95")
hl.env("HYPRCURSOR_THEME", "Chicago95")

-----------------------
---- LOOK AND FEEL ----
-----------------------

hl.config({
    general = {
        gaps_in  = 4,
        gaps_out = 6,

        border_size = 2,

        col = {
            -- a flat stand-in for the 3D window frame: light face when
            -- focused, shadow gray otherwise
            active_border   = "rgba(c0c0c0ff)",
            inactive_border = "rgba(808080ff)",
        },

        resize_on_border = false,
        allow_tearing    = false,
        layout           = "dwindle",
    },

    decoration = {
        rounding = 0,

        -- Win95 drew no drop shadows and had no translucency
        shadow = { enabled = false },
        blur   = { enabled = false },
    },

    -- windows just appear and vanish, as they did in 1995
    animations = {
        enabled = false,
    },
})

-------------------
---- TITLE BARS ---
-------------------

-- hyprbars, patched for Win95 caption buttons and built by theme.py
-- (_hyprbars/hyprbars.py), which writes the build's path to this file and,
-- on its second line, the Hyprland commit it was built for. Declared here,
-- so Hyprland unloads it by itself once another theme's theme.lua replaces
-- this one.
local function installed_hyprland()
    local header = io.open("/usr/include/hyprland/src/version.h")
    if not header then
        return nil
    end
    local commit = header:read("a"):match('GIT_COMMIT_HASH%s+"(%x+)"')
    header:close()
    return commit
end

local current = io.open(os.getenv("HOME") .. "/.local/share/dotfiles/hyprbars/current")
if current then
    local so, built_for = current:read("l"), current:read("l")
    current:close()
    -- Hyprland was updated since the build: it would refuse it with an error,
    -- so don't load it (flat borders) until `theme update` (at login) has
    -- rebuilt it and reloaded
    local installed = installed_hyprland()
    if so and not (built_for and installed and built_for ~= installed) then
        hl.plugin.load(so)
    end
end

-- The plugin reloads the config once it's loaded: these apply on that pass.
if hl.plugin.hyprbars then
    hl.config({
        plugin = {
            hyprbars = {
                -- Win95 caption (scaled up from 18px), navy, white text on the left. W95FA
                -- has no bold, so the title is regular.
                bar_height        = 28,
                bar_color         = "rgba(000080ff)",
                ["col.text"]      = "rgba(ffffffff)",
                bar_text_font     = "W95FA",
                bar_text_size     = 18,
                bar_text_weight   = "normal",
                bar_text_align    = "left",
                bar_padding       = 2,
                -- a little room between the caption's left edge and the title
                bar_title_padding = 4,
                bar_button_padding = 2,
                bar_buttons_alignment = "right",
                -- the patch's raised 3D frame, around window and caption
                -- (Win95's is 4px; this is the 1.5x the caption is drawn at)
                win95_frame = 6,
                -- Hyprland's flat border is off (below): if it were on, it
                -- would go between the caption and the frame
                bar_part_of_window         = true,
                bar_precedence_over_border = true,
                on_double_click = [[hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })']],
            },
        },
    })

    -- the 3D frame replaces the flat border (which stays the fallback when
    -- the plugin isn't loaded)
    hl.config({ general = { border_size = 0 } })

    -- right to left. "win95:*" icons are the patch's square 3D buttons:
    -- bg_color is the button face, fg_color the glyph.
    local function button(icon, action)
        hl.plugin.hyprbars.add_button({
            bg_color = "rgb(c0c0c0)",
            fg_color = "rgb(000000)",
            size     = 24,
            icon     = icon,
            action   = action,
        })
    end
    button("win95:close",    [[hyprctl dispatch 'hl.dsp.window.close()']])
    -- the square toggles floating (double-clicking the caption maximizes)
    button("win95:maximize", [[hyprctl dispatch 'hl.dsp.window.float({ action = "toggle" })']])
    -- Hyprland has no minimize: park it where the taskbar's task buttons
    -- look for minimized windows (quickshell services/Windows.qml)
    button("win95:minimize", [[hyprctl dispatch 'hl.dsp.window.move({ workspace = "special:minimized", follow = false })']])

    -- an unfocused window's caption goes gray, its text light gray
    hl.window_rule({
        name  = "win95-inactive-caption",
        match = { focus = false },
        ["hyprbars:bar_color"]   = "rgb(808080)",
        ["hyprbars:title_color"] = "rgb(c0c0c0)",
    })
end

-- tabbed groups: navy for the active tab, shadow gray otherwise
hl.config({
    group = {
        col = {
            border_active          = "rgba(000080ff)",
            border_inactive        = "rgba(808080ff)",
            border_locked_active   = "rgba(000080ff)",
            border_locked_inactive = "rgba(808080ff)",
        },
        groupbar = {
            render_titles = false,
            col = {
                active          = "rgba(000080ff)",
                inactive        = "rgba(808080ff)",
                locked_active   = "rgba(000080ff)",
                locked_inactive = "rgba(808080ff)",
            },
        },
    },
})
