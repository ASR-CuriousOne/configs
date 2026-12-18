-- Python, with uv
--
-- <leader>cr  run                    <leader>ca  the program's arguments
-- <leader>ct  test under the cursor  <leader>cT  every test of the project
-- F5          debug                  <leader>dt  debug the test under the cursor
-- <leader>cb  install the project's packages (after changing them, so the editor sees them)
--
-- Formatting (<leader>lf) and lint rules: [tool.ruff] in a project's pyproject.toml
local build = require("tools.build")   -- running and debugging
local python = require("tools.python") -- how Python is run

-- ty: types, completion, definitions. It finds the project's .venv by itself.
vim.lsp.config("ty", {
    root_dir = function(buffer, start)
        local project = vim.fs.root(buffer, { { "pyproject.toml", "ty.toml", "requirements.txt", ".venv" }, ".git" })
        start(project or vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buffer), ":p:h")) -- none: the file's folder
    end,
})
-- ruff: likely mistakes (unused imports, shadowed names, loop traps), and formatting.
-- No style advice. A project with its own ruff rules uses those instead.
vim.lsp.config("ruff", {
    init_options = {
        settings = {
            configurationPreference = "filesystemFirst",
            lint = {
                select = { "E71", "E9", "F", "B" },
                ignore = { "F821", "B007", "B905" }, -- undefined names (ty has them), unused loop variables, zip()
            },
        },
    },
})
vim.lsp.enable({ "ty", "ruff" })

-- Debugging, with debugpy
local dap = require("dap")
dap.adapters.python = python.debug_adapter
dap.configurations.python = { { name = "Debug", type = "python", request = "launch" } }
dap.defaults.python.terminal_win_cmd = function() -- the program's window, like <leader>cr
    local code = vim.api.nvim_get_current_win()
    local buffer, window = build.window()
    vim.api.nvim_set_current_win(code)
    return buffer, window
end

vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("config.python", { clear = true }),
    desc = "Python: keys",
    pattern = "python",
    callback = function(args)
        local function map(lhs, rhs, desc) vim.keymap.set('n', lhs, rhs, { buffer = args.buf, desc = desc }) end
        map("<leader>cb", python.install, "Install the project's packages")
        map("<leader>cr", build.run, "Run")
        map("<leader>ca", build.set_args, "Set the program's arguments")
        map("<leader>ct", function() build.run({ test = true }) end, "Test under the cursor")
        map("<leader>cT", python.test_all, "All tests")
        map("<leader>dt", function()
            dap.run({ name = "Debug test", type = "python", request = "launch", test = true })
        end, "Debug the test under the cursor")
    end,
})
