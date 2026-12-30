--- The two lists of the main window: what there is to practice and the index of the course.
local lang, records, screen = require('yandevim.lang'), require('yandevim.records'), require('yandevim.screen')
local session = require('yandevim.session')
local content, layout = require('yandevim.practice.content'), require('yandevim.practice.layout')
local S, stage = require('yandevim.practice.state'), require('yandevim.practice.stage')
local Exercises, Race, Snake = require('yandevim.practice.exercises'), require('yandevim.practice.race'), require('yandevim.practice.snake')
local her = lang.her
local M = {}

local FIRST = 4 -- the line of the first item, after the title
local NAME_WIDTH = 40
local REVIEW = 8 -- how many exercises

--- A list where each line does something on Enter.
local function new(title, note)
  local l = { lines = { { { title, 'YandeName' }, { '   ' .. note, 'YandeDim' } } }, actions = {} }
  function l.title(text) vim.list_extend(l.lines, { {}, { { text, 'YandeDim' } } }) end
  function l.item(name, extra, action, complete)
    local space = (' '):rep(math.max(1, NAME_WIDTH - vim.fn.strdisplaywidth(name)))
    l.lines[#l.lines + 1] = { { '  ' .. name .. space, 'YandeText' }, { extra, complete and 'YandeOk' or 'YandeDim' } }
    l.actions[#l.lines] = action
  end
  return l
end

--- The finished exercises with the most room against the reference, slightly shuffled.
local function review(done)
  local out = {}
  for _, lesson in ipairs(content.get().lessons) do
    for _, ex in ipairs(lesson.list) do
      if done[ex.id] then out[#out + 1] = { ex = ex, slack = done[ex.id] / content.par(ex) + math.random() * 0.3 } end
    end
  end
  table.sort(out, function(a, b) return a.slack > b.slack end)
  return vim.tbl_map(function(x) return x.ex end, vim.list_slice(out, 1, REVIEW))
end

--- The item of a game. fields() runs on Enter, because the records may have changed.
local function play(class, fields) return function() stage.launch('training', class, fields()) end end

local function practice_list()
  local data, r = content.get(), records.read()
  local function record(value) return value and her('record ') .. value or nil end
  local l = new(her('Practice'), her('Enter chooses · q goes back to the homepage'))
  l.title(her('For today'))
  if #review(r.done) > 0 then
    l.item(her('Review'), her('eight exercises to redo with fewer keys'), play(Exercises, function() return { list = review(records.read().done) } end))
  end
  local n, missing = content.progress(data.golf, r.done)
  l.item(her('Golf'), her('same result, fewer keys · %d of %d'):format(n, #data.golf), play(Exercises, function() return { list = data.golf, start = missing } end))
  l.item(her('Snake'), record(r.best60[Snake.ID]) or her('hjkl without stopping'), play(Snake, function() return {} end))
  l.item(her('Course'), her('the lessons, with her as the teacher · %d of %d'):format(records.course_count(), records.TOTAL), M.course)
  l.title(her('Ten rounds against the clock'))
  for _, g in ipairs(data.games) do
    l.item(g.name, record(r.best[g.id] and content.seconds(r.best[g.id])) or '', play(Race, function() return { rules = g } end))
  end
  l.title(her('Sixty seconds'))
  for _, g in ipairs(data.games) do
    l.item(g.name, record(r.best60[g.id]) or '', play(Race, function() return { rules = g, ms = 60000 } end))
  end
  vim.list_extend(l.lines, {
    {},
    { { her('The games Walk with hjkl, Relative jump, Aim on the line, Word swap,'), 'YandeDim' } },
    { { her('Inside the pairs and Snake are inspired by vim-be-good, by ThePrimeagen.'), 'YandeDim' } },
  })
  return l, S.menu_line or FIRST
end

local function course_list()
  local data, done, current = content.get(), records.read().done, nil
  local note = her('%d of %d exercises · Enter opens · q goes back to the homepage'):format(records.course_count(), records.TOTAL)
  local l = new(her('Vim course'), note)
  for number, name in ipairs(data.days) do
    l.title(her('Day %d: %s'):format(number, name))
    for i, lesson in ipairs(data.lessons) do
      if lesson.day == number then
        local n = content.progress(lesson.list, done)
        local complete = n == #lesson.list
        l.item(lesson.id:gsub('-', '.') .. '  ' .. lesson.name, complete and her('✓ complete') or her('%d of %d'):format(n, #lesson.list), function()
          require('yandevim.practice').open_lesson(i)
        end, complete)
        if not complete then current = current or #l.lines end
      end
    end
  end
  l.title(her('After class'))
  l.item(her('Cheatsheet'), her('the course commands on one page'), function() require('yandevim.practice').cheat() end)
  l.item(her('Practice'), her('golf, games against the clock and review'), M.practice)
  return l, current or FIRST
end

local function show(build, course)
  stage.finish()
  S.course, S.mistakes = course, 0
  layout.arrange('list')
  if vim.fn.mode() ~= 'n' then vim.cmd.stopinsert() end
  layout.show(S.buf.menu, course and her('course') or her('practice'))
  local l, line = build()
  screen.write(S.buf.menu, l.lines)
  S.actions = l.actions
  vim.api.nvim_set_current_win(S.win.main)
  pcall(vim.api.nvim_win_set_cursor, S.win.main, { line, 2 })
  session.draw()
end

function M.practice() show(practice_list, false) end
function M.course() show(course_list, true) end

return M
