-- How Rust is built, with cargo. Running and debugging are in tools/build.lua.
--
-- The program: the one this file belongs to, else the crate's default, else it asks.
-- It runs from the crate's folder, like `cargo run` there.
local build = require("tools.build")

-- What cargo prints: one JSON object per line
local function messages(output)
    local list = {}
    for line in output:gmatch("[^\n]+") do
        local ok, message = pcall(vim.json.decode, line, { luanil = { object = true } })
        if ok and type(message) == "table" then list[#list + 1] = message end
    end
    return list
end

-- Compiler errors -> quickfix items
local function errors(output, root)
    local items = {}
    for _, m in ipairs(messages(output)) do
        if m.reason == "compiler-message" and m.message.level == "error" then
            for _, span in ipairs(m.message.spans) do
                if span.is_primary then
                    local code = m.message.code and m.message.code.code .. ": " or ""
                    items[#items + 1] = {
                        filename = span.file_name:sub(1, 1) == "/" and span.file_name
                            or vim.fs.joinpath(root, span.file_name),
                        lnum = span.line_start, col = span.column_start, type = "E",
                        text = code .. m.message.message .. (span.label and " — " .. span.label or ""),
                    }
                    break
                end
            end
        end
    end
    return items
end

-- The crate this file is in: cargo's description of it, and the workspace folder
local function crate()
    local dir = vim.fs.root(0, "Cargo.toml")
    if not dir then return vim.notify("Not in a cargo project", vim.log.levels.WARN) end
    local r = vim.system({ "cargo", "metadata", "--no-deps", "--format-version", "1" }, { cwd = dir, text = true }):wait()
    if r.code ~= 0 then return vim.notify(r.stderr, vim.log.levels.ERROR) end
    local data = vim.json.decode(r.stdout, { luanil = { object = true } })
    for _, package in ipairs(data.packages) do
        if vim.fs.dirname(package.manifest_path) == dir then return package, dir, data.workspace_root end
    end
    vim.notify("Open a file of one of the workspace's crates", vim.log.levels.WARN)
end

-- Run a cargo command, then start(the program it built)
local function cargo(command, dir, root, start)
    local full = vim.list_extend({ "cargo" }, command)
    table.insert(full, 3, "--message-format=json")
    build.steps({ full }, dir, function(output)
        local path
        for _, m in ipairs(messages(output)) do
            if m.reason == "compiler-artifact" and m.executable then path = m.executable end
        end
        start(path)
    end, function(output) return errors(output, root) end)
end

-- The test the cursor is in (or the whole test module), as rust-analyzer sees it
local function test_at_cursor(package, dir, root, done)
    local client = vim.lsp.get_clients({ bufnr = 0, name = "rust_analyzer" })[1]
    if not client then return vim.notify("rust-analyzer isn't running", vim.log.levels.WARN) end
    local at = vim.lsp.util.make_position_params(0, client.offset_encoding)
    client:request("experimental/runnables", at, function(_, list)
        -- of the tests and test modules around the cursor, the smallest
        local test, size
        for _, r in ipairs(list or {}) do
            local range = r.location and r.location.targetRange
            if range and (r.label:match("^test ") or r.label:match("^test%-mod ")) then
                local first, last = range.start.line, range["end"].line
                local inside = first <= at.position.line and at.position.line <= last
                if inside and (not size or last - first < size) then test, size = r, last - first end
            end
        end
        if not test then return vim.notify("No test here", vim.log.levels.WARN) end
        local command = vim.list_extend(vim.deepcopy(test.args.cargoArgs), { "--no-run" })
        cargo(command, dir, root, function(path)
            done({ path = path, dir = dir, args = test.args.executableArgs })
        end)
    end, 0)
end

build.targets.rust = function(done, want)
    local package, dir, root = crate()
    if not package then return end
    if want.test then return test_at_cursor(package, dir, root, done) end

    local command = { "build", "--package", package.name }
    if want.release then table.insert(command, "--release") end
    if not want.program then return cargo(command, dir, root, done) end

    local file = vim.api.nvim_buf_get_name(0)
    local programs, preferred = {}, nil
    for _, t in ipairs(package.targets) do
        local kind = t.kind[1]
        if kind == "bin" or kind == "example" then
            local p = { name = t.name, kind = kind }
            if t.src_path == file then preferred = p end
            if kind == "bin" then programs[#programs + 1] = p end
            if t.name == package.default_run then preferred = preferred or p end
        end
    end
    build.pick(preferred and { preferred } or programs, function(p)
        vim.list_extend(command, { "--" .. p.kind, p.name })
        cargo(command, dir, root, function(path)
            done({ path = path, dir = dir, key = package.name .. ":" .. p.name })
        end)
    end)
end

-- Every test of the crate, in the terminal
return {
    test_all = function()
        local package, dir = crate()
        if not package then return end
        vim.cmd("silent! wall")
        build.terminal({ "cargo", "test", "--package", package.name }, dir)
        vim.cmd("normal! G")
    end,
}
