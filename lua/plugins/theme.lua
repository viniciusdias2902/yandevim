-- The themes are our own: lua/yandevim/theme.lua.
require('yandevim.theme').transparent = require('config.yande').transparent == true
vim.cmd.colorscheme('yandere')
