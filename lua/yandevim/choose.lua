--- What can be picked inside the editor: the AI, who appears, the theme and the languages. It is kept by settings.lua.
local chat, figure, homepage = require('yandevim.chat'), require('yandevim.figure'), require('yandevim.homepage')
local lang, options, panel = require('yandevim.lang'), require('yandevim.options'), require('yandevim.panel')
local practice, session = require('yandevim.practice'), require('yandevim.session')
local settings, theme = require('yandevim.settings'), require('yandevim.theme')
local ui = lang.ui
local M = {}

local function warn(text) vim.notify(text, vim.log.levels.WARN) end

--- A list that marks the one in use.
local function select(prompt, list, current, label, done, extra)
  local o = { prompt = prompt, format_item = function(v) return label(v) .. (v == current and ui('  (in use)') or '') end }
  vim.ui.select(list, vim.tbl_extend('force', o, extra or {}), done)
end

--- A list that already shows each item while the cursor passes over it. Without a choice, everything goes back.
local function preview(prompt, list, current, label, show, done)
  -- The one in use comes first, so opening the list changes nothing
  list = vim.list_extend({ current }, vim.tbl_filter(function(v) return v ~= current end, list))
  select(prompt, list, current, label, function(v)
    show(v or current)
    if v then done(v) end
  end, { snacks = { on_change = function(_, item) if item then show(item.item) end end } })
end

--- Warns when the field is fixed in lua/config/yande.lua, because then a choice here changes nothing.
local function is_fixed(field, names)
  if not settings.fixed(field, names) then return false end
  warn(ui('In lua/config/yande.lua, this is fixed: ') .. field .. ui(". Change it to 'auto' to use your choice."))
  return true
end

-- ── The AI ──────────────────────────────────────────────────────────────────

--- Chooses who speaks for her: Claude Code, Codex or the API. Calls after() at the end, with or without a choice.
function M.ai(after)
  local list = vim.list_extend(chat.installed(), { 'api' })
  select(ui('Who speaks for ') .. options.name .. '?', list, chat.provider(options), function(v) return chat.NAMES[v] end, function(v)
    if v then
      chat.choose(v)
      if session.state then session.state.briefed = nil end
      is_fixed('provider', chat.NAMES)
    end
    if after then after() end
  end)
end

-- ── The girl and the theme ──────────────────────────────────────────────────

local function show_theme(choice)
  theme.use(theme.resolve(choice))
  session.draw()
end

local function show_girl(girl)
  figure.use(girl)
  if theme.choice() == 'auto' and theme.current ~= girl then theme.use(girl) end
  session.draw()
end

--- Chooses the theme. 'auto' is the one of the girl on screen, and any other one goes with any girl.
function M.theme(name)
  if is_fixed('theme', theme.NAMES) then return end
  local function done(v) settings.save({ theme = v }) end
  if name then show_theme(name); return done(name) end
  preview(ui('Theme'), vim.list_extend({ 'auto' }, theme.ORDER), theme.choice(), function(v)
    return v == 'auto' and ui('Her own') .. ' (' .. ui(theme.NAMES[figure.girl()]) .. ')' or ui(theme.NAMES[v])
  end, show_theme, done)
end

--- Chooses who appears and then the theme.
function M.girl(name)
  if is_fixed('girl', figure.NAMES) then return M.theme() end
  local function done(v) settings.save({ girl = v }) end
  if name then show_girl(name); return done(name) end
  preview(ui('Which Yandevim'), figure.GIRLS, figure.girl(), function(v) return ui(figure.NAMES[v]) end, show_girl, function(v)
    done(v)
    vim.schedule(M.theme)
  end)
end

-- ── The languages ───────────────────────────────────────────────────────────

--- Saves the languages and redoes what is on screen. In another language, the conversation starts over.
local function use_languages(editor, speech)
  local spoke = lang.speech
  settings.save({ language = editor, speech = speech })
  lang.load()
  package.loaded['config.keymaps'] = nil -- the descriptions of the keymaps are in the language too
  require('config.keymaps')
  if lang.speech ~= spoke then
    practice.close()
    chat.restart()
    panel.close()
    session.restart()
  end
  homepage.reopen()
end

--- Chooses the language of the editor and the one she speaks. They can be different.
function M.language()
  if settings.fixed('language', lang.NAMES) or settings.fixed('speech', lang.NAMES) then
    return warn(ui("In lua/config/yande.lua, the language is fixed. Change it to 'auto' to use your choice."))
  end
  local function pick(prompt, current, done)
    select(prompt, lang.ORDER, current, function(l) return lang.NAMES[l] end, function(l) if l then vim.schedule(function() done(l) end) end end)
  end
  pick(ui('Language of the editor'), lang.editor, function(editor)
    pick(ui('Language she speaks'), lang.speech, function(speech) use_languages(editor, speech) end)
  end)
end

return M
