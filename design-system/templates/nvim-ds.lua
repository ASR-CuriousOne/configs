-- ds:generated — DO NOT EDIT. Source: ~/.config/design-system/templates/nvim-ds.lua
-- Non-colour design tokens for Neovim. Used from init.lua via require("ds").
local border = {{ shape.term_border | lua }}
local chars = {
	single  = { "─", "│", "─", "│", "┌", "┐", "┘", "└" },
	rounded = { "─", "│", "─", "│", "╭", "╮", "╯", "╰" },
}
local sharp = border ~= "rounded"
return {
	palette = {{ meta.name | lua }},
	border = border,                      -- vim.o.winborder
	telescope_borderchars = chars[border] or chars.single,
	-- statusline section caps: flat blocks when sharp, half-circles when rounded
	section_separators = sharp and { left = "", right = "" } or { left = "\u{e0b4}", right = "\u{e0b6}" },
	component_separators = { left = "│", right = "│" },
}
