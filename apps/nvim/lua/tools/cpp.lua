-- Building and running C and C++. The keys are in languages/c.lua.
--
-- In a CMake project:  configure, build, run from the project's folder.
-- Any other file:      compile just that file with the flags in compile_flags.txt,
--                      run from the file's folder. The program goes to ~/.cache/nvim/run.
local M = {}

local arguments = {} -- program -> its arguments, until Neovim closes
local building = false

-- ── running commands ────────────────────────────────────────────────────────

-- Put a compiler's output in the quickfix list (]q / [q go through it)
local function show_errors(output, dir)
    local lines = vim.split(output, "\n", { trimempty = true })
    -- tells Neovim which folder relative file names belong to
    table.insert(lines, 1, ("make[1]: Entering directory '%s'"):format(dir))
    vim.fn.setqflist({}, " ", { title = "Build", lines = lines })
    local found = vim.tbl_filter(function(item) return item.valid == 1 and item.bufnr > 0 end, vim.fn.getqflist())
    if #found > 0 then vim.fn.setqflist({}, "r", { title = "Build", items = found }) end
    vim.cmd("botright copen")
    if #found > 0 then vim.cmd.cfirst() end
end

-- Run commands one after the other, then done(); the first failure stops it
local function run_steps(steps, dir, done)
    if building then return vim.notify("Still building") end
    building = true
    vim.notify("Building …")
    local function step(i)
        if not steps[i] then
            building = false
            vim.cmd.cclose()
            vim.notify("Built")
            return done()
        end
        local ok, err = pcall(vim.system, steps[i], { cwd = dir, text = true }, vim.schedule_wrap(function(r)
            if r.code == 0 then return step(i + 1) end
            building = false
            vim.notify("Build failed", vim.log.levels.ERROR)
            show_errors(r.stdout .. r.stderr, dir)
        end))
        if not ok then
            building = false
            vim.notify("Can't run " .. steps[i][1] .. ": " .. err, vim.log.levels.ERROR)
        end
    end
    step(1)
end

-- ── a CMake project ─────────────────────────────────────────────────────────

local function read_json(path) return vim.json.decode(table.concat(vim.fn.readfile(path), "\n")) end

-- The outermost CMakeLists.txt, so a subfolder's one doesn't count
local function cmake_root(file)
    local all = vim.fs.find("CMakeLists.txt", {
        upward = true, path = vim.fs.dirname(file), stop = vim.env.HOME, limit = math.huge,
    })
    return all[#all] and vim.fs.dirname(all[#all])
end

-- Where compile_commands.json points to, or the build folder used last, or build/
local function build_dir(root)
    local link = vim.uv.fs_readlink(root .. "/compile_commands.json")
    if link then
        return vim.fs.dirname(vim.fs.normalize(link:sub(1, 1) == "/" and link or vim.fs.joinpath(root, link)))
    end
    local newest, time
    local caches = vim.fn.glob(root .. "/*/CMakeCache.txt", true, true)
    vim.list_extend(caches, vim.fn.glob(root .. "/*/*/CMakeCache.txt", true, true))
    for _, cache in ipairs(caches) do
        local t = vim.fn.getftime(cache)
        if not time or t > time then newest, time = vim.fs.dirname(cache), t end
    end
    return newest or root .. "/build"
end

-- The programs the project builds, as CMake itself lists them
local function programs(build)
    local reply = build .. "/.cmake/api/v1/reply/"
    local index = vim.fn.glob(reply .. "index-*.json", true, true)
    local list = {}
    for _, object in ipairs(read_json(index[#index]).objects) do
        if object.kind == "codemodel" then
            for _, ref in ipairs(read_json(reply .. object.jsonFile).configurations[1].targets) do
                local target = read_json(reply .. ref.jsonFile)
                if target.type == "EXECUTABLE" then
                    local path = target.artifacts[1].path
                    if path:sub(1, 1) ~= "/" then path = build .. "/" .. path end
                    local sources = vim.tbl_map(function(s) return s.path end, target.sources)
                    list[#list + 1] = { name = target.name, path = path, sources = sources }
                end
            end
        end
    end
    return list
end

local function build_cmake(root, file, done)
    local build = build_dir(root)
    vim.fn.mkdir(build .. "/.cmake/api/v1/query", "p")
    vim.fn.writefile({}, build .. "/.cmake/api/v1/query/codemodel-v2") -- asks for the list above

    local configure = { "cmake", "-S", root, "-B", build }
    if vim.fn.filereadable(build .. "/CMakeCache.txt") == 0 then
        vim.list_extend(configure, { "-DCMAKE_BUILD_TYPE=Debug", "-DCMAKE_EXPORT_COMPILE_COMMANDS=ON" })
    end
    -- Big headers (Vulkan) take up to 2 GB per compiler: don't run out of memory
    local jobs = math.floor(vim.uv.get_available_memory() / 2 ^ 31)
    jobs = math.max(1, math.min(jobs, vim.uv.available_parallelism()))

    run_steps({ configure, { "cmake", "--build", build, "--parallel", tostring(jobs) } }, root, function()
        if not done then return end
        local list = programs(build)
        local mine = vim.tbl_filter(function(p)
            return vim.tbl_contains(p.sources, vim.fs.relpath(root, file) or file)
        end, list)
        if #mine == 1 then list = mine end
        local function pick(p) if p then done({ path = p.path, dir = root }) end end
        if #list == 0 then return vim.notify("This project has no program to run", vim.log.levels.WARN) end
        if #list == 1 then return pick(list[1]) end
        vim.ui.select(list, { prompt = "Run which?", format_item = function(p) return p.name end }, pick)
    end)
end

-- ── a single file ───────────────────────────────────────────────────────────

local function build_file(file, done)
    if not file:match("%.c[cpx+]*$") then
        return vim.notify("Open a .c or .cpp file to build it", vim.log.levels.WARN)
    end
    local dir, flags = vim.fs.dirname(file), {}
    local flags_dir = vim.fs.root(file, "compile_flags.txt")
    if flags_dir then
        flags = vim.tbl_filter(function(l) return l ~= "" end, vim.fn.readfile(flags_dir .. "/compile_flags.txt"))
    end
    local out = vim.fn.stdpath("cache") .. "/run"
    vim.fn.mkdir(out, "p")
    local program = ("%s/%s-%s"):format(out, vim.fn.fnamemodify(file, ":t:r"), vim.fn.sha256(file):sub(1, 8))

    local command = { file:match("%.c$") and "cc" or "c++", "-g", "-Wall" }
    vim.list_extend(command, flags)
    vim.list_extend(command, { file, "-o", program })
    run_steps({ command }, flags_dir or dir, function()
        if done then done({ path = program, dir = dir }) end
    end)
end

local function build(done)
    vim.cmd("silent! wall")
    local file = vim.api.nvim_buf_get_name(0)
    local root = cmake_root(file)
    if root then build_cmake(root, file, done) else build_file(file, done) end
end

-- ── the program's window ────────────────────────────────────────────────────

local window, buffer

-- Start a command in the terminal at the bottom, replacing the last one
local function terminal(command, dir)
    if buffer and vim.api.nvim_buf_is_valid(buffer) then vim.api.nvim_buf_delete(buffer, { force = true }) end
    if window and vim.api.nvim_win_is_valid(window) then vim.api.nvim_win_close(window, true) end
    vim.cmd("botright 14new")
    window, buffer = vim.api.nvim_get_current_win(), vim.api.nvim_get_current_buf()
    return vim.fn.jobstart(command, { term = true, cwd = dir })
end

function M.build() build() end

function M.run()
    build(function(program)
        terminal(vim.list_extend({ program.path }, arguments[program.path] or {}), program.dir)
        vim.cmd.startinsert() -- ready for input
    end)
end

function M.set_args()
    build(function(program)
        local old = table.concat(arguments[program.path] or {}, " ")
        vim.ui.input({ prompt = "Arguments: ", default = old, completion = "file" }, function(text)
            if text then arguments[program.path] = require("dap.utils").splitstr(text) end
        end)
    end)
end

-- ── debugging ───────────────────────────────────────────────────────────────

-- gdb gives the program no input of its own, so it gets the terminal below
function M.debug_adapter(start)
    build(function(program)
        local code = vim.api.nvim_get_current_win()
        local job = terminal({ "sh", "-c", "trap '' INT QUIT TSTP; exec sleep infinity" }, program.dir)
        local tty = vim.api.nvim_get_chan_info(job).pty
        vim.cmd("normal! G") -- follow the output
        vim.api.nvim_set_current_win(code)

        local dap = require("dap")
        local function finish() vim.fn.jobstop(job) end
        dap.listeners.after.event_terminated["tools.cpp"] = finish
        dap.listeners.after.disconnect["tools.cpp"] = finish

        start({
            type = "executable",
            command = "gdb",
            args = { "-q", "-iex", "set inferior-tty " .. tty, "-i", "dap" },
            enrich_config = function(config, go)
                go(vim.tbl_extend("force", config, {
                    program = program.path,
                    cwd = program.dir,
                    args = arguments[program.path] or {},
                    -- no breakpoints: stop at main() instead of running through
                    stopAtBeginningOfMainSubprogram = next(require("dap.breakpoints").get()) == nil,
                }))
            end,
        })
    end)
end

return M
