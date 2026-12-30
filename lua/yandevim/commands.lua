--- The commands. Both languages always work, in lower case too, and without accents.
local choose, figure = require('yandevim.choose'), require('yandevim.figure')
local practice, theme = require('yandevim.practice'), require('yandevim.theme')
local ui = require('yandevim.lang').ui
local M = {}

--- Neovim only accepts commands that start with a capital letter. This makes :course work too.
local function command(names, f, opts)
  for _, name in ipairs(names) do
    vim.api.nvim_create_user_command(name, f, opts)
    local short = name:lower()
    vim.keymap.set('ca', short, function()
      return vim.fn.getcmdtype() == ':' and vim.fn.getcmdline() == short and name or short
    end, { expr = true })
  end
end

local BARE = {
  ['á'] = 'a', ['â'] = 'a', ['ã'] = 'a', ['é'] = 'e', ['ê'] = 'e', ['í'] = 'i', ['ó'] = 'o', ['ô'] = 'o', ['õ'] = 'o', ['ú'] = 'u', ['ç'] = 'c',
}
--- Lower case and without accents.
local function plain(text) return (vim.fn.tolower(text):gsub('[\195][\128-\191]', BARE)) end

--- A command that takes one of `names`, { id = name }, by the id or by the name in any of the languages. Without one, calls f().
local function choice(commands, names, f, desc)
  local function suggestions()
    local out = {}
    for id, name in pairs(names) do
      out[#out + 1] = id
      if plain(ui(name)) ~= id then out[#out + 1] = plain(ui(name)) end
    end
    return out
  end
  command(commands, function(o)
    local wanted = plain(vim.trim(o.args))
    if wanted == '' then return f() end
    for id, name in pairs(names) do
      if wanted == id or wanted == plain(name) or wanted == plain(ui(name)) then return f(id) end
    end
    vim.notify(ui('There is no such option: ') .. o.args, vim.log.levels.WARN)
  end, {
    nargs = '?', desc = desc,
    complete = function(start) return vim.tbl_filter(function(v) return vim.startswith(v, plain(start)) end, suggestions()) end,
  })
end

function M.setup()
  command({ 'Course', 'Curso' }, function(o) practice.open_course(o.args) end, { nargs = '?', desc = 'Opens the Vim course' })
  command({ 'Practice', 'Treino' }, practice.open, { desc = 'Opens the practice' })
  choice({ 'Theme', 'Tema' }, vim.tbl_extend('error', { auto = 'auto' }, theme.NAMES), choose.theme, 'Changes the theme')
  choice({ 'Yandevim' }, figure.NAMES, function(girl)
    if girl then choose.girl(girl) else require('yandevim').open() end
  end, 'Opens the homepage or, with a name, changes who is there')
end

return M
