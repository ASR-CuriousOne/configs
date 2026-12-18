-- Neovim config. Each line below is a file in lua/: put the cursor on a name
-- and press gf to open it. After editing a file, <leader>o saves and re-runs it.
--
--   change a setting or key     config/options.lua, config/keymaps.lua
--   add a plugin                the plugins/ file it fits, or a new one listed here
--   add a language              a new file in languages/, listed here, and its
--                               parser in plugins/treesitter.lua
--   building, running           tools/build.lua, and one file per language there
--   change colours              not here: the desktop design system makes them
--                               (~/.config/design-system, then run `ds`)
--
-- Plugins: :lua vim.pack.update()    Language servers: :Mason
-- What can I press?  <leader>, then wait. Or search every key: <leader>fk

require("config.options") -- first: it sets <leader>
require("config.keymaps")
require("config.autocmds")

require("plugins.ui")         -- colours, icons, status line, key hints
require("plugins.telescope")  -- finding files and text
require("plugins.editing")    -- git changes, closing brackets
require("plugins.treesitter") -- highlighting and folds
require("plugins.completion") -- the completion menu
require("plugins.lsp")        -- what all language servers share
require("plugins.debug")      -- breakpoints, stepping, variables

require("languages.c")
require("languages.go")
require("languages.lua")
require("languages.markdown")
require("languages.python")
require("languages.rust")
require("languages.solidity")
require("languages.typst")
require("languages.vhdl")
require("languages.web") -- JavaScript, TypeScript, CSS, HTML, Prisma
