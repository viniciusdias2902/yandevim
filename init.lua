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

require('yandevim').setup(require('config.yande'))
