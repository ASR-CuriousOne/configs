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
	layout          = "{{ mode.layout }}",
	vrr             = {{ power.vrr }},
	dim_inactive    = {{ effect.dim_inactive | lua }},
	dim_strength    = {{ effect.dim_strength }},
	-- focus is the accent (it marks focus everywhere: workspace, row, cursor);
	-- zen runs it into a neighbouring hue, sport keeps it solid (focus_end = accent)
	active_border   = { colors = { "{{ color.accent | hypr:0.93 }}", "{{ color.focus_end | hypr:0.93 }}" }, angle = {{ shape.border_angle }} },
	inactive_border = "{{ color.border | hypr:0.67 }}",
	shadow = {
		enabled      = {{ effect.shadow | lua }},
		range        = {{ effect.shadow_range }},
		render_power = 3,
		color        = "{{ color.bg | hypr:effect.shadow_alpha }}",
	},
	-- window groups (tabbed stacks): the same focus colours, bar font and shape
	group = {
		active_border   = { colors = { "{{ color.accent | hypr:0.93 }}", "{{ color.focus_end | hypr:0.93 }}" }, angle = {{ shape.border_angle }} },
		inactive_border = "{{ color.border | hypr:0.67 }}",
		bar = {
			font_family  = "{{ font.bar }}",
			font_size    = {{ font.size_sm }},
			height       = 18,
			rounding     = {{ shape.radius_sm }},
			text_color   = "{{ color.fg | hypr:1 }}",
			active       = "{{ color.accent | hypr:0.55 }}",
			inactive     = "{{ color.surface_hi | hypr:0.8 }}",
		},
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
