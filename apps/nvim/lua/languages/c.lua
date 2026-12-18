-- C, C++ and CMake
--
-- <leader>ch  header / source        <leader>cb  build
-- <leader>cr  build and run          <leader>ca  the program's arguments
-- F5          build and debug (the other debug keys: plugins/debug.lua)
--
-- Formatting style: ~/.clang-format    Bug hints: ~/.config/clangd/config.yaml
local build = require("tools.build") -- running and debugging
require("tools.cpp")                 -- how C and C++ are built

-- The system's clangd: it matches the installed compiler, Mason's can lag behind
local clangd = vim.fn.executable("/usr/bin/clangd") == 1 and "/usr/bin/clangd" or "clangd"
vim.lsp.config("clangd", {
    cmd = {
        clangd,
        "--header-insertion=never", -- don't add #includes by itself
        "--limit-results=50",       -- completions per list
    },
    -- Not .clang-format: the one in ~ would make all of ~ a single project
    root_markers = { { ".clangd", "compile_commands.json", "compile_flags.txt" }, ".git" },
})
vim.lsp.enable("clangd")

vim.lsp.config("neocmake", { cmd = { "neocmakelsp", "stdio" } })
vim.lsp.enable("neocmake")

vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("config.c", { clear = true }),
    desc = "C, C++ and CMake: keys and indent",
    pattern = { "c", "cpp", "cmake" },
    callback = function(args)
        local function map(lhs, rhs, desc) vim.keymap.set('n', lhs, rhs, { buffer = args.buf, desc = desc }) end
        map("<leader>cb", build.build, "Build")
        map("<leader>cr", build.run, "Build and run")
        map("<leader>ca", build.set_args, "Set the program's arguments")
        if args.match ~= "cmake" then
            map("<leader>ch", "<cmd>LspClangdSwitchSourceHeader<CR>", "Switch header / source")
            vim.bo[args.buf].expandtab = true -- spaces, like ~/.clang-format
        end
    end,
})

-- Debugging, with gdb
local dap = require("dap")
dap.adapters.gdb = build.debug_adapter("gdb")
dap.configurations.c = { { name = "Build and debug", type = "gdb", request = "launch" } }
dap.configurations.cpp = dap.configurations.c
