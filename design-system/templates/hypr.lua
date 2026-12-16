-- ds:generated — DO NOT EDIT. Source: ~/.config/design-system/templates/hypr.lua
-- Palette: {{ meta.name }}. Used by hyprland.lua via require("ds").
return {
	-- palette wallpaper (set at login by hyprland.lua via themeSwitcher.sh)
	wallpaper       = "{{ meta.wallpaper_path }}",

	border_size     = {{ shape.border }},
	rounding        = {{ shape.radius_md }},
	gaps_in         = {{ space.gap_inner }},
	gaps_out        = {{ space.gap_outer }},
	active_border   = { colors = { "{{ color.accent | hypr:0.93 }}", "{{ color.accent_alt | hypr:0.93 }}" }, angle = 45 },
	inactive_border = "{{ color.border | hypr:0.67 }}",
	shadow = {
		enabled      = true,
		range        = {{ effect.shadow_range }},
		render_power = 3,
		color        = "{{ color.bg | hypr:0.93 }}",
	},
	blur = {
		enabled           = true,
		size              = {{ effect.blur_size }},
		passes            = {{ effect.blur_passes }},
		noise             = {{ effect.blur_noise }},
		vibrancy          = {{ effect.blur_vibrancy }},
		new_optimizations = true,
	},
}
