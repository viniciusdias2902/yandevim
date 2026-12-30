--- One exercise being played: sets up the text, counts keys and knows when it is over. Came from the Vim course.
local api = vim.api
local ns = api.nvim_create_namespace('yandevim.round')
local filetypes = { js = 'javascript', txt = 'text' }
local LONG = 12

local R = {}
R.__index = R
local M = {}

--- How many keys there are in "ciwfoo<Esc>".
function M.count(keys) return vim.fn.strchars((keys:gsub('<C%-.>', '.'):gsub('<%a+>', '.'))) end

--- Position { line, column } of "needle" or "needle#2", the second occurrence.
local function locate(text, needle)
  if not needle then return { 1, 0 } end
  local word, n = needle:match('^(.*)#(%d+)$')
  word = word or needle
  local at = 0
  for _ = 1, tonumber(n or 1) do at = assert(text:find(word, at + 1, true), 'not found: ' .. needle) end
  local before = text:sub(1, at - 1)
  local _, lines = before:gsub('\n', '')
  return { lines + 1, #before:match('[^\n]*$') }
end

local function idle() return api.nvim_get_mode().mode == 'n' end

--- `window` returns the exercise window: in a project it can be closed and reopened. `files` are the project files.
function M.new(window, ex, on_finish, files)
  local r = setmetatable({ window = window, ex = ex, on_finish = on_finish, typed = {}, goals = {}, step = 0, par = ex.par or M.count(ex.sol or '') }, R)
  local win = window()
  if ex.project then
    r.project = require('yandevim.practice.project').open(ex.project, files, window)
    -- The exercises of the project game have no list of their own: the task is to reach the file between backticks.
    r.tasks = ex.id:match('^projeto%-') and { function(p) return p.current() == ex.tasks[1]:match('`(.-)`') end } or require('yandevim.practice.tasks')(ex.id) or {}
    api.nvim_win_call(win, function()
      vim.cmd.edit(vim.fn.fnameescape(ex.open))
      api.nvim_win_set_cursor(0, locate(r.project.text(ex.open), ex.start))
      vim.cmd('clearjumps')
    end)
    vim.cmd.nohlsearch()
    return r
  end
  local buf = api.nvim_create_buf(false, true)
  r.buf = buf
  -- acwrite: Vim accepts :w and nothing goes to disk.
  vim.bo[buf].buftype, vim.bo[buf].swapfile = 'acwrite', false
  api.nvim_buf_set_name(buf, ('training-%d.%s'):format(buf, ex.lang or 'txt'))
  vim.bo[buf].undolevels = -1
  api.nvim_buf_set_lines(buf, 0, -1, false, vim.split(ex.text, '\n', { plain = true }))
  vim.bo[buf].undolevels = vim.go.undolevels
  api.nvim_create_autocmd('BufWriteCmd', { buffer = buf, callback = function() vim.bo[buf].modified = false end })
  vim.b[buf].completion = false -- suggestions would get in the way of the answer
  api.nvim_win_set_buf(win, buf)
  vim.bo[buf].filetype = filetypes[ex.lang or 'txt'] or ex.lang
  vim.bo[buf].shiftwidth, vim.bo[buf].tabstop, vim.bo[buf].smartindent = 2, 2, false
  vim.bo[buf].formatoptions = vim.bo[buf].formatoptions:gsub('[ro]', '')
  vim.bo[buf].modified = false
  if ex.targets then vim.bo[buf].modifiable = false end
  r.goals = vim.tbl_map(function(t) return locate(ex.text, t) end, ex.targets or {})
  api.nvim_win_set_cursor(win, locate(ex.text, ex.start))
  api.nvim_win_call(win, function() vim.cmd('clearjumps') end)
  vim.cmd.nohlsearch()
  r:paint()
  return r
end

function R:text() return table.concat(api.nvim_buf_get_lines(self.buf, 0, -1, false), '\n') end

function R:check()
  local win = self.window()
  if self.done or not (win and api.nvim_win_is_valid(win)) then return end
  if self.project then
    while self.tasks[self.step + 1] and self.tasks[self.step + 1](self.project) do self.step = self.step + 1 end
    if #self.tasks > 0 and self.step >= #self.tasks and idle() then self:finish() end
    return
  end
  if not api.nvim_buf_is_valid(self.buf) or api.nvim_win_get_buf(win) ~= self.buf then return end
  if self.ex.targets then
    local now, goal = api.nvim_win_get_cursor(win), self.goals[self.step + 1]
    if idle() and now[1] == goal[1] and now[2] == goal[2] then self.step = self.step + 1 end
    if self.step >= #self.goals then return self:finish() end
  else
    self.correct = self:text() == self.ex.target
    if self.correct and idle() then return self:finish() end
  end
  self:paint()
end

function R:finish()
  self.done = true
  self:paint()
  self.on_finish()
end

function R:close()
  if self.project then self.project.close() else pcall(api.nvim_buf_delete, self.buf, { force = true }) end
end

--- Marks in the text what is missing and keeps in `goal_lines` the lines of the result for the panel.
function R:paint()
  if self.project then return end
  local ex, buf = self.ex, self.buf
  if not api.nvim_buf_is_valid(buf) then return end
  api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  if ex.targets then
    local m = self.goals[self.step + 1]
    if m then
      local n = #vim.fn.strpart(api.nvim_buf_get_lines(buf, m[1] - 1, m[1], false)[1], m[2], 1, true)
      api.nvim_buf_set_extmark(buf, ns, m[1] - 1, m[2], { end_col = m[2] + math.max(1, n), hl_group = 'YandeThreat', priority = 200 })
    end
    return
  end
  local goal = vim.split(ex.target, '\n', { plain = true })
  local fresh_lines, long, any = {}, #goal > LONG, false
  for _, h in ipairs(vim.text.diff(self:text() .. '\n', ex.target .. '\n', { result_type = 'indices' })) do
    for i = h[1], h[1] + h[2] - 1 do api.nvim_buf_set_extmark(buf, ns, i - 1, 0, { line_hl_group = 'YandeWrong', priority = 5 }) end
    for i = h[3], h[3] + h[4] - 1 do fresh_lines[i], any = true, true end
  end
  -- In a long text where all that is left is deleting, the result would have nothing to show.
  if self.show == nil then self.show = not ex.hideGoal and (not long or any) end
  self.goal_lines = nil
  if not self.show then return end
  self.goal_lines = {}
  for i, line in ipairs(goal) do
    if not long or fresh_lines[i - 1] or fresh_lines[i] or fresh_lines[i + 1] then self.goal_lines[#self.goal_lines + 1] = { n = i, text = line, new = fresh_lines[i] }
    elseif self.goal_lines[#self.goal_lines] ~= 'cut' then self.goal_lines[#self.goal_lines + 1] = 'cut' end
  end
end

return M
