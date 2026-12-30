--- Puts the parts of Yandevim together. The README says what is in each file.
local arrows, chat, figure = require('yandevim.arrows'), require('yandevim.chat'), require('yandevim.figure')
local homepage, mood, options = require('yandevim.homepage'), require('yandevim.mood'), require('yandevim.options')
local panel, practice, session = require('yandevim.panel'), require('yandevim.practice'), require('yandevim.session')
local talk, watch = require('yandevim.talk'), require('yandevim.watch')
local api = vim.api
local M = {}

--- What happens the first time the homepage shows up: she looks at the other editors and the AI writes the greeting.
local function greet()
  local function begin() if options.watch then watch.look(talk.greet) else talk.greet() end end
  -- With both programs installed, the first question is which one to use.
  if options.provider == 'auto' and #chat.installed() > 1 and not chat.chosen() then
    vim.schedule(function() require('yandevim.choose').ai(begin) end)
  else begin() end
end

--- Shows the homepage in the current window.
function M.open()
  local first = session.state == nil
  homepage.open()
  if first and options.greet then greet() end
end

--- Nothing was asked for: no file, no text from a pipe and nothing typed.
local function started_empty(from_stdin)
  return vim.fn.argc() == 0 and not from_stdin and api.nvim_buf_get_name(0) == ''
    and api.nvim_buf_line_count(0) == 1 and api.nvim_get_current_line() == ''
end

local function events()
  local group = api.nvim_create_augroup('yandevim', {})
  local function on(event, callback, once) api.nvim_create_autocmd(event, { group = group, once = once, callback = callback }) end
  on('FocusLost', function() session.focus(false) end)
  on('FocusGained', function() session.focus(true); watch.back() end)
  on({ 'VimResized', 'WinResized' }, function() session.draw() end)
  -- What the terminal knew is gone after a pause or in another terminal, and on leaving it gets its memory back
  on({ 'ColorScheme', 'VimResume', 'UIEnter' }, function() figure.colors() end)
  on('VimLeavePre', function() figure.leave() end)
  local from_stdin = false
  on('StdinReadPre', function() from_stdin = true end)
  on('VimEnter', function()
    -- Measures before marking today, so she knows whether it is the first time.
    if started_empty(from_stdin) then M.open() end
    mood.track()
    if options.watch then watch.start() end
  end, true)
end

function M.setup()
  math.randomseed(vim.uv.hrtime() % 2 ^ 31)
  homepage.menu = require('yandevim.menu')
  for _, view in ipairs { panel, practice, arrows, homepage } do session.add(view) end
  require('yandevim.commands').setup()
  arrows.setup()
  events()
end

return M
