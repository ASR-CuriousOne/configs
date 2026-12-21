-- ds:generated — DO NOT EDIT. Source: ~/.config/design-system/templates/nvim-colors.lua
-- Palette: {{ meta.name }}. Change tokens.toml and run `ds` (open Neovims reload live).

vim.cmd("highlight clear")
if vim.fn.exists("syntax_on") == 1 then vim.cmd("syntax reset") end
vim.o.background = "dark"
vim.g.colors_name = "ds"

local c = {
	bg = "{{ color.bg }}", bg_alt = "{{ color.bg_alt }}",
	surface = "{{ color.surface }}", surface_hi = "{{ color.surface_hi }}",
	border = "{{ color.border }}", border_strong = "{{ color.border_strong }}",
	fg = "{{ color.fg }}", fg_muted = "{{ color.fg_muted }}",
	fg_faint = "{{ color.fg_faint }}", fg_strong = "{{ color.fg_strong }}",
	accent = "{{ color.accent }}", accent_soft = "{{ color.accent_soft }}",
	accent_alt = "{{ color.accent_alt }}", on_accent = "{{ color.on_accent }}",
	selection = "{{ color.selection }}",
	info = "{{ color.info }}", success = "{{ color.success }}", warning = "{{ color.warning }}",
	error = "{{ color.error }}", hint = "{{ color.hint }}",
}
local s = {
	comment = "{{ syntax.comment }}", keyword = "{{ syntax.keyword }}", func = "{{ syntax.func }}",
	string = "{{ syntax.string }}", number = "{{ syntax.number }}", constant = "{{ syntax.constant }}",
	type = "{{ syntax.type }}", builtin = "{{ syntax.builtin }}", property = "{{ syntax.property }}",
	parameter = "{{ syntax.parameter }}", operator = "{{ syntax.operator }}", punct = "{{ syntax.punct }}",
	namespace = "{{ syntax.namespace }}", tag = "{{ syntax.tag }}", attribute = "{{ syntax.attribute }}",
	special = "{{ syntax.special }}",
}
local transparent = {{ effect.nvim_transparent }}

local function blend(fg, bg, a)
	local function ch(h, i) return tonumber(h:sub(i, i + 1), 16) end
	local out = "#"
	for _, i in ipairs({ 2, 4, 6 }) do
		out = out .. string.format("%02x", math.floor(ch(fg, i) * a + ch(bg, i) * (1 - a) + 0.5))
	end
	return out
end

local bg = transparent and "NONE" or c.bg
local bar = transparent and "NONE" or c.bg_alt

local groups = {
	-- editor chrome
	Normal = { fg = c.fg, bg = bg },
	NormalNC = { fg = c.fg, bg = bg },
	NormalFloat = { fg = c.fg, bg = c.surface },
	FloatBorder = { fg = c.border_strong, bg = c.surface },
	FloatTitle = { fg = c.on_accent, bg = c.accent, bold = true },
	FloatFooter = { fg = c.fg_muted, bg = c.surface },
	WinSeparator = { fg = c.border },
	Cursor = { fg = c.bg, bg = c.accent },
	lCursor = { link = "Cursor" },
	CursorIM = { link = "Cursor" },
	TermCursor = { fg = c.bg, bg = c.accent },
	CursorLine = { bg = c.surface },
	CursorColumn = { bg = c.surface },
	ColorColumn = { bg = c.surface },
	LineNr = { fg = c.fg_faint },
	CursorLineNr = { fg = c.accent_alt, bold = true },
	SignColumn = { fg = c.fg_faint, bg = bg },
	FoldColumn = { fg = c.fg_faint, bg = bg },
	Folded = { fg = c.fg_muted, bg = c.surface, italic = true },
	Visual = { bg = c.selection },
	VisualNOS = { link = "Visual" },
	Search = { fg = c.fg_strong, bg = blend(c.accent_alt, c.bg, 0.35) },
	IncSearch = { fg = c.on_accent, bg = c.accent_alt, bold = true },
	CurSearch = { link = "IncSearch" },
	Substitute = { link = "IncSearch" },
	MatchParen = { fg = c.accent_alt, bold = true, underline = true },
	-- completion menu: on the editor's own glass with a faint outline, so it reads as
	-- part of the page rather than a panel on top; the chosen row is a soft step up
	Pmenu = { fg = c.fg, bg = bg },
	PmenuSel = { fg = c.fg_strong, bg = c.surface, bold = true },
	PmenuKind = { fg = c.accent, bg = bg },
	PmenuKindSel = { fg = c.accent, bg = c.surface },
	PmenuExtra = { fg = c.fg_faint, bg = bg },
	PmenuExtraSel = { fg = c.fg_muted, bg = c.surface },
	PmenuSbar = { bg = bg },
	PmenuThumb = { bg = c.border },
	PmenuMatch = { fg = c.accent_alt, bold = true },
	PmenuMatchSel = { fg = c.accent_alt, bg = c.surface, bold = true },
	PmenuBorder = { fg = c.border, bg = bg },
	WildMenu = { link = "PmenuSel" },
	StatusLine = { fg = c.fg_muted, bg = bar },
	StatusLineNC = { fg = c.fg_faint, bg = bar },
	TabLine = { fg = c.fg_muted, bg = c.surface },
	TabLineSel = { fg = c.on_accent, bg = c.accent, bold = true },
	TabLineFill = { bg = bar },
	WinBar = { fg = c.fg_muted, bg = bg },
	WinBarNC = { fg = c.fg_faint, bg = bg },
	Title = { fg = c.accent, bold = true },
	Directory = { fg = c.accent },
	ErrorMsg = { fg = c.error, bold = true },
	WarningMsg = { fg = c.warning },
	MoreMsg = { fg = c.accent },
	ModeMsg = { fg = c.fg_muted, bold = true },
	Question = { fg = c.accent },
	NonText = { fg = c.border_strong },
	Whitespace = { fg = c.border },
	EndOfBuffer = { fg = c.border },
	SpecialKey = { fg = c.border_strong },
	Conceal = { fg = c.fg_faint },
	QuickFixLine = { bg = c.surface_hi, bold = true },
	SpellBad = { sp = c.error, undercurl = true },
	SpellCap = { sp = c.warning, undercurl = true },
	SpellLocal = { sp = c.info, undercurl = true },
	SpellRare = { sp = c.hint, undercurl = true },

	-- diffs
	DiffAdd = { bg = blend(c.success, c.bg, 0.16) },
	DiffChange = { bg = blend(c.info, c.bg, 0.14) },
	DiffDelete = { fg = c.error, bg = blend(c.error, c.bg, 0.14) },
	DiffText = { bg = blend(c.info, c.bg, 0.32) },
	Added = { fg = c.success },
	Changed = { fg = c.warning },
	Removed = { fg = c.error },

	-- legacy syntax
	Comment = { fg = s.comment, italic = true },
	Constant = { fg = s.constant },
	String = { fg = s.string },
	Character = { link = "String" },
	Number = { fg = s.number },
	Float = { link = "Number" },
	Boolean = { fg = s.constant, italic = true },
	Identifier = { fg = c.fg },
	Function = { fg = s.func },
	Statement = { fg = s.keyword },
	Keyword = { fg = s.keyword },
	Conditional = { link = "Keyword" },
	Repeat = { link = "Keyword" },
	Label = { fg = s.tag },
	Exception = { link = "Keyword" },
	Operator = { fg = s.operator },
	PreProc = { fg = s.builtin },
	Include = { link = "PreProc" },
	Define = { link = "PreProc" },
	Macro = { fg = s.builtin },
	PreCondit = { link = "PreProc" },
	Type = { fg = s.type },
	StorageClass = { fg = s.keyword },
	Structure = { link = "Type" },
	Typedef = { link = "Type" },
	Special = { fg = s.special },
	SpecialChar = { fg = s.special },
	Tag = { fg = s.tag },
	Delimiter = { fg = s.punct },
	SpecialComment = { fg = s.comment, bold = true },
	Debug = { fg = c.warning },
	Underlined = { underline = true },
	Error = { fg = c.error },
	Todo = { fg = c.on_accent, bg = c.accent_alt, bold = true },

	-- treesitter
	["@variable"] = { fg = c.fg },
	["@variable.builtin"] = { fg = s.builtin, italic = true },
	["@variable.parameter"] = { fg = s.parameter },
	["@variable.member"] = { fg = s.property },
	["@property"] = { fg = s.property },
	["@constant"] = { link = "Constant" },
	["@constant.builtin"] = { fg = s.constant, italic = true },
	["@constant.macro"] = { link = "Macro" },
	["@module"] = { fg = s.namespace },
	["@module.builtin"] = { fg = s.namespace, italic = true },
	["@label"] = { link = "Label" },
	["@string"] = { link = "String" },
	["@string.documentation"] = { fg = s.comment },
	["@string.escape"] = { fg = s.special },
	["@string.regexp"] = { fg = s.special },
	["@string.special.url"] = { fg = c.hint, underline = true },
	["@character"] = { link = "Character" },
	["@number"] = { link = "Number" },
	["@boolean"] = { link = "Boolean" },
	["@type"] = { link = "Type" },
	["@type.builtin"] = { fg = s.type, italic = true },
	["@attribute"] = { fg = s.attribute },
	["@function"] = { link = "Function" },
	["@function.builtin"] = { fg = s.func, italic = true },
	["@function.macro"] = { link = "Macro" },
	["@constructor"] = { fg = s.type },
	["@keyword"] = { link = "Keyword" },
	["@keyword.function"] = { fg = s.keyword, italic = true },
	["@keyword.return"] = { fg = s.keyword, italic = true },
	["@keyword.import"] = { fg = s.builtin },
	["@keyword.directive"] = { fg = s.builtin },
	["@operator"] = { link = "Operator" },
	["@punctuation.delimiter"] = { fg = s.punct },
	["@punctuation.bracket"] = { fg = s.punct },
	["@punctuation.special"] = { fg = s.special },
	["@comment"] = { link = "Comment" },
	["@comment.todo"] = { link = "Todo" },
	["@comment.note"] = { fg = c.on_accent, bg = c.info, bold = true },
	["@comment.warning"] = { fg = c.on_accent, bg = c.warning, bold = true },
	["@comment.error"] = { fg = c.fg_strong, bg = c.error, bold = true },
	["@tag"] = { fg = s.tag },
	["@tag.attribute"] = { fg = s.attribute, italic = true },
	["@tag.delimiter"] = { fg = s.punct },
	["@markup.heading"] = { fg = c.accent, bold = true },
	["@markup.heading.1"] = { fg = c.accent, bold = true },
	["@markup.heading.2"] = { fg = c.accent_alt, bold = true },
	["@markup.heading.3"] = { fg = c.info, bold = true },
	["@markup.heading.4"] = { fg = c.warning, bold = true },
	["@markup.heading.5"] = { fg = c.hint, bold = true },
	["@markup.heading.6"] = { fg = s.special, bold = true },
	["@markup.strong"] = { bold = true },
	["@markup.italic"] = { italic = true },
	["@markup.strikethrough"] = { strikethrough = true },
	["@markup.underline"] = { underline = true },
	["@markup.link"] = { fg = c.hint },
	["@markup.link.url"] = { fg = c.hint, underline = true },
	["@markup.link.label"] = { fg = c.accent_soft },
	["@markup.raw"] = { fg = s.string },
	["@markup.list"] = { fg = c.accent_alt },
	["@markup.quote"] = { fg = c.fg_muted, italic = true },
	["@diff.plus"] = { link = "Added" },
	["@diff.minus"] = { link = "Removed" },
	["@diff.delta"] = { link = "Changed" },

	-- LSP
	["@lsp.type.namespace"] = { link = "@module" },
	["@lsp.type.parameter"] = { link = "@variable.parameter" },
	["@lsp.type.property"] = { link = "@property" },
	["@lsp.type.enumMember"] = { link = "@constant" },
	["@lsp.type.macro"] = { link = "@constant.macro" },
	["@lsp.type.interface"] = { fg = s.type, italic = true },
	["@lsp.type.typeParameter"] = { link = "@type" },
	["@lsp.mod.deprecated"] = { strikethrough = true },
	LspReferenceText = { bg = c.surface_hi },
	LspReferenceRead = { bg = c.surface_hi },
	LspReferenceWrite = { bg = c.surface_hi, underline = true },
	LspInlayHint = { fg = c.fg_faint, italic = true },
	LspSignatureActiveParameter = { fg = c.accent_alt, bold = true, underline = true },
	LspInfoBorder = { link = "FloatBorder" },

	-- telescope: same language as rofi (accent-bordered input, accent selection)
	TelescopeNormal = { link = "NormalFloat" },
	TelescopeBorder = { link = "FloatBorder" },
	TelescopePromptNormal = { fg = c.fg, bg = c.surface },
	TelescopePromptBorder = { fg = c.accent, bg = c.surface },
	TelescopePromptTitle = { fg = c.on_accent, bg = c.accent, bold = true },
	TelescopePromptPrefix = { fg = c.accent_alt },
	TelescopeResultsTitle = { fg = c.on_accent, bg = c.border_strong, bold = true },
	TelescopePreviewTitle = { fg = c.on_accent, bg = c.accent_alt, bold = true },
	TelescopeSelection = { fg = c.fg_strong, bg = c.selection, bold = true },
	TelescopeSelectionCaret = { fg = c.accent_alt, bg = c.selection },
	TelescopeMatching = { fg = c.accent_alt, bold = true },
	TelescopeMultiSelection = { fg = c.hint },

	-- blink.cmp
	BlinkCmpMenu = { link = "Pmenu" },
	BlinkCmpMenuBorder = { link = "PmenuBorder" },
	BlinkCmpMenuSelection = { link = "PmenuSel" },
	BlinkCmpScrollBarThumb = { link = "PmenuThumb" },
	BlinkCmpScrollBarGutter = { link = "PmenuSbar" },
	BlinkCmpLabel = { fg = c.fg },
	BlinkCmpLabelMatch = { fg = c.accent_alt, bold = true },
	BlinkCmpLabelDeprecated = { fg = c.fg_faint, strikethrough = true },
	BlinkCmpLabelDetail = { fg = c.fg_faint },
	BlinkCmpLabelDescription = { fg = c.fg_faint },
	BlinkCmpKind = { fg = c.accent },
	BlinkCmpSource = { fg = c.fg_faint },
	BlinkCmpGhostText = { fg = c.fg_faint, italic = true },
	BlinkCmpDoc = { link = "NormalFloat" },
	BlinkCmpDocBorder = { link = "FloatBorder" },
	BlinkCmpDocSeparator = { fg = c.border, bg = c.surface },
	BlinkCmpSignatureHelp = { link = "NormalFloat" },
	BlinkCmpSignatureHelpBorder = { link = "FloatBorder" },
	BlinkCmpSignatureHelpActiveParameter = { link = "LspSignatureActiveParameter" },

	-- mason
	MasonHeader = { fg = c.on_accent, bg = c.accent, bold = true },
	MasonHeaderSecondary = { fg = c.on_accent, bg = c.accent_alt, bold = true },
	MasonHighlight = { fg = c.accent },
	MasonHighlightSecondary = { fg = c.accent_alt },
	MasonHighlightBlock = { fg = c.on_accent, bg = c.accent },
	MasonHighlightBlockBold = { fg = c.on_accent, bg = c.accent, bold = true },
	MasonHighlightBlockSecondary = { fg = c.on_accent, bg = c.accent_alt },
	MasonHighlightBlockBoldSecondary = { fg = c.on_accent, bg = c.accent_alt, bold = true },
	MasonMuted = { fg = c.fg_muted },
	MasonMutedBlock = { fg = c.fg, bg = c.surface_hi },
	MasonMutedBlockBold = { fg = c.fg, bg = c.surface_hi, bold = true },
	MasonError = { fg = c.error },
	MasonWarning = { fg = c.warning },
	MasonHeading = { bold = true },

	-- netrw (:Ex)
	netrwDir = { fg = c.accent },
	netrwClassify = { fg = c.accent_alt },
	netrwExe = { fg = c.success },
	netrwLink = { fg = c.hint },
	netrwTreeBar = { fg = c.border_strong },
	netrwMarkFile = { fg = c.accent_alt, bold = true },
}

-- diagnostics: one colour per severity, used consistently everywhere
for name, col in pairs({ Error = c.error, Warn = c.warning, Info = c.info, Hint = c.hint, Ok = c.success }) do
	groups["Diagnostic" .. name] = { fg = col }
	groups["DiagnosticSign" .. name] = { fg = col, bg = bg }
	groups["DiagnosticVirtualText" .. name] = { fg = col, bg = blend(col, c.bg, 0.12) }
	groups["DiagnosticVirtualLines" .. name] = { fg = col, bg = blend(col, c.bg, 0.12) }
	groups["DiagnosticUnderline" .. name] = { sp = col, undercurl = true }
	groups["DiagnosticFloating" .. name] = { fg = col, bg = c.surface }
end
groups.DiagnosticUnnecessary = { fg = c.fg_faint }
groups.DiagnosticDeprecated = { strikethrough = true }

-- completion kinds follow syntax roles
for kind, target in pairs({
	Function = "@function", Method = "@function", Constructor = "@constructor", Field = "@variable.member",
	Property = "@property", Variable = "@variable", Class = "@type", Interface = "@type", Struct = "@type",
	Enum = "@type", EnumMember = "@constant", Module = "@module", Keyword = "@keyword", Constant = "@constant",
	Snippet = "@string.special", Text = "@markup", File = "Directory", Folder = "Directory",
	TypeParameter = "@type", Operator = "@operator", Value = "@number", Unit = "@number",
	Color = "@string.special", Reference = "@variable.parameter", Event = "@constant.builtin",
}) do
	groups["BlinkCmpKind" .. kind] = { link = target }
end

for name, spec in pairs(groups) do
	vim.api.nvim_set_hl(0, name, spec)
end

-- terminal buffers use the same 16 colours as kitty
local ansi = {
	"{{ ansi.color0 }}", "{{ ansi.color1 }}", "{{ ansi.color2 }}", "{{ ansi.color3 }}",
	"{{ ansi.color4 }}", "{{ ansi.color5 }}", "{{ ansi.color6 }}", "{{ ansi.color7 }}",
	"{{ ansi.color8 }}", "{{ ansi.color9 }}", "{{ ansi.color10 }}", "{{ ansi.color11 }}",
	"{{ ansi.color12 }}", "{{ ansi.color13 }}", "{{ ansi.color14 }}", "{{ ansi.color15 }}",
}
for i, col in ipairs(ansi) do
	vim.g["terminal_color_" .. (i - 1)] = col
end

-- refresh lualine if it is running (so `ds` reloads apply to the statusline too)
package.loaded["lualine.themes.ds"] = nil
local ok, lualine = pcall(require, "lualine")
if ok and lualine.get_config then
	pcall(lualine.setup, lualine.get_config())
end
