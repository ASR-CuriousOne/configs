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


-- Per-device input tweaks (device names from `hyprctl devices`).
-- hl.config({ device = { { name = "my-mouse", sensitivity = -0.5 } } })

-- ── settings read by hyprland.lua ────────────────────────────────────────────
return {
	-- Paired Bluetooth device(s) to connect at login. One MAC or a list;
	-- find them with `bluetoothctl devices`. Leave empty ("") to disable.
	bluetooth_autoconnect = "",
	-- bluetooth_autoconnect = { "AA:BB:CC:DD:EE:FF", "11:22:33:44:55:66" },
}
