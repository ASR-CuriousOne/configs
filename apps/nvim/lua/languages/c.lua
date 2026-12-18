-- C, C++ and CMake
vim.lsp.config("clangd", { cmd = { "clangd", "--header-insertion=never" } }) -- don't add #includes by itself
vim.lsp.enable("clangd")

vim.lsp.config("neocmake", { cmd = { "neocmakelsp", "stdio" } })
vim.lsp.enable("neocmake")
