-- Highlighting and folds that understand the code
vim.pack.add({ { src = "https://github.com/nvim-treesitter/nvim-treesitter" } })

-- One parser per language; missing ones are downloaded at startup
require("nvim-treesitter").install({
    "lua", "vim", "vimdoc", "cpp", "c", "cmake", "python", "rust", "toml", "bash", "go", "gomod", "glsl", "vhdl",
    "markdown", "markdown_inline", "html",
})

vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("config.treesitter", { clear = true }),
    desc = "Start Treesitter highlighting",
    callback = function(args)
        pcall(vim.treesitter.start, args.buf) -- no parser: the plain highlighting stays
    end,
})
