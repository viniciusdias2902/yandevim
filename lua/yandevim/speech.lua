--- What she says without the AI: with no login, no internet or before the answer arrives. The lines are in lang/.
local lang = require('yandevim.lang')
local M = {}

--- One of the lines of a kind, such as 'hit' or 'caught'.
function M.line(kind)
  local lines = lang.words(lang.speech).speech[kind]
  return lines[math.random(#lines)]
end

--- The first thing she says, by her mood `m` and the rival editors installed.
function M.greeting(m, rivals)
  if #rivals > 0 and (m.fresh or math.random() < 0.7) then return M.line('rival'):format(rivals[math.random(#rivals)].name) end
  if m.fresh then return M.line('fresh') end
  if m.away >= 2 then return M.line('away'):format(m.away) end
  return M.line(m.mood)
end

return M
