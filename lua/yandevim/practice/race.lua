--- Rounds against the clock: ten of them, or as many as fit in the time.
--- { rules = the game in the course data, ms = the time, if it is limited }
local figure, lang, records = require('yandevim.figure'), require('yandevim.lang'), require('yandevim.records')
local screen, content = require('yandevim.screen'), require('yandevim.practice.content')
local S, stage, task = require('yandevim.practice.state'), require('yandevim.practice.stage'), require('yandevim.practice.task')
local yandevim = require('yandevim.practice.her')
local her = lang.her

local Race = {}
Race.__index = Race

local ROUNDS = 10
local GROUP = 4 -- the rounds come in groups of four, because some games have four kinds of round
local PAUSE = 120 -- ms to see that it was right

function Race:begin()
  self.over, self.started_at, self.rounds_done, self.spent, self.par = false, nil, 0, 0, 0
  -- Shuffles the groups, to keep the alternation inside them.
  self.order = {}
  for g = 0, math.floor(#self.rules.rounds / GROUP) - 1 do table.insert(self.order, math.random(#self.order + 1), g) end
  self:open()
end

function Race:open()
  local group = self.order[math.floor(self.rounds_done / GROUP) % #self.order + 1]
  stage.put(self, self.rules.rounds[group * GROUP + self.rounds_done % GROUP + 1], function() self:scored() end)
end

function Race:elapsed() return self.started_at and (vim.uv.hrtime() - self.started_at) / 1e6 or 0 end

--- The clock starts on the first key.
function Race:key()
  if self.started_at then return end
  self.started_at = vim.uv.hrtime()
  if not self.ms then return end
  self.timer = self.timer or vim.uv.new_timer()
  self.timer:start(200, 200, vim.schedule_wrap(function()
    if S.game ~= self or self.over or not self.started_at then return end
    if self:elapsed() >= self.ms then self:finish() else task.refresh() end
  end))
end

function Race:scored()
  local r = self.round
  self.rounds_done, self.spent, self.par = self.rounds_done + 1, self.spent + #r.typed, self.par + r.par
  if not self.ms and self.rounds_done >= ROUNDS then return self:finish() end
  yandevim.celebrate(r, true)
  vim.defer_fn(function() if S.game == self and self.round == r and not self.over then self:open() end end, PAUSE)
end

function Race:finish()
  self.over, self.round.done = true, true
  if self.timer then self.timer:stop() end
  self.time = self:elapsed()
  local kind, value = 'best', self.time
  if self.ms then kind, value = 'best60', self.rounds_done end
  self.before = records.store(kind, self.rules.id, value)
  self.record = self.rounds_done > 0 and (not self.before or records.better(kind, value, self.before))
  figure.react(self.record and 'thrilled' or 'happy', 4500, { jump = true, hearts = self.record and 18 or 8 })
  yandevim.say(self.record and 'record' or 'game_over')
  stage.end_keys(self)
  task.refresh()
end

function Race:restart() S.streak = 0; self:begin() end
function Race:advance() if self.over then self:restart() end end

-- ── Panel ───────────────────────────────────────────────────────────────────

function Race:panel(width)
  local lines = { { { self.rules.name, 'YandeName' } }, {} }
  if self.over then self:result(lines, width) return lines end
  local tally
  if self.ms then
    tally = ('  %d s · %s'):format(math.max(0, math.ceil((self.ms - self:elapsed()) / 1000)), content.rounds(self.rounds_done))
  else tally = her('  round %d of 10'):format(math.min(ROUNDS, self.rounds_done + 1)) end
  lines[1][2] = { tally, 'YandeDim' }
  vim.list_extend(lines, screen.paragraph(self.round.ex.brief, width))
  task.goal(lines, self.round)
  return lines
end

function Race:result(lines, width)
  local function score(value) return self.ms and content.rounds(value) or content.seconds(value) end
  lines[#lines + 1] = { { self.ms and score(self.rounds_done) .. her(' in 60 s') or score(self.time), 'YandeOk' } }
  vim.list_extend(lines, screen.paragraph(her('%s, with a reference of %d.'):format(content.keys(self.spent), self.par), width))
  local note = ''
  if self.record then note = self.before and her('New record. The previous one was ') .. score(self.before) .. '.' or her('First game on record.')
  elseif self.before then note = her('Your record is ') .. score(self.before) .. '.' end
  lines[#lines + 1] = { { note, 'YandeText' } }
  task.key_row(lines, { { 'Enter', her('play again') }, { her('Space p'), her('back to the practice') } })
end

return Race
