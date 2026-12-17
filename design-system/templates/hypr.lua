-- ds:generated — DO NOT EDIT. Source: ~/.config/design-system/templates/hypr.lua
-- Palette: {{ meta.name }}. Used by hyprland.lua via require("ds").
return {
	-- palette wallpaper (set at login by hyprland.lua via themeSwitcher.sh)
	wallpaper       = "{{ meta.wallpaper_path }}",

	border_size     = {{ shape.border }},
	rounding        = {{ shape.radius_md }},
	gaps_in         = {{ space.gap_inner }},
	gaps_out        = {{ space.gap_outer }},
	-- mode ({{ mode.name }}): animation durations multiplier (zen calmer, sport crisper)
	anim_scale      = {{ motion.anim_scale }},
	dim_inactive    = {{ effect.dim_inactive | lua }},
	dim_strength    = {{ effect.dim_strength }},
	-- focus is the accent alone (it marks focus everywhere: workspace, row, cursor)
	active_border   = "{{ color.accent | hypr:0.93 }}",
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
