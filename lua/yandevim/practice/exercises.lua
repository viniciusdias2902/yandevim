--- Exercises in sequence: a lesson, the golf or the review.
--- { list, start = the first one, lesson = its number in the course }
local figure, lang, records = require('yandevim.figure'), require('yandevim.lang'), require('yandevim.records')
local screen, session = require('yandevim.screen'), require('yandevim.session')
local content, yandevim = require('yandevim.practice.content'), require('yandevim.practice.her')
local S, stage, task = require('yandevim.practice.state'), require('yandevim.practice.stage'), require('yandevim.practice.task')
local her, keys = lang.her, content.keys

local Exercises = {}
Exercises.__index = Exercises

local HINT, SOLUTION = 1, 2 -- how much help was asked for

function Exercises:begin() self:open(self.start or 1) end

function Exercises:open(i)
  self.i, self.help = i, 0
  figure.calm()
  stage.put(self, self.list[i], function() self:solved() end)
end

function Exercises:solved()
  local before = records.store('done', self.list[self.i].id, #self.round.typed)
  if self.help == SOLUTION then
    -- With the solution on screen, she likes it but does not forget.
    S.streak = 0
    figure.react('happy', 1500, { jump = true, hearts = 3 })
    yandevim.say('hit_with_help')
  else yandevim.celebrate(self.round) end
  if self.lesson and not before then self:complete() end
  stage.end_keys(self)
end

--- Is the lesson or the course finished now?
function Exercises:complete()
  local _, missing = content.progress(self.list, records.read().done)
  if missing then return end
  if records.course_count() < records.TOTAL then
    figure.react('thrilled', 5000, { jump = true, hearts = 24 })
    return yandevim.say('lesson_done')
  end
  self.graduation = true
  figure.react('thrilled', 20000, { jump = true, hearts = 60 })
  yandevim.say('graduation')
  session.measure()
end

function Exercises:advance()
  local practice = require('yandevim.practice')
  if not self.round.done then S.streak = 0 end
  if self.graduation then return practice.index() end
  if self.list[self.i + 1] then return self:open(self.i + 1) end
  if not self.lesson then return practice.menu() end
  if not content.get().lessons[self.lesson + 1] then return practice.index() end
  practice.open_lesson(self.lesson + 1)
end

--- Using many more keys than the reference counts as a mistake.
function Exercises:key()
  if #self.round.typed % (self.round.par * 3 + 12) == 0 then vim.schedule(yandevim.mistake) end
end

function Exercises:restart()
  local wrong = not self.round.done and #self.round.typed > 0
  self:open(self.i)
  if wrong then yandevim.mistake() end
end

function Exercises:hint()
  self.help = math.max(HINT, self.help)
  yandevim.say('hint')
end

function Exercises:solve()
  self.help = SOLUTION
  figure.react('suspicious', 3000)
  yandevim.say('solution')
  yandevim.mistake()
end

-- ── Panel ───────────────────────────────────────────────────────────────────

function Exercises:panel(width)
  local r = self.round
  local tally = her('  %d of %d · %s · reference %d'):format(self.i, #self.list, keys(#r.typed), r.par)
  if r.done and r.project then tally = her('  %d of %d'):format(self.i, #self.list) end
  if #r.goals > 1 then tally = tally .. her(' · target %d of %d'):format(math.min(r.step + 1, #r.goals), #r.goals) end
  local lines = { { { r.ex.title, 'YandeName' }, { tally, 'YandeDim' } }, {} }
  if r.done then self:result(lines, width) else self:instructions(lines, width) end
  return lines
end

function Exercises:result(lines, width)
  local r = self.round
  local n, par = #r.typed, r.par
  local function add(text, style) vim.list_extend(lines, screen.paragraph(text, width, style)) end
  local note
  if n == par then note = her('The same number of keys as the reference.')
  elseif n < par then note = her('Shorter than the reference, which uses %d.'):format(par)
  else note = her('The reference uses %d, %s fewer.'):format(par, keys(n - par)) end
  add(her('Done in %s. %s'):format(keys(n), note), 'YandeOk')
  if self.graduation then add(her('You finished the 100 exercises of the course. The practice goes on in `Space p`.'), 'YandeOk') end
  if r.project then add(her('Reference: ') .. '`' .. r.ex.sol .. '`') elseif not r.ex.par then task.compare(lines, r, width) end

  local next_one
  if self.graduation then next_one = her('index')
  elseif self.i < #self.list then next_one = her('next')
  else next_one = self.lesson and her('next lesson') or her('back to the practice') end
  task.key_row(lines, { { 'Enter', next_one }, { 'r', her('repeat') }, { her('Space y'), her('ask her') } })
end

function Exercises:instructions(lines, width)
  local r = self.round
  local ex = r.ex
  local function add(text, style) vim.list_extend(lines, screen.paragraph(text, width, style)) end
  add(ex.brief)
  for i, text in ipairs(ex.project and ex.tasks or {}) do
    local done = i <= r.step
    add((done and '✓ ' or '· ') .. text, done and 'YandeOk' or 'YandeText')
  end
  if r.correct then lines[#lines + 1] = { { her('The text is right. Now go back to Normal mode: Esc'), 'YandeOk' } } end
  if self.help >= HINT then lines[#lines + 1] = {}; add(ex.hint, 'YandeHint') end
  if self.help >= SOLUTION then lines[#lines + 1] = { { her('One solution: '), 'YandeHint' }, { ex.sol, 'YandeCode' } } end
  task.goal(lines, r)
  task.key_row(lines, {
    { her('Space d'), her('hint') }, { 's', her('solution') }, { 'r', her('restart') }, { 'n', her('skip') },
    self.lesson and { 'i', her('index') } or { 'p', her('practice') }, { 'y', her('ask') },
  })
end

return Exercises
