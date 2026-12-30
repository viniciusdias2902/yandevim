-- Runs Yandevim with no terminal and saves its screens as JSON, for tools/screen.mjs to paint. Nothing of yours is read: the data is in a temporary folder.
-- Usage: nvim --clean -l tools/screen.lua out.json columns lines language girl theme mood steps.lua
-- steps.lua returns a function that gets { input, lua, shot, wait } and takes the screens.
local root = vim.fs.dirname(vim.fs.dirname(vim.fs.abspath(debug.getinfo(1, 'S').source:sub(2))))
local out, columns, lines, language, girl, theme, happy, steps = arg[1], tonumber(arg[2]), tonumber(arg[3]), arg[4], arg[5], arg[6], arg[7], arg[8]
local tmp = vim.fn.tempname()
vim.fn.mkdir(tmp .. '/config', 'p')
vim.uv.fs_symlink(root, tmp .. '/config/yandevim')
vim.fn.writefile({ vim.json.encode({ language = language, speech = language, girl = girl, theme = theme }) }, tmp .. '/settings.json')
if happy == 'happy' then
  local days = {}
  for i = 0, 6 do days[os.date('%Y-%m-%d', os.time() - i * 86400)] = 45 end
  vim.fn.writefile({ vim.json.encode({ days = days }) }, tmp .. '/mood.json')
end
-- What would go to the terminal is kept, by the number of the image, for screen.mjs to paint
local setup = ([[IMAGES = {}
  local part = {}
  vim.api.nvim_ui_send = function(text)
    for head, data in text:gmatch('\27_G([^;\27]*);?([^\27]*)\27\\') do
      local id = head:match('i=(%%d+)')
      if head:find('a=d') then IMAGES[id] = nil
      else
        if id then part = { id = id, c = tonumber(head:match('c=(%%d+)')), r = tonumber(head:match('r=(%%d+)')), data = '' } end
        part.data = part.data .. data
        if head:find('m=0') then IMAGES[part.id] = part end
      end
    end
  end
  package.preload['config.personal'] = function() return {} end
  package.preload['yandevim.rivals'] = function() return { search = function() return RIVALS or {} end, running = function(cb) cb(RUNNING or {}) end } end
  local before = require
  function require(name)
    local fresh = not package.loaded[name]
    local r = before(name)
    if fresh and name == 'yandevim.mood' then r.path, r.legacy = '%s/mood.json', '' end
    if fresh and name == 'yandevim.settings' then r.path = '%s/settings.json' end
    if fresh and name == 'yandevim.records' then r.path, r.course, r.legacy = '%s/practice.json', '', '' end
    if fresh and name == 'config.yande' then r.blocks = 'octants' r.greet = false r.drawing = os.getenv('DRAWING') or 'image' end
    if fresh and name == 'yandevim.figure' then r.ratio = function() return 2.4 end end
    if fresh and name == 'blink.cmp.fuzzy.download' then r.ensure_downloaded = function(cb) cb(nil, 'lua') end end
    return r
  end]]):format(tmp, tmp, tmp):gsub('\n%s*', ' ')
local id = vim.fn.jobstart({ vim.v.progpath, '--embed', '--cmd', 'lua ' .. setup }, { rpc = true, cwd = tmp, env = {
  NVIM_APPNAME = 'yandevim', XDG_CONFIG_HOME = tmp .. '/config', XDG_STATE_HOME = tmp .. '/state', NVIM_LOG_FILE = tmp .. '/log', ANTHROPIC_API_KEY = '', ANTHROPIC_AUTH_TOKEN = '', PATH = '/usr/bin:/bin:/opt/homebrew/bin' } })
local t, shots = {}, {}
function t.lua(code, ...) return vim.rpcrequest(id, 'nvim_exec_lua', code, { ... }) end
function t.input(keys) vim.rpcrequest(id, 'nvim_input', keys) end
function t.wait(ms) vim.wait(ms) end
function t.shot(name)
  shots[#shots + 1] = { name = name, columns = columns, lines = lines, images = t.lua('return IMAGES'), marks = t.lua("return require('yandevim.image').MARKS"), cells = t.lua([[vim.api.nvim__inspect_cell(1, 0, 0) vim.cmd('redraw!') -- the first look at a cell restarts the table of colors
    local n = vim.api.nvim_get_hl(0, { name = 'Normal' })
    local out, last, run = { fg = n.fg, bg = n.bg, rows = {} }, nil, nil
    local function cell(grid, y, x)
      local ok, c = pcall(vim.api.nvim__inspect_cell, grid, y, x)
      if not ok or not c[1] then return end
      local h = c[2] or {}
      local fg, bg = h.foreground or -1, h.background or -1
      if h.reverse then fg, bg = bg == -1 and n.bg or bg, fg == -1 and n.fg or fg end
      return { c[1], fg, bg, h.bold and 1 or 0 }
    end
    for y = 0, vim.o.lines - 1 do
      local row = {}
      for x = 0, vim.o.columns - 1 do row[#row + 1] = cell(1, y, x) or { ' ', -1, -1, 0 } end
      out.rows[#out.rows + 1] = row
    end
    -- Floating windows have a grid of their own
    local floats = vim.tbl_filter(function(w) return vim.api.nvim_win_get_config(w).relative ~= '' end, vim.api.nvim_list_wins())
    table.sort(floats, function(a, b) return vim.api.nvim_win_get_config(a).zindex < vim.api.nvim_win_get_config(b).zindex end)
    for _, win in ipairs(floats) do
      do
        local border = type(vim.api.nvim_win_get_config(win).border) == 'table' and 2 or 0
        local at, w, h = vim.api.nvim_win_get_position(win), vim.api.nvim_win_get_width(win) + border, vim.api.nvim_win_get_height(win) + border
        local clear = vim.wo[win].winblend == 100
        for grid = 2, 60 do
          if cell(grid, h - 1, w - 1) and not cell(grid, h, 0) and not cell(grid, 0, w) then
            for y = 0, h - 1 do for x = 0, w - 1 do local c = cell(grid, y, x) if out.rows[at[1] + y + 1] and not (clear and c and c[1] == ' ') then out.rows[at[1] + y + 1][at[2] + x + 1] = c end end end
            break
          end
        end
      end
    end
    return out]]) }
end
vim.rpcrequest(id, 'nvim_ui_attach', columns, lines, { rgb = true })
vim.wait(15000, function() return t.lua('return vim.v.vim_did_enter == 1') end, 30)
vim.wait(700)
local ok, problem = pcall(dofile(steps), t)
if not ok then io.write(problem, '\n') end
io.write(t.lua('return vim.v.errmsg'), '\n')
vim.fn.writefile({ vim.json.encode(shots) }, out)
vim.fn.jobstop(id)
