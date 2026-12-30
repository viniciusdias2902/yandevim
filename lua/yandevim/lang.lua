--- The two languages: `editor` is for menus, keymaps and notices. `speech` is for Yandevim and everything done with her: talk, course and practice.
--- The code is written in English and lang/pt.lua has the translations.
local settings = require('yandevim.settings')
local M = { NAMES = { en = 'English', pt = 'Português' }, ORDER = { 'en', 'pt' } }
local LOCALES = { en = 'en_US.UTF-8', pt = 'pt_BR.UTF-8' }
local system = vim.v.lang:match('^pt') and 'pt' or 'en'

--- The language fixed in lua/config/yande.lua, the one picked on the homepage or the one of the system.
function M.load()
  local config, saved = require('config.yande'), settings.read()
  local function fixed(field) return M.NAMES[config[field]] and config[field] or M.NAMES[saved[field]] and saved[field] end
  M.editor, M.speech = fixed('language') or system, fixed('speech') or fixed('language') or system
  -- Neovim's own messages follow a language that was chosen. The locale may not exist on this machine.
  if fixed('language') then pcall(vim.cmd.language, 'messages', LOCALES[M.editor]) end
end

function M.words(language) return require('yandevim.lang.' .. language) end
local function translate(language, text) return M.words(language).strings[text] or text end

--- A text in the language of the editor.
function M.ui(text) return translate(M.editor, text) end
--- A text in her language.
function M.her(text) return translate(M.speech, text) end

M.load()
return M
