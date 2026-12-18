-- General keys. A plugin's keys are in that plugin's file; <leader> is Space.
local map = vim.keymap.set

map('n', "<leader>o", function()
    vim.cmd.update()
    if vim.bo.filetype == "lua" or vim.bo.filetype == "vim" then vim.cmd.source() end
end, { desc = "Save (and run, for Lua / Vim files)" })
map('n', "<leader>e", "<cmd>Ex<CR>", { desc = "File explorer" })
map('n', "<Esc>", "<cmd>nohlsearch<CR>", { desc = "Clear search highlight" })

-- System clipboard: the line, or the selection
map('n', "<C-c>", '"+yy', { desc = "Copy line to clipboard" })
map('x', "<C-c>", '"+y', { desc = "Copy selection to clipboard" })
