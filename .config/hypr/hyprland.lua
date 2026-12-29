-- Hyprland config (Lua). Converted from hyprland.conf for 0.57, which dropped hyprlang configs.
-- https://wiki.hypr.land/configuring/

------------------
---- MONITORS ----
------------------

local laptop = { output = "eDP-1", mode = "preferred", position = "2560x0", scale = 1.333333 }

-- Work Setup
hl.monitor(laptop)
hl.monitor({ output = "DP-1", mode = "preferred", position = "0x0", scale = "auto" })
hl.monitor({ output = "DP-3", mode = "3840x2160", position = "-1440x-450", scale = 1.5, transform = 3 })
hl.monitor({ output = "HDMI-A-1", mode = "1920x1080", position = "-1080x160", scale = 1, transform = 3 })
hl.monitor({ output = "", mode = "highres", position = "auto", scale = 1 })

-- Home Setup
-- hl.monitor(laptop)
-- hl.monitor({ output = "DP-1", mode = "preferred", position = "0x0", scale = "auto" })
-- hl.monitor({ output = "HDMI-A-1", mode = "1920x1080", position = "-1080x160", scale = 1, transform = 3 })

-- Mirror Setup
-- hl.monitor({ output = "eDP-1", mode = "preferred", position = "0x0", scale = 1.333333 })
-- hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1, mirror = "eDP-1" })

hl.bind("switch:on:Lid Switch", hl.dsp.exec_cmd("~/.config/hypr/lid_closed.sh"), { locked = true })
hl.bind("switch:off:Lid Switch", function() hl.monitor(laptop) end, { locked = true })


---------------------
---- MY PROGRAMS ----
---------------------

local terminal    = "ghostty"
local fileManager = "dolphin"
local menu        = "wofi --show drun --style ~/.config/wofi/claude-sessions.css"


-------------------
---- AUTOSTART ----
-------------------

hl.on("hyprland.start", function()
    hl.exec_cmd("waybar & picom & hypridle & hyprpaper & warp-taskbar")
end)


-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")


-----------------------
---- LOOK AND FEEL ----
-----------------------

hl.config({
    general = {
        gaps_in     = 5,
        gaps_out    = 5,
        border_size = 2,
        col = {
            active_border   = { colors = { "rgba(33ccffee)", "rgba(00ff99ee)" }, angle = 45 },
            inactive_border = "rgba(595959aa)",
        },
        resize_on_border = false,
        allow_tearing    = false,
        layout           = "dwindle",
    },

    decoration = {
        rounding         = 10,
        active_opacity   = 1.0,
        inactive_opacity = 1.0,
        blur = {
            enabled  = false,
            size     = 3,
            passes   = 1,
            vibrancy = 0.1696,
        },
        wobble = { enabled = true },
    },

    animations = { enabled = true },

    dwindle = { preserve_split = true },
    master  = { new_status = "master" },

    misc = {
        force_default_wallpaper   = -1,
        disable_hyprland_logo     = false,
        on_focus_under_fullscreen = 1,
    },

    input = {
        kb_layout    = "us,il",
        kb_options   = "ctrl:nocaps,grp:win_space_toggle",
        follow_mouse = 2,
        sensitivity  = 0,
        touchpad = { natural_scroll = true },
    },

    debug = {
        disable_logs    = true,
        damage_tracking = 0,
    },

    cursor   = { no_hardware_cursors = 1 },
    xwayland = { enabled = true },
})

hl.curve("myBezier", { type = "bezier", points = { { 0.05, 0.9 }, { 0.1, 1.05 } } })

hl.animation({ leaf = "windows",     enabled = true, speed = 7,  bezier = "myBezier" })
hl.animation({ leaf = "windowsOut",  enabled = true, speed = 7,  bezier = "default", style = "popin 80%" })
hl.animation({ leaf = "border",      enabled = true, speed = 10, bezier = "default" })
hl.animation({ leaf = "borderangle", enabled = true, speed = 8,  bezier = "default" })
hl.animation({ leaf = "fade",        enabled = true, speed = 7,  bezier = "default" })
hl.animation({ leaf = "workspaces",  enabled = true, speed = 6,  bezier = "default" })


---------------------
---- KEYBINDINGS ----
---------------------

local mainMod = "SUPER"

hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + C", hl.dsp.window.close())
hl.bind(mainMod .. " + M", hl.dsp.exit())
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + V", hl.dsp.window.float())
hl.bind(mainMod .. " + D", hl.dsp.exec_cmd(menu))
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo())
hl.bind(mainMod .. " + f", hl.dsp.window.fullscreen({ mode = "maximized" }))
hl.bind(mainMod .. " + g", hl.dsp.window.fullscreen({ mode = "fullscreen" }))

hl.bind(mainMod .. " + CTRL + left",  hl.dsp.focus({ workspace = "-1" }))
hl.bind(mainMod .. " + CTRL + right", hl.dsp.focus({ workspace = "+1" }))

for key, dir in pairs({ h = "l", j = "d", k = "u", l = "r" }) do
    hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ direction = dir }))
    hl.bind("CTRL + " .. key, hl.dsp.exec_cmd("~/.config/hypr/movefocus.sh " .. dir))
end

for i = 1, 10 do
    local key = i % 10
    hl.bind(mainMod .. " + " .. key,            hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key,    hl.dsp.window.move({ workspace = i, follow = false }))
end

hl.bind(mainMod .. " + S",         hl.dsp.exec_cmd("~/.config/waybar/scripts/claude-waybar-menu.sh center"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.exec_cmd("hyprshot -m region --clipboard-only"))

hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

local lockedRepeat = { locked = true, repeating = true }
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+"),      lockedRepeat)
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      lockedRepeat)
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     lockedRepeat)
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   lockedRepeat)
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl s 10%+"),                           lockedRepeat)
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl s 10%-"),                           lockedRepeat)

hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })

hl.bind(mainMod .. " + ALT + L", hl.dsp.exec_cmd("hyprlock & disown"))

hl.bind("ALT + Tab", function()
    hl.dispatch(hl.dsp.window.cycle_next())
    hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top" }))
end)

local hyprswitch = "hyprswitch gui --mod-key alt --key grave --close mod-key-release --reverse-key=mod=shift --sort-recent && hyprswitch dispatch"
hl.bind("ALT + grave",         hl.dsp.exec_cmd(hyprswitch))
hl.bind("ALT + SHIFT + grave", hl.dsp.exec_cmd(hyprswitch .. " -r"))

hl.bind(mainMod .. " + Tab", hl.dsp.focus({ monitor = "+1" }))


--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

-- Ignore maximize requests from apps
hl.window_rule({ match = { class = ".*" }, suppress_event = "maximize" })

-- Fix some dragging issues with XWayland
hl.window_rule({
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})

-- Wofi: float, no border, dismiss on focus loss
hl.window_rule({
    match = { class = "^(wofi)$" },
    float = true, stay_focused = true, pin = true, border_size = 0,
})

-- Red border when window is fullscreen
hl.window_rule({
    match = { fullscreen = true },
    border_color = { colors = { "rgb(FF0000)", "rgb(880000)" } },
})
