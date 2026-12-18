-- Typst. :TypstPreview opens a live preview in the browser.
vim.lsp.enable("tinymist")

vim.pack.add({ { src = "https://github.com/chomosuke/typst-preview.nvim" } })
require("typst-preview").setup({})
