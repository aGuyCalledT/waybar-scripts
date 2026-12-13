-- ╭──────────────────────────────────────────────────────────────────────────╮
-- │  macos-rice · Hyprland (Lua config, Hyprland ≥ 0.55)                     │
-- │                                                                          │
-- │  A macOS-style desktop. The shell itself (menu bar, Dock, Control       │
-- │  Center, Spotlight, notifications, Mission Control…) is the Quickshell  │
-- │  config in ~/.config/quickshell/macos.                                   │
-- │                                                                          │
-- │  Personal settings (monitors, keyboard layouts, extra apps) belong in   │
-- │  ~/.config/hypr/user.lua: the installer never overwrites that file.     │
-- ╰──────────────────────────────────────────────────────────────────────────╯

local HOME    = os.getenv("HOME")
local SCRIPTS = HOME .. "/.config/hypr/scripts"
local QS      = "qs -c macos"

-- ── Appearance (light / dark) ─────────────────────────────────────────────
-- Written by `macos-appearance` (Control Center → Appearance) and read by
-- Hyprland, Quickshell, GTK, Qt and kitty alike.
local function readAppearance()
    local f = io.open(HOME .. "/.config/macos-rice/appearance", "r")
    if not f then return "dark" end
    local mode = (f:read("*l") or "dark"):gsub("%s+", "")
    f:close()
    return (mode == "light") and "light" or "dark"
end

local DARK = readAppearance() == "dark"

-- Set to true for a "Liquid Glass" look (Hyprland's acrylic blur: refraction
-- and bright glass edges). It applies to every blurred surface, so the
-- default stays with the classic macOS frosted vibrancy.
local LIQUID_GLASS = false

-- ── Defaults that user.lua may override ──────────────────────────────────
rice = {
    terminal    = "kitty",
    fileManager = "nautilus",
    browser     = "xdg-open https://",
    kbLayout    = "us",
    kbVariant   = "",
    kbOptions   = "",
    -- top-left hot corner opens Mission Control, like macOS
    hotCorners  = true,
}

local ok, err = pcall(require, "user")
if not ok and not tostring(err):find("not found") then
    hl.notification.create({ text = "user.lua: " .. tostring(err), timeout = 8000, icon = "error" })
end

-- ── Monitors (fallback; put real ones in user.lua) ───────────────────────
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

-- ── Environment ──────────────────────────────────────────────────────────
hl.env("XCURSOR_THEME", "WhiteSur-cursors")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_THEME", "WhiteSur-cursors")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("QT_AUTO_SCREEN_SCALE_FACTOR", "1")
hl.env("GDK_BACKEND", "wayland,x11,*")
hl.env("SDL_VIDEODRIVER", "wayland")
hl.env("CLUTTER_BACKEND", "wayland")
hl.env("MOZ_ENABLE_WAYLAND", "1")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")

-- ── Autostart ────────────────────────────────────────────────────────────
hl.on("hyprland.start", function()
    hl.exec_cmd("dbus-update-activation-environment --systemd --all")
    hl.exec_cmd(SCRIPTS .. "/macos/appearance.sh apply")
    hl.exec_cmd("hyprctl setcursor WhiteSur-cursors 24")
    hl.exec_cmd(QS)
    hl.exec_cmd("hypridle")
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
    hl.exec_cmd("[ -x /usr/bin/kdeconnectd ] && /usr/bin/kdeconnectd || [ -x /usr/lib/kdeconnectd ] && /usr/lib/kdeconnectd")
    -- your own helpers from this repository, if installed
    hl.exec_cmd("[ -x " .. SCRIPTS .. "/auto-bluetooth.sh ] && " .. SCRIPTS .. "/auto-bluetooth.sh")
    hl.exec_cmd("[ -x " .. SCRIPTS .. "/journal-reminder.sh ] && " .. SCRIPTS .. "/journal-reminder.sh")
    if rice.autostart then
        for _, cmd in ipairs(rice.autostart) do hl.exec_cmd(cmd) end
    end
end)

-- ── Look and feel ────────────────────────────────────────────────────────
-- macOS windows: soft, large, offset shadows, a hairline border and
-- continuous ("squircle") corners.
local border_active   = DARK and "rgba(ffffff2e)" or "rgba(0000002e)"
local border_inactive = DARK and "rgba(ffffff17)" or "rgba(0000001a)"

hl.config({
    general = {
        gaps_in          = 6,
        gaps_out         = 12,
        gaps_workspaces  = 60,          -- black gutter between Spaces while sliding
        border_size      = 1,
        resize_on_border = true,        -- resize from any window edge, like macOS
        extend_border_grab_area = 12,
        hover_icon_on_border    = true,
        allow_tearing    = false,
        layout           = "dwindle",
        col = {
            active_border   = border_active,
            inactive_border = border_inactive,
        },
        snap = {
            enabled     = true,
            window_gap  = 12,
            monitor_gap = 12,
            respect_gaps = true,
        },
    },

    decoration = {
        rounding       = 14,
        rounding_power = 2.6,           -- close to Apple's continuous corners
        active_opacity   = 1.0,
        inactive_opacity = 1.0,
        dim_inactive     = false,
        dim_modal        = true,
        dim_around       = 0.25,

        shadow = {
            enabled        = true,
            range          = 42,
            render_power   = 3,
            offset         = { 0, 12 },
            scale          = 0.98,
            color          = DARK and "rgba(00000099)" or "rgba(00000052)",
            color_inactive = DARK and "rgba(00000066)" or "rgba(0000002e)",
        },

        blur = {
            enabled           = true,
            variant           = LIQUID_GLASS and "acrylic" or "kawase",
            size              = 16,
            passes            = 3,
            noise             = 0.018,
            contrast          = 1.0,
            brightness        = DARK and 0.92 or 1.06,
            vibrancy          = 0.32,
            vibrancy_darkness = 0.18,
            popups            = true,
            popups_ignorealpha = 0.25,
            special           = true,
            new_optimizations = true,
            xray              = false,
            acrylic = {
                refraction = 18.0,
                bulb       = 36.0,
                clarity    = 0.78,
                aberration = 0.02,
                tint       = DARK and "rgba(1c1c1e22)" or "rgba(ffffff22)",
            },
        },
    },

    animations = {
        enabled = true,
        workspace_wraparound = false,
    },

    input = {
        kb_layout  = rice.kbLayout,
        kb_variant = rice.kbVariant,
        kb_options = rice.kbOptions,
        repeat_rate  = 35,
        repeat_delay = 300,
        -- macOS semantics: hover moves pointer focus (scrolling works
        -- everywhere) but keyboard focus changes only on click.
        follow_mouse = 2,
        float_switch_override_focus = 0,
        sensitivity  = 0,
        accel_profile = "adaptive",
        touchpad = {
            natural_scroll       = true,
            tap_to_click         = true,
            clickfinger_behavior = true,  -- two-finger click = right click
            disable_while_typing = true,
            drag_lock            = false,
            scroll_factor        = 0.6,
        },
    },

    gestures = {
        workspace_swipe_distance        = 600,
        workspace_swipe_cancel_ratio    = 0.25,
        workspace_swipe_min_speed_to_force = 12,
        workspace_swipe_create_new      = false,
        workspace_swipe_direction_lock  = true,
    },

    dwindle = {
        preserve_split = true,
    },

    misc = {
        disable_hyprland_logo    = true,
        disable_splash_rendering = true,
        force_default_wallpaper  = 0,
        background_color         = DARK and "rgb(1e1e1e)" or "rgb(e8e8ed)",
        font_family              = "Inter",
        focus_on_activate        = true,
        mouse_move_enables_dpms  = true,
        key_press_enables_dpms   = true,
        animate_manual_resizes   = false,
        animate_mouse_windowdragging = false,
        close_special_on_empty   = true,
        initial_workspace_tracking = 1,
    },

    layers = {
        allow_new_top_layers_over_existing_fullscreen = false,
    },

    ecosystem = {
        no_update_news  = true,
        no_donation_nag = true,
    },
})

-- ── Animations ───────────────────────────────────────────────────────────
-- Apple-style motion: springs that settle without a visible bounce for
-- windows, a softer spring for Spaces, quick ease-out fades.
hl.curve("macEase",    { type = "bezier", points = { {0.32, 0.72}, {0.0, 1.0} } })   -- UIKit default
hl.curve("macEaseIn",  { type = "bezier", points = { {0.55, 0.0},  {0.85, 0.35} } })
hl.curve("macLinear",  { type = "bezier", points = { {0.0, 0.0},   {1.0, 1.0} } })
hl.curve("macWindow",  { type = "spring", mass = 1, stiffness = 260, damping = 28 })  -- ζ ≈ 0.87
hl.curve("macSnappy",  { type = "spring", mass = 1, stiffness = 340, damping = 36 })  -- ζ ≈ 0.98
hl.curve("macSpaces",  { type = "spring", mass = 1, stiffness = 170, damping = 25 })  -- ζ ≈ 0.96

hl.animation({ leaf = "global",          enabled = true, speed = 6,   bezier = "macEase" })
hl.animation({ leaf = "windowsIn",       enabled = true, speed = 4.5, spring = "macWindow", style = "popin 88%" })
hl.animation({ leaf = "windowsOut",      enabled = true, speed = 2.2, bezier = "macEaseIn", style = "popin 92%" })
hl.animation({ leaf = "windowsMove",     enabled = true, speed = 4.5, spring = "macSnappy" })
hl.animation({ leaf = "fadeIn",          enabled = true, speed = 2.2, bezier = "macEase" })
hl.animation({ leaf = "fadeOut",         enabled = true, speed = 1.8, bezier = "macEaseIn" })
hl.animation({ leaf = "fadeSwitch",      enabled = true, speed = 3,   bezier = "macEase" })
hl.animation({ leaf = "fadeShadow",      enabled = true, speed = 3,   bezier = "macEase" })
hl.animation({ leaf = "fadeDim",         enabled = true, speed = 3,   bezier = "macEase" })
hl.animation({ leaf = "fadePopups",      enabled = true, speed = 1.6, bezier = "macEase" })
hl.animation({ leaf = "border",          enabled = true, speed = 3,   bezier = "macEase" })
hl.animation({ leaf = "layersIn",        enabled = true, speed = 2.4, bezier = "macEase",   style = "fade" })
hl.animation({ leaf = "layersOut",       enabled = true, speed = 1.8, bezier = "macEaseIn", style = "fade" })
hl.animation({ leaf = "fadeLayersIn",    enabled = true, speed = 2.0, bezier = "macEase" })
hl.animation({ leaf = "fadeLayersOut",   enabled = true, speed = 1.6, bezier = "macEaseIn" })
hl.animation({ leaf = "workspaces",      enabled = true, speed = 5.5, spring = "macSpaces", style = "slide" })
hl.animation({ leaf = "specialWorkspace",enabled = true, speed = 4,   spring = "macSnappy", style = "slidevert" })
hl.animation({ leaf = "zoomFactor",      enabled = true, speed = 4,   bezier = "macEase" })
hl.animation({ leaf = "monitorAdded",    enabled = true, speed = 5,   spring = "macWindow" })

-- ── Layer rules (the Quickshell surfaces) ────────────────────────────────
-- Quickshell asks for blur precisely behind its rounded panels through the
-- ext-background-effect protocol. The ignore_alpha rule is the fallback for
-- compositors/versions without it.
hl.layer_rule({
    name  = "macos-blur",
    match = { namespace = "^macos-(menubar|dock|popup|notifications|spotlight|osd|dialog|switcher|mission)$" },
    blur  = true,
    blur_popups  = true,
    ignore_alpha = 0.28,
})
-- Quickshell animates its own surfaces: keep Hyprland from animating them twice.
hl.layer_rule({
    name    = "macos-noanim",
    match   = { namespace = "^macos-.*" },
    no_anim = true,
})
hl.layer_rule({ match = { namespace = "^(selection|hyprpicker)$" }, no_anim = true })

-- ── Window rules ─────────────────────────────────────────────────────────
hl.window_rule({
    name  = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name  = "fix-xwayland-drags",
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})

-- Dialogs and utility windows float and centre, like sheets/panels on macOS.
local floaters = {
    "^(pavucontrol|org.pulseaudio.pavucontrol)$",
    "^(nm-connection-editor)$",
    "^(blueman-manager|.blueman-manager-wrapped)$",
    "^(org.gnome.Calculator|gnome-calculator|qalculate-gtk)$",
    "^(nwg-look|qt6ct|qt5ct|kvantummanager)$",
    "^(xdg-desktop-portal-gtk|xdg-desktop-portal-kde|org.freedesktop.impl.portal.desktop.kde)$",
    "^(org.kde.polkit-kde-authentication-agent-1|hyprpolkitagent)$",
    "^(cachyos-hello|cachyos-kernel-manager|org.cachyos.KernelManager)$",
    "^(com.github.hluk.copyq|org.gnome.FileRoller|file-roller)$",
    "^(imv|mpv|org.gnome.Loupe)$",
    "^(org.gnome.Settings|gnome-system-monitor|org.gnome.SystemMonitor)$",
    "^(satty|swappy)$",
}
for i, cls in ipairs(floaters) do
    hl.window_rule({
        name  = "float-utility-" .. i,
        match = { class = cls },
        float = true,
        center = true,
        size  = { "monitor_w * 0.45", "monitor_h * 0.55" },
        persistent_size = true,
    })
end

hl.window_rule({
    name   = "float-file-dialogs",
    match  = { title = "^(Open|Save|Save As|Choose|Select|Open File|Open Folder|Export|Import|File Upload|Enter name of file to save to…).*" },
    float  = true,
    center = true,
    size   = { "monitor_w * 0.5", "monitor_h * 0.6" },
    dim_around = true,
})

hl.window_rule({
    name   = "float-modal",
    match  = { modal = true },
    float  = true,
    center = true,
})

hl.window_rule({
    name  = "picture-in-picture",
    match = { title = "^(Picture-in-Picture|Picture in picture|Bild-im-Bild)$" },
    float = true,
    pin   = true,
    size  = { "monitor_w * 0.25", "monitor_w * 0.14" },
    move  = { "monitor_w - window_w - 24", "monitor_h - window_h - 96" },
    keep_aspect_ratio = true,
})

-- Steam and games: no blur/shadows, allow tearing.
hl.window_rule({ name = "games", match = { content = "game" }, immediate = true, no_blur = true, no_shadow = true })
hl.window_rule({ name = "steam-float", match = { class = "^(steam)$", title = "^(Friends List|Steam Settings|Steam - News)$" }, float = true, center = true })

-- Media keeps full opacity and no shadow when fullscreen.
hl.window_rule({ name = "fullscreen-plain", match = { fullscreen = true }, no_shadow = true, rounding = 0, border_size = 0 })

-- Minimized windows live in a hidden special workspace; the Dock lists them.
hl.workspace_rule({ workspace = "special:minimized", gaps_out = 60 })

-- ── Keybindings ──────────────────────────────────────────────────────────
-- SUPER plays the role of ⌘ Command.
local CMD = "SUPER"

local function shell(name)
    -- Quickshell GlobalShortcut (appid "macos") — instant, no process spawn.
    return hl.dsp.global("macos:" .. name)
end

local function minimize(win)
    win = win or hl.get_active_window()
    if not win then return end
    hl.dispatch(hl.dsp.window.move({ window = win, workspace = "special:minimized", follow = false }))
end

-- ⌘Q: quit the frontmost app (every window of its class), not just one window.
local function quitApp()
    local active = hl.get_active_window()
    if not active then return end
    for _, w in ipairs(hl.get_windows()) do
        if w.class == active.class then
            hl.dispatch(hl.dsp.window.close({ window = w }))
        end
    end
end

-- ⌘H: hide the app (minimize all of its windows on this workspace).
local function hideApp()
    local active = hl.get_active_window()
    if not active then return end
    for _, w in ipairs(hl.get_windows()) do
        if w.class == active.class and w.workspace and active.workspace
           and w.workspace.id == active.workspace.id then
            minimize(w)
        end
    end
end

-- ⌥⌘H: hide others.
local function hideOthers()
    local active = hl.get_active_window()
    if not active or not active.workspace then return end
    for _, w in ipairs(hl.get_windows()) do
        if w.class ~= active.class and w.workspace and w.workspace.id == active.workspace.id then
            minimize(w)
        end
    end
end

-- Shell surfaces
hl.bind(CMD .. " + space",        shell("spotlight"),      { description = "Spotlight" })
hl.bind("ALT + space",            shell("spotlight"),      { description = "Spotlight" })
hl.bind(CMD .. " + Tab",          shell("switcherNext"),   { description = "App switcher" })
hl.bind(CMD .. " + SHIFT + Tab",  shell("switcherPrev"),   { description = "App switcher (reverse)" })
hl.bind(CMD .. " + CTRL + up",    shell("missionControl"), { description = "Mission Control" })
hl.bind("F3",                     shell("missionControl"), { description = "Mission Control" })
hl.bind(CMD .. " + A",            shell("controlCenter"),  { description = "Control Center" })
hl.bind(CMD .. " + N",            shell("notificationCenter"), { description = "Notification Center" })
hl.bind(CMD .. " + ALT + escape", shell("forceQuit"),      { description = "Force Quit Applications" })
hl.bind(CMD .. " + slash",        shell("shortcuts"),      { description = "Keyboard shortcuts" })
hl.bind(CMD .. " + CTRL + D",     shell("toggleDock"),     { description = "Toggle Dock hiding" })
hl.bind(CMD .. " + ALT + D",      shell("toggleDock"),     { description = "Toggle Dock hiding" })
hl.bind(CMD .. " + ALT + P",      shell("power"),          { description = "Shut Down dialog" })
hl.bind("XF86PowerOff",           shell("power"),          { description = "Shut Down dialog" })

-- Apps
hl.bind(CMD .. " + Return",       hl.dsp.exec_cmd(rice.terminal),    { description = "Terminal" })
hl.bind(CMD .. " + E",            hl.dsp.exec_cmd(rice.fileManager), { description = "Finder (file manager)" })
hl.bind(CMD .. " + ALT + space",  hl.dsp.exec_cmd(rice.fileManager), { description = "Finder (file manager)" })
hl.bind(CMD .. " + B",            hl.dsp.exec_cmd("xdg-open about:blank || firefox"), { description = "Browser" })

-- Window management, macOS names
hl.bind(CMD .. " + Q",            quitApp,                     { description = "Quit app" })
hl.bind(CMD .. " + W",            hl.dsp.window.close(),       { description = "Close window" })
hl.bind(CMD .. " + M",            function() minimize() end,   { description = "Minimize" })
hl.bind(CMD .. " + H",            hideApp,                     { description = "Hide app" })
hl.bind(CMD .. " + ALT + H",      hideOthers,                  { description = "Hide others" })
hl.bind(CMD .. " + CTRL + F",     hl.dsp.window.fullscreen({ mode = "fullscreen" }), { description = "Enter full screen" })
hl.bind(CMD .. " + F",            hl.dsp.window.fullscreen({ mode = "maximized" }),  { description = "Zoom (fill screen)" })
hl.bind(CMD .. " + T",            function()
    hl.dispatch(hl.dsp.window.float({ action = "toggle" }))
    local w = hl.get_active_window()
    if w and w.floating then hl.dispatch(hl.dsp.window.center()) end
end, { description = "Toggle floating" })
hl.bind(CMD .. " + CTRL + C",     hl.dsp.window.center(),      { description = "Center window" })
hl.bind(CMD .. " + P",            hl.dsp.window.pin(),         { description = "Keep on all desktops" })
hl.bind(CMD .. " + J",            hl.dsp.layout("togglesplit"),{ description = "Toggle split" })
hl.bind(CMD .. " + grave",        hl.dsp.window.cycle_next(),  { description = "Cycle windows" })
hl.bind(CMD .. " + ALT + grave",  hl.dsp.window.cycle_next({ next = false }), { description = "Cycle windows backwards" })

-- Focus / move with arrows (tiling, the Hyprland part of the deal)
for _, dir in ipairs({ "left", "right", "up", "down" }) do
    hl.bind(CMD .. " + " .. dir,           hl.dsp.focus({ direction = dir }))
    hl.bind(CMD .. " + SHIFT + " .. dir,   hl.dsp.window.swap({ direction = dir }))
    hl.bind(CMD .. " + ALT + " .. dir,     hl.dsp.window.move({ direction = dir }))
end

-- Spaces: ⌃⌘←/→ like macOS's ⌃←/→, ⌘1…9 to jump
hl.bind(CMD .. " + CTRL + left",  hl.dsp.focus({ workspace = "m-1" }), { description = "Previous Space" })
hl.bind(CMD .. " + CTRL + right", hl.dsp.focus({ workspace = "m+1" }), { description = "Next Space" })
hl.bind(CMD .. " + CTRL + down",  shell("missionControl"),             { description = "Mission Control" })
for i = 1, 10 do
    local key = i % 10
    hl.bind(CMD .. " + " .. key,         hl.dsp.focus({ workspace = i }))
    -- ⇧⌘3…6 are the screenshot keys, like on a Mac
    if key < 3 or key > 6 then
        hl.bind(CMD .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i, follow = false }))
    end
    hl.bind(CMD .. " + CTRL + " .. key,  hl.dsp.window.move({ workspace = i }))
end
hl.bind(CMD .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(CMD .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))
hl.bind(CMD .. " + mouse:272",  hl.dsp.window.drag(),   { mouse = true })
hl.bind(CMD .. " + mouse:273",  hl.dsp.window.resize(), { mouse = true })
-- ⌥-drag a window anywhere, the way many macOS tools do it
hl.bind("ALT + mouse:272",      hl.dsp.window.drag(),   { mouse = true })

-- Screenshots: ⇧⌘3 screen, ⇧⌘4 area, ⇧⌘5 window, ⇧⌘6 area → editor
hl.bind(CMD .. " + SHIFT + 3", hl.dsp.exec_cmd(SCRIPTS .. "/macos/screenshot.sh screen"), { description = "Screenshot screen" })
hl.bind(CMD .. " + SHIFT + 4", hl.dsp.exec_cmd(SCRIPTS .. "/macos/screenshot.sh area"),   { description = "Screenshot area" })
hl.bind(CMD .. " + SHIFT + 5", hl.dsp.exec_cmd(SCRIPTS .. "/macos/screenshot.sh window"), { description = "Screenshot window" })
hl.bind(CMD .. " + SHIFT + 6", hl.dsp.exec_cmd(SCRIPTS .. "/macos/screenshot.sh edit"),   { description = "Screenshot and annotate" })
hl.bind("Print",               hl.dsp.exec_cmd(SCRIPTS .. "/macos/screenshot.sh area"))

-- Session: ⌃⌘Q lock
hl.bind(CMD .. " + CTRL + Q",  hl.dsp.exec_cmd("loginctl lock-session"), { description = "Lock Screen" })
hl.bind(CMD .. " + L",         hl.dsp.exec_cmd("loginctl lock-session"), { description = "Lock Screen" })

-- Keyboard input source (⌃⌥Space, Ctrl+Space stays free for editors)
hl.bind("CTRL + ALT + space",  hl.dsp.exec_cmd("hyprctl switchxkblayout all next"), { description = "Next input source" })

-- Appearance
hl.bind(CMD .. " + ALT + CTRL + A", hl.dsp.exec_cmd(SCRIPTS .. "/macos/appearance.sh toggle"), { description = "Toggle Dark Mode" })

-- Hardware keys: volume via wpctl (the shell shows its HUD by itself),
-- brightness through the shell so it can show the HUD too.
local hw = { locked = true, repeating = true }
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), hw)
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      hw)
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true })
hl.bind("XF86MonBrightnessUp",   shell("brightnessUp"),   hw)
hl.bind("XF86MonBrightnessDown", shell("brightnessDown"), hw)
hl.bind("XF86KbdBrightnessUp",   hl.dsp.exec_cmd("brightnessctl -d '*::kbd_backlight' set 10%+"), hw)
hl.bind("XF86KbdBrightnessDown", hl.dsp.exec_cmd("brightnessctl -d '*::kbd_backlight' set 10%-"), hw)
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })

-- ── Trackpad gestures ────────────────────────────────────────────────────
-- 3 fingers ←/→ switch Spaces, ↑ Mission Control, ↓ App Exposé-ish close.
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
hl.gesture({ fingers = 3, direction = "up",   action = function() hl.exec_cmd(QS .. " ipc call missionControl open") end })
hl.gesture({ fingers = 3, direction = "down", action = function() hl.exec_cmd(QS .. " ipc call missionControl close") end })
hl.gesture({ fingers = 4, direction = "pinchout", action = function() hl.exec_cmd(QS .. " ipc call desktop show") end })
hl.gesture({ fingers = 4, direction = "pinchin",  action = function() hl.exec_cmd(QS .. " ipc call spotlight open") end })

-- Let user.lua add or override anything after the defaults.
if type(rice.after) == "function" then rice.after() end
