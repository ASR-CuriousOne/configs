-- Editor settings. `:help 'name'` explains any of them.
vim.g.mapleader = ' '

-- Look
vim.o.termguicolors = true
vim.o.winborder = require("ds").border -- from the design system
vim.o.number = true
vim.o.relativenumber = true
vim.o.signcolumn = "yes"
vim.o.cursorline = true
vim.o.cursorlineopt = "number" -- only the line number marks the current line, no bar
vim.o.scrolloff = 6 -- keep a few lines around the cursor

-- Long lines
vim.o.wrap = true
vim.o.linebreak = true   -- break between words …
vim.o.breakindent = true -- … and keep the indent

-- Indent
vim.o.shiftwidth = 4
vim.o.tabstop = 4

-- Search
vim.o.ignorecase = true    -- any case …
vim.o.smartcase = true     -- … unless the pattern has a capital
vim.o.inccommand = "split" -- :s shows every change as you type it

-- Splits
vim.o.splitright = true
vim.o.splitbelow = true

-- Files
vim.o.swapfile = false
vim.o.undofile = true -- undo still works after closing a file
vim.o.confirm = true  -- :q with unsaved changes asks instead of failing
vim.o.updatetime = 300

-- Folds: made by treesitter, all open at first (zc closes one, zo opens it)
vim.o.foldmethod = "expr"
vim.o.foldexpr = "v:lua.vim.treesitter.foldexpr()"
vim.o.foldlevel = 99
vim.o.foldlevelstart = 99
