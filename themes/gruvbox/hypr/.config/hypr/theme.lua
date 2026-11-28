-- gruvbox theme: everything about how Hyprland *looks*.
-- Loaded at the end of the common hyprland.lua (behavior: binds, input,
-- rules). Stowed from themes/gruvbox/hypr; swapped by `theme set`.

-- theme-specific autostart (on login only; `theme set` starts/stops
-- these itself via hooks/apply.sh when switching live)
hl.on("hyprland.start", function ()
    hl.exec_cmd("quickshell") -- the gruvbox QML bar
end)

-- launcher (common hyprland.lua leaves it to the theme)
hl.bind("SUPER + space", hl.dsp.exec_cmd("wofi --show drun"))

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

-- translucency + blur (picom parity)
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
