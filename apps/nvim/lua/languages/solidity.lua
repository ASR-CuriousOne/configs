-- Solidity, with Foundry (forge, chisel)
vim.lsp.config("solidity", {
    cmd = { "nomicfoundation-solidity-language-server", "--stdio" },
    root_dir = vim.fs.root(0, { "foundry.toml", ".git", "package.json" }),
    settings = {
        solidity = {
            includePath = "lib",
            remapping = {
                ["@openzeppelin/"] = "lib/openzeppelin-contracts/contracts/",
            },
        },
    },
})
vim.lsp.enable("solidity")

vim.keymap.set('n', "<leader>fb", ":!forge build<CR>", { desc = "Forge Build" })
vim.keymap.set('n', "<leader>ft", ":!forge test<CR>", { desc = "Forge Test" })
vim.keymap.set('n', "<leader>fc", ":terminal chisel<CR>", { desc = "Open Chisel REPL" })

vim.api.nvim_create_autocmd("BufWritePost", {
    group = vim.api.nvim_create_augroup("config.solidity", { clear = true }),
    desc = "Format with forge after saving",
    pattern = "*.sol",
    callback = function()
        vim.fn.jobstart({ "forge", "fmt", vim.fn.expand("%") })
    end,
})
