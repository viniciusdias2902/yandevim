--- Her drawing in motion: she breathes, blinks, talks, reacts and lets out hearts. picture.lua turns each picture into characters.
local picture = require('yandevim.picture')
local M = { GIRLS = { 'redhead', 'neighbor', 'goth' }, NAMES = { redhead = 'Redhead', neighbor = 'Neighbor', goth = 'Goth' } }
M.outfit, M.STEP, M.t, M.animate = '', 83, 0, true
local reaction, hearts, chosen = nil, {}, nil

-- ── Which Yande ─────────────────────────────────────────────────────────────

--- The girl fixed in lua/config/yande.lua or the one picked on the homepage.
function M.girl()
  if not chosen then
    local fixed, saved = require('config.yande').girl, require('yandevim.settings').read().girl
    chosen = M.NAMES[fixed] and fixed or M.NAMES[saved] and saved or M.GIRLS[1]
  end
  return chosen
end
function M.use(girl) chosen = M.NAMES[girl] and girl or nil end

-- ── Sizes ───────────────────────────────────────────────────────────────────

-- What part of the picture shows, from 0 to 1: x, y, width and height.
local AREAS = { whole = { 0, 0, 1, 1 }, face = { 0.13, 0.05, 0.74, 0.74 } }

--- How many times a cell is taller than it is wide. It depends on the font and on the line height, so the terminal is asked.
function M.ratio()
  local ok, s = pcall(function() return Snacks.image.terminal.size() end)
  local r = ok and s.cell_width > 0 and s.cell_height / s.cell_width or 2
  return r == r and r > 1.2 and r < 4 and r or 2
end

--- A size with this height and her real proportions: { width, height, area }.
function M.size(area, height) return { width = math.floor(height * M.ratio() + 0.5), height = height, area = AREAS[area] } end

--- The biggest size that fits, or nil if not even `least` lines do.
function M.fit(area, width, height, least)
  local h = math.min(height, math.floor(width / M.ratio()))
  return h >= least and M.size(area, h) or nil
end

--- Octants need a terminal that draws them by itself, because few fonts have them.
function M.octants()
  local choice = require('config.yande').blocks
  if choice == 'octants' or choice == 'quadrants' then return choice == 'octants' end
  local env = vim.env
  if env.TMUX or env.ZELLIJ then return false end
  local term = (env.TERM or '') .. ' ' .. (env.TERM_PROGRAM or '')
  return env.KITTY_WINDOW_ID ~= nil or term:find('ghostty') ~= nil or term:find('kitty') ~= nil or term:find('^foot') ~= nil
end

-- ── Time ────────────────────────────────────────────────────────────────────

--- Moves one frame forward.
function M.tick()
  M.t = M.t + M.STEP
  if reaction and M.t >= reaction.upto then reaction = nil end
  hearts = vim.tbl_filter(function(c) return M.t < c.upto end, hearts)
end

--- Changes the expression for a while. o = { jump, hearts = how many }.
function M.react(expression, ms, o)
  o = o or {}
  reaction = { expression = expression, upto = M.t + ms, since = M.t, jump = o.jump }
  if not M.animate then return end
  for i = 1, o.hearts or 0 do
    local from = M.t + i * 110
    hearts[#hearts + 1] = { x = math.random(), y = 0.5 + math.random() / 2, from = from, upto = from + math.random(1300, 2100), phase = math.random() * 6 }
  end
end
function M.calm() reaction, hearts = nil, {} end
function M.reacting() return reaction and reaction.expression end

local SCENES = { happy = 'calm', suspicious = 'impatient', furious = 'knife', thrilled = 'laughing' }
local LESSON = { happy = 'teacher', suspicious = 'teacher_impatient', furious = 'teacher_knife', thrilled = 'teacher_laughing' }
local LOOP = 94 -- pictures in a loop

--- What she is doing now and which picture of it. A reaction beats the mood.
function M.scene(mood)
  local e = reaction and reaction.expression or mood
  -- Getting it right is always worth a laugh
  if reaction and reaction.jump and e == 'happy' then e = 'thrilled' end
  local f = M.animate and math.floor(M.t / M.STEP) or 0
  local scene = (M.outfit == '' and SCENES or LESSON)[e]
  -- When everything is fine, once in a while she comes closer to have a look
  if scene == 'calm' and M.animate and not reaction and math.floor(f / LOOP) % 4 == 2 then scene = 'close' end
  return scene, f % LOOP
end

-- ── Drawing ─────────────────────────────────────────────────────────────────

-- Each color of a girl has a highlight group for the text and one for the background, and a piece uses both.
-- They are all made at once: a new group makes Neovim redraw everything, so it cannot happen in the middle of the animation.
local ready, styles = {}, {}
local function style(girl, a, b)
  if not ready[girl] then
    local hl = require('yandevim.theme').hl
    for i, color in ipairs(picture.palette(girl)) do
      hl(('Yande_%s_f%d'):format(girl, i), color)
      hl(('Yande_%s_b%d'):format(girl, i), nil, color)
    end
    hl('YandeHeartOnHer', '#ffffff')
    ready[girl] = true
  end
  local key = girl .. (a or '') .. '_' .. (b or '')
  local s = styles[key]
  if not s then
    s = {}
    if b then s[1] = ('Yande_%s_b%d'):format(girl, b) end
    if a then s[#s + 1] = a == 'heart' and 'YandeHeartOnHer' or ('Yande_%s_f%d'):format(girl, a) end
    s.key = key
    styles[key] = s
  end
  return s
end
function M.colors() ready = {} end

--- Puts a heart in a column. The colors around it stay.
local function put(line, column, girl)
  local c = 0
  for i, p in ipairs(line) do
    local n = vim.fn.strchars(p[1])
    if column <= c + n then
      local k = column - c - 1
      table.remove(line, i)
      local parts = { { vim.fn.strcharpart(p[1], 0, k), p[2], p[3] }, { '♥', p.back and style(girl, 'heart', p.back) or 'YandeHeart', p.back }, { vim.fn.strcharpart(p[1], k + 1), p[2] } }
      for j = 3, 1, -1 do
        parts[j].back = p.back
        if parts[j][1] ~= '' then table.insert(line, i, parts[j]) end
      end
      return
    end
    c = c + n
  end
end

--- The lines of the drawing right now, in pieces { text, style }.
function M.lines(mood, speaking, size)
  local girl, area = M.girl(), size.area
  local scene, f = M.scene(mood)
  local jumping = M.animate and reaction and reaction.jump
  local cells = picture.cells(girl, scene, f, size.width, size.height, {
    area = area, octants = M.octants(),
    talking = M.animate and speaking and M.t % (4 * M.STEP) < 2 * M.STEP,
    drop = jumping and 0.07 * (1 - math.abs(math.sin((M.t - reaction.since) / 1000 * 7))) or 0,
  })
  for _, line in ipairs(cells) do
    for i, p in ipairs(line) do line[i] = { p[1], (p[2] or p[3]) and style(girl, p[2], p[3]) or nil, back = p[3] or p[2] } end
  end
  for _, k in ipairs(hearts) do
    if M.t >= k.from then
      local age = (M.t - k.from) / 1000
      local x, y = k.x + 0.04 * math.sin(age * 4 + k.phase), k.y - age * 0.4
      -- Never over the face
      local face = scene ~= 'close' and math.abs(area[1] + x * area[3] - 0.5) < 0.17 and math.abs(area[2] + y * area[4] - 0.43) < 0.2
      local row, column = math.floor(y * size.height) + 1, math.floor(x * size.width) + 1
      if not face and row >= 1 and row <= size.height and column >= 1 and column <= size.width then put(cells[row], column, girl) end
    end
  end
  return cells
end

return M
