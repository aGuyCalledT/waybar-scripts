-- ~/.config/hypr/user.lua — your personal overrides.
-- The installer creates this file once and never overwrites it.
-- Everything here runs before the main config applies its defaults.

-- Keyboard input sources (⌃⌥Space cycles them; the menu bar shows the active one)
rice.kbLayout  = "de,us"
rice.kbVariant = ","

-- Default apps
rice.terminal    = "kitty"
rice.fileManager = "nautilus"

-- Extra things to launch at login
-- rice.autostart = { "obsidian", "steam -silent" }

-- Monitors (see `hyprctl monitors all`). Example for a second screen:
-- hl.monitor({ output = "DP-2", mode = "2560x1440@170", position = "0x0", scale = 1 })
-- hl.monitor({ output = "DP-1", mode = "preferred", position = "auto-right", scale = 1 })

-- Anything that must run after the defaults (extra binds, rules…):
-- rice.after = function()
--     hl.bind("SUPER + O", hl.dsp.exec_cmd("obsidian"))
-- end
