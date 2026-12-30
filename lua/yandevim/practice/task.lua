--- The panel over the exercise: what to do, the goal and, at the end, how it went.
local lang, screen, session = require('yandevim.lang'), require('yandevim.screen'), require('yandevim.session')
local solution, S = require('yandevim.practice.solution'), require('yandevim.practice.state')
local her, api = lang.her, vim.api
local M = {}

local LEAST = 5 -- lines that always stay for the exercise
local MOST = 40 -- commands of a solution that show

--- Redraws the panel.
function M.refresh()
  if not S.round() or not S.has('panel') then return end
  local win = S.win.panel
  local width = api.nvim_win_get_width(win) - 3
  local lines = S.game:panel(width)
  -- With no room for her on the side, what she says goes in the panel.
  if not S.has('her') then lines[#lines + 1] = {}; vim.list_extend(lines, screen.paragraph(session.state.saying, width)) end
  screen.write(S.buf.panel, vim.tbl_map(function(l) return vim.list_extend({ { ' ' } }, l) end, lines))
  local column = api.nvim_win_get_height(win) + api.nvim_win_get_height(S.win.main)
  local height = math.max(1, math.min(#lines, column - LEAST))
  if api.nvim_win_get_height(win) ~= height then api.nvim_win_set_height(win, height) end
end

-- ── Pieces of the panel ─────────────────────────────────────────────────────

--- The keys that work now: { key, what it does }...
function M.key_row(lines, list)
  local space = S.has('panel') and api.nvim_win_get_width(S.win.panel) < 78 and '  ' or '   '
  local line = {}
  for i, k in ipairs(list) do
    if i > 1 then line[#line + 1] = { space } end
    vim.list_extend(line, { { k[1], 'YandeKey' }, { ' ' .. k[2], 'YandeDim' } })
  end
  vim.list_extend(lines, { {}, line })
end

--- The text as it has to end up.
function M.goal(lines, round)
  if not round.goal_lines then return end
  vim.list_extend(lines, { {}, { { her('Make it look like this:'), 'YandeDim' } } })
  for _, g in ipairs(round.goal_lines) do
    if g == 'cut' then lines[#lines + 1] = { { '   ⋮', 'YandeDim' } }
    else lines[#lines + 1] = { { ('%3d '):format(g.n), 'YandeDim' }, { g.text == '' and ' ' or g.text, g.new and 'YandeRight' or 'YandeText' } } end
  end
end

local function commands(list, style)
  local out = {}
  for i, p in ipairs(list) do
    if i > MOST then out[#out + 1] = { '…', 'YandeDim' } break end
    local keys = vim.tbl_map(function(k) return k == '<Space>' and #p.keys > 1 and ' ' or k end, p.keys)
    out[#out + 1] = { table.concat(keys), p.only and style or 'YandeCode' }
    if p.times > 1 then out[#out + 1] = { '×' .. p.times, 'YandeDim', glued = true } end
  end
  return out
end

--- The two solutions side by side: green for the one with fewer keys, red for the other.
function M.compare(lines, round, width)
  local c = solution.compare(round.typed, solution.tokens(round.ex.sol))
  local surplus = 0
  for _, change in ipairs(c.changes) do surplus = surplus + change.saved end
  local yours, reference = 'YandeCode', 'YandeCode'
  if surplus > 0 then yours, reference = 'YandeWrong', 'YandeRight' elseif surplus < 0 then yours, reference = 'YandeRight', 'YandeWrong' end
  lines[#lines + 1] = {}
  vim.list_extend(lines, screen.flow(her('Your solution  '), commands(c.mine, yours), width))
  if not c.same then vim.list_extend(lines, screen.flow(her('Reference      '), commands(c.ref, reference), width)) end
end

return M
