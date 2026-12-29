--- Her drawing in motion: she blinks, breathes, talks, reacts and lets out hearts.
local art = require('yandevim.art')
local M = { outfit = '', STEP = 80, t = 0, animate = true, all_lines = art.lines, all_columns = art.columns }
local blink_at, shine_at, reaction, hearts = 2500, 5000, nil, {}

-- Just the face, for when space is short.
M.FACE = { lines = { 4, 17 }, columns = { 8, 37 } }
M.WHOLE = { lines = { 1, art.lines }, columns = { 1, art.columns } }
-- The face and the hand, with the chalk or the knife, for the lessons.
M.CLASSROOM = { lines = { 4, 17 }, columns = { 8, 47 } }
for _, r in ipairs { M.FACE, M.WHOLE, M.CLASSROOM } do r.width, r.height = r.columns[2] - r.columns[1] + 1, r.lines[2] - r.lines[1] + 1 end

--- Moves one frame forward.
function M.tick()
  M.t = M.t + M.STEP
  if M.t >= blink_at + 2 * M.STEP then blink_at = M.t + math.random(2200, 5500) end
  if M.t >= shine_at + 14 * M.STEP then shine_at = M.t + math.random(5000, 9000) end
  if reaction and M.t >= reaction.upto then reaction = nil end
  hearts = vim.tbl_filter(function(c) return M.t < c.upto end, hearts)
end

--- Changes the expression for a while. o = { jump, hearts = how many }.
function M.react(expression, ms, o)
  o = o or {}
  reaction = { expression = expression, upto = M.t + ms, since = M.t, jump = o.jump }
  if not M.animate then return end
  for i = 1, o.hearts or 0 do
    local delay = i * 110
    hearts[#hearts + 1] = { x = math.random(2, art.columns - 2), y = math.random(12, art.lines), from = M.t + delay, upto = M.t + delay + math.random(1300, 2100), phase = math.random() * 6 }
  end
end
function M.calm() reaction, hearts = nil, {} end
function M.reacting() return reaction and reaction.expression end

--- The name of the current frame. A reaction beats the mood.
local function frame(mood, speaking)
  local e = reaction and reaction.expression or mood
  if not M.animate then return M.outfit .. e .. '000' end
  local blink, mouth, low = M.t >= blink_at, speaking and M.t % (4 * M.STEP) < 2 * M.STEP, M.t % 2400 >= 1200
  if reaction and reaction.jump then
    local elapsed = M.t - reaction.since
    blink, mouth, low = e == 'happy', true, elapsed % 320 < 160 -- eyes closed and jumping
  end
  local function n(x) return x and '1' or '0' end
  return M.outfit .. e .. n(blink) .. n(mouth) .. n(low)
end

--- Replaces the character in a column, if it is empty or plain hair.
local function put(line, column)
  local c = 0
  for i, p in ipairs(line) do
    local n = vim.fn.strchars(p[1])
    if column <= c + n then
      local k = column - c - 1
      local char = vim.fn.strcharpart(p[1], k, 1)
      local empty, hair = not p[2], p[2] == 'Yande_hair' and char == '█'
      if not empty and not hair then return end
      table.remove(line, i)
      local parts = { { vim.fn.strcharpart(p[1], 0, k), p[2] }, { '♥', empty and 'YandeHeart' or 'YandeHeartOnHair' }, { vim.fn.strcharpart(p[1], k + 1), p[2] } }
      for j = 3, 1, -1 do if parts[j][1] ~= '' then table.insert(line, i, parts[j]) end end
      return
    end
    c = c + n
  end
end

--- The lines of the drawing right now, in pieces { text, style }.
function M.lines(mood, speaking, crop)
  crop = crop or M.WHOLE
  local gleam = math.floor((M.t - shine_at) / M.STEP)
  gleam = M.animate and gleam >= 0 and 5 + gleam or nil
  local figure, out = art[frame(mood, speaking)], {}
  for y = crop.lines[1], crop.lines[2] do
    local line, c = {}, 0
    for _, p in ipairs(figure[y] or { { (' '):rep(art.columns) } }) do
      local n = vim.fn.strchars(p[1])
      local a, b = math.max(crop.columns[1], c + 1), math.min(crop.columns[2], c + n)
      if a <= b then
        local style = p[2] and (y == gleam and p[2]:match('^blade') and 'YandeShine' or 'Yande_' .. p[2]:gsub(' ', '_')) or nil
        line[#line + 1] = { vim.fn.strcharpart(p[1], a - c - 1, b - a + 1), style }
      end
      c = c + n
    end
    for _, k in ipairs(hearts) do
      if M.t >= k.from then
        local age = (M.t - k.from) / 1000
        local cy, cx = math.floor(k.y - age * 9), math.floor(k.x + 2 * math.sin(age * 4 + k.phase))
        if cy == y and cx >= crop.columns[1] and cx <= crop.columns[2] then put(line, cx - crop.columns[1] + 1) end
      end
    end
    out[#out + 1] = line
  end
  return out
end

--- One highlight group for each color pair the drawing uses.
function M.colors()
  local hl = require('yandevim.theme').hl
  for _, lines in pairs(art) do
    if type(lines) == 'table' and lines[1] then
      for _, line in ipairs(lines) do for _, p in ipairs(line) do
        local a, b = (p[2] or ''):match('^(%w+) ?(%w*)$')
        if a then hl('Yande_' .. p[2]:gsub(' ', '_'), art.colors[a], art.colors[b]) end
      end end
    end
  end
  hl('YandeHeartOnHair', '#ffffff', art.colors.hair)
end

return M
