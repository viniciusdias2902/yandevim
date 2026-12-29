-- Yandevim. Each subject has its own file: see README.md.
vim.loader.enable()

-- The leader key has to exist before any keymap.
vim.g.mapleader = ' '
vim.g.maplocalleader = ' '

require('config.options')
require('config.autocmds')
require('config.root')

require('plugins.theme')
require('plugins.snacks')
require('plugins.treesitter')
require('config.pairs') -- before the completion, which also uses Enter
require('plugins.completion')

require('config.lsp')
require('config.keymaps')
require('yandevim.notes').setup()

require('yandevim').setup(require('config.yande'))

-- What is only yours goes in lua/config/personal.lua. Git ignores it.
local ok, problem = pcall(require, 'config.personal')
if not ok and not problem:find("module 'config.personal' not found", 1, true) then vim.notify(problem, vim.log.levels.ERROR) end
