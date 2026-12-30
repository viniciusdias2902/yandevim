--- What was chosen inside the editor: who speaks for her, the languages, the girl, the theme and the folder of the notes.
--- Kept in the data folder, out of the configuration.
local options, store = require('yandevim.options'), require('yandevim.store')
local M = { path = vim.fs.joinpath(vim.fn.stdpath('data'), 'settings.json') }

function M.read() return store.read(M.path) end

--- Saves the given fields and keeps the others.
function M.save(changes)
  if store.write(M.path, vim.tbl_extend('force', M.read(), changes)) then return end
  vim.notify(require('yandevim.lang').ui('Could not save your choice to ') .. M.path, vim.log.levels.WARN)
end

--- The value fixed in lua/config/yande.lua, if it is one of `names`. 'auto' is not.
function M.fixed(field, names)
  local value = options[field]
  return names[value] and value or nil
end

--- The value that counts: the fixed one or the one picked in the editor. Without any, nil.
function M.choice(field, names)
  local saved = M.read()[field]
  return M.fixed(field, names) or names[saved] and saved or nil
end

return M
