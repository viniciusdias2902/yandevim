--- What Neovim tells the practice: keys, cursor, windows and tabs.
local session = require('yandevim.session')
local layout, solution = require('yandevim.practice.layout'), require('yandevim.practice.solution')
local S, stage, task = require('yandevim.practice.state'), require('yandevim.practice.stage'), require('yandevim.practice.task')
local api = vim.api
local M = {}

local function check()
  if S.round() and S.visible() then S.round():check(); task.refresh() end
end

-- ── Keys ────────────────────────────────────────────────────────────────────

local function is_mouse(k)
  if #k == 1 then return false end
  for _, name in ipairs { 'Mouse', 'Scroll', 'Release', 'Drag' } do if k:find(name, 1, true) then return true end end
  return false
end

--- Whether the keys typed now are part of the answer.
local function counting()
  local game, r = S.game, S.round()
  if not r or r.done or game.over or session.asking or not S.visible() then return false end
  -- With files, the explorer and the searches are also part of the answer.
  local win = api.nvim_get_current_win()
  return win == S.win.main or r.project ~= nil and win ~= S.win.lesson
end

local function count_keys()
  vim.on_key(function(_, typed)
    if not typed or typed == '' or not counting() then return end
    local game = S.game
    for _, k in ipairs(solution.tokens(vim.fn.keytrans(typed))) do
      if not is_mouse(k) then
        k = solution.plain(k)
        table.insert(game.round.typed, k)
        if game.key then game:key(k) end
      end
    end
  end)
end

-- ── Exercises with files ────────────────────────────────────────────────────

--- What changes on disk and in the explorer triggers no cursor event.
local function watch_files()
  vim.uv.new_timer():start(200, 200, vim.schedule_wrap(function()
    local r = S.round()
    if not r or not r.project or r.done or not S.visible() then return end
    local before = r.step
    r:check()
    if r.done or r.step ~= before then task.refresh() end
  end))
end

--- :q closes only the file: the window comes back with another one.
local function reopen(project, buf)
  if api.nvim_buf_is_valid(buf) and project.rel(buf) and not vim.bo[buf].modified then pcall(api.nvim_buf_delete, buf, {}) end
  if not S.tab or not S.has('panel') or S.project() ~= project then return end
  local rest = project.buffers()
  S.win.main = api.nvim_open_win(rest[#rest] or api.nvim_create_buf(true, false), true, { win = S.win.panel, split = 'below' })
  layout.title(S.win.main, nil)
  stage.commands(api.nvim_win_get_buf(S.win.main))
  if S.round().done then stage.end_keys(S.game) end
  task.refresh()
end

-- ── Start ───────────────────────────────────────────────────────────────────

local ready = false
--- Starts listening, the first time the practice opens.
function M.setup()
  if ready then return end
  ready = true
  count_keys()
  watch_files()
  local group = api.nvim_create_augroup('yandevim.practice', {})
  local function on(event, callback) api.nvim_create_autocmd(event, { group = group, callback = callback }) end

  on({ 'CursorMoved', 'TextChanged', 'TextChangedI', 'ModeChanged', 'BufEnter', 'BufWritePost' }, function()
    if S.game and api.nvim_get_current_win() == S.win.main then vim.schedule(check) end
  end)
  on('CursorMoved', function() if not S.game and not S.course and S.visible() then S.menu_line = vim.fn.line('.') end end)
  on('WinResized', function() vim.schedule(function() layout.fit(); task.refresh() end) end)
  -- Her window and the panel are only for looking.
  on('WinEnter', function()
    local win = api.nvim_get_current_win()
    if S.visible() and not S.arranging and (win == S.win.her or win == S.win.panel) then api.nvim_set_current_win(S.win.main) end
  end)
  -- :q in any window leaves, except in an exercise with files.
  on('WinClosed', function(e)
    if not S.tab or S.arranging then return end
    local project, closed = S.project(), tonumber(e.match)
    if project and closed == S.win.main then return vim.schedule(function() reopen(project, e.buf) end) end
    if vim.tbl_contains(vim.tbl_values(S.win), closed) then vim.schedule(function() require('yandevim.practice').close() end) end
  end)
  on('TabLeave', function() if S.visible() then layout.restore_options() end end)
  on('TabEnter', function() if S.visible() then layout.use_options() end; session.draw() end)

  on('BufWinEnter', function(e)
    local project = S.project()
    if project and project.rel(e.buf) then stage.prepare(e.buf) end
  end)
  -- The exercises do not need a language server.
  on('LspAttach', function(e)
    local project = S.project()
    if project and project.rel(e.buf) then vim.schedule(function() pcall(vim.lsp.buf_detach_client, e.buf, e.data.client_id) end) end
  end)
end

return M
