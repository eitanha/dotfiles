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
    hl.exec_cmd("quickshell") -- the windows_95 taskbar
end)

-- launcher: the taskbar's Start menu (common hyprland.lua leaves it to the theme)
hl.bind("SUPER + R", hl.dsp.exec_cmd("qs ipc call startmenu toggle"))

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
