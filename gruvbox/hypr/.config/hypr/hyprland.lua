-- This is an example Hyprland Lua config file.
-- Refer to the wiki for more information.
-- https://wiki.hypr.land/configuring/

-- Please note not all available settings / options are set here.
-- For a full list, see the wiki

-- You can (and should!!) split this configuration into multiple files
-- Create your files separately and then require them like this:
-- require("myColors")


------------------
---- MONITORS ----
------------------

-- See https://wiki.hypr.land/configuring/core/monitors/
hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = "auto",
})


---------------------
---- MY PROGRAMS ----
---------------------

-- Set programs that you use
local terminal    = "kitty"
local fileManager = "dolphin"
local menu        = "hyprlauncher"


-------------------
---- AUTOSTART ----
-------------------

-- See https://wiki.hypr.land/configuring/core/autostart/

-- Autostart: Wayland replacements for the old i3 exec lines
-- (picom is not needed - Hyprland is the compositor;
--  xset -dpms is not needed - hypridle manages the screen)
hl.on("hyprland.start", function ()
    -- pre-start the daemon so a wallpaper shows almost immediately, instead of
    -- waiting for waypaper's slow Python startup to spawn hyprpaper on demand
    hl.exec_cmd("hyprpaper")
    hl.exec_cmd("quickshell") -- the custom QML bar (gruvbox/quickshell), replaces waybar
    -- hl.exec_cmd("waybar") -- retired in favour of the quickshell bar
    hl.exec_cmd("waypaper --restore") -- re-applies the last picked wallpaper over hyprpaper's default
    hl.exec_cmd("hypridle")
    hl.exec_cmd("hyprpolkitagent")
    hl.exec_cmd("nm-applet")
    hl.exec_cmd("dex --autostart --environment i3") -- old XDG autostart, verbatim
end)


-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

-- See https://wiki.hypr.land/configuring/core/environment-variables/

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")


-- no periodic donation-nag popup (the twice-a-year "please donate" popup;
-- unrelated to the splash quotes, which are disabled in the misc block below)
hl.config({
    ecosystem = {
        no_donation_nag = true,
    },
})

-----------------------
----- PERMISSIONS -----
-----------------------

-- See https://wiki.hypr.land/configuring/core/advanced-configuration/permissions/
-- Please note permission changes here require a Hyprland restart and are not applied on-the-fly
-- for security reasons

-- hl.config({
--   ecosystem = {
--     enforce_permissions = true,
--   },
-- })

-- hl.permission("/usr/(bin|local/bin)/grim", "screencopy", "allow")
-- hl.permission("/usr/(lib|libexec|lib64)/xdg-desktop-portal-hyprland", "screencopy", "allow")
-- hl.permission("/usr/(bin|local/bin)/hyprpm", "plugin", "allow")


-----------------------
---- LOOK AND FEEL ----
-----------------------

-- Refer to https://wiki.hypr.land/configuring/core/config-options/
hl.config({
    general = {
        gaps_in  = 10,
        gaps_out = 10,

        border_size = 3,

        col = {
            active_border   = "rgba(b8bb26ff)",  -- gruvbox green (i3 client.focused)
            inactive_border = "rgba(504945ff)",  -- gruvbox bg2   (i3 client.unfocused)
        },

        -- Set to true to enable resizing windows by clicking and dragging on borders and gaps
        resize_on_border = false,

        -- Please see https://wiki.hypr.land/configuring/extra/tearing/ before you turn this on
        allow_tearing = false,

        layout = "dwindle",
    },

    decoration = {
        rounding       = 0,  -- sharp corners, like the old pixel-border i3 look
        rounding_power = 2,

        shadow = {
            enabled      = true,
            range        = 4,
            render_power = 3,
            color        = 0xee1a1a1a,
        },

        -- picom parity: kawase blur (picom: blur-background with
        -- blur-method "dual_kawase", blur-strength 3). With
        -- new_optimizations (on by default) it only shows through
        -- transparent windows, i.e. the 95%-opacity kitty/zed windows;
        -- the focused ones are excluded by their no-blur window rules,
        -- mirroring picom's blur-background-exclude.
        blur = {
            enabled        = true,
            size           = 8,     -- the "blur strength" knob; tweak to taste
            passes         = 1,     -- raise for a smoother (but costlier) blur
            ignore_opacity = false, -- blur shows through the 95% alpha like
                                     -- picom does, instead of at full strength
        },
    },

    animations = {
        enabled = true,
    },
})

-- Default curves and animations, see https://wiki.hypr.land/configuring/core/animations/
hl.curve("easeOutQuint",   { type = "bezier", points = { {0.23, 1},    {0.32, 1}    } })
hl.curve("easeInOutCubic", { type = "bezier", points = { {0.65, 0.05}, {0.36, 1}    } })
hl.curve("linear",         { type = "bezier", points = { {0, 0},       {1, 1}       } })
hl.curve("almostLinear",   { type = "bezier", points = { {0.5, 0.5},   {0.75, 1}    } })
hl.curve("quick",          { type = "bezier", points = { {0.15, 0},    {0.1, 1}     } })

-- Default springs
hl.curve("easy",           { type = "spring", mass = 1, stiffness = 238.1191, damping = 24.21279333 })

hl.animation({ leaf = "global",        enabled = true,  speed = 10,   bezier = "default" })
hl.animation({ leaf = "border",        enabled = true,  speed = 5.39, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",       enabled = true,  speed = 4.79, spring = "easy" })
hl.animation({ leaf = "windowsIn",     enabled = true,  speed = 4.1,  spring = "easy",         style = "popin 87%" })
hl.animation({ leaf = "windowsOut",    enabled = true,  speed = 1.49, bezier = "linear",       style = "popin 87%" })
hl.animation({ leaf = "fadeIn",        enabled = true,  speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",       enabled = true,  speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade",          enabled = true,  speed = 3.03, bezier = "quick" })
hl.animation({ leaf = "layers",        enabled = true,  speed = 3.81, bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn",      enabled = true,  speed = 4,    bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true,  speed = 1.5,  bezier = "linear",       style = "fade" })
hl.animation({ leaf = "fadeLayersIn",  enabled = true,  speed = 1.79, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true,  speed = 1.39, bezier = "almostLinear" })
hl.animation({ leaf = "workspaces",    enabled = true,  speed = 1.94, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspacesIn",  enabled = true,  speed = 1.21, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspacesOut", enabled = true,  speed = 1.94, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "zoomFactor",    enabled = true,  speed = 7,    bezier = "quick" })

-- Ref https://wiki.hypr.land/configuring/core/rules/workspace-rules/
-- "Smart gaps" / "No gaps when only"
-- uncomment all if you wish to use that.
-- hl.workspace_rule({ workspace = "w[tv1]", gaps_out = 0, gaps_in = 0 })
-- hl.workspace_rule({ workspace = "f[1]",   gaps_out = 0, gaps_in = 0 })
-- hl.window_rule({
--     name  = "no-gaps-wtv1",
--     match = { float = false, workspace = "w[tv1]" },
--     border_size = 0,
--     rounding    = 0,
-- })
-- hl.window_rule({
--     name  = "no-gaps-f1",
--     match = { float = false, workspace = "f[1]" },
--     border_size = 0,
--     rounding    = 0,
-- })

-- tabbed groups: gruvbox yellow accent (instead of the olive-ish defaults),
-- and no window titles in the groupbar
hl.config({
    group = {
        col = {
            border_active         = "rgba(fabd2fff)", -- gruvbox bright yellow
            border_inactive       = "rgba(504945ff)", -- gruvbox bg2, matches inactive_border
            border_locked_active   = "rgba(fabd2fff)",
            border_locked_inactive = "rgba(504945ff)",
        },
        groupbar = {
            render_titles = false,
            col = {
                active          = "rgba(fabd2fff)",
                inactive        = "rgba(504945ff)",
                locked_active   = "rgba(fabd2fff)",
                locked_inactive = "rgba(504945ff)",
            },
        },
    },
})

-- See https://wiki.hypr.land/configuring/layouts/dwindle-layout/ for more
hl.config({
    dwindle = {
        preserve_split = true, -- You probably want this
    },
})

-- See https://wiki.hypr.land/configuring/layouts/master-layout/ for more
hl.config({
    master = {
        new_status = "master",
    },
})

-- See https://wiki.hypr.land/configuring/layouts/scrolling-layout/ for more
hl.config({
    scrolling = {
        fullscreen_on_one_column = true,
    },
})

----------------
----  MISC  ----
----------------

hl.config({
    misc = {
        force_default_wallpaper = -1,    -- Set to 0 or 1 to disable the anime mascot wallpapers
        disable_hyprland_logo   = false, -- If true disables the random hyprland logo / anime girl background. :(
        disable_splash_rendering = true, -- no "I hypr before I land" quotes on the wallpaper (hyprpaper's splash is already off in hyprpaper.conf)
    },
})


----------------
---- LAYERS ----
----------------

hl.config({
    layers = {
        allow_new_top_layers_over_existing_fullscreen = true, -- Set to false to make newly mapped top layers render below existing covering fullscreen window
    },
})


---------------
---- INPUT ----
---------------

hl.config({
    input = {
        kb_layout  = "us,il",
        kb_variant = "",
        kb_model   = "",
        kb_options = "grp:ctrl_space_toggle",
        kb_rules   = "",

        follow_mouse = 1,

        sensitivity = 0, -- -1.0 - 1.0, 0 means no modification.

        repeat_rate  = 30, -- was: xset r rate 500 30
        repeat_delay = 500,

        touchpad = {
            natural_scroll = false,
        },
    },
})

hl.gesture({
    fingers = 3,
    direction = "horizontal",
    action = "workspace"
})

-- Example per-device config
-- See https://wiki.hypr.land/configuring/core/devices/ for more
hl.device({
    name        = "epic-mouse-v1",
    sensitivity = -0.5,
})


-- i3-style groups (tabbed containers): mod+hjkl cycles the tabs inside a
-- group first, then moves on to other windows/groups at the tab ends.
hl.config({
    binds = {
        movefocus_cycles_groupfirst = true,
    },
})


---------------------
---- KEYBINDINGS ----
---------------------

local mainMod = "SUPER" -- Sets "Windows" key as main modifier

-- Keybinds ported from the old i3 config ($mod was Mod4/Super).
-- terminal, kill, launcher (was: $mod+Return / $mod+q / $mod+r dmenu_run)
hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + Q", hl.dsp.window.close())
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd("wofi --show drun"))

-- wallpaper picker: waypaper — full GUI, opens floating and centered via
-- the float-waypaper window rule; `waypaper --restore` at login re-applies
-- the last picked wallpaper.
hl.bind(mainMod .. " + P", hl.dsp.exec_cmd("waypaper"))

-- focus (was: $mod+h/j/k/l)
hl.bind(mainMod .. " + H", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + J", hl.dsp.focus({ direction = "down" }))
hl.bind(mainMod .. " + K", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + L", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "down" }))

-- move window (was: $mod+Shift+h/j/k/l)
-- shift+h/l reorder the tabs inside a group; at the group's edge the window
-- pops out in that direction. shift+j/k (and h/l outside groups) do a
-- group-aware move: joins a group in that direction, otherwise a normal move.
local function moveWinOrTab(direction, forward)
    return function()
        local win = hl.get_active_window()
        local grp = win and win.group
        if grp and grp.size > 1 then
            local members = grp.members
            local atEdge = forward and (win == members[#members]) or (not forward and win == members[1])
            if not atEdge then
                hl.dispatch(hl.dsp.group.move_window({ forward = forward }))
                return
            end
        end
        hl.dispatch(hl.dsp.window.move({ direction = direction, group_aware = true }))
    end
end

hl.bind(mainMod .. " + SHIFT + H",     moveWinOrTab("left",  false))
hl.bind(mainMod .. " + SHIFT + L",     moveWinOrTab("right", true))
hl.bind(mainMod .. " + SHIFT + J",     hl.dsp.window.move({ direction = "down", group_aware = true }))
hl.bind(mainMod .. " + SHIFT + K",     hl.dsp.window.move({ direction = "up",   group_aware = true }))
hl.bind(mainMod .. " + SHIFT + left",  moveWinOrTab("left",  false))
hl.bind(mainMod .. " + SHIFT + right", moveWinOrTab("right", true))
hl.bind(mainMod .. " + SHIFT + up",     hl.dsp.window.move({ direction = "up",   group_aware = true }))
hl.bind(mainMod .. " + SHIFT + down",  hl.dsp.window.move({ direction = "down", group_aware = true }))

-- fullscreen (was: $mod+f)
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }))

-- groups ~ i3 tabbed/stacked layouts (was: $mod+w / $mod+s)
hl.bind(mainMod .. " + W", hl.dsp.group.toggle())
hl.bind(mainMod .. " + S", hl.dsp.group.toggle())

-- floating (was: $mod+Shift+space toggle, $mod+space focus toggle)
hl.bind(mainMod .. " + SHIFT + space", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + space",         hl.dsp.focus({ last = true }))

-- workspaces (was: plain = switch, Shift = move+follow, Ctrl = same, kept for muscle memory)
for i = 1, 10 do
    local key = i % 10 -- 10 maps to key 0
    hl.bind(mainMod .. " + " .. key,         hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
    hl.bind(mainMod .. " + CTRL + " .. key,  hl.dsp.window.move({ workspace = i }))
end

-- special workspace (scratchpad): mod+t toggles it
hl.bind(mainMod .. " + T", hl.dsp.workspace.toggle_special("scratchpad"))

-- resize mode (was: $mod+Shift+s, then hjkl/arrows)
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.submap("resize"))
hl.define_submap("resize", function()
    hl.bind("H",      hl.dsp.window.resize({ x = -20, y = 0,  relative = true }), { repeating = true })
    hl.bind("J",      hl.dsp.window.resize({ x = 0,  y = 20,  relative = true }), { repeating = true })
    hl.bind("K",      hl.dsp.window.resize({ x = 0,  y = -20, relative = true }), { repeating = true })
    hl.bind("L",      hl.dsp.window.resize({ x = 20, y = 0,  relative = true }), { repeating = true })
    hl.bind("left",   hl.dsp.window.resize({ x = -20, y = 0,  relative = true }), { repeating = true })
    hl.bind("down",   hl.dsp.window.resize({ x = 0,  y = 20,  relative = true }), { repeating = true })
    hl.bind("up",     hl.dsp.window.resize({ x = 0,  y = -20, relative = true }), { repeating = true })
    hl.bind("right",  hl.dsp.window.resize({ x = 20, y = 0,  relative = true }), { repeating = true })
    hl.bind("Return", hl.dsp.submap("reset"))
    hl.bind("escape", hl.dsp.submap("reset"))
end)

-- lock screen: hyprlock, with the same pidof guard as hypridle's lock_cmd
-- so repeated presses never stack instances
hl.bind(mainMod .. " + escape", hl.dsp.exec_cmd("pidof hyprlock || hyprlock"))

-- exit session (was: $mod+Shift+e) - uwsm stop = clean teardown for the uwsm session
hl.bind(mainMod .. " + SHIFT + E", hl.dsp.exec_cmd("uwsm stop"))

-- screenshots (was: flameshot gui)
hl.bind("Print",         hl.dsp.exec_cmd('grim -g "$(slurp)" - | wl-copy')) -- region -> clipboard
hl.bind("SHIFT + Print", hl.dsp.exec_cmd("grim - | wl-copy")) -- full screen -> clipboard

-- Scroll through existing workspaces with mainMod + scroll
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize windows with mainMod + LMB/RMB and dragging
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- volume / brightness (kept the old i3 pactl + brightnessctl commands)
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("pactl set-sink-volume @DEFAULT_SINK@ +10%"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("pactl set-sink-volume @DEFAULT_SINK@ -10%"), { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("pactl set-sink-mute @DEFAULT_SINK@ toggle"), { locked = true })
hl.bind("XF86AudioMicMute",     hl.dsp.exec_cmd("pactl set-source-mute @DEFAULT_SOURCE@ toggle"), { locked = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl s 10%+"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl s 10%-"), { locked = true, repeating = true })


--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

-- See https://wiki.hypr.land/configuring/core/rules/

-- waypaper: open the picker floating and centered, like wofi
hl.window_rule({
    name  = "float-waypaper",
    match = { class = "waypaper" },

    float  = true,
    center = true,
})

-- Example window rules that are useful

local suppressMaximizeRule = hl.window_rule({
    -- Ignore maximize requests from all apps. You'll probably like this.
    name  = "suppress-maximize-events",
    match = { class = ".*" },

    suppress_event = "maximize",
})
-- suppressMaximizeRule:set_enabled(false)

hl.window_rule({
    -- Fix some dragging issues with XWayland
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },

    no_focus = true,
})

-- Layer rules also return a handle.
-- local overlayLayerRule = hl.layer_rule({
--     name  = "no-anim-overlay",
--     match = { namespace = "^my-overlay$" },
--     no_anim = true,
-- })
-- overlayLayerRule:set_enabled(false)

-- Hyprland-run windowrule
hl.window_rule({
    name  = "move-hyprland-run",
    match = { class = "hyprland-run" },

    move  = "20 monitor_h-120",
    float = true,
})

-- kitty: no blur behind the *focused* terminal only, so unfocused kitty
-- windows show the kawase blur behind them (picom parity:
-- blur-background-exclude = "class_g = 'kitty' && focused")
hl.window_rule({
    name    = "kitty-no-blur",
    match   = { class = "kitty", focus = true },
    no_blur = true,
})

-- kitty: 95% opacity under Hyprland. Hyprland is the compositor here (no
-- picom), so this mirrors picom's opacity-rule = "95:class_g = 'kitty'"
-- from the i3/X11 setup.
hl.window_rule({
    name    = "kitty-transparency",
    match   = { class = "kitty" },
    opacity = "0.95",
})

-- zed: same treatment as kitty above. 95% opacity so the kawase blur
-- shows through, but no blur behind the *focused* editor window so the
-- code you're reading stays sharp (picom parity:
-- blur-background-exclude for the focused window).
hl.window_rule({
    name    = "zed-no-blur",
    match   = { class = "dev.zed.Zed", focus = true },
    no_blur = true,
})

hl.window_rule({
    name    = "zed-transparency",
    match   = { class = "dev.zed.Zed" },
    opacity = "0.95",
})

-- wofi: the launcher is a layer-shell surface, not a toplevel, so
-- window rules don't reach it — the blur has to be enabled with a
-- layer rule for its namespace. Its style.css already paints the
-- window at 95% alpha like kitty, so the kawase blur shows through.
hl.layer_rule({
    name  = "wofi-blur",
    match = { namespace = "^wofi$" },
    blur  = true,
})
