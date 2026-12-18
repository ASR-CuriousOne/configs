-- Debugging: breakpoints, stepping, variables.
-- How each language starts its debugger is in languages/ (now: C, C++, Go, Python and Rust).
--
-- F5 start / go on   F10 next line   F11 into the function   F12 out of it
vim.pack.add({ { src = "https://github.com/mfussenegger/nvim-dap" } })

local dap = require("dap")
local widgets = require("dap.ui.widgets")

local function map(lhs, rhs, desc) vim.keymap.set('n', lhs, rhs, { desc = desc }) end

-- The variables, in a window on the right
local variables = widgets.sidebar(widgets.scopes, { width = 45 })

map("<F5>", dap.continue, "Debug: start / go on")
map("<F10>", dap.step_over, "Debug: next line")
map("<F11>", dap.step_into, "Debug: into the function")
map("<F12>", dap.step_out, "Debug: out of the function")

map("<leader>db", dap.toggle_breakpoint, "Breakpoint on this line")
map("<leader>dB", function()
    vim.ui.input({ prompt = "Stop when: " }, function(c) if c and c ~= "" then dap.set_breakpoint(c) end end)
end, "Breakpoint with a condition")
map("<leader>dc", dap.run_to_cursor, "Run to the cursor")
map("<leader>de", widgets.hover, "Value under the cursor")
map("<leader>dv", variables.toggle, "Variables")
map("<leader>dr", dap.repl.toggle, "Debugger prompt")
map("<leader>dq", dap.terminate, "Stop debugging")

-- The variables open at the first stop and close at the end
dap.listeners.after.event_stopped["config"] = function() variables.open() end
dap.listeners.after.event_terminated["config"] = function() variables.close() end
dap.listeners.after.disconnect["config"] = function() variables.close() end

-- Margin signs, in the theme's colours
vim.fn.sign_define("DapBreakpoint", { text = "●", texthl = "DiagnosticError" })
vim.fn.sign_define("DapBreakpointCondition", { text = "◆", texthl = "DiagnosticError" })
vim.fn.sign_define("DapBreakpointRejected", { text = "○", texthl = "DiagnosticError" })
vim.fn.sign_define("DapStopped", { text = "▶", texthl = "DiagnosticWarn", linehl = "DiffText" })
