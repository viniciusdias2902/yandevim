--- The tab of the practice and its windows.
---   list:     her and the list
---   training: her, the panel and the exercise
---   lesson:   the lesson on the left, and the panel, the exercise and her on the right
local lang, screen, S = require('yandevim.lang'), require('yandevim.screen'), require('yandevim.practice.state')
local her, api = lang.her, vim.api
local M = {}

local LESSON_WIDTH, LESSON_LEAST = 63, 110 -- its width, and the narrowest screen that has it on the side
local EXPLORER_WIDTH = 32
local STATUSLINE = "%{%v:lua.require'yandevim.screen'.statusline()%}"

--- The statusline of the course, with this title. Without one, it shows the name of the file.
function M.title(win, title) vim.wo[win].statusline, vim.w[win].title = STATUSLINE, title end

local function split(name, title, config)
  local win = api.nvim_open_win(S.buf[name], false, vim.tbl_extend('force', { win = S.win.main }, config))
  S.win[name] = win
  screen.bare(win)
  M.title(win, title)
  vim.wo[win].winfixheight, vim.wo[win].winfixwidth = config.height ~= nil, config.width ~= nil
end

local function open_lesson(columns, lines)
  local on_the_side = columns >= LESSON_LEAST
  split('lesson', her('lesson'), on_the_side and { split = 'left', width = LESSON_WIDTH } or { split = 'above', height = math.floor(lines * 0.3) })
  vim.wo[S.win.lesson].cursorline, vim.wo[S.win.lesson].scrolloff = true, 2
  if columns >= LESSON_WIDTH + 62 and lines >= 34 then
    split('her', ' ', { split = 'below', height = math.max(15, math.min(26, lines - 27)) })
  end
end

local function open_her(columns)
  local width = columns >= 200 and 66 or columns >= 130 and 54 or columns >= 95 and 32
  if width then split('her', ' ', { split = 'left', width = width }) end
end

function M.arrange(mode)
  if S.mode == mode then return end
  S.mode, S.arranging = mode, true
  for _, name in ipairs { 'her', 'panel', 'lesson' } do
    if S.has(name) then api.nvim_win_close(S.win[name], true) end
    S.win[name] = nil
  end
  if mode == 'lesson' then open_lesson(vim.o.columns, vim.o.lines) else open_her(vim.o.columns) end
  if mode ~= 'list' then split('panel', ' ', { split = 'above', height = 8 }) end
  S.arranging = false
end

--- The explorer opens and closes on the side and Neovim redistributes the width. The lesson goes back to its own.
function M.fit()
  if S.mode ~= 'lesson' or not S.visible() or vim.o.columns < LESSON_LEAST or not S.has('lesson') then return end
  local explorer = Snacks.picker.get({ source = 'explorer' })[1]
  local win = explorer and explorer.list and explorer.list.win and explorer.list.win.win
  if win and api.nvim_win_is_valid(win) and api.nvim_win_get_width(win) ~= EXPLORER_WIDTH then api.nvim_win_set_width(win, EXPLORER_WIDTH) end
  if api.nvim_win_get_width(S.win.lesson) ~= LESSON_WIDTH then api.nvim_win_set_width(S.win.lesson, LESSON_WIDTH) end
end

--- Puts a buffer that is only for reading in the main window.
function M.show(buf, title)
  local win = S.win.main
  api.nvim_win_set_buf(win, buf)
  screen.bare(win)
  vim.wo[win][0].cursorline = true
  M.title(win, title)
end

-- ── The tab ─────────────────────────────────────────────────────────────────

local function scratch(name)
  local buf = api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden, vim.bo[buf].filetype, vim.bo[buf].modifiable = 'hide', 'yandevim-' .. name, false
  return buf
end

function M.open_tab()
  vim.cmd('tabnew')
  S.tab, S.win, S.mode = api.nvim_get_current_tabpage(), { main = api.nvim_get_current_win() }, nil
  local empty = api.nvim_get_current_buf()
  S.buf = { menu = scratch('training'), panel = scratch('task'), her = scratch('her'), lesson = scratch('lesson'), cheat = scratch('cheat') }
  api.nvim_win_set_buf(S.win.main, S.buf.menu)
  pcall(api.nvim_buf_delete, empty, {})
end

function M.close_tab()
  local tab = S.tab
  S.tab, S.arranging, S.course, S.mode = nil, true, false, nil
  if api.nvim_tabpage_is_valid(tab) then
    if #api.nvim_list_tabpages() == 1 then vim.cmd('tabnew') end
    vim.cmd.tabclose(api.nvim_tabpage_get_number(tab))
  end
  for _, buf in pairs(S.buf) do pcall(api.nvim_buf_delete, buf, { force = true }) end
  S.win, S.buf, S.arranging = {}, {}, false
end

-- ── Options ─────────────────────────────────────────────────────────────────

-- The ones the exercises were made with. Outside the tab, yours apply.
local OPTIONS = { clipboard = '', startofline = true, confirm = false, showtabline = 0 }
local yours

function M.use_options()
  if yours then return end
  yours = {}
  for name, value in pairs(OPTIONS) do yours[name], vim.o[name] = vim.o[name], value end
end

function M.restore_options()
  for name, value in pairs(yours or {}) do vim.o[name] = value end
  yours = nil
end

return M
