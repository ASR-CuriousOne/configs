-- Git changes in the margin, closing brackets
vim.pack.add({
    { src = "https://github.com/lewis6991/gitsigns.nvim" },
    { src = "https://github.com/nvim-mini/mini.pairs" },
})

-- ── git changes ─────────────────────────────────────────────────────────────
local gs = require("gitsigns")

-- ]c and [c stay Neovim's own in diff mode
local function go(key, direction)
    return function()
        if vim.wo.diff then vim.cmd.normal({ key, bang = true }) else gs.nav_hunk(direction) end
    end
end

local function selection(action)
    return function() action({ vim.fn.line("."), vim.fn.line("v") }) end
end

gs.setup({
    on_attach = function(buf) -- these keys exist only in files tracked by git
        local function map(mode, lhs, rhs, desc)
            vim.keymap.set(mode, lhs, rhs, { buffer = buf, desc = desc })
        end
        map('n', "]c", go("]c", "next"), "Next change")
        map('n', "[c", go("[c", "prev"), "Previous change")
        map('n', "<leader>hp", gs.preview_hunk, "Preview change")
        map('n', "<leader>hs", gs.stage_hunk, "Stage / unstage change")
        map('n', "<leader>hr", gs.reset_hunk, "Undo change")
        map('x', "<leader>hs", selection(gs.stage_hunk), "Stage selected lines")
        map('x', "<leader>hr", selection(gs.reset_hunk), "Undo selected lines")
        map('n', "<leader>hb", function() gs.blame_line({ full = true }) end, "Who changed this line")
        map('n', "<leader>hd", gs.diffthis, "Diff the file")
    end,
})

-- ── closing brackets and quotes ─────────────────────────────────────────────
require("mini.pairs").setup({})

vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("config.pairs", { clear = true }),
    desc = "A lone ' is normal here (lifetimes, attributes): don't close it",
    pattern = { "rust", "vhdl" },
    callback = function(args) vim.keymap.set('i', "'", "'", { buffer = args.buf }) end,
})
