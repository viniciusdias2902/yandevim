--- Small JSON files, for the settings, the mood and the progress.
local M = {}

--- The table in the file, or an empty one when it does not exist or is broken.
function M.read(path)
  local ok, data = pcall(function() return vim.json.decode(table.concat(vim.fn.readfile(path), '\n')) end)
  return ok and type(data) == 'table' and data or {}
end

--- Replaces the file in one step, so a crash or another window never leaves half of it. Tells whether it worked.
function M.write(path, data)
  return (pcall(function()
    vim.fn.mkdir(vim.fs.dirname(path), 'p')
    local fresh = path .. '.' .. vim.fn.getpid()
    assert(vim.fn.writefile({ vim.json.encode(data) }, fresh) == 0)
    assert(vim.uv.fs_rename(fresh, path))
  end))
end

return M
