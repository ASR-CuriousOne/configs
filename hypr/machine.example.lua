-- ═════════════════════════════════════════════════════════════════════════════
--  Machine-specific Hyprland settings (template)
--
--  install.sh copies this to ~/.config/hypr/machine.lua on first install.
--  machine.lua is NOT tracked in git: put anything here that only makes sense
--  on one computer (monitor layout, paired devices, hardware quirks).
--  It is loaded last by hyprland.lua, so it can override earlier settings.
-- ═════════════════════════════════════════════════════════════════════════════

-- Monitors: name → mode/position/scale. List outputs with `hyprctl monitors`.
-- hl.monitor({ output = "eDP-1", mode = "1920x1080@60", position = "0x0", scale = 1 })
-- hl.monitor({ output = "HDMI-A-1", mode = "preferred", position = "auto-right", scale = 1 })

-- Auto-connect a paired Bluetooth device at login (MAC from `bluetoothctl devices`).
-- hl.on("hyprland.start", function()
-- 	hl.exec_cmd("sleep 2 && bluetoothctl connect AA:BB:CC:DD:EE:FF")
-- end)

-- Per-device input tweaks (device names from `hyprctl devices`).
-- hl.config({ device = { { name = "my-mouse", sensitivity = -0.5 } } })
