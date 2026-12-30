--- How much Yandevim likes you. It depends on the days and minutes of use and on the other editors installed.
--- It lives in a file on this machine: minutes per day, with no file or project names.
local M = { path = vim.fs.joinpath(vim.fn.stdpath('data'), 'mood.json') }
M.legacy = vim.fs.joinpath(vim.fn.stdpath('data'), 'yande.json') -- where older versions kept it. Only read.
local DAY = 86400

local function day(t) return os.date('%Y-%m-%d', t) end
--- The day n days ago. Counted from noon, because of daylight saving time.
local function days_ago(n, today)
  local d = os.date('*t', today)
  return day(os.time({ year = d.year, month = d.month, day = d.day, hour = 12 }) - n * DAY)
end

function M.read()
  local days = {}
  for _, p in ipairs { M.legacy, M.path } do
    local ok, d = pcall(function() return vim.json.decode(table.concat(vim.fn.readfile(p), '\n')) end)
    local list = ok and type(d) == 'table' and (d.days or d.dias)
    for k, v in pairs(type(list) == 'table' and list or {}) do
      if type(k) == 'string' and type(v) == 'number' then days[k] = math.max(v, days[k] or 0) end
    end
  end
  return days
end

--- Adds minutes to today. Reads again first, because another window may be open.
function M.add(minutes)
  local days, today = M.read(), day(os.time())
  days[today] = (days[today] or 0) + minutes
  return pcall(function()
    vim.fn.mkdir(vim.fs.dirname(M.path), 'p')
    local fresh = M.path .. '.' .. vim.fn.getpid()
    vim.fn.writefile({ vim.json.encode({ days = days }) }, fresh)
    assert(vim.uv.fs_rename(fresh, M.path))
  end)
end

--- { points = 0..100, mood, streak, today, week, away }. `away` is the days without showing up before today.
--- `course` is how much of the course is done, from 0 to 1. Finishing it is worth a bonus that is never lost.
function M.measure(days, rivals, now, course)
  now = now or os.time()
  local r = { today = days[day(now)] or 0, week = 0, streak = 1, away = 0, fresh = next(days) == nil, course = math.floor(100 * (course or 0) + 0.5) }
  for i = 0, 6 do r.week = r.week + (days[days_ago(i, now)] or 0) end
  while days[days_ago(r.streak, now)] do r.streak = r.streak + 1 end
  if r.streak == 1 then
    local last
    for k in pairs(days) do if k < day(now) and (not last or k > last) then last = k end end
    if last then
      local n = 1
      while days_ago(n, now) > last do n = n + 1 end
      r.away = n - 1
    end
  end
  local p = 45 + 6 * math.min(r.streak - 1, 6) + math.floor(math.min(r.week, 300) / 10) - 6 * math.min(r.away, 5) - (rivals > 0 and 20 or 0)
    + math.floor(15 * (course or 0)) + ((course or 0) >= 1 and 30 or 0)
  r.points = math.max(0, math.min(100, p))
  r.mood = r.points >= 65 and 'happy' or r.points >= 40 and 'suspicious' or 'furious'
  return r
end

--- Counts a minute when some key was pressed in it and saves every five.
function M.track()
  local active, unsaved = false, 0
  local function save() if unsaved > 0 and M.add(unsaved) then unsaved = 0 end end
  vim.on_key(function() active = true end)
  M.add(0) -- opening it already counts as a day of use
  vim.uv.new_timer():start(60000, 60000, vim.schedule_wrap(function()
    if active then active, unsaved = false, unsaved + 1 end
    if unsaved >= 5 then save() end
  end))
  vim.api.nvim_create_autocmd('VimLeavePre', { callback = save })
end

return M
