-- Language servers. nvim-lspconfig only brings the default config of each one;
-- Neovim itself runs them. Adjustments go in after/lsp/<name>.lua.
-- For another language: install the server (Brewfile) and add its name here.
vim.pack.add({ 'https://github.com/neovim/nvim-lspconfig' })

vim.lsp.enable({
  'basedpyright', -- Python: types and navigation
  'ruff', -- Python: linting and formatting
  'tsc', -- TypeScript and JavaScript
  'html',
  'cssls',
})

vim.diagnostic.config({
  severity_sort = true,
  virtual_text = { source = 'if_many' },
  float = { source = true },
  signs = {
    text = {
      [vim.diagnostic.severity.ERROR] = 'E',
      [vim.diagnostic.severity.WARN] = 'W',
      [vim.diagnostic.severity.INFO] = 'I',
      [vim.diagnostic.severity.HINT] = 'H',
    },
  },
})

-- Neovim keeps a copy of each file, to send only what changed to the servers. If the copy goes wrong,
-- the colors land on the wrong letters and each key may give an error. Here the file is sent again
-- instead, and what happened goes to lsp-resync.log, in stdpath('log').
local tracking = require('vim.lsp._changetracking')
local send, waiting = tracking.send_changes, {}

--- The copies are private to Neovim: if a version hides them somewhere else, only the errors are noticed.
local copies = {}
for i = 1, 20 do
  local name, value = debug.getupvalue(tracking.init, i)
  if name == 'state_by_group' and type(value) == 'table' then copies = value end
end

--- Whether every copy has the lines that the file had before this edit.
local function right(buf, _, last, new_last)
  local now = vim.api.nvim_buf_line_count(buf)
  if now == 1 and new_last == 0 then now = 0 end -- everything was deleted: Neovim still counts one line
  local before = now - (new_last - last)
  for _, group in pairs(copies) do
    local copy = group.buffers and group.buffers[buf]
    -- An empty one belongs to a server that always receives the whole file
    if copy and copy.lines and #copy.lines > 0 and #copy.lines ~= before then return false, ('the copy has %d lines, not %d'):format(#copy.lines, before) end
  end
  return true
end

local function resync(buf)
  waiting[buf] = nil
  if not vim.api.nvim_buf_is_loaded(buf) then return end
  local clients = vim.lsp.get_clients({ bufnr = buf })
  for _, client in ipairs(clients) do vim.lsp.buf_detach_client(buf, client.id) end
  -- Neovim keeps the copy while it counts someone using it, and that count may be wrong too
  for _, client in ipairs(clients) do
    for _ = 1, 20 do tracking.reset_buf(client, buf) end
  end
  for _, client in ipairs(clients) do vim.lsp.buf_attach_client(buf, client.id) end
end

function tracking.send_changes(buf, ...)
  if waiting[buf] then return end -- the whole file is about to be sent
  local ok, problem = right(buf, ...)
  if ok then ok, problem = pcall(send, buf, ...) end
  if ok then return end
  waiting[buf] = true
  vim.schedule(function() resync(buf) end)
  local where = vim.fs.joinpath(vim.fn.stdpath('log'), 'lsp-resync.log')
  local edit = table.concat({ ... }, ' ')
  pcall(vim.fn.writefile, { ('%s %s lines %d, edit %s: %s'):format(os.date('%F %T'), vim.bo[buf].filetype, vim.api.nvim_buf_line_count(buf), edit, problem) }, where, 'a')
end
