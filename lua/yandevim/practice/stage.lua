--- Where the games are played: starts and ends them, and prepares the buffer of each exercise.
---
--- A game is exercises.lua, race.lua or snake.lua. It has begin(), panel(width), restart() and advance(), which is Enter at the end.
--- It may have key(k), called on each key, hint(), solve(), a `timer`, `over` and a `round`, which is the exercise being played.
local figure, lang, session = require('yandevim.figure'), require('yandevim.lang'), require('yandevim.session')
local content, layout, round = require('yandevim.practice.content'), require('yandevim.practice.layout'), require('yandevim.practice.round')
local S, task = require('yandevim.practice.state'), require('yandevim.practice.task')
local her, api = lang.her, vim.api
local M = {}

function M.finish()
  local game = S.game
  S.game = nil
  if not game then return end
  if game.timer then game.timer:stop(); game.timer:close(); game.timer = nil end
  if game.round then
    if S.has('main') then api.nvim_win_set_buf(S.win.main, S.buf.menu) end
    game.round:close()
  end
end

--- Starts a game. `mode` is how the windows are arranged.
function M.launch(mode, class, fields)
  M.finish()
  S.streak = 0
  session.state.you = nil
  layout.arrange(mode)
  S.game = setmetatable(fields, class)
  S.game:begin()
end

-- ── The keys ────────────────────────────────────────────────────────────────

--- The command keys do not count in the exercise.
local function discount(key)
  local r = S.round()
  local typed = r and not r.done and r.typed or {}
  if typed[#typed] == key and typed[#typed - 1] == '<Space>' then
    table.remove(typed)
    table.remove(typed)
    task.refresh()
  end
end

--- Space and a key. `action` is a function or the name of one of the game.
local function command(buf, key, action, desc)
  vim.keymap.set('n', '<leader>' .. key, function()
    vim.schedule(function() discount(key) end)
    if type(action) == 'function' then return action() end
    if S.game and S.game[action] then S.game[action](S.game); task.refresh() end
  end, { buffer = buf, nowait = true, desc = desc })
end

local function practice(name) return function() require('yandevim.practice')[name]() end end
local COMMANDS = {
  hint = { 'd', 'hint', 'Hint' },
  solve = { 's', 'solve', 'Solution' },
  restart = { 'r', 'restart', 'Restart' },
  skip = { 'n', 'advance', 'Skip' },
  ask = { 'y', function() require('yandevim.talk').open() end, 'Ask her' },
  menu = { 'p', practice('menu'), 'Practice' },
  index = { 'i', practice('index'), 'Course index' },
}
--- Turns on these commands in the buffer. With no list, the ones that work in an exercise.
function M.commands(buf, list)
  list = list or { 'hint', 'solve', 'restart', 'skip', 'ask', 'menu', S.course and 'index' or nil }
  for _, name in ipairs(list) do
    local c = COMMANDS[name]
    command(buf, c[1], c[2], her(c[3]))
  end
end

--- With the game or the exercise over, Enter goes on and r repeats.
function M.end_keys(game)
  local buf = api.nvim_win_get_buf(S.win.main)
  vim.keymap.set('n', '<CR>', function() game:advance() end, { buffer = buf })
  vim.keymap.set('n', 'r', function() game:restart() end, { buffer = buf })
end

-- ── The exercise ────────────────────────────────────────────────────────────

--- Prepares an exercise buffer: the keys, and what this configuration would do in the middle of the answer.
function M.prepare(buf)
  if vim.b[buf].yandevim_ready then return end
  vim.b[buf].yandevim_ready, vim.b[buf].completion = true, false
  M.commands(buf)
  -- In this configuration H and L switch buffers. Here they are Vim's own.
  vim.keymap.set('n', 'H', 'H', { buffer = buf })
  vim.keymap.set('n', 'L', 'L', { buffer = buf })
  local project = S.project()
  if not project then return end
  vim.bo[buf].undofile = false
  vim.keymap.set('n', 'gd', project.definition, { buffer = buf, nowait = true })
  vim.keymap.set('n', '<leader>e', project.explorer, { buffer = buf })
end

--- Replaces the exercise being played with another one.
function M.put(game, ex, on_finish)
  local win = S.win.main
  if vim.fn.mode() ~= 'n' then vim.cmd.stopinsert() end
  api.nvim_set_current_win(win)
  if game.round then api.nvim_win_set_buf(win, S.buf.menu); game.round:close(); game.round = nil end
  local files = ex.project and vim.tbl_extend('force', content.get().projects[ex.project], ex.extra or {})
  game.round = round.new(S.main, ex, on_finish, files)
  for name, value in pairs { number = true, relativenumber = true, cursorline = true, signcolumn = 'no' } do vim.wo[win][name] = value end
  layout.title(win, not ex.project and (ex.title ~= '' and ex.title or her('exercise')) or nil)
  M.prepare(api.nvim_win_get_buf(win))
  if ex.project and ex.tree ~= false and game.list then game.round.project.show() end
  task.refresh()
end

--- Leaves the practice as it was before anything was played.
function M.clear()
  M.finish()
  figure.calm()
end

return M
