-- How C and C++ are built. Running and debugging are in tools/build.lua.
--
-- In a CMake project:  configure, build, run from the project's folder.
-- Any other file:      compile just that file with the flags in compile_flags.txt,
--                      run from the file's folder. The program goes to ~/.cache/nvim/run.
local build = require("tools.build")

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

local function build_cmake(root, file, done, want)
    local dir = build_dir(root)
    vim.fn.mkdir(dir .. "/.cmake/api/v1/query", "p")
    vim.fn.writefile({}, dir .. "/.cmake/api/v1/query/codemodel-v2") -- asks for the list above

    local configure = { "cmake", "-S", root, "-B", dir }
    if vim.fn.filereadable(dir .. "/CMakeCache.txt") == 0 then
        vim.list_extend(configure, { "-DCMAKE_BUILD_TYPE=Debug", "-DCMAKE_EXPORT_COMPILE_COMMANDS=ON" })
    end
    -- Big headers (Vulkan) take up to 2 GB per compiler: don't run out of memory
    local jobs = math.floor(vim.uv.get_available_memory() / 2 ^ 31)
    jobs = math.max(1, math.min(jobs, vim.uv.available_parallelism()))

    build.steps({ configure, { "cmake", "--build", dir, "--parallel", tostring(jobs) } }, root, function()
        if not want.program then return done({ path = dir, dir = root }) end
        local list = programs(dir)
        local mine = vim.tbl_filter(function(p)
            return vim.tbl_contains(p.sources, vim.fs.relpath(root, file) or file)
        end, list)
        if #mine == 1 then list = mine end
        build.pick(list, function(p) done({ path = p.path, dir = root }) end)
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
    build.steps({ command }, flags_dir or dir, function()
        done({ path = program, dir = dir })
    end)
end

local function target(done, want)
    local file = vim.api.nvim_buf_get_name(0)
    local root = cmake_root(file)
    if root then build_cmake(root, file, done, want) else build_file(file, done) end
end

build.targets.c, build.targets.cpp, build.targets.cmake = target, target, target
