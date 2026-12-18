-- Building, running and debugging, for every language that has a target below.
--
-- A target is a function that builds what the current file belongs to:
--     targets.rust = function(done, want) … end
--   want    what to build: { program = true }, { test = true }, { release = true },
--           { race = true }, { debug = true }
--   done    called after a good build, with the program to start:
--           { path, dir = folder to run in }, and if needed:
--           args = {…}, key = name to remember the arguments by,
--           command = {…} to start it with instead of path,
--           errors = function(output) that finds quickfix items when it fails
-- The targets are in tools/cpp.lua, go.lua, python.lua and rust.lua.
local M = { targets = {} }

local arguments = {} -- program -> its arguments, until Neovim closes
local building = false

-- ── running commands ────────────────────────────────────────────────────────

-- Put errors in the quickfix list (]q / [q go through it) and go to the first
local function show_errors(items, output, dir)
    if #items == 0 then -- not parsed by the language: let Neovim find them
        local lines = vim.split(output, "\n", { trimempty = true })
        -- tells Neovim which folder relative file names belong to
        table.insert(lines, 1, ("make[1]: Entering directory '%s'"):format(dir))
        vim.fn.setqflist({}, " ", { title = "Build", lines = lines })
        items = vim.tbl_filter(function(i) return i.valid == 1 and i.bufnr > 0 end, vim.fn.getqflist())
    end
    if #items > 0 then vim.fn.setqflist({}, " ", { title = "Build", items = items }) end
    vim.cmd("botright copen")
    if #items > 0 then vim.cmd.cfirst() end
end

-- Run commands one after the other, then done(output of the last one).
-- The first failure stops it; parse(output) may turn it into quickfix items.
function M.steps(steps, dir, done, parse)
    if building then return vim.notify("Still building") end
    building = true
    vim.notify("Building …")
    local function step(i, output)
        if not steps[i] then
            building = false
            vim.cmd.cclose()
            vim.notify("Built")
            return done(output)
        end
        local ok, err = pcall(vim.system, steps[i], { cwd = dir, text = true }, vim.schedule_wrap(function(r)
            if r.code == 0 then return step(i + 1, r.stdout) end
            building = false
            vim.notify("Build failed", vim.log.levels.ERROR)
            local items = parse and parse(r.stdout) or {}
            show_errors(items, parse and r.stderr or r.stdout .. r.stderr, dir)
        end))
        if not ok then
            building = false
            vim.notify("Can't run " .. steps[i][1] .. ": " .. err, vim.log.levels.ERROR)
        end
    end
    step(1)
end

-- One program: take it. Several: ask. list = { { name = … }, … }
function M.pick(list, done)
    if #list == 0 then return vim.notify("This project has no program to run", vim.log.levels.WARN) end
    if #list == 1 then return done(list[1]) end
    vim.ui.select(list, { prompt = "Run which?", format_item = function(p) return p.name end }, function(p)
        if p then done(p) end
    end)
end

-- Build what the current file belongs to, then done(program)
function M.prepare(want, done)
    local target = M.targets[vim.bo.filetype]
    if not target then return vim.notify("Don't know how to build this file", vim.log.levels.WARN) end
    vim.cmd("silent! wall")
    target(function(program)
        program.key = program.key or program.path
        program.args = program.args or arguments[program.key] or {}
        done(program)
    end, want)
end

-- ── the program's window ────────────────────────────────────────────────────

local buffer

-- An empty window at the bottom, replacing the last program's
function M.window()
    if buffer and vim.api.nvim_buf_is_valid(buffer) then
        vim.api.nvim_buf_delete(buffer, { force = true }) -- closes its window too
    end
    vim.cmd("botright 14new")
    buffer = vim.api.nvim_get_current_buf()
    return buffer, vim.api.nvim_get_current_win()
end

-- Start a command there. If it fails, errors(output) may find the lines to go to.
function M.terminal(command, dir, errors)
    local code = vim.api.nvim_get_current_win()
    local buf, win = M.window()
    local output = { "" }
    return vim.fn.jobstart(command, {
        term = true,
        cwd = dir,
        on_stdout = errors and function(_, data)
            output[#output] = (output[#output] or "") .. data[1] -- the rest of the last line
            vim.list_extend(output, data, 2)
        end,
        on_exit = errors and function(_, status)
            if status == 0 or not vim.api.nvim_buf_is_valid(buf) then return end
            local text = table.concat(output, "\n"):gsub("\27%[[%d;]*m", ""):gsub("\r", "") -- no colours
            local items = errors(text)
            if #items == 0 then return end
            vim.fn.setqflist({}, " ", { title = "Run", items = items })
            -- go there, unless you already moved on to something else
            if vim.api.nvim_get_current_win() == win and vim.api.nvim_win_is_valid(code) then
                vim.cmd.stopinsert()
                vim.api.nvim_set_current_win(code)
                vim.cmd.cfirst()
            end
        end,
    })
end

-- ── for the keys ────────────────────────────────────────────────────────────

function M.build() M.prepare({}, function() end) end

-- want: nothing for the program, or one of the others at the top, like { test = true }
function M.run(want)
    M.prepare(vim.tbl_extend("force", { program = true }, want or {}), function(program)
        local command = vim.list_extend({}, program.command or { program.path })
        M.terminal(vim.list_extend(command, program.args), program.dir, program.errors)
        vim.cmd.startinsert() -- ready for input
    end)
end

function M.set_args()
    M.prepare({ program = true }, function(program)
        vim.ui.input({
            prompt = "Arguments: ", default = table.concat(program.args, " "), completion = "file",
        }, function(text)
            if text then arguments[program.key] = require("dap.utils").splitstr(text) end
        end)
    end)
end

-- ── debugging ───────────────────────────────────────────────────────────────

-- No breakpoints: a program stops at its first line instead of running through.
-- A test just runs, with a warning.
function M.stop_at_start(config)
    if next(require("dap.breakpoints").get()) then return false end
    if config.test then vim.notify("No breakpoint set: the test will just run", vim.log.levels.WARN) end
    return not config.test
end

-- gdb as a debugger for nvim-dap. `gdb` is the command: gdb, or rust-gdb.
-- gdb gives the program no input of its own, so it gets the terminal below.
function M.debug_adapter(gdb)
    return function(start, config)
        M.prepare({ program = true, test = config.test }, function(program)
            local code = vim.api.nvim_get_current_win()
            local job = M.terminal({ "sh", "-c", "trap '' INT QUIT TSTP; exec sleep infinity" }, program.dir)
            local tty = vim.api.nvim_get_chan_info(job).pty
            vim.cmd("normal! G") -- follow the output
            vim.api.nvim_set_current_win(code)

            local dap = require("dap")
            local function finish() vim.fn.jobstop(job) end
            dap.listeners.after.event_terminated["tools.build"] = finish
            dap.listeners.after.disconnect["tools.build"] = finish

            local stop_at_main = M.stop_at_start(config)
            start({
                type = "executable",
                command = gdb,
                args = { "-q", "-iex", "set inferior-tty " .. tty, "-i", "dap" },
                enrich_config = function(c, go)
                    go(vim.tbl_extend("force", c, {
                        program = program.path,
                        cwd = program.dir,
                        args = program.args,
                        stopAtBeginningOfMainSubprogram = stop_at_main,
                    }))
                end,
            })
        end)
    end
end

return M
