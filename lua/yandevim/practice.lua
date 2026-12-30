--- The course and the practice, both in one tab. The main window shows the list or the exercise and the panel says what to do.
--- In the practice she watches from the side. In the course she is the teacher: she sits below the exercise, and the lesson text is on the left.
local speech, figure, records = require('yandevim.speech'), require('yandevim.figure'), require('yandevim.records')
local round, solution, screen = require('yandevim.round'), require('yandevim.solution'), require('yandevim.screen')
local lang = require('yandevim.lang')
local ui, her = lang.ui, lang.her
local api = vim.api
local M = { tab = nil, win = {}, buf = {}, game = nil, streak = 0, mistakes = 0, course = false, line = {} }

local data = {}
--- The lessons, exercises and games, in her language.
local function content()
  local l = lang.speech
  if not data[l] then
    local p = api.nvim_get_runtime_file('data/course.' .. l .. '.json', false)[1]
    data[l] = vim.json.decode(table.concat(vim.fn.readfile(p), '\n'))
  end
  return data[l]
end

local function home() return require('yandevim') end
local function valid(win) return win ~= nil and api.nvim_win_is_valid(win) end
local function plural(n, one, many) return ('%d %s'):format(n, n == 1 and one or many) end
local function keys(n) return plural(n, her('key'), her('keys')) end
local function seconds(ms) return (('%.1f'):format(ms / 1000):gsub('%.', lang.speech == 'pt' and ',' or '.')) end

local function main() return M.win.main end
local function count(ex) return ex.par or round.count(ex.sol) end

function M.visible() return valid(M.win.main) and M.tab == api.nvim_get_current_tabpage() end

-- ── Her ─────────────────────────────────────────────────────────────────────

local function say(text) home().speak(text) end

-- In class she holds a pointer. Each mistake takes some of her patience and, on the fourth in a row, she swaps the pointer for the knife.
local IMPATIENT, KNIFE = 2, 4
local function mood()
  if not M.course then return home().mood_now('happy') end
  return M.mistakes >= KNIFE and 'furious' or M.mistakes >= IMPATIENT and 'suspicious' or 'happy'
end
M.mood, M.content = mood, content
local function mistake()
  if not M.course then return end
  M.mistakes = M.mistakes + 1
  if M.mistakes == IMPATIENT then say(speech.line('impatient')) elseif M.mistakes == KNIFE then say(speech.line('knife')) end
end

--- A party. The better the solution and the longer the streak, the more hearts.
local function celebrate(r, quick)
  M.streak = M.streak + 1
  local n, par = #r.typed, r.par
  M.mistakes = n <= par * 1.5 + 1 and 0 or math.max(0, M.mistakes - 1)
  local great = n <= par
  figure.react(great and 'thrilled' or 'happy', quick and 1300 or 3200, { jump = true, hearts = math.min(18, (quick and 3 or 7) + M.streak + (great and 4 or 0)) })
  if quick then say(speech.line('hit_quick'))
  elseif n < par then say(speech.line('hit_better'):format(par - n))
  elseif great then say(speech.line('hit_even'))
  else say(speech.line('hit')) end
end

local function draw_her()
  if not valid(M.win.her) then return end
  local width, height = api.nvim_win_get_width(M.win.her), api.nvim_win_get_height(M.win.her)
  figure.outfit = M.course and 'teacher_' or ''
  if M.mode == 'lesson' then
    -- Her on the left and what she says on the right.
    -- With the explorer open there is less room: just the face.
    local size, lines = figure.size('whole', height), {}
    if width < size.width + 30 then size = figure.fit('face', width - 26, height, 8) or figure.size('face', 8) end
    local room = width - size.width - 3
    local saying = { { { home().options.name, 'YandeName' }, { M.streak > 1 and her('  ♥ %d in a row'):format(M.streak) or '', 'YandeHeart' } } }
    if home().state.you then for i, l in ipairs(screen.wrap(her('you: ') .. home().state.you, room)) do if i <= 2 then saying[#saying + 1] = { { l, 'YandeYou' } } end end end
    vim.list_extend(saying, screen.paragraph(home().spoken(), room))
    if #saying > height then saying = vim.list_slice(saying, #saying - height + 1) end
    local drawing = figure.lines(mood(), home().speaking(), size)
    for i = 1, math.max(#saying, #drawing) do
      lines[i] = vim.list_extend(vim.list_extend({ { ' ' } }, drawing[i] or { { (' '):rep(size.width) } }), vim.list_extend({ { ' ' } }, saying[i] or {}))
    end
    figure.outfit = ''
    return screen.write(M.buf.her, lines)
  end
  local whole = screen.wrap(home().state.saying, width - 4)
  local size = figure.fit('whole', width - 2, height - 5 - math.min(#whole, 40), 18) or figure.fit('face', width - 2, math.max(8, height - 5 - math.min(#whole, 40)), 1)
  local lines, indent = {}, (' '):rep(math.max(0, math.floor((width - size.width) / 2)))
  for _, l in ipairs(figure.lines(mood(), home().speaking(), size)) do
    lines[#lines + 1] = vim.list_extend({ { indent } }, l)
  end
  lines[#lines + 1] = {}
  local name = { { '  ' .. home().options.name, 'YandeName' } }
  if M.streak > 1 then name[2] = { her('  ♥ %d in a row'):format(M.streak), 'YandeHeart' } end
  lines[#lines + 1] = name
  local saying = {}
  if home().state.you then for i, l in ipairs(screen.wrap(her('you: ') .. home().state.you, width - 4)) do if i <= 2 then saying[i] = { { l, 'YandeYou' } } end end end
  vim.list_extend(saying, screen.paragraph(home().spoken(), width - 4))
  for i = math.max(1, #saying - (height - #lines) + 1), #saying do lines[#lines + 1] = vim.list_extend({ { '  ' } }, saying[i]) end
  figure.outfit = ''
  local spare = height - size.height - 2 - #whole
  screen.write(M.buf.her, lines, math.max(0, math.min(math.floor(spare / 2), 4)))
end

-- ── Windows ─────────────────────────────────────────────────────────────────

local function scratch(name)
  local buf = api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden, vim.bo[buf].filetype, vim.bo[buf].modifiable = 'hide', 'yandevim-' .. name, false
  return buf
end

local function her_width()
  local c = vim.o.columns
  return c >= 200 and 66 or c >= 130 and 54 or c >= 95 and 32 or nil
end

local STATUSLINE = "%{%v:lua.require'yandevim.screen'.statusline()%}"
local function dress(win, title) vim.wo[win].statusline, vim.w[win].title = STATUSLINE, title end

local function split_window(name, beside, title, config)
  local win = api.nvim_open_win(M.buf[name], false, vim.tbl_extend('force', { win = beside }, config))
  M.win[name] = win
  screen.bare(win)
  dress(win, title)
  vim.wo[win].winfixheight, vim.wo[win].winfixwidth = config.height ~= nil, config.width ~= nil
end

--- list: her and the list. training: her, the panel and the exercise. lesson: the lesson, the panel, the exercise and her below.
local LESSON_WIDTH = 63
local function her_height() return math.max(15, math.min(26, vim.o.lines - 27)) end
local function arrange(mode)
  if M.mode == mode then return end
  M.mode, M.arranging = mode, true
  for _, name in ipairs { 'her', 'panel', 'lesson' } do
    if valid(M.win[name]) then api.nvim_win_close(M.win[name], true) end
    M.win[name] = nil
  end
  local p, C, L = M.win.main, vim.o.columns, vim.o.lines
  if mode == 'lesson' then
    if C >= 110 then split_window('lesson', p, her('lesson'), { split = 'left', width = LESSON_WIDTH }) else split_window('lesson', p, her('lesson'), { split = 'above', height = math.floor(L * 0.3) }) end
    vim.wo[M.win.lesson].cursorline, vim.wo[M.win.lesson].scrolloff = true, 2
    if C >= LESSON_WIDTH + 62 and L >= 34 then split_window('her', p, ' ', { split = 'below', height = her_height() }) end
  elseif her_width() then split_window('her', p, ' ', { split = 'left', width = her_width() }) end
  if mode ~= 'list' then split_window('panel', p, ' ', { split = 'above', height = 8 }) end
  M.arranging = false
end

--- The explorer opens and closes on the side and Neovim redistributes the width. The lesson goes back to its own.
local function fit()
  if M.mode ~= 'lesson' or not M.visible() or vim.o.columns < 110 or not valid(M.win.lesson) then return end
  local e = Snacks.picker.get({ source = 'explorer' })[1]
  local w = e and e.list and e.list.win and e.list.win.win
  if valid(w) and api.nvim_win_get_width(w) ~= 32 then api.nvim_win_set_width(w, 32) end
  if api.nvim_win_get_width(M.win.lesson) ~= LESSON_WIDTH then api.nvim_win_set_width(M.win.lesson, LESSON_WIDTH) end
end

local function build()
  vim.cmd('tabnew')
  M.tab, M.win, M.mode = api.nvim_get_current_tabpage(), { main = api.nvim_get_current_win() }, nil
  local empty = api.nvim_get_current_buf()
  M.buf = { menu = scratch('training'), panel = scratch('task'), her = scratch('her'), lesson = scratch('lesson'), cheat = scratch('cheat') }
  api.nvim_win_set_buf(M.win.main, M.buf.menu)
  pcall(api.nvim_buf_delete, empty, {})
end

-- The practice uses the options the exercises were made with. Outside the tab, yours apply.
local stashed
local function options(training)
  if training and not stashed then
    stashed = {}
    for name, value in pairs { clipboard = '', startofline = true, confirm = false, showtabline = 0 } do stashed[name], vim.o[name] = vim.o[name], value end
  elseif not training and stashed then
    for name, value in pairs(stashed) do vim.o[name] = value end
    stashed = nil
  end
end

-- ── Game ────────────────────────────────────────────────────────────────────
-- game = { round, key(k), panel(width), advance(), restart(), hint(), solve(), over, close() }

local refresh

local function end_game()
  local j = M.game
  M.game = nil
  if not j then return end
  if j.timer then j.timer:stop(); j.timer:close(); j.timer = nil end
  if j.round then
    if valid(M.win.main) then api.nvim_win_set_buf(M.win.main, M.buf.menu) end
    j.round:close()
  end
end

local function command(key, name, desc, buf)
  vim.keymap.set('n', '<leader>' .. key, function()
    local j = M.game
    -- The command keys do not count in the exercise.
    vim.schedule(function()
      local d = j and j.round and j.round.typed
      if d and not j.round.done and d[#d] == key and d[#d - 1] == '<Space>' then d[#d], d[#d - 1] = nil, nil; refresh() end
    end)
    if name == 'menu' then return M.menu() elseif name == 'index' then return M.index() elseif name == 'ask' then return home().talk() end
    if j and j[name] then j[name](j); refresh() end
  end, { buffer = buf, nowait = true, desc = desc })
end

--- The Space keys that work in an exercise.
local function commands(buf)
  command('d', 'hint', her('Hint'), buf)
  command('s', 'solve', her('Solution'), buf)
  command('r', 'restart', her('Restart'), buf)
  command('n', 'advance', her('Skip'), buf)
  command('y', 'ask', her('Ask her'), buf)
  command('p', 'menu', her('Practice'), buf)
  if M.course then command('i', 'index', her('Course index'), buf) end
end

--- Prepares an exercise buffer: the keys, and what this configuration would do in the middle of the answer.
local function prepare_buffer(buf)
  if vim.b[buf].yandevim_ready then return end
  vim.b[buf].yandevim_ready, vim.b[buf].completion = true, false
  commands(buf)
  -- In this configuration H and L switch buffers. Here they are Vim's own.
  vim.keymap.set('n', 'H', 'H', { buffer = buf })
  vim.keymap.set('n', 'L', 'L', { buffer = buf })
  local p = M.game.round and M.game.round.project
  if not p then return end
  vim.bo[buf].undofile = false
  vim.keymap.set('n', 'gd', p.definition, { buffer = buf, nowait = true })
  vim.keymap.set('n', '<leader>e', p.explorer, { buffer = buf })
end

--- Replaces the round being played with another one.
local function put(j, ex, on_finish)
  local win = M.win.main
  if vim.fn.mode() ~= 'n' then vim.cmd.stopinsert() end
  api.nvim_set_current_win(win)
  if j.round then api.nvim_win_set_buf(win, M.buf.menu); j.round:close(); j.round = nil end
  j.round = round.new(main, ex, on_finish, ex.project and vim.tbl_extend('force', content().projects[ex.project], ex.extra or {}))
  for name, value in pairs { number = true, relativenumber = true, cursorline = true, signcolumn = 'no' } do vim.wo[win][name] = value end
  dress(win, not ex.project and (ex.title ~= '' and ex.title or her('exercise')) or nil)
  prepare_buffer(api.nvim_win_get_buf(win))
  if ex.project and ex.tree ~= false and j.list then j.round.project.show() end
  refresh()
end

--- With the exercise done, Enter goes on and r repeats.
local function end_keys(j)
  local buf = api.nvim_win_get_buf(M.win.main)
  vim.keymap.set('n', '<CR>', function() j:advance() end, { buffer = buf })
  vim.keymap.set('n', 'r', function() j:restart() end, { buffer = buf })
end

local function key_row(lines, list)
  local space = valid(M.win.panel) and api.nvim_win_get_width(M.win.panel) < 78 and '  ' or '   '
  local line = {}
  for i, a in ipairs(list) do
    if i > 1 then line[#line + 1] = { space } end
    line[#line + 1] = { a[1], 'YandeKey' }
    line[#line + 1] = { ' ' .. a[2], 'YandeDim' }
  end
  lines[#lines + 1] = {}
  lines[#lines + 1] = line
end

local function goal_lines(lines, r)
  if not r.goal_lines then return end
  vim.list_extend(lines, { {}, { { her('Make it look like this:'), 'YandeDim' } } })
  for _, m in ipairs(r.goal_lines) do
    lines[#lines + 1] = m == 'cut' and { { '   ⋮', 'YandeDim' } } or { { ('%3d '):format(m.n), 'YandeDim' }, { m.text == '' and ' ' or m.text, m.new and 'YandeRight' or 'YandeText' } }
  end
end

-- The two solutions side by side: green for the one with fewer keys, red for the other.
local function compare_solutions(lines, r, width)
  local c = solution.compare(r.typed, solution.tokens(r.ex.sol))
  local surplus = 0
  for _, m in ipairs(c.changes) do surplus = surplus + m.saved end
  local my_style, her_style = 'YandeCode', 'YandeCode'
  if surplus > 0 then my_style, her_style = 'YandeWrong', 'YandeRight' elseif surplus < 0 then my_style, her_style = 'YandeRight', 'YandeWrong' end
  local function chunks(list, style)
    local out = {}
    for i, p in ipairs(list) do
      if i > 40 then out[#out + 1] = { '…', 'YandeDim' } break end
      local glued = table.concat(vim.tbl_map(function(k) return k == '<Space>' and #p.keys > 1 and ' ' or k end, p.keys))
      out[#out + 1] = { glued, p.only and style or 'YandeCode' }
      if p.times > 1 then out[#out + 1] = { '×' .. p.times, 'YandeDim', glued = true } end
    end
    return out
  end
  lines[#lines + 1] = {}
  vim.list_extend(lines, screen.flow(her('Your solution  '), chunks(c.mine, my_style), width))
  if not c.same then vim.list_extend(lines, screen.flow(her('Reference      '), chunks(c.ref, her_style), width)) end
end

-- Exercises in sequence ----------------------------------------------------

local Exercises = {}
Exercises.__index = Exercises

function Exercises:open(i)
  self.i, self.help = i, 0
  figure.calm()
  local ex = self.list[i]
  put(self, ex, function()
    local n = #self.round.typed
    local before = records.store('done', ex.id, n)
    if self.help > 1 then
      -- With the solution on screen, she likes it but does not forget.
      M.streak = 0
      figure.react('happy', 1500, { jump = true, hearts = 3 })
      say(speech.line('hit_with_help'))
    else celebrate(self.round) end
    if self.lesson and not before then self:complete() end
    end_keys(self)
  end)
end
--- Is the lesson or the course finished now?
function Exercises:complete()
  local count_done = records.read().done
  for _, ex in ipairs(self.list) do if not count_done[ex.id] then return end end
  if records.course_count() >= records.TOTAL then
    self.graduation = true
    figure.react('thrilled', 20000, { jump = true, hearts = 60 })
    say(speech.line('graduation'))
    home().measure()
  else
    figure.react('thrilled', 5000, { jump = true, hearts = 24 })
    say(speech.line('lesson_done'))
  end
end
function Exercises:advance()
  if not self.round.done then M.streak = 0 end
  if self.graduation then return M.index() end
  if self.list[self.i + 1] then return self:open(self.i + 1) end
  if not self.lesson then return M.menu() end
  if not content().lessons[self.lesson + 1] then return M.index() end
  M.open_lesson(self.lesson + 1)
end
--- Using many more keys than the reference counts as a mistake.
function Exercises:key()
  if #self.round.typed % (self.round.par * 3 + 12) == 0 then vim.schedule(mistake) end
end
function Exercises:restart()
  local wrong = not self.round.done and #self.round.typed > 0
  self:open(self.i)
  if wrong then mistake() end
end
function Exercises:hint()
  self.help = math.max(1, self.help)
  say(speech.line('hint'))
end
function Exercises:solve()
  self.help = 2
  figure.react('suspicious', 3000)
  say(speech.line('solution'))
  mistake()
end

function Exercises:panel(width)
  local r, last_request = self.round, self.i == #self.list
  local ex, n = r.ex, #r.typed
  local tally = her('  %d of %d · %s · reference %d'):format(self.i, #self.list, keys(n), r.par)
  if r.done and r.project then tally = her('  %d of %d'):format(self.i, #self.list) end
  if #r.goals > 1 then tally = tally .. her(' · target %d of %d'):format(math.min(r.step + 1, #r.goals), #r.goals) end
  local lines = { { { ex.title, 'YandeName' }, { tally, 'YandeDim' } }, {} }
  if r.done then
    local note = n == r.par and her('The same number of keys as the reference.') or n < r.par and her('Shorter than the reference, which uses %d.'):format(r.par) or her('The reference uses %d, %s fewer.'):format(r.par, keys(n - r.par))
    vim.list_extend(lines, screen.paragraph(her('Done in %s. %s'):format(keys(n), note), width, 'YandeOk'))
    if self.graduation then vim.list_extend(lines, screen.paragraph(her('You finished the 100 exercises of the course. The practice goes on in `Space p`.'), width, 'YandeOk')) end
    if r.project then vim.list_extend(lines, screen.paragraph(her('Reference: ') .. '`' .. ex.sol .. '`', width)) elseif not ex.par then compare_solutions(lines, r, width) end
    key_row(lines, { { 'Enter', self.graduation and her('index') or not last_request and her('next') or self.lesson and her('next lesson') or her('back to the practice') }, { 'r', her('repeat') }, { her('Space y'), her('ask her') } })
    return lines
  end
  vim.list_extend(lines, screen.paragraph(ex.brief, width))
  for i, task in ipairs(ex.project and ex.tasks or {}) do
    local ok = i <= r.step
    vim.list_extend(lines, screen.paragraph((ok and '✓ ' or '· ') .. task, width, ok and 'YandeOk' or 'YandeText'))
  end
  if r.correct then lines[#lines + 1] = { { her('The text is right. Now go back to Normal mode: Esc'), 'YandeOk' } } end
  if self.help > 0 then lines[#lines + 1] = {}; vim.list_extend(lines, screen.paragraph(ex.hint, width, 'YandeHint')) end
  if self.help > 1 then lines[#lines + 1] = { { her('One solution: '), 'YandeHint' }, { ex.sol, 'YandeCode' } } end
  goal_lines(lines, r)
  key_row(lines, { { her('Space d'), her('hint') }, { 's', her('solution') }, { 'r', her('restart') }, { 'n', her('skip') }, self.lesson and { 'i', her('index') } or { 'p', her('practice') }, { 'y', her('ask') } })
  return lines
end

-- Rounds against the clock --------------------------------------------------

local Race = {}
Race.__index = Race

function Race:begin()
  self.over, self.started_at, self.rounds_done, self.spent, self.par = false, nil, 0, 0, 0
  -- Shuffles the groups of four, to keep the alternation of the games that have four kinds of round.
  self.order = {}
  for g = 0, math.floor(#self.game.rounds / 4) - 1 do table.insert(self.order, math.random(#self.order + 1), g) end
  self:open()
end
function Race:open()
  local g = self.order[math.floor(self.rounds_done / 4) % #self.order + 1]
  put(self, self.game.rounds[g * 4 + self.rounds_done % 4 + 1], function() self:scored() end)
end
function Race:elapsed() return self.started_at and (vim.uv.hrtime() - self.started_at) / 1e6 or 0 end
function Race:key()
  if self.started_at then return end
  self.started_at = vim.uv.hrtime()
  if not self.ms then return end
  self.timer = self.timer or vim.uv.new_timer()
  self.timer:start(200, 200, vim.schedule_wrap(function()
    if M.game ~= self or self.over or not self.started_at then return end
    if self:elapsed() >= self.ms then self:finish() else refresh() end
  end))
end
function Race:scored()
  local r = self.round
  self.rounds_done, self.spent, self.par = self.rounds_done + 1, self.spent + #r.typed, self.par + r.par
  if not self.ms and self.rounds_done >= 10 then return self:finish() end
  celebrate(r, true)
  -- A moment to see that it was right.
  vim.defer_fn(function() if M.game == self and self.round == r and not self.over then self:open() end end, 120)
end
function Race:finish()
  self.over, self.round.done = true, true
  if self.timer then self.timer:stop() end
  self.time = self.ms or self:elapsed()
  local value = self.ms and self.rounds_done or self.time
  local before = records.store(self.ms and 'best60' or 'best', self.game.id, value)
  local fresh = self.rounds_done > 0 and (not before or self.ms and value > before or not self.ms and value < before)
  self.before, self.record = before, fresh
  figure.react(fresh and 'thrilled' or 'happy', 4500, { jump = true, hearts = fresh and 18 or 8 })
  say(speech.line(fresh and 'record' or 'game_over'))
  end_keys(self)
  refresh()
end
function Race:restart() M.streak = 0; self:begin() end
function Race:advance() if self.over then self:restart() end end

function Race:panel(width)
  local lines = { { { self.game.name, 'YandeName' } }, {} }
  if self.over then
    lines[3] = { { self.ms and plural(self.rounds_done, her('round'), her('rounds')) .. her(' in 60 s') or seconds(self.time) .. ' s', 'YandeOk' } }
    vim.list_extend(lines, screen.paragraph(her('%s, with a reference of %d.'):format(keys(self.spent), self.par), width))
    local before = self.before and (self.ms and plural(self.before, her('round'), her('rounds')) or seconds(self.before) .. ' s')
    lines[#lines + 1] = { { self.record and (before and her('New record. The previous one was ') .. before .. '.' or her('First game on record.')) or before and her('Your record is ') .. before .. '.' or '', 'YandeText' } }
    key_row(lines, { { 'Enter', her('play again') }, { her('Space p'), her('back to the practice') } })
    return lines
  end
  lines[1][2] = { self.ms and ('  %d s · %s'):format(math.max(0, math.ceil((self.ms - self:elapsed()) / 1000)), plural(self.rounds_done, her('round'), her('rounds'))) or her('  round %d of 10'):format(math.min(10, self.rounds_done + 1)), 'YandeDim' }
  vim.list_extend(lines, screen.paragraph(self.round.ex.brief, width))
  goal_lines(lines, self.round)
  return lines
end

-- Snake --------------------------------------------------------------------

local Snake = {}
Snake.__index = Snake
local ns = api.nvim_create_namespace('yandevim.snake')
M.pace = { first = 260, minimum = 90, step = 0.96 } -- ms between one step and the next

function Snake:begin()
  local rules = require('yandevim.snake')
  local old, buf = self.round, api.nvim_create_buf(false, true)
  self.snake, self.over, self.moving = rules.new(), false, false
  vim.bo[buf].undolevels = -1
  self.round = { buf = buf, typed = {}, check = function() self:follow_head() end, close = function() pcall(api.nvim_buf_delete, buf, { force = true }) end }
  api.nvim_win_set_buf(M.win.main, buf)
  screen.bare(M.win.main)
  dress(M.win.main, her('Snake'))
  if old then pcall(api.nvim_buf_delete, old.buf, { force = true }) end
  command('r', 'restart', her('Restart'), buf)
  command('p', 'menu', her('Back to the practice'), buf)
  api.nvim_set_current_win(M.win.main)
  self:paint()
  refresh()
end
function Snake:key(k)
  if self.over or not require('yandevim.snake').dirs[k] then return end
  self.snake:turn(k)
  if not self.moving then self.moving = true; self:schedule_step() end
end
function Snake:schedule_step()
  self.timer = self.timer or vim.uv.new_timer()
  self.timer:start(math.floor(math.max(M.pace.minimum, M.pace.first * M.pace.step ^ self.snake.eaten)), 0, vim.schedule_wrap(function()
    if M.game == self and not self.over and self.moving then self:step() end
  end))
end
function Snake:step()
  if api.nvim_get_current_win() ~= M.win.main then return self:schedule_step() end -- in another window, the game waits
  local before = self.snake.eaten
  self.snake:step()
  local eaten_now = self.snake.eaten
  if eaten_now > before then figure.react('happy', 900, { jump = true, hearts = math.min(12, 2 + eaten_now) }) end
  if self.snake.alive then self:paint(); self:schedule_step()
  else
    self.over, self.moving = true, false
    self.before = records.store('best60', 'cobrinha', eaten_now) or 0
    local fresh = eaten_now > self.before
    if fresh then figure.react('thrilled', 4500, { jump = true, hearts = 18 }) else figure.react('suspicious', 2500) end
    say(speech.line(fresh and 'record' or 'snake_over'))
    end_keys(self)
  end
  refresh()
end
function Snake:paint()
  local buf, place = self.round.buf, require('yandevim.snake').place
  vim.bo[buf].modifiable = true
  api.nvim_buf_set_lines(buf, 0, -1, false, self.snake:draw())
  vim.bo[buf].modifiable = false
  api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  local function mark(cell, style)
    local l, c = place(cell)
    api.nvim_buf_set_extmark(buf, ns, l, c, { end_col = c + 2, hl_group = style })
  end
  for _, c in ipairs(self.snake.body) do mark(c, 'YandeRight') end
  if self.snake.food then mark(self.snake.food, 'YandeThreat') end
  self:follow_head()
end
--- The game does the walking: the cursor always goes back to the head.
function Snake:follow_head()
  if not valid(M.win.main) or api.nvim_win_get_buf(M.win.main) ~= self.round.buf then return end
  local l, c = require('yandevim.snake').place(self.snake.body[1])
  local now = api.nvim_win_get_cursor(M.win.main)
  if now[1] ~= l + 1 or now[2] ~= c then api.nvim_win_set_cursor(M.win.main, { l + 1, c }) end
end
function Snake:restart()
  if self.timer then self.timer:stop() end
  self:begin()
end
function Snake:advance() if self.over then self:restart() end end
function Snake:panel(width)
  local n = self.snake.eaten
  if self.over then
    local lines = { { { plural(n, her('fruit'), her('fruits')), 'YandeOk' } }, { { n > self.before and her('New record. The previous one was %d.'):format(self.before) or her('Your record is %d.'):format(self.before), 'YandeText' } } }
    key_row(lines, { { 'Enter', her('play again') }, { her('Space p'), her('back to the practice') } })
    return lines
  end
  local lines = { { { her('Snake'), 'YandeName' }, { '  ' .. plural(n, 'fruta', 'frutas'), 'YandeDim' } }, {} }
  vim.list_extend(lines, screen.paragraph(her('`h` left, `j` down, `k` up, `l` right. Eat the fruit and do not hit the wall or your own body. It starts on the first key.'), width))
  key_row(lines, { { her('Space p'), her('back to the practice') } })
  return lines
end

-- ── Menu ────────────────────────────────────────────────────────────────────

local function launch(mode, class, fields)
  end_game()
  M.streak = 0
  home().state.you = nil
  arrange(mode)
  M.game = setmetatable(fields, class)
  if fields.list then M.game:open(fields.i or 1) else M.game:begin() end
end
local function play(class, fields) return function() launch('training', class, fields()) end end

--- How many exercises of the list are done and which is the first one missing.
local function count_done(list, done)
  local n, missing = 0, nil
  for i, ex in ipairs(list) do if done[ex.id] then n = n + 1 else missing = missing or i end end
  return n, missing
end

--- The finished exercises with the most room against the reference, slightly shuffled.
local function review(r)
  local out = {}
  for _, l in ipairs(content().lessons) do for _, ex in ipairs(l.list) do
    if r.done[ex.id] then out[#out + 1] = { ex = ex, slack = r.done[ex.id] / count(ex) + math.random() * 0.3 } end
  end end
  table.sort(out, function(a, b) return a.slack > b.slack end)
  return vim.tbl_map(function(x) return x.ex end, vim.list_slice(out, 1, 8))
end

--- A list where each line does something on Enter.
local function list(title, note)
  local l = { lines = { { { title, 'YandeName' }, { '   ' .. note, 'YandeDim' } } }, action = {} }
  function l.title(t) vim.list_extend(l.lines, { {}, { { t, 'YandeDim' } } }) end
  function l.item(name, extra, f, completo)
    l.lines[#l.lines + 1] = { { '  ' .. name .. (' '):rep(math.max(1, 40 - vim.fn.strdisplaywidth(name))), 'YandeText' }, { extra, completo and 'YandeOk' or 'YandeDim' } }
    l.action[#l.lines] = f
  end
  return l
end

local function practice_items()
  local d, r = content(), records.read()
  local l = list(her('Practice'), her('Enter chooses · q goes back to the homepage'))
  l.title(her('For today'))
  if #review(r) > 0 then l.item(her('Review'), her('eight exercises to redo with fewer keys'), play(Exercises, function() return { list = review(records.read()) } end)) end
  local n, missing = count_done(d.golf, r.done)
  l.item(her('Golf'), her('same result, fewer keys · %d of %d'):format(n, #d.golf), play(Exercises, function() return { list = d.golf, i = missing } end))
  l.item(her('Snake'), r.best60.cobrinha and her('record ') .. r.best60.cobrinha or her('hjkl without stopping'), play(Snake, function() return {} end))
  l.item(her('Course'), her('the lessons, with her as the teacher · %d of %d'):format(records.course_count(), records.TOTAL), function() M.index() end)
  l.title(her('Ten rounds against the clock'))
  for _, g in ipairs(d.games) do l.item(g.name, r.best[g.id] and her('record ') .. seconds(r.best[g.id]) .. ' s' or '', play(Race, function() return { game = g } end)) end
  l.title(her('Sixty seconds'))
  for _, g in ipairs(d.games) do l.item(g.name, r.best60[g.id] and her('record ') .. r.best60[g.id] or '', play(Race, function() return { game = g, ms = 60000 } end)) end
  vim.list_extend(l.lines, { {}, { { her('The games Walk with hjkl, Relative jump, Aim on the line, Word swap,'), 'YandeDim' } }, { { her('Inside the pairs and Snake are inspired by vim-be-good, by ThePrimeagen.'), 'YandeDim' } } })
  return l, 4
end

local function course_items()
  local d, done, current = content(), records.read().done, nil
  local l = list(her('Vim course'), her('%d of %d exercises · Enter opens · q goes back to the homepage'):format(records.course_count(), records.TOTAL))
  for number, name in ipairs(d.days) do
    l.title(her('Day %d: %s'):format(number, name))
    for i, x in ipairs(d.lessons) do
      if x.day == number then
        local n = count_done(x.list, done)
        l.item(x.id:gsub('-', '.') .. '  ' .. x.name, n == #x.list and her('✓ complete') or her('%d of %d'):format(n, #x.list), function() M.open_lesson(i) end, n == #x.list)
        if n < #x.list then current = current or #l.lines end
      end
    end
  end
  l.title(her('After class'))
  l.item(her('Cheatsheet'), her('the course commands on one page'), function() M.cheat() end)
  l.item(her('Practice'), her('golf, games against the clock and review'), function() M.menu() end)
  return l, current or 4
end

--- Shows a list in the main window, with the cursor where it was last time.
local function show(items, course)
  end_game()
  M.course, M.mistakes = course, 0
  arrange('list')
  if vim.fn.mode() ~= 'n' then vim.cmd.stopinsert() end
  local win, buf = M.win.main, M.buf.menu
  api.nvim_win_set_buf(win, buf)
  screen.bare(win)
  vim.wo[win][0].cursorline = true
  dress(win, course and her('course') or her('practice'))
  local l, line = items()
  screen.write(buf, l.lines)
  M.action = l.action
  api.nvim_set_current_win(win)
  pcall(api.nvim_win_set_cursor, win, { not course and M.line.training or line, 2 })
  home().draw()
end

--- Makes sure the tab is open and tells whether it has just been opened.
local function enter()
  if M.tab and api.nvim_tabpage_is_valid(M.tab) then api.nvim_set_current_tabpage(M.tab) return false end
  M.build()
  return true
end
function M.menu() enter(); show(practice_items, false) end
function M.index() enter(); show(course_items, true) end

local function follow_link(page)
  local l = vim.fn.line('.')
  for _, x in ipairs(page.links) do
    if x[1] == l then
      local id = x[2]:match('^/licao/(.+)$')
      if id then return M.open_lesson(id) elseif x[2] == '/pratica' then return M.menu() else return M.index() end
    end
  end
end

--- A course page in a read-only buffer.
local function page(name, p)
  local buf = M.buf[name]
  screen.page(buf, p)
  vim.b[buf].completion = false
  vim.keymap.set('n', '<CR>', function() follow_link(p) end, { buffer = buf })
  command('i', 'index', her('Course index'), buf)
  return buf
end

function M.cheat()
  enter()
  show(course_items, true)
  local win = M.win.main
  api.nvim_win_set_buf(win, page('cheat', content().cheat))
  screen.bare(win)
  vim.wo[win][0].cursorline = true
  dress(win, her('cheatsheet'))
  vim.keymap.set('n', 'q', M.index, { buffer = M.buf.cheat, nowait = true })
  api.nvim_win_set_cursor(win, { 1, 0 })
end

--- Opens a lesson, by its number in the list or by its name, such as '2-1', on the first exercise missing.
function M.open_lesson(which)
  local i, lessons = tonumber(which), content().lessons
  for k, l in ipairs(lessons) do if l.id == which then i = k end end
  local l = lessons[i]
  if not l then return vim.notify(ui('There is no lesson ') .. tostring(which), vim.log.levels.WARN) end
  enter()
  M.course, M.mistakes = true, 0
  local _, missing = count_done(l.list, records.read().done)
  page('lesson', l.page)
  commands(M.buf.lesson)
  launch('lesson', Exercises, { list = l.list, i = missing, lesson = i })
  vim.w[M.win.lesson].title = l.id:gsub('-', '.') .. '  ' .. l.name
  api.nvim_win_set_cursor(M.win.lesson, { 1, 0 })
  say(speech.line('lesson'))
end

function M.close()
  if not M.tab then return end
  local tab = M.tab
  end_game()
  M.tab, M.arranging, M.course, M.mode = nil, true, false, nil
  if api.nvim_tabpage_is_valid(tab) then
    if #api.nvim_list_tabpages() == 1 then vim.cmd('tabnew') end
    vim.cmd.tabclose(api.nvim_tabpage_get_number(tab))
  end
  for _, b in pairs(M.buf) do pcall(api.nvim_buf_delete, b, { force = true }) end
  M.win, M.buf, M.arranging = {}, {}, false
  options(false)
  figure.calm()
  home().draw()
end

-- ── Start ───────────────────────────────────────────────────────────────────

function M.draw()
  if not M.visible() then return end
  if valid(M.win.her) then draw_her() else refresh() end
end
--- Is there anywhere to show an answer of hers in this tab?
function M.can_speak() return valid(M.win.her) or valid(M.win.panel) end
function M.teaching() return M.course and M.visible() end

--- Redraws the task panel.
function refresh()
  local j = M.game
  if not j or not j.round or not valid(M.win.panel) then return end
  local width = api.nvim_win_get_width(M.win.panel) - 3
  local lines = j:panel(width)
  -- With no room for her on the side, what she says goes in the panel.
  if not valid(M.win.her) then lines[#lines + 1] = {}; vim.list_extend(lines, screen.paragraph(home().state.saying, width)) end
  lines = vim.tbl_map(function(l) return vim.list_extend({ { ' ' } }, l) end, lines)
  screen.write(M.buf.panel, lines)
  -- The exercise gets at least five lines.
  local column = api.nvim_win_get_height(M.win.panel) + api.nvim_win_get_height(M.win.main)
  local height = math.max(1, math.min(#lines, column - 5))
  if api.nvim_win_get_height(M.win.panel) ~= height then api.nvim_win_set_height(M.win.panel, height) end
end

--- The exercise being played, so she can answer about it.
function M.context()
  local r = M.game and M.game.round
  if not r or not r.ex then return nil end
  local ex, cursor = r.ex, api.nvim_win_get_cursor(M.win.main)
  local buf = api.nvim_win_get_buf(M.win.main)
  local lines = {}
  for i, l in ipairs(api.nvim_buf_get_lines(buf, 0, 120, false)) do lines[i] = ('%s%3d  %s'):format(i == cursor[1] and '>' or ' ', i, l) end
  local goals = r.project and ('It is a project with real files in a temporary folder. Tasks (%d already done):\n- %s\nIn this exercise, `Space e` goes to the explorer, `Space Space` opens by name, `Space /` searches and `gd` goes to the definition. The open file is %s.'):format(r.step, table.concat(ex.tasks, '\n- '), r.project.current() or 'none')
    or ex.targets and 'The goal is to take the cursor to: ' .. table.concat(vim.tbl_map(function(a) return ('line %d, column %d'):format(a[1], a[2] + 1) end, r.goals), '; ') or 'The text has to end up like this:\n' .. ex.target
  local lesson = M.game.lesson and content().lessons[M.game.lesson]
  local open_lesson = lesson and ('(you are the teacher, giving the lesson "%s" of the Vim course)\n<lesson>\n%s\n</lesson>\n\n'):format(lesson.name, table.concat(lesson.page.lines, '\n')) or ''
  return open_lesson .. ('<exercise title="%s" done="%s">\n%s\n%s\n\nThe text right now, with the cursor on line %d, column %d:\n%s\n\nKeys typed so far: %s\nReference: %s\n</exercise>\n%s'):format(
    ex.title, r.done and 'yes' or 'no', ex.brief, goals, cursor[1], cursor[2] + 1, table.concat(lines, '\n'), table.concat(r.typed), ex.sol,
    r.done and '(the exercise is already done: you may comment on both solutions)' or '(the user is practicing: give a clue that makes them think and only hand over the whole solution if they ask for it)')
end

local function events()
  local group = api.nvim_create_augroup('yandevim.practice', {})
  local function check()
    if M.game and M.game.round and M.visible() then M.game.round:check(); refresh() end
  end
  api.nvim_create_autocmd({ 'CursorMoved', 'TextChanged', 'TextChangedI', 'ModeChanged', 'BufEnter', 'BufWritePost' }, { group = group, callback = function()
    if M.game and api.nvim_get_current_win() == M.win.main then vim.schedule(check) end
  end })
  -- Her window and the panel are only for looking.
  api.nvim_create_autocmd('WinEnter', { group = group, callback = function()
    local w = api.nvim_get_current_win()
    if M.visible() and not M.arranging and (w == M.win.her or w == M.win.panel) and valid(M.win.main) then api.nvim_set_current_win(M.win.main) end
  end })
  api.nvim_create_autocmd('WinResized', { group = group, callback = function() vim.schedule(function() fit(); refresh() end) end })
  local function project() return M.game and M.game.round and M.game.round.project end
  api.nvim_create_autocmd('BufWinEnter', { group = group, callback = function(e)
    local p = project()
    if p and p.rel(e.buf) then prepare_buffer(e.buf) end
  end })
  -- The exercises do not need a language server.
  api.nvim_create_autocmd('LspAttach', { group = group, callback = function(e)
    local p = project()
    if p and p.rel(e.buf) then vim.schedule(function() pcall(vim.lsp.buf_detach_client, e.buf, e.data.client_id) end) end
  end })
  -- :q in any window leaves. In an exercise with files, it closes only the file: the window comes back with another one.
  local function reopen(p, buf)
    if api.nvim_buf_is_valid(buf) and p.rel(buf) and not vim.bo[buf].modified then pcall(api.nvim_buf_delete, buf, {}) end
    if not M.tab or not valid(M.win.panel) or project() ~= p then return end
    local rest = p.buffers()
    M.win.main = api.nvim_open_win(rest[#rest] or api.nvim_create_buf(true, false), true, { win = M.win.panel, split = 'below' })
    dress(M.win.main, nil)
    commands(api.nvim_win_get_buf(M.win.main))
    if M.game.round.done then end_keys(M.game) end
    refresh()
  end
  api.nvim_create_autocmd('WinClosed', { group = group, callback = function(e)
    if not M.tab or M.arranging then return end
    local p, closed = project(), tonumber(e.match)
    if p and closed == M.win.main then local buf = e.buf return vim.schedule(function() reopen(p, buf) end) end
    for _, w in pairs(M.win) do if w == closed then return vim.schedule(M.close) end end
  end })
  api.nvim_create_autocmd('TabLeave', { group = group, callback = function() if M.visible() then options(false) end end })
  api.nvim_create_autocmd('TabEnter', { group = group, callback = function() if M.visible() then options(true) end; home().draw() end })
  api.nvim_create_autocmd('CursorMoved', { group = group, callback = function() if not M.game and not M.course and M.visible() then M.line.training = vim.fn.line('.') end end })
  vim.on_key(function(_, key)
    local j = M.game
    if not j or not j.round or not key or key == '' or j.round.done or j.over or M.asking or not M.visible() then return end
    -- With files, the explorer and the searches are also part of the answer.
    local w = api.nvim_get_current_win()
    if w == M.win.lesson or w ~= M.win.main and not j.round.project then return end
    for _, k in ipairs(solution.tokens(vim.fn.keytrans(key))) do
      if not (#k > 1 and (k:match('Mouse') or k:match('Scroll') or k:match('Release') or k:match('Drag'))) then
        k = solution.plain(k)
        table.insert(j.round.typed, k)
        if j.key then j:key(k) end
      end
    end
  end)
end

local ready = false
function M.build()
  if not ready then
    ready = true
    events()
    -- What changes on disk and in the explorer triggers no cursor event.
    vim.uv.new_timer():start(200, 200, vim.schedule_wrap(function()
      local r = M.game and M.game.round
      if not r or not r.project or r.done or not M.visible() then return end
      local before = r.step
      r:check()
      if r.done or r.step ~= before then refresh() end
    end))
  end
  home().prepare()
  build()
  options(true)
  M.streak = 0
  home().state.you = nil
  local function map(key, f) vim.keymap.set('n', key, f, { buffer = M.buf.menu, nowait = true }) end
  map('<CR>', function() local f = M.action[vim.fn.line('.')]; if f then f() end end)
  map('q', M.close)
  home().animate()
end

--- Opens the practice, or goes back to what was open.
function M.open()
  local new = enter()
  if new or M.course then show(practice_items, false); say(speech.line('training')) end
end

--- Opens the course index, or goes back to the lesson that was open. With the name of a lesson, such as 2-1, goes straight to it.
function M.open_course(which)
  if (which or '') ~= '' then return M.open_lesson((which:gsub('%.', '-'))) end
  local new = enter()
  if new or not M.course then show(course_items, true); say(speech.line('index')) end
end

return M
