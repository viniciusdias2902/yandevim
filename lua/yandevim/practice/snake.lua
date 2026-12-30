--- Snake, moved with h, j, k and l. The rules are in snake_rules.lua. Here are the clock, the drawing and the score.
local figure, lang, records = require('yandevim.figure'), require('yandevim.lang'), require('yandevim.records')
local screen, content = require('yandevim.screen'), require('yandevim.practice.content')
local layout, rules = require('yandevim.practice.layout'), require('yandevim.practice.snake_rules')
local S, stage, task = require('yandevim.practice.state'), require('yandevim.practice.stage'), require('yandevim.practice.task')
local yandevim = require('yandevim.practice.her')
local her, api = lang.her, vim.api
local ns = api.nvim_create_namespace('yandevim.snake')

local Snake = {}
Snake.__index = Snake
Snake.ID = 'cobrinha' -- its name in the records, which older versions also wrote
Snake.pace = { first = 260, minimum = 90, step = 0.96 } -- ms between one step and the next

function Snake:begin()
  local old, buf = self.round, api.nvim_create_buf(false, true)
  self.snake, self.over, self.moving = rules.new(), false, false
  vim.bo[buf].undolevels = -1
  self.round = {
    buf = buf, typed = {},
    check = function() self:follow_head() end,
    close = function() pcall(api.nvim_buf_delete, buf, { force = true }) end,
  }
  api.nvim_win_set_buf(S.win.main, buf)
  screen.bare(S.win.main)
  layout.title(S.win.main, her('Snake'))
  if old then old.close() end
  stage.commands(buf, { 'restart', 'menu' })
  api.nvim_set_current_win(S.win.main)
  self:paint()
  task.refresh()
end

function Snake:key(k)
  if self.over or not rules.dirs[k] then return end
  self.snake:turn(k)
  if not self.moving then self.moving = true; self:schedule_step() end
end

function Snake:schedule_step()
  self.timer = self.timer or vim.uv.new_timer()
  local wait = math.max(self.pace.minimum, self.pace.first * self.pace.step ^ self.snake.eaten)
  self.timer:start(math.floor(wait), 0, vim.schedule_wrap(function()
    if S.game == self and not self.over and self.moving then self:step() end
  end))
end

function Snake:step()
  if api.nvim_get_current_win() ~= S.win.main then return self:schedule_step() end -- in another window, the game waits
  local before = self.snake.eaten
  self.snake:step()
  local eaten = self.snake.eaten
  if eaten > before then figure.react('happy', 900, { jump = true, hearts = math.min(12, 2 + eaten) }) end
  if self.snake.alive then self:paint(); self:schedule_step() else self:finish() end
  task.refresh()
end

function Snake:finish()
  local eaten = self.snake.eaten
  self.over, self.moving = true, false
  self.before = records.store('best60', self.ID, eaten) or 0
  self.record = eaten > self.before
  if self.record then figure.react('thrilled', 4500, { jump = true, hearts = 18 }) else figure.react('suspicious', 2500) end
  yandevim.say(self.record and 'record' or 'snake_over')
  stage.end_keys(self)
end

function Snake:restart()
  if self.timer then self.timer:stop() end
  self:begin()
end
function Snake:advance() if self.over then self:restart() end end

-- ── Drawing ─────────────────────────────────────────────────────────────────

function Snake:paint()
  local buf = self.round.buf
  vim.bo[buf].modifiable = true
  api.nvim_buf_set_lines(buf, 0, -1, false, self.snake:draw())
  vim.bo[buf].modifiable = false
  api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  local function mark(cell, style)
    local line, column = rules.place(cell)
    api.nvim_buf_set_extmark(buf, ns, line, column, { end_col = column + 2, hl_group = style })
  end
  for _, cell in ipairs(self.snake.body) do mark(cell, 'YandeRight') end
  if self.snake.food then mark(self.snake.food, 'YandeThreat') end
  self:follow_head()
end

--- The game does the walking: the cursor always goes back to the head.
function Snake:follow_head()
  if not S.has('main') or api.nvim_win_get_buf(S.win.main) ~= self.round.buf then return end
  local line, column = rules.place(self.snake.body[1])
  local now = api.nvim_win_get_cursor(S.win.main)
  if now[1] ~= line + 1 or now[2] ~= column then api.nvim_win_set_cursor(S.win.main, { line + 1, column }) end
end

function Snake:panel(width)
  local fruits = content.plural(self.snake.eaten, her('fruit'), her('fruits'))
  local back = { her('Space p'), her('back to the practice') }
  if self.over then
    local note = self.record and her('New record. The previous one was %d.') or her('Your record is %d.')
    local lines = { { { fruits, 'YandeOk' } }, { { note:format(self.before), 'YandeText' } } }
    task.key_row(lines, { { 'Enter', her('play again') }, back })
    return lines
  end
  local lines = { { { her('Snake'), 'YandeName' }, { '  ' .. fruits, 'YandeDim' } }, {} }
  local how = her('`h` left, `j` down, `k` up, `l` right. Eat the fruit and do not hit the wall or your own body. It starts on the first key.')
  vim.list_extend(lines, screen.paragraph(how, width))
  task.key_row(lines, { back })
  return lines
end

return Snake
