--- Keeps an eye on the other editors and reacts when one opens or closes.
local chat, figure, homepage = require('yandevim.chat'), require('yandevim.figure'), require('yandevim.homepage')
local options, practice, rivals = require('yandevim.options'), require('yandevim.practice'), require('yandevim.rivals')
local session, speech = require('yandevim.session'), require('yandevim.speech')
local M = {}

local EVERY = 4000 -- ms
local pending -- a notice that waits for you to come back

local function notice(text, level)
  if not session.focused then pending = { text, level } return end
  vim.notify(text, level, { title = options.name, id = 'yande', timeout = 8000 })
end

--- Shows the notice that was waiting.
function M.back()
  local waiting = pending
  pending = nil
  if waiting then notice(waiting[1], waiting[2]) end
end

--- Says something on her own: on the homepage or in the practice, if she is there, or in a notification.
local function say(text, level, threat)
  local on_screen = session.state and (homepage.visible() or practice.visible())
  if session.state and threat then session.state.threat = threat end
  if on_screen and not chat.busy then return session.speak(text) end
  notice(text, level)
  if on_screen then session.draw() end
end

local function caught(name)
  local path = name
  for _, r in ipairs(rivals.search()) do if r.name == name then path = r.path end end
  if practice.teaching() then figure.react('furious', 8000) end -- during a lesson the shock passes and she goes back to teaching
  say(speech.line('caught'):format(name), vim.log.levels.ERROR, session.threat(path))
end

--- Looks at what is open and reacts only to what changed.
function M.look(after)
  rivals.running(function(names)
    if names then
      local before = session.running
      session.running = names
      local newcomer = vim.iter(names):find(function(n) return not vim.tbl_contains(before, n) end)
      if newcomer then caught(newcomer)
      elseif #names == 0 and before[1] then say(speech.line('rival_closed'):format(before[1]), vim.log.levels.INFO) end
    end
    if after then after() end
  end)
end

function M.start()
  M.look()
  vim.uv.new_timer():start(EVERY, EVERY, vim.schedule_wrap(function() M.look() end))
end

return M
