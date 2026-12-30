--- What is shared by every place where she shows up: her mood, what she is saying and the clock of the animation.
---
--- Each place is a view, a table with alive() (it exists), visible() (it is on screen) and draw(). They are the homepage,
--- the panel, the practice and the arrows. This file does not know any of them: init.lua adds them with add().
local chat, figure, mood = require('yandevim.chat'), require('yandevim.figure'), require('yandevim.mood')
local lang, options, records = require('yandevim.lang'), require('yandevim.options'), require('yandevim.records')
local rivals, screen, speech = require('yandevim.rivals'), require('yandevim.screen'), require('yandevim.speech')
local M = {
  state = nil, -- { reading, rivals, saying, you, threat, persona, briefed }, made by prepare()
  running = {}, -- the names of the rival editors that are open
  focused = true, -- whether someone is looking at this terminal
  asking = false, -- the question box is open, so the keys are not part of an exercise
}

-- ── Views ───────────────────────────────────────────────────────────────────

local views = {}
function M.add(view) views[#views + 1] = view end

local function any(question, except)
  for _, view in ipairs(views) do if view ~= except and view[question]() then return true end end
  return false
end
--- Is she on screen anywhere? `except` leaves one view out.
function M.visible(except) return any('visible', except) end

function M.draw() for _, view in ipairs(views) do view.draw() end end

-- ── State ───────────────────────────────────────────────────────────────────

local function measure(found) return mood.measure(mood.read(), #found, nil, records.course_count() / records.TOTAL) end

--- Starts over: another greeting and another persona.
function M.restart()
  local found = rivals.search()
  local reading = measure(found)
  M.state = {
    reading = reading, rivals = found, saying = speech.greeting(reading, found), persona = chat.persona(options, reading, found),
    -- It is only text on the screen. Nothing here runs a command: she threatens, you decide.
    threat = #found > 0 and M.threat(found[math.random(#found)].path) or nil,
  }
end
function M.threat(path) return ('$ rm -rf "%s"'):format(path) end

--- Makes sure there is a state: opening a file directly skips the homepage.
function M.prepare() if not M.state then M.restart() end end

--- Measures the mood again, with what has changed since the start.
function M.measure() M.state.reading = measure(M.state.rivals) end

--- The mood that shows. With a rival editor open, no track record holds her back.
function M.mood(normal) return #M.running > 0 and 'furious' or normal or M.state.reading.mood end

-- ── What she says ───────────────────────────────────────────────────────────

local WAITING = '...'
local typed = { text = nil, shown = 0 } -- how much of the text has appeared

--- Changes the text right away, wherever she is. An answer that is arriving comes first.
function M.speak(text)
  if chat.busy then return end
  M.state.saying, M.state.you = text, nil
  typed.text, typed.shown = text, M.focused and 0 or vim.fn.strchars(text) -- with the animation stopped, it all appears at once
  M.draw()
end

--- Shows your question while the answer does not arrive.
function M.wait_for(question) M.state.you, M.state.saying, M.state.threat = question, WAITING, nil end

function M.speaking()
  return options.animate and M.state.saying ~= WAITING and typed.shown < vim.fn.strchars(M.state.saying)
end

--- The part of the text that has appeared. She "types" it.
function M.spoken()
  if M.state.saying == WAITING then return ('.'):rep(1 + math.floor(figure.t / 320) % 3) end
  return options.animate and vim.fn.strcharpart(M.state.saying, 0, typed.shown) or M.state.saying
end

--- Your question, in up to two lines.
function M.question_lines(width)
  if not M.state.you then return {} end
  local lines = vim.list_slice(screen.wrap(lang.her('you: ') .. M.state.you, width), 1, 2)
  return vim.tbl_map(function(l) return { { l, 'YandeYou' } } end, lines)
end

--- The question and the part of the answer that has appeared.
function M.talk_lines(width) return vim.list_extend(M.question_lines(width), screen.paragraph(M.spoken(), width)) end

-- ── Clock ───────────────────────────────────────────────────────────────────

local timer

--- Lets a little more of the text appear.
local function type_more()
  local saying = M.state.saying
  -- Text that only grew, such as the one from the API, goes on from where it was.
  if typed.text ~= saying then
    if not (typed.text and vim.startswith(saying, typed.text)) then typed.shown = 0 end
    typed.text = saying
  end
  typed.shown = math.min(typed.shown + 3, vim.fn.strchars(saying))
end

function M.step()
  if not any('alive') then figure.leave(); return M.stop() end
  if not M.visible() then return figure.idle() end
  figure.tick()
  figure.prepare()
  if M.state then type_more() end -- without a state, a file was opened directly and she is only visiting
  M.draw()
end

function M.stop() if timer then timer:stop() end end
function M.animate()
  if not options.animate then return end
  timer = timer or vim.uv.new_timer()
  timer:start(figure.STEP, figure.STEP, vim.schedule_wrap(M.step))
end

--- With nobody looking, she stops.
function M.focus(focused)
  M.focused = focused
  if not focused then M.stop() elseif any('alive') then M.animate() end
end

return M
