-- What all language servers share. The servers are turned on in languages/.
--
-- Neovim's own keys:  K docs   grn rename   gra code action   grr references
--                     gri implementation   Ctrl+] definition   ]d [d next / previous error
vim.pack.add({
    { src = "https://github.com/mason-org/mason.nvim" },     -- :Mason installs servers
    { src = "https://github.com/neovim/nvim-lspconfig" },    -- how to start each server
})

require("mason").setup({
    ui = {
        icons = { package_installed = "✓", package_pending = "➜", package_uninstalled = "✗" },
    },
})

-- Every server: say what the completion menu can do
vim.lsp.config("*", { capabilities = require("blink-cmp").get_lsp_capabilities() })

-- Show the full message under the line the cursor is on
vim.diagnostic.config({ virtual_lines = { current_line = true } })

vim.keymap.set('n', "<leader>lf", vim.lsp.buf.format, { desc = "Format" })
vim.keymap.set('n', "<leader>lh", function()
    vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled())
end, { desc = "Show / hide parameter names and types" })
