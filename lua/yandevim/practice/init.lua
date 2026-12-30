--- The course and the practice, both in one tab. The main window shows the list or the exercise and the panel says what to do.
--- In the practice she watches from the side. In the course she is the teacher: she sits below the exercise, and the lesson is on the left.
local lang, records, screen = require('yandevim.lang'), require('yandevim.records'), require('yandevim.screen')
local session = require('yandevim.session')
local content, events, layout = require('yandevim.practice.content'), require('yandevim.practice.events'), require('yandevim.practice.layout')
local lists, stage = require('yandevim.practice.lists'), require('yandevim.practice.stage')
local S, task = require('yandevim.practice.state'), require('yandevim.practice.task')
local yandevim, Exercises = require('yandevim.practice.her'), require('yandevim.practice.exercises')
local ui, her = lang.ui, lang.her
local api = vim.api
local M = { visible = S.visible }

-- ── On screen ───────────────────────────────────────────────────────────────

function M.alive() return S.tab ~= nil end
function M.draw()
  if not S.visible() then return end
  if S.has('her') then yandevim.draw() else task.refresh() end
end
--- Is there anywhere to show an answer of hers in this tab?
function M.can_speak() return S.has('her') or S.has('panel') end
function M.teaching() return S.course and S.visible() end

-- ── Opening and closing ─────────────────────────────────────────────────────

--- Makes sure the tab is open and tells whether it has just been opened.
local function enter()
  if S.tab and api.nvim_tabpage_is_valid(S.tab) then api.nvim_set_current_tabpage(S.tab) return false end
  events.setup()
  session.prepare()
  layout.open_tab()
  layout.use_options()
  S.streak = 0
  session.state.you = nil
  local function map(key, f) vim.keymap.set('n', key, f, { buffer = S.buf.menu, nowait = true }) end
  map('<CR>', function() local action = S.actions[vim.fn.line('.')]; if action then action() end end)
  map('q', M.close)
  session.animate()
  return true
end

function M.close()
  if not S.tab then return end
  stage.clear()
  layout.close_tab()
  layout.restore_options()
  session.draw()
end

function M.menu() enter(); lists.practice() end
function M.index() enter(); lists.course() end

--- Opens the practice, or goes back to what was open.
function M.open()
  local new = enter()
  if new or S.course then lists.practice(); yandevim.say('training') end
end

--- Opens the course index, or goes back to the lesson that was open. With the name of a lesson, such as 2-1, goes straight to it.
function M.open_course(which)
  if (which or '') ~= '' then return M.open_lesson((which:gsub('%.', '-'))) end
  local new = enter()
  if new or not S.course then lists.course(); yandevim.say('index') end
end

-- ── Pages ───────────────────────────────────────────────────────────────────

local function follow_link(page)
  for _, link in ipairs(page.links) do
    if link[1] == vim.fn.line('.') then
      local lesson = link[2]:match('^/licao/(.+)$')
      if lesson then return M.open_lesson(lesson) elseif link[2] == '/pratica' then return M.menu() else return M.index() end
    end
  end
end

--- Writes a course page in its buffer.
local function write_page(name, page)
  local buf = S.buf[name]
  screen.page(buf, page)
  vim.b[buf].completion = false
  vim.keymap.set('n', '<CR>', function() follow_link(page) end, { buffer = buf })
  stage.commands(buf, { 'index' })
  return buf
end

function M.cheat()
  M.index()
  layout.show(write_page('cheat', content.get().cheat), her('cheatsheet'))
  vim.keymap.set('n', 'q', M.index, { buffer = S.buf.cheat, nowait = true })
  api.nvim_win_set_cursor(S.win.main, { 1, 0 })
end

--- Opens a lesson, by its number in the list or by its name, such as '2-1', on the first exercise missing.
function M.open_lesson(which)
  local i, lessons = tonumber(which), content.get().lessons
  for k, l in ipairs(lessons) do if l.id == which then i = k end end
  local lesson = lessons[i]
  if not lesson then return vim.notify(ui('There is no lesson ') .. tostring(which), vim.log.levels.WARN) end
  enter()
  S.course, S.mistakes = true, 0
  stage.commands(write_page('lesson', lesson.page))
  local _, missing = content.progress(lesson.list, records.read().done)
  stage.launch('lesson', Exercises, { list = lesson.list, start = missing, lesson = i })
  vim.w[S.win.lesson].title = lesson.id:gsub('-', '.') .. '  ' .. lesson.name
  api.nvim_win_set_cursor(S.win.lesson, { 1, 0 })
  yandevim.say('lesson')
end

-- ── For the AI ──────────────────────────────────────────────────────────────

local function goals(r)
  local ex = r.ex
  if r.project then
    return ('It is a project with real files in a temporary folder. Tasks (%d already done):\n- %s\n'
      .. 'In this exercise, `Space e` goes to the explorer, `Space Space` opens by name, `Space /` searches and `gd` goes to the definition. '
      .. 'The open file is %s.'):format(r.step, table.concat(ex.tasks, '\n- '), r.project.current() or 'none')
  end
  if not ex.targets then return 'The text has to end up like this:\n' .. ex.target end
  local places = vim.tbl_map(function(g) return ('line %d, column %d'):format(g[1], g[2] + 1) end, r.goals)
  return 'The goal is to take the cursor to: ' .. table.concat(places, '; ')
end

local LESSON = '(you are the teacher, giving the lesson "%s" of the Vim course)\n<lesson>\n%s\n</lesson>\n\n'
local EXERCISE = [[
<exercise title="%s" done="%s">
%s
%s

The text right now, with the cursor on line %d, column %d:
%s

Keys typed so far: %s
Reference: %s
</exercise>
%s]]
local PLAYING = '(the user is practicing: give a clue that makes them think and only hand over the whole solution if they ask for it)'
local DONE = '(the exercise is already done: you may comment on both solutions)'

--- The exercise being played, so she can answer about it.
function M.context()
  local r = S.round()
  if not r or not r.ex then return nil end
  local cursor, lines = api.nvim_win_get_cursor(S.win.main), {}
  for i, l in ipairs(api.nvim_buf_get_lines(api.nvim_win_get_buf(S.win.main), 0, 120, false)) do
    lines[i] = ('%s%3d  %s'):format(i == cursor[1] and '>' or ' ', i, l)
  end
  local lesson = S.game.lesson and content.get().lessons[S.game.lesson]
  return (lesson and LESSON:format(lesson.name, table.concat(lesson.page.lines, '\n')) or '') .. EXERCISE:format(
    r.ex.title, r.done and 'yes' or 'no', r.ex.brief, goals(r), cursor[1], cursor[2] + 1, table.concat(lines, '\n'),
    table.concat(r.typed), r.ex.sol, r.done and DONE or PLAYING)
end

return M
