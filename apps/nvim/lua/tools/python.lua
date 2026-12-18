-- How Python is run, with uv. Running and debugging are in tools/build.lua.
--
-- `uv run` finds the project's .venv, and makes or updates it from pyproject.toml first.
-- Programs run from the project's folder. A file without a project: from its own folder.
local build = require("tools.build")

local markers = { "pyproject.toml", "requirements.txt", ".venv" }

local function project() return vim.fs.root(0, { markers }) or vim.fn.expand("%:p:h") end

-- pytest, without having to add it to the project. It runs unittest tests too.
local with_pytest = { "uv", "run", "--with", "pytest", "python" }

-- Where it failed: for each error, the last line of it that is in your own code
local function errors(dir)
    local function own(path)
        if path:sub(1, 1) ~= "/" then path = vim.fs.joinpath(dir, path) end
        local library = path:find("/site-packages/", 1, true) or path:find("/.venv/", 1, true)
        return not library and vim.startswith(path, dir .. "/") and vim.uv.fs_stat(path) and path
    end
    return function(output)
        local items, last = {}, nil
        local function add(text)
            if last and not text:match("^KeyboardInterrupt") then
                items[#items + 1] = { filename = last[1], lnum = last[2], type = "E", text = text }
            end
            last = nil
        end
        for line in vim.gsplit(output, "\n") do
            local path, lnum = line:match('^  File "(.-)", line (%d+)') -- Python's own
            local tested, at, text = line:match("^(%S.-%.py):(%d+): ?(.*)") -- pytest's
            path, lnum = own(path or tested or ""), tonumber(lnum or at)
            if path and lnum then last = { path, lnum } end
            if tested then
                if text ~= "" then add(text) end
            elseif line:match("^[%a_][%w_.]*:") or line:match("^[%a_][%w_.]*$") then
                add(line) -- "ValueError: …" ends Python's
            end
        end
        return items
    end
end

-- The test the cursor is in, as pytest names it: file::Class::test.
-- In a class but outside its tests: the whole class. Outside both: the whole file.
local function test_at_cursor()
    local file = vim.api.nvim_buf_get_name(0)
    local name = vim.fs.basename(file)
    if not (name:match("^test_") or name:match("_test%.py$")) then return end
    vim.treesitter.get_parser(0):parse()
    local node, names = vim.treesitter.get_node(), {}
    while node do
        local def = node:type() == "decorated_definition" and node:field("definition")[1] or node
        local class, func = def:type() == "class_definition", def:type() == "function_definition"
        if class or func then
            local n = vim.treesitter.get_node_text(def:field("name")[1], 0)
            if (class or n:match("^test")) and names[1] ~= n then table.insert(names, 1, n) end
        end
        node = node:parent()
    end
    return table.concat(vim.list_extend({ file }, names), "::")
end

build.targets.python = function(done, want)
    local dir = project()
    if want.test then
        local test = test_at_cursor()
        if not test then return vim.notify("No test here: tests are in test_*.py", vim.log.levels.WARN) end
        local command = vim.list_extend(vim.deepcopy(with_pytest), { "-m", "pytest" })
        return done({ python = with_pytest, command = command, args = { test }, dir = dir, errors = errors(dir) })
    end
    local file = vim.api.nvim_buf_get_name(0)
    done({
        path = file, dir = dir, errors = errors(dir),
        python = { "uv", "run", "python" }, command = { "uv", "run", "python", file },
    })
end

local M = {}

-- Every test of the project
function M.test_all()
    vim.cmd("silent! wall")
    local dir = project()
    build.terminal(vim.list_extend(vim.deepcopy(with_pytest), { "-m", "pytest" }), dir, errors(dir))
    vim.cmd("normal! G")
end

-- Put the project's packages in its .venv, then let the editor see them
function M.install()
    local dir = project()
    local steps
    if vim.uv.fs_stat(dir .. "/pyproject.toml") then
        steps = { { "uv", "sync", "--inexact" } } -- inexact: keeps what you added by hand
    elseif vim.uv.fs_stat(dir .. "/requirements.txt") then
        steps = { { "uv", "pip", "install", "-r", "requirements.txt" } }
        if not vim.uv.fs_stat(dir .. "/.venv") then table.insert(steps, 1, { "uv", "venv" }) end
    else
        return vim.notify("No pyproject.toml or requirements.txt here", vim.log.levels.WARN)
    end
    vim.cmd("silent! wall")
    build.steps(steps, dir, function() vim.cmd("lsp restart ty") end)
end

-- debugpy as a debugger for nvim-dap. It comes from Mason, so projects don't need it.
function M.debug_adapter(start, config)
    build.prepare({ program = true, test = config.test }, function(program)
        local no_breakpoints = next(require("dap.breakpoints").get()) == nil
        if no_breakpoints and config.test then
            vim.notify("No breakpoint set: the test will just run", vim.log.levels.WARN)
        end
        start({
            type = "executable",
            command = "debugpy-adapter",
            enrich_config = function(c, go)
                go(vim.tbl_extend("force", c, {
                    python = program.python,
                    debugLauncherPython = vim.fn.exepath("python3"), -- or it would take uv for Python
                    program = program.path,
                    module = config.test and "pytest" or nil,
                    args = program.args,
                    cwd = program.dir,
                    console = "integratedTerminal",
                    -- no breakpoints: stop at the first line instead of running through
                    stopOnEntry = no_breakpoints and not config.test,
                }))
            end,
        })
    end)
end

return M
