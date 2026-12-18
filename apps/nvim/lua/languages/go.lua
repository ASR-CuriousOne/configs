-- Go
--
-- <leader>cr  build and run          <leader>cR  the same, watching for data races
-- <leader>ct  test under the cursor  <leader>cT  every test of the module
-- <leader>cb  build                  <leader>ca  the program's arguments
-- F5          build and debug        <leader>dt  debug the test under the cursor
-- <leader>lf  format, and add or remove imports
local build = require("tools.build") -- running and debugging
local go = require("tools.go")       -- how Go is built

local root = vim.lsp.config.gopls.root_dir
vim.lsp.config("gopls", {
    root_dir = function(buffer, start)
        root(buffer, function(dir) -- no module: the file's folder
            start(dir or vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buffer), ":p:h"))
        end)
    end,
    settings = {
        gopls = {
            hints = { -- shown with <leader>lh
                assignVariableTypes = true, compositeLiteralFields = true, constantValues = true,
                parameterNames = true, rangeVariableTypes = true,
            },
        },
    },
})
vim.lsp.enable("gopls")

-- gopls keeps imports apart from formatting
local function format()
    local client = vim.lsp.get_clients({ bufnr = 0, name = "gopls" })[1]
    if not client then return vim.notify("gopls isn't running", vim.log.levels.WARN) end
    local params = vim.lsp.util.make_range_params(0, client.offset_encoding)
    params.context = { only = { "source.organizeImports" }, diagnostics = {} }
    local reply = client:request_sync("textDocument/codeAction", params, 3000, 0)
    for _, action in ipairs(reply and reply.result or {}) do
        if action.edit then vim.lsp.util.apply_workspace_edit(action.edit, client.offset_encoding) end
    end
    vim.lsp.buf.format({ name = "gopls" })
end

-- Debugging, with Delve
local dap = require("dap")
dap.adapters.go = go.debug_adapter
dap.configurations.go = { { name = "Build and debug", type = "go", request = "launch" } }

vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("config.go", { clear = true }),
    desc = "Go: keys",
    pattern = "go",
    callback = function(args)
        local function map(lhs, rhs, desc) vim.keymap.set('n', lhs, rhs, { buffer = args.buf, desc = desc }) end
        map("<leader>cb", build.build, "Build")
        map("<leader>cr", build.run, "Build and run")
        map("<leader>cR", function() build.run({ race = true }) end, "Build and run, watching for data races")
        map("<leader>ca", build.set_args, "Set the program's arguments")
        map("<leader>ct", function() build.run({ test = true }) end, "Test under the cursor")
        map("<leader>cT", go.test_all, "All tests")
        map("<leader>lf", format, "Format and fix imports")
        map("<leader>dt", function()
            dap.run({ name = "Debug test", type = "go", request = "launch", test = true })
        end, "Debug the test under the cursor")
    end,
})
