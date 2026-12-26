---------------------------------------------------------------------------
-- Programs
---------------------------------------------------------------------------
local terminal    = "uwsm app -- alacritty -e tmux new-session -A -s main"
local launcher    = "pkill fuzzel || uwsm app -- fuzzel"

---------------------------------------------------------------------------
-- Monitors (run `hyprctl monitors` to see names; add per-monitor lines)
---------------------------------------------------------------------------
-- Any monitor without its own rule
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })
-- Define specific configurations that don't adapt well to auto scaling or anything else
-- hl.monitor({ output = "desc:LG Electronics LG HDR 4K 0x0005CCD7", mode = "preferred", position = "auto", scale = 1 })
-- hl.monitor({ output = "eDP-1", mode = "preferred", position = "auto", scale = 1.6 })

---------------------------------------------------------------------------
-- Environment
---------------------------------------------------------------------------
hl.env("XCURSOR_THEME", "capitaine-cursors")
hl.env("XCURSOR_SIZE", "32")
hl.env("HYPRCURSOR_SIZE", "32")
hl.env("GDK_BACKEND", "wayland,x11,*")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_QPA_PLATFORMTHEME", "qt5ct")  -- qt6ct answers to this name too
hl.env("MOZ_ENABLE_WAYLAND", "1")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "wayland")

---------------------------------------------------------------------------
-- Autostart
---------------------------------------------------------------------------
hl.on("hyprland.start", function()
  hl.exec_cmd("uwsm app -- playerctld")  -- tracks the most recently used media player
  hl.exec_cmd("uwsm app -- waybar")
  hl.exec_cmd("systemctl --user start swaync")  -- the bar can start this service too; two copies would clash
  hl.exec_cmd("uwsm app -- swayosd-server")
  hl.exec_cmd("uwsm app -- hypridle")
  hl.exec_cmd("systemctl --user start hyprpolkitagent")
  hl.exec_cmd("uwsm app -- swaybg -m fill -i " .. os.getenv("HOME") .. "/.config/hypr/wallpaper")
  hl.exec_cmd("uwsm app -- wl-paste --watch cliphist store")
end)

---------------------------------------------------------------------------
-- Look and feel (Omarchy, with round corners: thin border, tight gaps)
---------------------------------------------------------------------------
local active_border   = "rgb(7daea3)"     -- Gruvbox accent
local inactive_border = "rgba(504945aa)"

hl.config({
  general = {
    gaps_in = 5,
    gaps_out = 10,
    border_size = 2,
    col = {
      active_border = active_border,
      inactive_border = inactive_border,
    },
    resize_on_border = true,
    extend_border_grab_area = 8,
    hover_icon_on_border = true,
    allow_tearing = false,
    layout = "dwindle",
  },

  decoration = {
    rounding = 12,
    shadow = { enabled = false },
    -- Light blur only shows behind the slightly transparent terminals.
    blur = { enabled = true, size = 2, passes = 2, special = true, brightness = 0.6, contrast = 0.75 },
  },

  group = {
    col = {
      border_active = active_border,
      border_inactive = inactive_border,
    },
  },

  animations = { enabled = true },

  dwindle = { preserve_split = true, force_split = 2 },
  master  = { new_status = "master" },

  misc = {
    disable_hyprland_logo = true,
    disable_splash_rendering = true,
    background_color = "rgb(000000)",
    focus_on_activate = true,
  },

  cursor = { hide_on_key_press = false },

  xwayland = { force_zero_scaling = true },

  ecosystem = { no_update_news = true, no_donation_nag = true },
})

-- Omarchy's animation timings
hl.curve("easeOutQuint", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
hl.curve("linear",       { type = "bezier", points = { { 0, 0 }, { 1, 1 } } })
hl.curve("almostLinear", { type = "bezier", points = { { 0.5, 0.5 }, { 0.75, 1.0 } } })
hl.curve("quick",        { type = "bezier", points = { { 0.15, 0 }, { 0.1, 1 } } })

hl.animation({ leaf = "global",        enabled = true, speed = 8,    bezier = "default" })
hl.animation({ leaf = "border",        enabled = true, speed = 4.31, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",       enabled = true, speed = 3.03, bezier = "easeOutQuint" })
hl.animation({ leaf = "windowsIn",     enabled = true, speed = 3.28, bezier = "easeOutQuint", style = "popin 87%" })
hl.animation({ leaf = "windowsOut",    enabled = true, speed = 1.19, bezier = "linear",       style = "popin 87%" })
hl.animation({ leaf = "fadeIn",        enabled = true, speed = 1.38, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",       enabled = true, speed = 1.17, bezier = "almostLinear" })
hl.animation({ leaf = "fade",          enabled = true, speed = 2.42, bezier = "quick" })
hl.animation({ leaf = "layers",        enabled = true, speed = 3.05, bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn",      enabled = true, speed = 3.2,  bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true, speed = 1.2,  bezier = "linear",       style = "fade" })
hl.animation({ leaf = "fadeLayersIn",  enabled = true, speed = 1.43, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.11, bezier = "almostLinear" })
hl.animation({ leaf = "workspaces",    enabled = false })

---------------------------------------------------------------------------
-- Input
---------------------------------------------------------------------------
hl.config({
  input = {
    kb_layout = "us,gr",
    kb_options = "grp:alt_shift_toggle",  -- Alt + Shift switches layout
    follow_mouse = 1,
    sensitivity = 0,
    accel_profile = "flat",
    repeat_rate = 40,
    repeat_delay = 600,
    touchpad = { natural_scroll = false, scroll_factor = 0.4 },
  },
})

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

---------------------------------------------------------------------------
-- Window rules
---------------------------------------------------------------------------
hl.window_rule({ name = "suppress-maximize", match = { class = ".*" }, suppress_event = "maximize" })

hl.window_rule({
  name  = "fix-xwayland-drags",
  match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
  no_focus = true,
})

-- Omarchy's subtle transparency for Files (active / inactive).
-- The terminal sets its own in alacritty/alacritty.toml, so its text stays solid.
hl.window_rule({
  name  = "files-transparency",
  match = { class = "^(org\\.gnome\\.Nautilus)$" },
  opacity = "0.985 0.96",
})

-- Blur behind the see-through bar (its transparency is set in waybar/style.css)
hl.layer_rule({
  name  = "bar-blur",
  match = { namespace = "^waybar$" },
  blur  = true,
  ignore_alpha = 0.3,  -- no blur outside the round corners
})

-- Floating TUI popups (wifi, bluetooth, audio)
hl.window_rule({
  name  = "floating-tuis",
  match = { class = "^(TUI\\.float)$" },
  float = true,
  center = true,
  size  = { 875, 600 },
})

-- Larger ones for the system monitors (btop needs at least 80x24 characters)
hl.window_rule({
  name  = "floating-monitors",
  match = { class = "^(TUI\\.monitor)$" },
  float = true,
  center = true,
  size  = { 1300, 850 },
})

---------------------------------------------------------------------------
-- Keybindings (Omarchy-style)
---------------------------------------------------------------------------
local M = "SUPER"

-- Apps
hl.bind(M .. " + RETURN",        hl.dsp.exec_cmd(terminal))
hl.bind(M .. " + SPACE",         hl.dsp.exec_cmd(launcher))
hl.bind(M .. " + ESCAPE",        hl.dsp.exec_cmd("~/.local/bin/hypr-power-menu"))
hl.bind(M .. " + L",             hl.dsp.exec_cmd("loginctl lock-session"))
hl.bind(M .. " + CTRL + V",      hl.dsp.exec_cmd("cliphist list | fuzzel --dmenu --prompt='󰅌  ' | cliphist decode | wl-copy"))
hl.bind(M .. " + COMMA",         hl.dsp.exec_cmd("swaync-client --close-latest"))
hl.bind(M .. " + SHIFT + COMMA", hl.dsp.exec_cmd("swaync-client --close-all"))
hl.bind(M .. " + N",             hl.dsp.exec_cmd("swaync-client -t -sw"))   -- notification panel
hl.bind("PRINT",                 hl.dsp.exec_cmd("~/.local/bin/hypr-screenshot region"))
hl.bind("SHIFT + PRINT",         hl.dsp.exec_cmd("~/.local/bin/hypr-screenshot full"))

-- Windows
hl.bind(M .. " + W",         hl.dsp.window.close())
hl.bind(M .. " + T",         hl.dsp.window.float({ action = "toggle" }))
hl.bind(M .. " + F",         hl.dsp.window.fullscreen({ mode = "fullscreen" }))
hl.bind(M .. " + ALT + F",   hl.dsp.window.fullscreen({ mode = "maximized" }))
hl.bind(M .. " + J",         hl.dsp.layout("togglesplit"))
hl.bind(M .. " + P",         hl.dsp.window.pseudo())
hl.bind(M .. " + G",         hl.dsp.group.toggle())
hl.bind(M .. " + ALT + TAB", hl.dsp.group.next())

for _, d in ipairs({ { "LEFT", "l" }, { "RIGHT", "r" }, { "UP", "u" }, { "DOWN", "d" } }) do
  hl.bind(M .. " + " .. d[1],             hl.dsp.focus({ direction = d[2] }))
  hl.bind(M .. " + SHIFT + " .. d[1],     hl.dsp.window.swap({ direction = d[2] }))
end

-- Resize with SUPER + minus / equal (SHIFT for vertical)
hl.bind(M .. " + code:20",         hl.dsp.window.resize({ x = -100, y = 0, relative = true }), { repeating = true })
hl.bind(M .. " + code:21",         hl.dsp.window.resize({ x = 100,  y = 0, relative = true }), { repeating = true })
hl.bind(M .. " + SHIFT + code:20", hl.dsp.window.resize({ x = 0, y = -100, relative = true }), { repeating = true })
hl.bind(M .. " + SHIFT + code:21", hl.dsp.window.resize({ x = 0, y = 100,  relative = true }), { repeating = true })

-- Mouse move / resize
hl.bind(M .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(M .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Workspaces
for i = 1, 10 do
  local key = i % 10
  hl.bind(M .. " + " .. key,         hl.dsp.focus({ workspace = i }))
  hl.bind(M .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end
hl.bind(M .. " + TAB",          hl.dsp.focus({ workspace = "previous" }))  -- back and forth between the last two
hl.bind(M .. " + SHIFT + TAB",  hl.dsp.focus({ workspace = "m-1" }))
hl.bind(M .. " + mouse_down",   hl.dsp.focus({ workspace = "e+1" }))
hl.bind(M .. " + mouse_up",     hl.dsp.focus({ workspace = "e-1" }))
-- hl.bind(M .. " + S",            hl.dsp.workspace.toggle_special("scratchpad"))
-- hl.bind(M .. " + ALT + S",      hl.dsp.window.move({ workspace = "special:scratchpad", follow = false }))

-- Media / hardware keys with SwayOSD popups
local osd = { locked = true, repeating = true }
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("swayosd-client --output-volume raise"), osd)
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("swayosd-client --output-volume lower"), osd)
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("swayosd-client --output-volume mute-toggle"), { locked = true })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("swayosd-client --input-volume mute-toggle"), { locked = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("swayosd-client --brightness raise"), osd)
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("swayosd-client --brightness lower"), osd)
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("swayosd-client --playerctl next"),       { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("swayosd-client --playerctl previous"),   { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("swayosd-client --playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("swayosd-client --playerctl play-pause"), { locked = true })

-- Your own additions go in ~/.config/hypr/local.lua (optional)
pcall(require, "local")
