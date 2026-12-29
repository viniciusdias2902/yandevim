--- What you have done in the practice. What was done in the course, if it is installed, counts too: it is only read, never changed.
local ui = require('yandevim.lang').ui
local M = { path = vim.fs.joinpath(vim.fn.stdpath('data'), 'practice.json') }
M.legacy = vim.fs.joinpath(vim.fn.stdpath('data'), 'pratica.json') -- where older versions kept it. Only read.
M.course = vim.fs.joinpath(vim.fs.dirname(vim.fn.stdpath('data')), 'curso-vim', 'nvim', 'progresso.json')

M.TOTAL = 100 -- exercises in the course

local lower, higher = function(a, b) return a < b end, function(a, b) return a > b end
local better = { done = lower, best = lower, best60 = higher } -- keys per exercise, ms in ten rounds, rounds in 60 s

function M.read()
  local out = { done = {}, best = {}, best60 = {} }
  for _, p in ipairs { M.course, M.legacy, M.path } do
    local ok, d = pcall(function() return vim.json.decode(table.concat(vim.fn.readfile(p), '\n')) end)
    for kind, list in pairs(out) do
      for id, v in pairs(ok and type(d) == 'table' and type(d[kind]) == 'table' and d[kind] or {}) do
        if type(v) == 'number' and (not list[id] or better[kind](v, list[id])) then list[id] = v end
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
  local ok = pcall(function()
    vim.fn.mkdir(vim.fs.dirname(M.path), 'p')
    local fresh = M.path .. '.' .. vim.fn.getpid()
    vim.fn.writefile({ vim.json.encode(d) }, fresh)
    assert(vim.uv.fs_rename(fresh, M.path))
  end)
  if not ok then vim.notify(ui('Could not save your progress to ') .. M.path, vim.log.levels.WARN) end
end

--- Copies the course progress here, so it is no longer needed.
function M.import() save(M.read()) end

--- Stores the best value and returns the previous one. Reads again first, because another window may be open.
function M.store(kind, id, value)
  local d = M.read()
  local before = d[kind][id]
  if before and not better[kind](value, before) then return before end
  d[kind][id] = value
  save(d)
  return before
end

return M
