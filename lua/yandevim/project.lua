--- An exercise project: real files in a temporary folder, which Neovim itself deletes when it closes.
local api = vim.api
local her = require('yandevim.lang').her
local M = {}

local function read(path)
  local f = io.open(path, 'rb')
  if not f then return end
  local s = f:read('*a')
  f:close()
  return (s:gsub('\n$', ''))
end

local P = {}

--- Creates the folder and moves to it in this tab only. The functions take relative paths, such as 'src/app.js'.
--- `window` returns the exercise window.
function M.open(name, files, window)
  local base = vim.fn.tempname()
  vim.fn.mkdir(base .. '/' .. name, 'p')
  local dir = vim.fs.normalize(vim.uv.fs_realpath(base .. '/' .. name))
  for path, text in pairs(files) do
    vim.fn.mkdir(vim.fs.dirname(dir .. '/' .. path), 'p')
    local f = assert(io.open(dir .. '/' .. path, 'wb'))
    f:write(text, '\n')
    f:close()
  end
  local p = { dir = dir, window = window, back = vim.fn.getcwd() }
  for k, fn in pairs(P) do p[k] = function(...) return fn(p, ...) end end
  vim.cmd.tcd(vim.fn.fnameescape(dir))
  vim.opt.shada:append('r' .. vim.fs.dirname(dir)) -- out of the recent files
  -- What you delete in an exercise does not need to go to your trash.
  p.trash = Snacks.explorer.config.trash
  Snacks.explorer.config.trash = false
  return p
end

--- The path of a buffer inside the project, or nil.
function P.rel(p, buf)
  local name = vim.fs.normalize(api.nvim_buf_get_name(buf))
  if vim.startswith(name, p.dir .. '/') then return name:sub(#p.dir + 2) end
end
function P.buffers(p)
  return vim.tbl_filter(function(b) return api.nvim_buf_is_loaded(b) and vim.bo[b].buftype == '' and p.rel(b) ~= nil end, api.nvim_list_bufs())
end
local function buffer(p, path)
  for _, b in ipairs(p.buffers()) do if p.rel(b) == path then return b end end
end
function P.read(p, path) return read(p.dir .. '/' .. path) end
function P.text(p, path)
  local b = buffer(p, path)
  return b and table.concat(api.nvim_buf_get_lines(b, 0, -1, false), '\n') or p.read(path) or ''
end
function P.has(p, path) return vim.fn.filereadable(p.dir .. '/' .. path) == 1 end
function P.is_dir(p, path) return vim.fn.isdirectory(p.dir .. '/' .. path) == 1 end
function P.loaded(p, path) return buffer(p, path) ~= nil end
function P.current(p) local w = p.window(); return w and api.nvim_win_is_valid(w) and p.rel(api.nvim_win_get_buf(w)) or nil end
function P.saved(p) return #vim.tbl_filter(function(b) return vim.bo[b].modified end, p.buffers()) == 0 end
function P.is_open(p, path)
  local ok, tree = pcall(require, 'snacks.explorer.tree')
  return ok and #Snacks.picker.get({ source = 'explorer' }) > 0 and p.is_dir(path) and tree:find(p.dir .. '/' .. path).open == true
end

local function opened() return Snacks.picker.get({ source = 'explorer', tab = false })[1] end

--- Opens the explorer without going to it. It is the one from this configuration, minus the keys that leave the exercise folder.
function P.show(p, focus)
  if opened() then return end
  local function go_back() local w = p.window(); if w and api.nvim_win_is_valid(w) then api.nvim_set_current_win(w) end end
  Snacks.explorer.open({ cwd = p.dir, focus = focus and 'list' or false, enter = focus or false, git_status = false, diagnostics = false, layout = { layout = { width = 32, min_width = 32 } },
    win = { list = { keys = { ['<BS>'] = false, ['.'] = false, ['<c-c>'] = false, ['o'] = false, ['<c-t>'] = false, ['<leader>/'] = false, ['<leader>e'] = go_back } } } })
end

--- Space e: goes to the explorer.
function P.explorer(p)
  local e = opened()
  if e then e:focus('list') else p.show(true) end
end

--- Closes the explorer and the project buffers and goes back to the previous folder.
function P.close(p)
  for _, x in ipairs(Snacks.picker.get({ tab = false })) do x:close() end
  for _, b in ipairs(api.nvim_list_bufs()) do
    if api.nvim_buf_is_valid(b) and p.rel(b) then pcall(api.nvim_buf_delete, b, { force = true }) end
  end
  Snacks.explorer.config.trash = p.trash
  if vim.fs.normalize(vim.fn.getcwd()) == p.dir then vim.cmd.tcd(vim.fn.fnameescape(p.back)) end
end

--- Finds the declaration by its text, without a language server.
local function declared_at(line, name)
  local n = vim.pesc(name)
  for _, word in ipairs { 'function%*?', 'const', 'let', 'var', 'class', 'def' } do
    local at = line:match('%f[%w_]' .. word .. '%s+()' .. n .. '%f[^%w_]')
    if at then return at end
  end
  return line:match('^%s*()' .. n .. '%s*%([^)]*%)%s*{') or line:match('^%s*async%s+()' .. n .. '%s*%([^)]*%)%s*{')
end
function P.definition(p)
  local name, paths = vim.fn.expand('<cword>'), {}
  for path, kind in vim.fs.dir(p.dir, { depth = 20 }) do if kind == 'file' then paths[#paths + 1] = path end end
  table.sort(paths)
  for _, path in ipairs(paths) do
    for i, line in ipairs(vim.split(p.text(path), '\n', { plain = true })) do
      local at = name ~= '' and declared_at(line, name)
      if at then
        vim.cmd.normal({ "m'", bang = true })
        if p.current() ~= path then vim.cmd.edit(vim.fn.fnameescape(path)) end
        return api.nvim_win_set_cursor(0, { i, at - 1 })
      end
    end
  end
  vim.notify(her('Could not find the definition of "%s"'):format(name), vim.log.levels.WARN)
end

return M
