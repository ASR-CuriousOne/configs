-- Markdown: drawn nicely in the editor, with a live preview in the browser
vim.pack.add({
    { src = "https://github.com/OXY2DEV/markview.nvim" },
    { src = "https://github.com/iamcco/markdown-preview.nvim" },
})

require("markview").setup({})

-- The browser preview needs a program of its own: fetch it if it's missing
if #vim.api.nvim_get_runtime_file("app/bin/markdown-preview-*", false) == 0 then
    pcall(vim.fn["mkdp#util#install"])
end

vim.keymap.set('n', "<leader>mp", "<cmd>MarkdownPreviewToggle<CR>", { desc = "Toggle Markdown Preview in Browser" })
