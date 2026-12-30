--- What you have done in the practice. What was done in the course, if it is installed, counts too: it is only read, never changed.
local ui, store = require('yandevim.lang').ui, require('yandevim.store')
local M = { path = vim.fs.joinpath(vim.fn.stdpath('data'), 'practice.json') }
M.legacy = vim.fs.joinpath(vim.fn.stdpath('data'), 'pratica.json') -- where older versions kept it. Only read.
M.course = vim.fs.joinpath(vim.fs.dirname(vim.fn.stdpath('data')), 'curso-vim', 'nvim', 'progresso.json')

M.TOTAL = 100 -- exercises in the course

local lower, higher = function(a, b) return a < b end, function(a, b) return a > b end
local BETTER = { done = lower, best = lower, best60 = higher } -- keys per exercise, ms in ten rounds, rounds in 60 s
--- Is `value` better than `other`?
function M.better(kind, value, other) return BETTER[kind](value, other) end

function M.read()
  local out = { done = {}, best = {}, best60 = {} }
  for _, p in ipairs { M.course, M.legacy, M.path } do
    local d = store.read(p)
    for kind, list in pairs(out) do
      for id, v in pairs(type(d[kind]) == 'table' and d[kind] or {}) do
        if type(v) == 'number' and (not list[id] or M.better(kind, v, list[id])) then list[id] = v end
      end
    end
  end
  return out
end

--- How many course exercises are done. Golf and the games use other names.
function M.course_count()
  local n = 0
  for id in pairs(M.read().done) do if id:match('^%d%-%d%-%d$') then n = n + 1 end end
  return n
end

local function save(d)
  if not store.write(M.path, d) then vim.notify(ui('Could not save your progress to ') .. M.path, vim.log.levels.WARN) end
end

--- Copies the course progress here, so it is no longer needed.
function M.import() save(M.read()) end

--- Stores the best value and returns the previous one. Reads again first, because another window may be open.
function M.store(kind, id, value)
  local d = M.read()
  local before = d[kind][id]
  if before and not M.better(kind, value, before) then return before end
  d[kind][id] = value
  save(d)
  return before
end

return M
