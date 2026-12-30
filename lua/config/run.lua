-- Runs the open file in a terminal below, from the project folder.
local ui = require('yandevim.lang').ui
local M = {}

--- The Python of the project: the closest virtual environment, the active one, uv or the system one.
function M.python(file)
  for _, name in ipairs { '.venv', 'venv' } do
    local root = vim.fs.root(file, name)
    local py = root and vim.fs.joinpath(root, name, 'bin', 'python')
    if py and vim.fn.executable(py) == 1 then return { py } end
  end
  local active = vim.env.VIRTUAL_ENV and vim.env.VIRTUAL_ENV .. '/bin/python'
  if active and vim.fn.executable(active) == 1 then return { active } end
  if vim.fn.executable('uv') == 1 and vim.fs.root(file, 'pyproject.toml') then return { 'uv', 'run', 'python' } end
  return { 'python3' }
end

local RUNNERS = {
  python = M.python,
  javascript = function() return { 'node' } end,
  typescript = function() return { 'node' } end,
  sh = function() return { 'sh' } end,
  bash = function() return { 'bash' } end,
  zsh = function() return { 'zsh' } end,
  lua = function() return { vim.v.progpath, '-l' } end,
}

local opened -- the window from last time

--- Runs the file, or closes the output when the cursor is in it.
function M.file()
  if opened == vim.api.nvim_get_current_win() and vim.bo.buftype == 'terminal' then return vim.cmd.close() end
  local buf = vim.api.nvim_get_current_buf()
  local how, name = RUNNERS[vim.bo[buf].filetype], vim.api.nvim_buf_get_name(buf)
  if not how then return vim.notify(ui('I run Python, JavaScript, TypeScript, shell and Lua. Not this.'), vim.log.levels.WARN) end
  if name == '' then return vim.notify(ui('Save it first, with :w name.py'), vim.log.levels.WARN) end
  if not pcall(vim.cmd, 'silent update') then return vim.notify(ui('Could not save: ') .. name, vim.log.levels.ERROR) end
  local command = vim.list_extend(how(name), { name })
  if vim.fn.executable(command[1]) == 0 then return vim.notify(ui('Not installed: ') .. command[1], vim.log.levels.WARN) end
  if opened and vim.api.nvim_win_is_valid(opened) then vim.api.nvim_win_close(opened, true) end

  vim.cmd('botright ' .. math.max(8, math.floor(vim.o.lines * 0.35)) .. 'new')
  local window, output = vim.api.nvim_get_current_win(), vim.api.nvim_get_current_buf()
  opened = window
  vim.bo[output].bufhidden = 'wipe'
  vim.wo[window].number, vim.wo[window].relativenumber, vim.wo[window].signcolumn = false, false, 'no'
  vim.wo[window].winbar = ' ' .. vim.fn.fnamemodify(name, ':.') .. ui('   Space r closes · Ctrl-c interrupts')
  vim.fn.jobstart(command, {
    term = true,
    on_exit = function()
      -- Finished: back to Normal mode, to read, copy and close.
      if vim.api.nvim_win_is_valid(window) and vim.api.nvim_get_current_win() == window then vim.cmd.stopinsert() end
    end,
  })
  vim.keymap.set('n', 'q', '<cmd>close<cr>', { buffer = output, desc = ui('Close the output') })
  vim.cmd.startinsert() -- for programs that ask for something with input()
end

return M
