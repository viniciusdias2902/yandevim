local o = vim.o

-- Lines
o.number = true
o.relativenumber = true
o.cursorline = true
o.signcolumn = 'yes' -- always there, so the text does not jump when a diagnostic shows up
o.scrolloff = 6
o.wrap = false
o.breakindent = true -- with :set wrap, continuation lines keep the indentation

-- Indentation. The values per language are in config/autocmds.lua.
o.expandtab = true
o.shiftwidth = 4
o.tabstop = 4
o.softtabstop = -1 -- uses shiftwidth
o.smartindent = true
-- Python inside brackets: one level, and the closing one goes back to the start, as formatters do.
vim.g.python_indent = { open_paren = 'shiftwidth()', nested_paren = 'shiftwidth()', continue = 'shiftwidth()', closed_paren_align_last_line = false }

-- Search: ignores case, unless you type a capital letter
o.ignorecase = true
o.smartcase = true

-- Windows
o.splitright = true
o.splitbelow = true
o.winborder = 'single'
o.confirm = true -- asks instead of failing when you leave without saving

-- Files
o.undofile = true -- undo survives closing the file
o.updatetime = 250

-- y and p use the system clipboard.
-- Deferred because querying it slows down the startup.
vim.schedule(function() o.clipboard = 'unnamedplus' end)
