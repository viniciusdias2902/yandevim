--- What was chosen inside the editor: who speaks for her and the languages. Kept in the data folder, out of the configuration.
local M = { path = vim.fs.joinpath(vim.fn.stdpath('data'), 'settings.json') }

function M.read()
  local ok, d = pcall(function() return vim.json.decode(table.concat(vim.fn.readfile(M.path), '\n')) end)
  return ok and type(d) == 'table' and d or {}
end

--- Saves the given fields and keeps the others.
function M.save(changes)
  vim.fn.mkdir(vim.fs.dirname(M.path), 'p')
  vim.fn.writefile({ vim.json.encode(vim.tbl_extend('force', M.read(), changes)) }, M.path)
end

return M
