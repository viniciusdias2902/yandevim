--- The homepage: the title, Yandevim, what she says and the menu.
local chat, speech, figure, screen = require('yandevim.chat'), require('yandevim.speech'), require('yandevim.figure'), require('yandevim.screen')
local mood, rivals, context = require('yandevim.mood'), require('yandevim.rivals'), require('yandevim.context')
local arrows = require('yandevim.arrows')
local practice, records = require('yandevim.practice'), require('yandevim.records')
local lang, settings, theme = require('yandevim.lang'), require('yandevim.settings'), require('yandevim.theme')
local ui, her = lang.ui, lang.her
local api = vim.api
local M = { options = {}, buf = nil, running = {} }

local TITLE = {
  '██╗   ██╗ █████╗ ███╗   ██╗██████╗ ███████╗██╗   ██╗██╗███╗   ███╗',
  '╚██╗ ██╔╝██╔══██╗████╗  ██║██╔══██╗██╔════╝██║   ██║██║████╗ ████║',
  ' ╚████╔╝ ███████║██╔██╗ ██║██║  ██║█████╗  ██║   ██║██║██╔████╔██║',
  '  ╚██╔╝  ██╔══██║██║╚██╗██║██║  ██║██╔══╝  ╚██╗ ██╔╝██║██║╚██╔╝██║',
  '   ██║   ██║  ██║██║ ╚████║██████╔╝███████╗ ╚████╔╝ ██║██║ ╚═╝ ██║',
  '   ╚═╝   ╚═╝  ╚═╝╚═╝  ╚═══╝╚═════╝ ╚══════╝  ╚═══╝  ╚═╝╚═╝     ╚═╝',
}
local TEXT_WIDTH = 52 -- width of the right column

-- ── Actions ─────────────────────────────────────────────────────────────────

local function open_folder()
  vim.ui.input({ prompt = ui('Open folder (Tab completes)'), default = vim.fn.fnamemodify(vim.fn.getcwd(), ':~'):gsub('/?$', '/'), completion = 'dir' }, function(p)
    if not p or p == '' then return end
    p = vim.fs.normalize(p)
    if vim.fn.isdirectory(p) == 0 then return vim.notify(ui('This folder does not exist: ') .. p, vim.log.levels.WARN) end
    vim.fn.chdir(p)
    Snacks.explorer({ cwd = p })
  end)
end

M.menu = {
  { 'a', 'open file', function() Snacks.picker.files() end },
  { 'o', 'open folder', open_folder },
  { 'r', 'recent files', function() Snacks.picker.recent() end },
  { 'p', 'projects', function() Snacks.picker.projects() end },
  { 'b', 'search text', function() Snacks.picker.grep() end },
  { 'n', 'new file', function() vim.cmd.enew() end },
  { 'c', 'talk to her', function() M.talk() end },
  { 't', 'practice with her', function() practice.open() end },
  { 'v', 'Vim course with her', function() practice.open_course() end },
  { 'i', 'choose the AI', function() M.choose_ai() end },
  { 'y', 'yandevim and theme', function() M.choose_girl() end },
  { 'l', 'language', function() M.choose_language() end },
  { 's', 'configuration', function() Snacks.picker.files({ cwd = vim.fn.stdpath('config') }) end },
  { 'q', 'quit', function() vim.cmd.quit() end },
}

-- ── Animation ───────────────────────────────────────────────────────────────

local STEP = figure.STEP
local anim = { text = nil, shown = 0 } -- how much of the text has appeared
local focused, pending = true, nil

function M.speaking() return M.options.animate and M.state.saying ~= '...' and anim.shown < vim.fn.strchars(M.state.saying) end

--- The mood that shows. With a rival editor open, no track record holds her back.
function M.mood_now(normal) return #M.running > 0 and 'furious' or normal or M.state.reading.mood end

--- The part of the text that has appeared. She "types" it.
function M.spoken()
  if M.state.saying == '...' then return ('.'):rep(1 + math.floor(figure.t / 320) % 3) end
  return M.options.animate and vim.fn.strcharpart(M.state.saying, 0, anim.shown) or M.state.saying
end

--- Changes the text right away, wherever she is. An answer that is arriving comes first.
function M.speak(text)
  if chat.busy then return end
  M.state.saying, M.state.you = text, nil
  anim.text, anim.shown = text, focused and 0 or vim.fn.strchars(text) -- with the animation stopped, it all appears at once
  M.draw()
end

local function on_homepage() return M.buf ~= nil and api.nvim_buf_is_valid(M.buf) and vim.fn.bufwinid(M.buf) ~= -1 end

function M.step()
  local alive = M.buf and api.nvim_buf_is_valid(M.buf) or M.panel or practice.tab or arrows.state
  if not alive then figure.leave(); return M.stop() end
  if not (M.panel or on_homepage() or practice.visible() or arrows.state) then return figure.idle() end
  figure.tick()
  figure.prepare()
  if not M.state then return arrows.draw() end -- a file opened directly: she is only visiting
  local saying = M.state.saying
  -- Text that only grew, such as the one from the API, goes on from where it was.
  if anim.text ~= saying then
    if not (anim.text and vim.startswith(saying, anim.text)) then anim.shown = 0 end
    anim.text = saying
  end
  anim.shown = math.min(anim.shown + 3, vim.fn.strchars(saying))
  M.draw()
end

function M.stop() if anim.timer then anim.timer:stop() end end
function M.animate()
  if not M.options.animate then return end
  anim.timer = anim.timer or vim.uv.new_timer()
  anim.timer:start(STEP, STEP, vim.schedule_wrap(M.step))
end

-- ── Drawing ─────────────────────────────────────────────────────────────────

--- The mood, the text and the menu, as lines of { { text, style }... }. `space` is how many lines fit.
local function column(width, space)
  local e, lines = M.state, {}
  local function add(...) lines[#lines + 1] = { ... } end
  local full = math.floor(e.reading.points / 20 + 0.5)
  add({ M.options.name .. '  ', 'YandeName' }, { ('♥'):rep(full), 'YandeHeart' }, { ('♡'):rep(5 - full), 'YandeDim' }, { '  ' .. her(M.mood_now()), 'YandeDim' })
  local d = e.reading.streak
  add({ her('%d %s · %d min today'):format(d, d == 1 and her('day in a row') or her('days in a row'), e.reading.today), 'YandeDim' })
  add()
  local menu = {}
  for i, item in ipairs(M.menu) do menu[i] = { { item[1], 'YandeKey', item = i }, { '  ' .. ui(item[2]), 'YandeText' } } end
  local free = math.max(1, space - #lines - #menu - 1)
  local saying = {}
  if e.you then for i, l in ipairs(screen.wrap(her('you: ') .. e.you, width)) do if i <= 2 then saying[#saying + 1] = { { l, 'YandeYou' } } end end end
  for _, l in ipairs(screen.wrap(M.spoken(), width)) do saying[#saying + 1] = screen.parts(l) end
  if e.threat then
    saying[#saying + 1] = {}
    for _, l in ipairs(screen.wrap(e.threat, width - 2)) do saying[#saying + 1] = { { ' ' .. l .. ' ', 'YandeThreat' } } end
  end
  -- A long answer shows its end, as in a terminal.
  for i = math.max(1, #saying - free + 1), #saying do lines[#lines + 1] = saying[i] end
  -- The menu stays still while the text grows.
  while #lines < space - #menu do add() end
  return vim.list_extend(lines, menu)
end

-- ── Panel ───────────────────────────────────────────────────────────────────
-- Her face and the answer, over the code. The cursor stays in the file.

local function draw_panel()
  local p = M.panel
  if not p then return end
  if not api.nvim_win_is_valid(p.win) then M.panel = nil return end
  local FACE = figure.size('face', 14)
  local with_face = vim.o.columns >= 80 and vim.o.lines >= FACE.height + 8
  local width = math.min(62, vim.o.columns - 6 - (with_face and FACE.width + 2 or 0))
  local right = {}
  if M.state.you then for i, l in ipairs(screen.wrap(her('you: ') .. M.state.you, width)) do if i <= 2 then right[i] = { { l, 'YandeYou' } } end end end
  right[#right + 1] = {}
  for _, l in ipairs(screen.wrap(M.spoken(), width)) do right[#right + 1] = screen.parts(l) end
  local room = vim.o.lines - 6
  if #right > room then right = vim.list_slice(right, #right - room + 1) end
  p.goal = math.max(p.goal, with_face and FACE.height or 3, #right)
  p.height = M.options.animate and focused and math.min(p.goal, p.height + 3) or p.goal -- she rises little by little
  local lines, face = {}, figure.lines(M.mood_now(), M.speaking(), FACE)
  for i = 1, p.goal do
    local line = { { ' ' } }
    if with_face then
      if face[i] then vim.list_extend(line, face[i]) else line[2] = { (' '):rep(FACE.width) } end
      line[#line + 1] = { '  ' }
    end
    lines[i] = vim.list_extend(line, right[i] or {})
  end
  screen.write(p.buf, lines)
  api.nvim_win_set_config(p.win, {
    relative = 'editor', anchor = p.on_top and 'NE' or 'SE', row = p.on_top and 0 or vim.o.lines - vim.o.cmdheight - 1, col = vim.o.columns,
    width = width + 2 + (with_face and FACE.width + 2 or 0), height = p.height,
  })
end

--- Opens the panel in the half of the screen where the cursor is not.
local function open_panel()
  local on_top = api.nvim_win_get_position(0)[1] + vim.fn.winline() > vim.o.lines / 2
  if M.panel and api.nvim_win_is_valid(M.panel.win) then M.panel.on_top = on_top
  else
    local buf = api.nvim_create_buf(false, true)
    vim.bo[buf].bufhidden, vim.bo[buf].filetype = 'wipe', 'yandevim-panel'
    local win = api.nvim_open_win(buf, false, {
      relative = 'editor', row = 0, col = 0, width = 1, height = 1, style = 'minimal', focusable = false, zindex = 45, noautocmd = true, border = 'single',
      title = ' ' .. M.options.name .. ' ', footer = ui(' Esc closes · Space y asks again '), footer_pos = 'right',
    })
    vim.wo[win].wrap, vim.wo[win].winhighlight = false, 'NormalFloat:Normal,FloatBorder:YandeBorder,FloatTitle:YandeName,FloatFooter:YandeDim'
    M.panel = { buf = buf, win = win, on_top = on_top, height = 1, goal = 1 }
  end
  draw_panel()
  M.animate()
end

function M.close()
  local p = M.panel
  M.panel = nil
  if p and api.nvim_win_is_valid(p.win) then api.nvim_win_close(p.win, true) end
end

-- ── Homepage ────────────────────────────────────────────────────────────────

function M.draw()
  draw_panel()
  practice.draw()
  arrows.draw()
  local buf = M.buf
  if not buf or not api.nvim_buf_is_valid(buf) then return end
  local win = vim.fn.bufwinid(buf)
  if win == -1 then return end
  local W, H = api.nvim_win_get_width(win), api.nvim_win_get_height(win)
  -- As big as it fits next to the text. The menu needs 22 lines, and the title only shows if there are some left.
  local LEAST = #M.menu + 8
  local with_title = W >= 68 and H >= #TITLE + 2 + LEAST
  local T = figure.fit('whole', W - 4 - 36, math.min(40, H - (with_title and #TITLE + 2 or 0)), LEAST)
  local with_figure = T ~= nil
  local spare = H - (with_title and #TITLE + 1 or 0)
  local width = math.min(TEXT_WIDTH, W - 2 - (with_figure and T.width + 4 or 0))
  local right = column(width, with_figure and T.height or math.min(spare, #M.menu + 8))
  local lines = {}
  if with_title then
    local indent = (' '):rep(math.floor((W - vim.fn.strdisplaywidth(TITLE[1])) / 2))
    for _, t in ipairs(TITLE) do lines[#lines + 1] = { { indent .. t, 'YandeTitle' } } end
    lines[#lines + 1] = {}
  end
  local block = width + (with_figure and T.width + 4 or 0)
  local indent = (' '):rep(math.max(0, math.floor((W - block) / 2)))
  local drawing = with_figure and figure.lines(M.mood_now(), M.speaking(), T) or {}
  for i = 1, math.max(#right, #drawing) do
    local line = { { indent } }
    if with_figure then
      vim.list_extend(line, drawing[i] or { { (' '):rep(T.width) } })
      line[#line + 1] = { '    ' }
    end
    lines[#lines + 1] = vim.list_extend(line, right[i] or {})
  end
  local top = math.max(0, math.floor((H - #lines) / 2))
  M.items = screen.write(buf, lines, top)
  M.go(M.item or 1)
end

--- Puts the cursor on a menu item.
function M.go(i)
  M.item = math.max(1, math.min(#M.menu, i))
  if not M.items then return end
  local win, pos = vim.fn.bufwinid(M.buf), M.items[M.item]
  if win ~= -1 and pos then api.nvim_win_set_cursor(win, pos) end
end

-- ── Conversation ────────────────────────────────────────────────────────────

local new_state

local function ask(text, on_error, question)
  -- It goes with the message because the persona cannot change in the middle of the conversation.
  if #M.running > 0 then text = text .. '\n\n(open right now on this computer: ' .. table.concat(M.running, ', ') .. '. You are furious about it)' end
  local o = M.options
  if question then
    -- The configuration goes only once: the conversation remembers it.
    if not M.state.briefed then text = context.configuration() .. '\n\n' .. text end
    o = vim.tbl_extend('force', o, { effort = 'medium' })
  end
  chat.send(o, M.state.persona, text, function(partial)
    if partial ~= '' then M.state.saying = partial; M.draw() end
  end, function(answer, err)
    if answer and question then M.state.briefed = true end
    M.state.saying = answer or on_error(err)
    M.draw()
  end)
end

function M.talk()
  if chat.busy then return vim.notify(ui('Wait. She is still talking.')) end
  M.prepare()
  -- On the homepage she answers right there. In a file, in the panel, and she sees the code around the cursor.
  local training = practice.visible()
  local at_home = training and practice.can_speak() or api.nvim_get_current_buf() == M.buf
  local code = training and practice.context() or not at_home and M.options.send_code and context.code() or nil
  practice.asking = true -- the question does not count as exercise keys
  vim.ui.input({ prompt = at_home and her('Talk to ') .. M.options.name or her('How do I...') }, function(text)
    vim.schedule(function() practice.asking = false end)
    text = vim.trim(text or '')
    if text == '' or chat.busy then return end
    M.state.you, M.state.saying, M.state.threat = text, '...', nil
    if at_home then M.draw() else open_panel() end
    ask(code and text .. '\n\n' .. code or text, function(err)
      if err == 'no credential' then return speech.line('quiet') end
      vim.notify(chat.NAMES[chat.provider(M.options)] .. ': ' .. err, vim.log.levels.WARN)
      return speech.line('error')
    end, true)
  end)
end

--- Chooses who speaks for her: Claude Code, Codex or the API.
function M.choose_ai(after)
  local have = chat.installed()
  local list = vim.list_extend(vim.list_slice(have), { 'api' })
  vim.ui.select(list, { prompt = ui('Who speaks for ') .. M.options.name .. '?', format_item = function(v) return chat.NAMES[v] .. (v == chat.provider(M.options) and ui('  (in use)') or '') end }, function(v)
    if v then
      chat.choose(v)
      if M.state then M.state.briefed = nil end
      if chat.NAMES[M.options.provider] then vim.notify(ui("In lua/config/yande.lua, `provider` is fixed to '") .. M.options.provider .. ui("'. Change it to 'auto' to use your choice."), vim.log.levels.WARN) end
    end
    if after then after() end
  end)
end

-- ── Which Yandevim and which theme ─────────────────────────────────────────────

--- What is not fixed in lua/config/yande.lua.
local function free(field, names)
  if not names[require('config.yande')[field]] then return true end
  vim.notify(ui('In lua/config/yande.lua, this is fixed: ') .. field .. ui(". Change it to 'auto' to use your choice."), vim.log.levels.WARN)
end

--- A list that already shows each item while the cursor passes over it. Without a choice, everything goes back.
local function preview(prompt, list, current, label, show, done)
  -- The one in use comes first, so opening the list changes nothing
  list = vim.list_extend({ current }, vim.tbl_filter(function(v) return v ~= current end, list))
  vim.ui.select(list, {
    prompt = prompt, format_item = function(v) return label(v) .. (v == current and ui('  (in use)') or '') end,
    snacks = { on_change = function(_, item) if item then show(item.item) end end },
  }, function(v)
    show(v or current)
    if v then done(v) end
  end)
end

local function show_girl(girl)
  figure.use(girl)
  if theme.choice() == 'auto' and theme.current ~= girl then theme.use(girl) end
  M.draw()
end
local function show_theme(choice) theme.use(theme.resolve(choice)); M.draw() end

--- Chooses the theme. 'auto' is the one of the girl on screen, and any other one goes with any girl.
function M.choose_theme(name)
  if not free('theme', theme.NAMES) then return end
  local function done(v) settings.save({ theme = v }) end
  if name then show_theme(name); return done(name) end
  preview(ui('Theme'), vim.list_extend({ 'auto' }, theme.ORDER), theme.choice(), function(v)
    return v == 'auto' and ui('Her own') .. ' (' .. ui(theme.NAMES[figure.girl()]) .. ')' or ui(theme.NAMES[v])
  end, show_theme, done)
end

--- Chooses who appears and then the theme.
function M.choose_girl(name)
  if not free('girl', figure.NAMES) then return M.choose_theme() end
  local function done(v) settings.save({ girl = v }) end
  if name then show_girl(name); return done(name) end
  preview(ui('Which Yandevim'), figure.GIRLS, figure.girl(), function(v) return ui(figure.NAMES[v]) end, show_girl, function(v)
    done(v)
    vim.schedule(function() M.choose_theme() end)
  end)
end

--- Chooses the language of the editor and the one she speaks. They can be different.
function M.choose_language()
  local config = require('config.yande')
  if lang.NAMES[config.language] or lang.NAMES[config.speech] then
    return vim.notify(ui("In lua/config/yande.lua, the language is fixed. Change it to 'auto' to use your choice."), vim.log.levels.WARN)
  end
  local function pick(prompt, current, done)
    vim.ui.select(lang.ORDER, { prompt = prompt, format_item = function(l) return lang.NAMES[l] .. (l == current and ui('  (in use)') or '') end }, function(l) if l then done(l) end end)
  end
  pick(ui('Language of the editor'), lang.editor, function(editor)
    vim.schedule(function() pick(ui('Language she speaks'), lang.speech, function(speech_language) M.use_languages(editor, speech_language) end) end)
  end)
end

--- Saves the languages and redoes what is on screen. In another language, the conversation starts over.
function M.use_languages(editor, speech_language)
  local spoke = lang.speech
  settings.save({ language = editor, speech = speech_language })
  lang.load()
  package.loaded['config.keymaps'] = nil
  require('config.keymaps')
  M.keymaps()
  if lang.speech ~= spoke then
    practice.close()
    chat.restart()
    M.close()
    M.state = new_state()
  end
  if on_homepage() then
    local win = vim.fn.bufwinid(M.buf)
    M.buf = nil
    api.nvim_win_call(win, function() M.open(true) end)
  end
end

--- Makes sure there is a state: opening a file directly skips the homepage.
function M.prepare() M.state = M.state or new_state() end

--- Shows the last answer again, over the code.
function M.review()
  if M.state and api.nvim_get_current_buf() ~= M.buf and not practice.visible() then open_panel() end
end

-- ── Watching ────────────────────────────────────────────────────────────────

local function notice(text, level)
  if not focused then pending = { text, level } return end -- waits for you to come back and see it
  vim.notify(text, level, { title = M.options.name, id = 'yande', timeout = 8000 })
end

--- Says something on her own: on the homepage, if she is on screen, or in a notification.
local function say(text, level, threat)
  local on_screen = M.state and (on_homepage() or practice.visible())
  if M.state and threat then M.state.threat = threat end
  if on_screen and not chat.busy then M.speak(text)
  else
    notice(text, level)
    if on_screen then M.draw() end
  end
end

--- Looks at what is open and reacts only to what changed.
function M.look(after)
  rivals.running(function(names)
    if names then
      local before = M.running
      M.running = names
      local newcomers = vim.tbl_filter(function(n) return not vim.tbl_contains(before, n) end, names)
      if newcomers[1] then
        local path = newcomers[1]
        for _, r in ipairs(rivals.search()) do if r.name == newcomers[1] then path = r.path end end
        if practice.teaching() then figure.react('furious', 8000) end -- during a lesson the shock passes and she goes back to teaching
        say(speech.line('caught'):format(newcomers[1]), vim.log.levels.ERROR, ('$ rm -rf "%s"'):format(path))
      elseif #names == 0 and before[1] then
        say(speech.line('rival_closed'):format(before[1]), vim.log.levels.INFO)
      end
    end
    if after then after() end
  end)
end

local function watch()
  M.look()
  M.timer = vim.uv.new_timer()
  M.timer:start(4000, 4000, vim.schedule_wrap(function() M.look() end))
end

-- ── Start ───────────────────────────────────────────────────────────────────

function new_state()
  local r = rivals.search()
  local m = mood.measure(mood.read(), #r, nil, records.course_count() / records.TOTAL)
  local e = { reading = m, rivals = r, saying = speech.greeting(m, r), persona = chat.persona(M.options, m, r) }
  -- It is only text on the screen. Nothing here runs a command: she threatens, you decide.
  if #r > 0 then e.threat = ('$ rm -rf "%s"'):format(r[math.random(#r)].path) end
  return e
end

--- Measures the mood again, with what has changed since the start.
function M.measure() M.state.reading = mood.measure(mood.read(), #M.state.rivals, nil, records.course_count() / records.TOTAL) end

--- Shows the homepage in the current window. `quiet` skips the greeting.
function M.open(quiet)
  local first = M.state == nil
  if first then M.state = new_state()
  else M.measure() end
  if not (M.buf and api.nvim_buf_is_valid(M.buf)) then
    local buf = api.nvim_create_buf(false, true)
    M.buf = buf
    vim.bo[buf].bufhidden, vim.bo[buf].filetype = 'wipe', 'yandevim'
    local function map(key, f, desc) vim.keymap.set('n', key, f, { buffer = buf, nowait = true, silent = true, desc = desc }) end
    for i, item in ipairs(M.menu) do map(item[1], function() M.go(i); item[3]() end, ui(item[2])) end
    map('j', function() M.go(M.item + vim.v.count1) end, ui('Next item'))
    map('k', function() M.go(M.item - vim.v.count1) end, ui('Previous item'))
    map('<Down>', function() M.go(M.item + 1) end)
    map('<Up>', function() M.go(M.item - 1) end)
    map('gg', function() M.go(1) end)
    map('G', function() M.go(#M.menu) end)
    map('<CR>', function() M.menu[M.item][3]() end, ui('Choose'))
  end
  local win = api.nvim_get_current_win()
  api.nvim_win_set_buf(win, M.buf)
  screen.bare(win)
  M.draw()
  M.animate()
  if first and M.options.greet and not quiet then
    local function greeting() ask('(the user has just opened the editor)', function() return M.state.saying end) end
    local function begin() if M.options.watch then M.look(greeting) else greeting() end end
    -- With both programs installed, the first question is which one to use.
    if M.options.provider == 'auto' and #chat.installed() > 1 and not chat.chosen() then vim.schedule(function() M.choose_ai(begin) end) else begin() end
  end
end

--- Her keymaps that work anywhere.
function M.keymaps()
  vim.keymap.set('n', '<leader>h', M.open, { desc = ui('Homepage') })
  vim.keymap.set({ 'n', 'x' }, '<leader>y', M.talk, { desc = ui('Ask her') })
  vim.keymap.set('n', '<leader>t', practice.open, { desc = ui('Practice with her') })
  vim.keymap.set('n', '<leader>Y', M.review, { desc = ui('See her last answer') })
end

function M.setup(options)
  M.options = vim.tbl_extend('force', { name = 'Yandevim', model = 'claude-opus-5-6', greet = true, animate = true, watch = true, provider = 'auto', send_code = true, arrows = true }, options or {})
  figure.animate = M.options.animate
  api.nvim_create_autocmd('ColorScheme', { callback = figure.colors })
  math.randomseed(vim.uv.hrtime() % 2 ^ 31)
  -- Neovim only accepts commands that start with a capital letter. Typing :course also works. Both languages always work.
  local function command(name, f, opts)
    api.nvim_create_user_command(name, f, opts)
    local short = name:lower()
    vim.keymap.set('ca', short, function() return vim.fn.getcmdtype() == ':' and vim.fn.getcmdline() == short and name or short end, { expr = true })
  end
  for _, name in ipairs { 'Course', 'Curso' } do command(name, function(o) practice.open_course(o.args) end, { nargs = '?', desc = 'Opens the Vim course' }) end
  for _, name in ipairs { 'Practice', 'Treino' } do command(name, function() practice.open() end, { desc = 'Opens the practice' }) end
  -- :Theme goth and :Tema gotica do the same. Commands have no accents, but typing them also works. With no name, they open the list, and :Yandevim opens the homepage.
  local bare = { ['á'] = 'a', ['â'] = 'a', ['ã'] = 'a', ['é'] = 'e', ['ê'] = 'e', ['í'] = 'i', ['ó'] = 'o', ['ô'] = 'o', ['õ'] = 'o', ['ú'] = 'u', ['ç'] = 'c' }
  local function plain(text) return (vim.fn.tolower(text):gsub('[\195][\128-\191]', bare)) end
  local function named(command_name, names, f, extra)
    local function options_of() local l = {} for id, n in pairs(names) do l[#l + 1] = id; if plain(ui(n)) ~= id then l[#l + 1] = plain(ui(n)) end end return vim.list_extend(l, extra or {}) end
    command(command_name, function(o)
      local wanted = plain(vim.trim(o.args))
      if wanted == '' then return f() end
      if vim.tbl_contains(extra or {}, wanted) then return f(wanted) end
      for id, n in pairs(names) do if wanted == id or wanted == plain(n) or wanted == plain(ui(n)) then return f(id) end end
      vim.notify(ui('There is no such option: ') .. o.args, vim.log.levels.WARN)
    end, { nargs = '?', desc = names == theme.NAMES and 'Changes the theme' or 'Opens the homepage or, with a name, changes who is there', complete = function(start) return vim.tbl_filter(function(v) return vim.startswith(v, start) end, options_of()) end })
  end
  for _, name in ipairs { 'Theme', 'Tema' } do named(name, theme.NAMES, M.choose_theme, { 'auto' }) end
  named('Yandevim', figure.NAMES, function(girl) if girl then M.choose_girl(girl) else M.open() end end)
  M.keymaps()
  local group = api.nvim_create_augroup('yandevim', {})
  -- With nobody looking, she stops.
  api.nvim_create_autocmd('FocusLost', { group = group, callback = function() focused = false; M.stop() end })
  api.nvim_create_autocmd('FocusGained', { group = group, callback = function()
    focused = true
    if M.panel or practice.tab or arrows.state or M.buf and api.nvim_buf_is_valid(M.buf) then M.animate() end
    if pending then local g = pending; pending = nil; notice(g[1], g[2]) end
  end })
  arrows.setup({
    options = M.options, on_homepage = on_homepage, speak = M.speak, draw = M.draw, animate = function() if focused then M.animate() end end,
    on_screen = function() return M.panel ~= nil or on_homepage() or practice.visible() end,
  })
  -- What the terminal knew is gone after a pause or in another terminal, and on leaving it gets its memory back
  api.nvim_create_autocmd({ 'VimResume', 'UIEnter' }, { group = group, callback = figure.colors })
  api.nvim_create_autocmd('VimLeavePre', { group = group, callback = figure.leave })
  local from_stdin = false
  api.nvim_create_autocmd('StdinReadPre', { group = group, callback = function() from_stdin = true end })
  api.nvim_create_autocmd({ 'VimResized', 'WinResized' }, { group = group, callback = function() M.draw() end })
  api.nvim_create_autocmd('VimEnter', { group = group, once = true, callback = function()
    local empty = vim.fn.argc() == 0 and not from_stdin and api.nvim_buf_get_name(0) == '' and api.nvim_buf_line_count(0) == 1 and api.nvim_get_current_line() == ''
    -- Measures before marking today, so she knows whether it is the first time.
    if empty then M.open() end
    mood.track()
    if M.options.watch then watch() end
  end })
end

return M
