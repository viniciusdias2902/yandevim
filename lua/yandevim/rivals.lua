--- Looks for other editors on this machine. It only checks whether they exist and are open: it opens, closes and changes nothing.
local M = {}

M.list = {
  { name = 'VS Code', command = 'code', app = 'Visual Studio Code' },
  { name = 'VSCodium', command = 'codium', app = 'VSCodium' },
  { name = 'Cursor', command = 'cursor', app = 'Cursor' },
  { name = 'Windsurf', command = 'windsurf', app = 'Windsurf' },
  { name = 'Zed', command = { 'zed', 'zeditor' }, app = 'Zed' },
  { name = 'Sublime Text', command = 'subl', app = 'Sublime Text' },
  { name = 'IntelliJ', command = 'idea', app = { 'IntelliJ IDEA', 'IntelliJ IDEA CE' } },
  { name = 'PyCharm', command = 'pycharm', app = { 'PyCharm', 'PyCharm CE' } },
  { name = 'WebStorm', command = 'webstorm', app = 'WebStorm' },
  { name = 'Emacs', command = 'emacs', app = 'Emacs' },
  { name = 'Obsidian', command = 'obsidian', app = 'Obsidian' }, -- she opens the same notes, so it is a rival too
}

local function list(x) return type(x) == 'table' and x or { x } end

--- { { name, path } } of the ones that exist.
function M.search()
  local out = {}
  for _, e in ipairs(M.list) do
    local path
    for _, app in ipairs(list(e.app)) do
      for _, folder in ipairs { '/Applications/', vim.fn.expand('~/Applications/') } do
        local p = folder .. app .. '.app'
        if not path and vim.fn.isdirectory(p) == 1 then path = p end
      end
    end
    for _, c in ipairs(list(e.command)) do
      if not path and vim.fn.exepath(c) ~= '' then path = vim.fn.exepath(c) end
    end
    if path then out[#out + 1] = { name = e.name, path = path } end
  end
  return out
end

--- The names of the listed editors that show up in the output of `ps`, one program per line.
function M.from_processes(text)
  local out = {}
  for _, e in ipairs(M.list) do
    local found = false
    for line in text:gmatch('[^\n]+') do
      line = vim.trim(line)
      -- On macOS the whole path comes. Only the main program counts, not the helpers in Frameworks.
      for _, app in ipairs(list(e.app)) do found = found or line:find('/' .. app .. '.app/Contents/MacOS/', 1, true) ~= nil end
      found = found or vim.tbl_contains(list(e.command), vim.fs.basename(line))
    end
    if found then out[#out + 1] = e.name end
  end
  return out
end

--- Calls cb(names) with the ones that are open now.
function M.running(cb)
  local ok = pcall(vim.system, { 'ps', '-axww', '-o', 'comm=' }, { text = true, timeout = 5000 }, vim.schedule_wrap(function(r)
    cb(r.code == 0 and M.from_processes(r.stdout or '') or nil)
  end))
  if not ok then cb(nil) end
end

return M
