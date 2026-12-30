--- The lessons, exercises and games, in her language, and how their numbers are written.
local lang, round = require('yandevim.lang'), require('yandevim.practice.round')
local her = lang.her
local M = {}

local data = {}
--- { lessons, days, golf, games, projects, cheat }, made by tools/course.lua.
function M.get()
  local l = lang.speech
  if not data[l] then
    local path = vim.api.nvim_get_runtime_file('data/course.' .. l .. '.json', false)[1]
    data[l] = vim.json.decode(table.concat(vim.fn.readfile(path), '\n'))
  end
  return data[l]
end

--- How many keys the reference uses.
function M.par(ex) return ex.par or round.count(ex.sol) end

--- How many exercises of the list are done and which is the first one missing.
function M.progress(list, done)
  local n, missing = 0, nil
  for i, ex in ipairs(list) do if done[ex.id] then n = n + 1 else missing = missing or i end end
  return n, missing
end

function M.plural(n, one, many) return ('%d %s'):format(n, n == 1 and one or many) end
function M.keys(n) return M.plural(n, her('key'), her('keys')) end
function M.rounds(n) return M.plural(n, her('round'), her('rounds')) end
function M.seconds(ms) return (('%.1f'):format(ms / 1000):gsub('%.', lang.speech == 'pt' and ',' or '.')) .. ' s' end

return M
