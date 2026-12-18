-- How Go is built. Running and debugging are in tools/build.lua.
--
-- The program: the package this file belongs to, else it asks which of the module's.
-- It runs from the module's folder. Files without a go.mod: their folder is the program.
local build = require("tools.build")

local function module() return vim.fs.root(0, "go.mod") end
local function folder() return vim.fn.expand("%:p:h") end

-- Where the program goes: ~/.cache/nvim/run
local function output(name, from)
    local out = vim.fn.stdpath("cache") .. "/run"
    vim.fn.mkdir(out, "p")
    return ("%s/%s-%s"):format(out, name, vim.fn.sha256(from):sub(1, 8))
end

-- Where a run failed: the first line of a crash that is your own code, or the failed checks.
local function errors(dir)
    local function own(path)
        if path:sub(1, 1) ~= "/" then
            -- `go test ./...` names files without their folder
            local direct = vim.fs.joinpath(dir, path)
            path = vim.uv.fs_stat(direct) and direct or vim.fn.glob(dir .. "/**/" .. path, true, true)[1] or ""
        end
        return vim.startswith(path, dir .. "/") and path
    end
    return function(text)
        local items, crash = {}, nil
        for line in vim.gsplit(text, "\n") do
            crash = line:match("^panic: .*") or line:match("^fatal error: .*") or line:match("^WARNING: DATA RACE")
                or crash
            local path, lnum = line:match("^%s+(/.-%.go):(%d+)") -- a crash's
            local message = crash
            if not path then
                path, lnum, message = line:match("^%s*([^%s:]+%.go):(%d+):[%d:]* ?(.*)") -- a test's or the compiler's
            end
            path = path and message and own(path)
            if path then
                items[#items + 1] = { filename = path, lnum = tonumber(lnum), type = "E", text = message }
                if message == crash then crash = nil end -- one line per crash
            end
        end
        return items
    end
end

-- The test function the cursor is in. Outside one: every test of the package.
local function test_at_cursor()
    vim.treesitter.get_parser(0):parse()
    local node = vim.treesitter.get_node()
    while node do
        if node:type() == "function_declaration" then
            local name = vim.treesitter.get_node_text(node:field("name")[1], 0)
            if name:match("^Test") then return "^" .. name .. "$" end
        end
        node = node:parent()
    end
    return "."
end

build.targets.go = function(done, want)
    local dir, here, file = module(), folder(), vim.api.nvim_buf_get_name(0)

    local flags = {}
    if want.debug then flags = { "-gcflags", "all=-N -l" } end -- keep every variable visible
    if want.race then flags = { "-race" } end
    local function go(command, what, path, start)
        local full = vim.list_extend({ "go" }, command)
        vim.list_extend(full, flags)
        if path then vim.list_extend(full, { "-o", path }) end
        build.steps({ vim.list_extend(full, what) }, dir and not want.test and dir or here, start)
    end

    if want.test then
        if not file:match("_test%.go$") then
            return vim.notify("No test here: tests are in *_test.go", vim.log.levels.WARN)
        elseif not dir then
            return vim.notify("Tests need a go.mod: go mod init <name>", vim.log.levels.WARN)
        end
        local path, name = output("test", here), test_at_cursor()
        return go({ "test", "-c" }, { "." }, path, function()
            done({ path = path, dir = here, args = { "-test.v", "-test.run", name }, errors = errors(here) })
        end)
    end

    if not dir then -- go wants the files by name then
        local files = vim.tbl_filter(function(f) return not f:match("_test%.go$") end,
            vim.fn.glob(here .. "/*.go", true, true))
        local path = output(vim.fs.basename(here), here)
        return go({ "build" }, files, path, function() done({ path = path, dir = here, errors = errors(here) }) end)
    end

    if not want.program then return go({ "build" }, { "./..." }, nil, function() done({ path = dir, dir = dir }) end) end

    local list = vim.system({ "go", "list", "-e", "-f", '{{if eq .Name "main"}}{{.Dir}}{{end}}', "./..." },
        { cwd = dir, text = true }):wait()
    local programs = {}
    for d in (list.stdout or ""):gmatch("[^\n]+") do
        local p = { name = vim.fs.relpath(dir, d) or d, dir = d }
        if p.name == "." then p.name = vim.fs.basename(dir) end
        programs[#programs + 1] = p
        if d == here then programs = { p } break end
    end
    build.pick(programs, function(p)
        local path = output(vim.fs.basename(p.dir), p.dir)
        go({ "build" }, { p.dir }, path, function() done({ path = path, dir = dir, errors = errors(dir) }) end)
    end)
end

local M = {}

-- Every test of the module
function M.test_all()
    local dir = module()
    if not dir then return vim.notify("Tests need a go.mod: go mod init <name>", vim.log.levels.WARN) end
    vim.cmd("silent! wall")
    build.terminal({ "go", "test", "./..." }, dir, errors(dir))
    vim.cmd("normal! G")
end

-- Delve as a debugger for nvim-dap. It runs in the program's window, so typing works there.
function M.debug_adapter(start, config)
    build.prepare({ program = true, debug = true, test = config.test }, function(program)
        local dap = require("dap")
        local stop_at_main = build.stop_at_start(config)

        local socket = vim.uv.new_tcp() -- a free port
        socket:bind("127.0.0.1", 0)
        local port = socket:getsockname().port
        socket:close()

        local code = vim.api.nvim_get_current_win()
        build.terminal({ "dlv", "dap", "--listen", "127.0.0.1:" .. port }, program.dir)
        vim.cmd("normal! G") -- follow the output
        vim.api.nvim_set_current_win(code)

        dap.listeners.before.event_initialized["tools.go"] = function(session)
            if session.config.type == "go" and stop_at_main then
                session:request("setFunctionBreakpoints", { breakpoints = { { name = "main.main" } } }, function() end)
            end
        end
        start({
            type = "server",
            host = "127.0.0.1",
            port = port,
            enrich_config = function(c, go)
                go(vim.tbl_extend("force", c, {
                    mode = "exec",
                    program = program.path,
                    args = program.args,
                    cwd = program.dir,
                    hideSystemGoroutines = true,
                }))
            end,
        })
    end)
end

return M
