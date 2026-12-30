--- Talking to her. On the homepage and in the practice she answers right there. In a file, in the panel over the code.
local chat, context, lang = require('yandevim.chat'), require('yandevim.context'), require('yandevim.lang')
local homepage, options, panel = require('yandevim.homepage'), require('yandevim.options'), require('yandevim.panel')
local practice, session, speech = require('yandevim.practice'), require('yandevim.session'), require('yandevim.speech')
local ui, her = lang.ui, lang.her
local M = {}

--- Sends the text and shows the answer as it arrives. on_error(err) returns what she says when there is no answer.
local function send(text, o, on_error, on_answer)
  -- It goes with the message because the persona cannot change in the middle of the conversation.
  if #session.running > 0 then
    text = text .. '\n\n(open right now on this computer: ' .. table.concat(session.running, ', ') .. '. You are furious about it)'
  end
  chat.send(o, session.state.persona, text, function(partial)
    if partial ~= '' then session.state.saying = partial; session.draw() end
  end, function(answer, err)
    if answer and on_answer then on_answer() end
    session.state.saying = answer or on_error(err)
    session.draw()
  end)
end

--- The first thing she says, written by the AI. If it fails, the canned line that is on screen stays.
function M.greet()
  send('(the user has just opened the editor)', options, function() return session.state.saying end)
end

local function failure(err)
  if err == 'no credential' then return speech.line('quiet') end
  vim.notify(chat.NAMES[chat.provider(options)] .. ': ' .. err, vim.log.levels.WARN)
  return speech.line('error')
end

--- Asks for a question and sends it with what is on screen: the exercise or the code around the cursor.
function M.open()
  if chat.busy then return vim.notify(ui('Wait. She is still talking.')) end
  session.prepare()
  local training = practice.visible()
  local at_home = training and practice.can_speak() or vim.api.nvim_get_current_buf() == homepage.buf
  local attached
  if training then attached = practice.context() elseif not at_home and options.send_code then attached = context.code() end
  session.asking = true -- the question does not count as exercise keys
  vim.ui.input({ prompt = at_home and her('Talk to ') .. options.name or her('How do I...') }, function(text)
    vim.schedule(function() session.asking = false end)
    text = vim.trim(text or '')
    if text == '' or chat.busy then return end
    session.wait_for(text)
    if at_home then session.draw() else panel.open() end
    if attached then text = text .. '\n\n' .. attached end
    -- The configuration goes only once: the conversation remembers it.
    if not session.state.briefed then text = context.configuration() .. '\n\n' .. text end
    send(text, vim.tbl_extend('force', options, { effort = 'medium' }), failure, function() session.state.briefed = true end)
  end)
end

--- Shows the last answer again, over the code.
function M.review()
  if session.state and vim.api.nvim_get_current_buf() ~= homepage.buf and not practice.visible() then panel.open() end
end

return M
