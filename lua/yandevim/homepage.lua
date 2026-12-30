--- The homepage: the title, Yandevim, what she says and the menu.
local figure, lang, options = require('yandevim.figure'), require('yandevim.lang'), require('yandevim.options')
local screen, session = require('yandevim.screen'), require('yandevim.session')
local ui, her = lang.ui, lang.her
local api = vim.api
local M = {
  menu = {}, -- { key, name, action }... from menu.lua
  buf = nil,
  item = 1, -- where the cursor is in the menu
}

local TITLE = {
  '██╗   ██╗ █████╗ ███╗   ██╗██████╗ ███████╗██╗   ██╗██╗███╗   ███╗',
  '╚██╗ ██╔╝██╔══██╗████╗  ██║██╔══██╗██╔════╝██║   ██║██║████╗ ████║',
  ' ╚████╔╝ ███████║██╔██╗ ██║██║  ██║█████╗  ██║   ██║██║██╔████╔██║',
  '  ╚██╔╝  ██╔══██║██║╚██╗██║██║  ██║██╔══╝  ╚██╗ ██╔╝██║██║╚██╔╝██║',
  '   ██║   ██║  ██║██║ ╚████║██████╔╝███████╗ ╚████╔╝ ██║██║ ╚═╝ ██║',
  '   ╚═╝   ╚═╝  ╚═╝╚═╝  ╚═══╝╚═════╝ ╚══════╝  ╚═══╝  ╚═╝╚═╝     ╚═╝',
}
local TITLE_WIDTH = 68 -- the narrowest window that shows it
local TEXT_WIDTH = 52 -- of the right column, at most
local TEXT_LEAST = 36
local GAP = 4 -- between her and the text

local positions -- of the menu items in the buffer

function M.alive() return M.buf ~= nil and api.nvim_buf_is_valid(M.buf) end
function M.visible() return M.alive() and vim.fn.bufwinid(M.buf) ~= -1 end

-- ── Drawing ─────────────────────────────────────────────────────────────────

local function status_lines()
  local reading = session.state.reading
  local full = math.floor(reading.points / 20 + 0.5)
  local days = reading.streak == 1 and her('day in a row') or her('days in a row')
  return {
    {
      { options.name .. '  ', 'YandeName' }, { ('♥'):rep(full), 'YandeHeart' }, { ('♡'):rep(5 - full), 'YandeDim' },
      { '  ' .. her(session.mood()), 'YandeDim' },
    },
    { { her('%d %s · %d min today'):format(reading.streak, days, reading.today), 'YandeDim' } },
    {},
  }
end

local function speech_lines(width)
  local lines = session.talk_lines(width)
  if session.state.threat then
    lines[#lines + 1] = {}
    for _, l in ipairs(screen.wrap(session.state.threat, width - 2)) do lines[#lines + 1] = { { ' ' .. l .. ' ', 'YandeThreat' } } end
  end
  return lines
end

--- The mood, the text and the menu, as lines of { { text, style }... }. `space` is how many lines fit.
local function column(width, space)
  local lines, menu = status_lines(), {}
  for i, item in ipairs(M.menu) do menu[i] = { { item[1], 'YandeKey', item = i }, { '  ' .. ui(item[2]), 'YandeText' } } end
  -- A long answer shows its end, as in a terminal.
  local saying, free = speech_lines(width), math.max(1, space - #lines - #menu - 1)
  vim.list_extend(lines, saying, math.max(1, #saying - free + 1))
  -- The menu stays still while the text grows.
  while #lines < space - #menu do lines[#lines + 1] = {} end
  return vim.list_extend(lines, menu)
end

function M.draw()
  if not M.visible() then return end
  local win = vim.fn.bufwinid(M.buf)
  local W, H = api.nvim_win_get_width(win), api.nvim_win_get_height(win)
  -- As big as it fits next to the text. The title only shows if there are lines left after the menu.
  local least = #M.menu + 8
  local with_title = W >= TITLE_WIDTH and H >= #TITLE + 2 + least
  local size = figure.fit('whole', W - GAP - TEXT_LEAST, math.min(40, H - (with_title and #TITLE + 2 or 0)), least)
  local beside = size and size.width + GAP or 0 -- what she takes from the width
  local width = math.min(TEXT_WIDTH, W - 2 - beside)
  local right = column(width, size and size.height or math.min(H - (with_title and #TITLE + 1 or 0), least))
  local function centered(n) return (' '):rep(math.max(0, math.floor((W - n) / 2))) end

  local lines = {}
  if with_title then
    local indent = centered(vim.fn.strdisplaywidth(TITLE[1]))
    for _, t in ipairs(TITLE) do lines[#lines + 1] = { { indent .. t, 'YandeTitle' } } end
    lines[#lines + 1] = {}
  end
  local indent = centered(width + beside)
  local drawing = size and figure.lines(session.mood(), session.speaking(), size) or {}
  for i = 1, math.max(#right, #drawing) do
    local line = { { indent } }
    if size then
      vim.list_extend(line, drawing[i] or { { (' '):rep(size.width) } })
      line[#line + 1] = { (' '):rep(GAP) }
    end
    lines[#lines + 1] = vim.list_extend(line, right[i] or {})
  end
  positions = screen.write(M.buf, lines, math.max(0, math.floor((H - #lines) / 2)))
  M.go(M.item)
end

-- ── Menu ────────────────────────────────────────────────────────────────────

--- Puts the cursor on a menu item.
function M.go(i)
  M.item = math.max(1, math.min(#M.menu, i))
  local win, at = vim.fn.bufwinid(M.buf), positions and positions[M.item]
  if win ~= -1 and at then api.nvim_win_set_cursor(win, at) end
end

local function keymaps(buf)
  local function map(key, f, desc) vim.keymap.set('n', key, f, { buffer = buf, nowait = true, silent = true, desc = desc }) end
  for i, item in ipairs(M.menu) do map(item[1], function() M.go(i); item[3]() end, ui(item[2])) end
  map('j', function() M.go(M.item + vim.v.count1) end, ui('Next item'))
  map('k', function() M.go(M.item - vim.v.count1) end, ui('Previous item'))
  map('<Down>', function() M.go(M.item + 1) end)
  map('<Up>', function() M.go(M.item - 1) end)
  map('gg', function() M.go(1) end)
  map('G', function() M.go(#M.menu) end)
  map('<CR>', function() M.menu[M.item][3]() end, ui('Choose'))
end

--- Shows the homepage in the current window.
function M.open()
  if session.state then session.measure() else session.prepare() end
  if not M.alive() then
    M.buf = api.nvim_create_buf(false, true)
    vim.bo[M.buf].bufhidden, vim.bo[M.buf].filetype = 'wipe', 'yandevim'
    keymaps(M.buf)
  end
  local win = api.nvim_get_current_win()
  api.nvim_win_set_buf(win, M.buf)
  screen.bare(win)
  session.draw()
  session.animate()
end

--- Makes it again where it is, as in another language.
function M.reopen()
  if not M.visible() then return end
  local win = vim.fn.bufwinid(M.buf)
  M.buf = nil
  api.nvim_win_call(win, M.open)
end

return M
