--- Her in the practice: how she takes each answer, and her window.
--- In class she holds a pointer. Each mistake takes some of her patience and, on the fourth in a row, she swaps the pointer for the knife.
local figure, lang, options = require('yandevim.figure'), require('yandevim.lang'), require('yandevim.options')
local screen, session, speech = require('yandevim.screen'), require('yandevim.session'), require('yandevim.speech')
local S = require('yandevim.practice.state')
local her, api = lang.her, vim.api
local M = {}

local IMPATIENT, KNIFE = 2, 4

--- Says one of the lines of a kind. Some of them have a number in the middle.
function M.say(kind, number)
  local line = speech.line(kind)
  session.speak(number and line:format(number) or line)
end

function M.mood()
  if not S.course then return session.mood('happy') end
  return S.mistakes >= KNIFE and 'furious' or S.mistakes >= IMPATIENT and 'suspicious' or 'happy'
end

--- Counts a mistake. Only in the course: in the practice she just watches.
function M.mistake()
  if not S.course then return end
  S.mistakes = S.mistakes + 1
  if S.mistakes == IMPATIENT then M.say('impatient') elseif S.mistakes == KNIFE then M.say('knife') end
end

--- A party. The better the solution and the longer the streak, the more hearts.
function M.celebrate(round, quick)
  local n, par = #round.typed, round.par
  local great = n <= par
  S.streak = S.streak + 1
  S.mistakes = n <= par * 1.5 + 1 and 0 or math.max(0, S.mistakes - 1)
  local hearts = math.min(18, (quick and 3 or 7) + S.streak + (great and 4 or 0))
  figure.react(great and 'thrilled' or 'happy', quick and 1300 or 3200, { jump = true, hearts = hearts })
  if quick then M.say('hit_quick')
  elseif n < par then M.say('hit_better', par - n)
  elseif great then M.say('hit_even')
  else M.say('hit') end
end

-- ── Her window ──────────────────────────────────────────────────────────────

local function name_line(indent)
  local streak = S.streak > 1 and { her('  ♥ %d in a row'):format(S.streak), 'YandeHeart' } or nil
  return { { indent .. options.name, 'YandeName' }, streak }
end

--- The end of the list, with up to n items.
local function last(list, n) return #list > n and vim.list_slice(list, #list - n + 1) or list end

--- Her on the left and what she says on the right.
local function beside(width, height)
  local size = figure.size('whole', height)
  -- With the explorer open there is less room: just the face.
  if width < size.width + 30 then size = figure.fit('face', width - 26, height, 8) or figure.size('face', 8) end
  local saying = last(vim.list_extend({ name_line('') }, session.talk_lines(width - size.width - 3)), height)
  local drawing, lines = figure.lines(M.mood(), session.speaking(), size), {}
  for i = 1, math.max(#saying, #drawing) do
    local line = vim.list_extend({ { ' ' } }, drawing[i] or { { (' '):rep(size.width) } })
    line[#line + 1] = { ' ' }
    lines[i] = vim.list_extend(line, saying[i] or {})
  end
  return lines
end

--- Her above and what she says below. Also returns how many empty lines come first.
local function above(width, height)
  local text = #screen.wrap(session.state.saying, width - 4) -- all of it, so she does not move while the text appears
  local room = height - 5 - math.min(text, 40)
  local size = figure.fit('whole', width - 2, room, 18) or figure.fit('face', width - 2, math.max(8, room), 1)
  local lines, indent = {}, (' '):rep(math.max(0, math.floor((width - size.width) / 2)))
  for _, l in ipairs(figure.lines(M.mood(), session.speaking(), size)) do lines[#lines + 1] = vim.list_extend({ { indent } }, l) end
  vim.list_extend(lines, { {}, name_line('  ') })
  for _, l in ipairs(last(session.talk_lines(width - 4), height - #lines)) do lines[#lines + 1] = vim.list_extend({ { '  ' } }, l) end
  local spare = height - size.height - 2 - text
  return lines, math.max(0, math.min(math.floor(spare / 2), 4))
end

function M.draw()
  local layout = S.mode == 'lesson' and beside or above
  figure.outfit = S.course and 'teacher_' or ''
  local lines, top = layout(api.nvim_win_get_width(S.win.her), api.nvim_win_get_height(S.win.her))
  figure.outfit = ''
  screen.write(S.buf.her, lines, top)
end

return M
