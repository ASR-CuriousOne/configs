-- Rust
--
-- <leader>cr  build and run          <leader>cR  the same, in release mode (benchmarks)
-- <leader>ct  test under the cursor  <leader>cT  every test of the crate
-- <leader>cb  build                  <leader>ca  the program's arguments
-- F5          build and debug        <leader>dt  debug the test under the cursor
local build = require("tools.build") -- running and debugging
local rust = require("tools.rust")   -- how Rust is built

vim.lsp.config("rust_analyzer", {
    settings = {
        ["rust-analyzer"] = {
            check = { command = "clippy" }, -- on save: the compiler's errors, plus clippy's advice
            cargo = { targetDir = true },   -- its own build folder, so builds don't wait for it
        },
    },
})
vim.lsp.enable("rust_analyzer")

-- Debugging: rust-gdb is gdb that can show Strings, Vecs and enums
local dap = require("dap")
dap.adapters.rust_gdb = build.debug_adapter("rust-gdb")
dap.configurations.rust = { { name = "Build and debug", type = "rust_gdb", request = "launch" } }

vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("config.rust", { clear = true }),
    desc = "Rust: keys",
    pattern = "rust",
    callback = function(args)
        local function map(lhs, rhs, desc) vim.keymap.set('n', lhs, rhs, { buffer = args.buf, desc = desc }) end
        map("<leader>cb", build.build, "Build")
        map("<leader>cr", build.run, "Build and run")
        map("<leader>cR", function() build.run({ release = true }) end, "Build and run, release mode")
        map("<leader>ca", build.set_args, "Set the program's arguments")
        map("<leader>ct", function() build.run({ test = true }) end, "Test under the cursor")
        map("<leader>cT", rust.test_all, "All tests")
        map("<leader>dt", function()
            dap.run({ name = "Debug test", type = "rust_gdb", request = "launch", test = true })
        end, "Debug the test under the cursor")
    end,
})
