-- ds:generated — DO NOT EDIT. Source: ~/.config/design-system/templates/nvim-lualine.lua
-- Palette: {{ meta.name }}.
local transparent = {{ effect.nvim_transparent }}
local fill = transparent and "NONE" or "{{ color.bg_alt }}"
local b = { fg = "{{ color.fg }}", bg = "{{ color.surface_hi }}" }
local cc = { fg = "{{ color.fg_muted }}", bg = fill }
local function mode(col)
	return { a = { fg = "{{ color.on_accent }}", bg = col, gui = "bold" }, b = b, c = cc }
end
return {
	normal = mode("{{ color.accent }}"),
	insert = mode("{{ color.icon_audio }}"),
	visual = mode("{{ color.icon_bt }}"),
	replace = mode("{{ color.error }}"),
	command = mode("{{ color.icon_light }}"),
	terminal = mode("{{ color.success }}"),
	inactive = {
		a = { fg = "{{ color.fg_faint }}", bg = "{{ color.surface }}" },
		b = { fg = "{{ color.fg_faint }}", bg = "{{ color.surface }}" },
		c = { fg = "{{ color.fg_faint }}", bg = fill },
	},
}
