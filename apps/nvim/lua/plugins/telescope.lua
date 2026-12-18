-- Finding files, text, buffers, help
vim.pack.add({
    { src = "https://github.com/nvim-lua/plenary.nvim" }, -- telescope needs it
    { src = "https://github.com/nvim-telescope/telescope.nvim" },
})

require("telescope").setup({
    defaults = { borderchars = require("ds").telescope_borderchars },
})

local find = require("telescope.builtin")

local function project_files()
    local dirs = vim.tbl_filter(function(d) return vim.fn.isdirectory(d) == 1 end, { "./src", "./include" })
    if #dirs > 0 then
        find.find_files({ search_dirs = dirs, hidden = true, no_ignore = true })
    else
        find.find_files()
    end
end

local function grep_word()
    find.grep_string({ search = vim.fn.input("Grep > ") })
end

local function map(lhs, rhs, desc) vim.keymap.set('n', lhs, rhs, { desc = desc }) end

-- Files
map("<leader>ff", project_files, "Find files (src and include, if there are any)")
map("<leader>fa", find.find_files, "Find all files")
map("<leader>fg", find.git_files, "Find git files")
map("<leader>fr", find.oldfiles, "Recent files")
map("<leader><leader>", find.buffers, "Open buffers")
-- Text
map("<leader>fs", find.live_grep, "Grep as you type")
map("<leader>fw", grep_word, "Grep for a word")
-- Everything else
map("<leader>fd", find.diagnostics, "Diagnostics")
map("<leader>fh", find.help_tags, "Find help")
map("<leader>fk", find.keymaps, "Find a keymap")
