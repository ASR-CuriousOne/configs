-- The completion menu. Tab accepts, Shift+Tab goes up, Ctrl+N / Ctrl+P move,
-- Ctrl+Space opens it, Ctrl+E closes it.
vim.pack.add({
    { src = "https://github.com/saghen/blink.cmp" },
    { src = "https://github.com/xzbdmw/colorful-menu.nvim" }, -- code colours in the menu
})

local colors = require("colorful-menu")
colors.setup({})

require("blink-cmp").setup({
    keymap = {
        preset = "default",
        ["<Tab>"] = { "accept", "fallback" },
        ["<S-Tab>"] = { "select_prev", "fallback" },
    },
    sources = {
        default = { "lsp", "path", "buffer" },
        min_keyword_length = 2,
        providers = {
            buffer = { score_offset = -3 }, -- plain words rank below the language server
        },
    },
    fuzzy = { implementation = "prefer_rust", use_proximity = true },
    appearance = { nerd_font_variant = "mono" },
    completion = {
        trigger = { show_on_keyword = true, show_on_trigger_character = true },
        menu = {
            draw = {
                columns = { { "kind_icon" }, { "label", gap = 1 } },
                components = {
                    label = {
                        text = function(ctx) return colors.blink_components_text(ctx) end,
                        highlight = function(ctx) return colors.blink_components_highlight(ctx) end,
                    },
                },
            },
        },
    },
})
