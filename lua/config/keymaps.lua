-- All the custom keymaps. Space ? lists them inside Neovim.
local ui = require('yandevim.lang').ui
local map = function(keys, action, desc, mode)
  vim.keymap.set(mode or 'n', keys, action, { desc = desc })
end
local pick = Snacks.picker

map('<Esc>', function()
  vim.cmd.nohlsearch()
  require('yandevim.panel').close()
end, ui("Clear the search highlight and close Yandevim's answer"))

-- Windows, without Ctrl-w
map('<C-h>', '<C-w>h', ui('Window on the left'))
map('<C-j>', '<C-w>j', ui('Window below'))
map('<C-k>', '<C-w>k', ui('Window above'))
map('<C-l>', '<C-w>l', ui('Window on the right'))

-- Buffers
map('H', '<cmd>bprevious<cr>', ui('Previous buffer'))
map('L', '<cmd>bnext<cr>', ui('Next buffer'))
map('<leader>bd', function() Snacks.bufdelete() end, ui('Close the buffer'))

-- Files and search
map('<leader>e', function() Snacks.explorer() end, ui('Explorer'))
map('<leader><space>', function() pick.files() end, ui('Open file by name'))
map('<leader>/', function() pick.grep() end, ui('Search text in the project'))
map('<leader>,', function() pick.buffers() end, ui('Open buffers'))
map('<leader>fr', function() pick.recent() end, ui('Recent files'))
map('<leader>fc', function() pick.files({ cwd = vim.fn.stdpath('config') }) end, ui('Files of this configuration'))
map('<leader>sw', function() pick.grep_word() end, ui('Search the word under the cursor'), { 'n', 'x' })
map('<leader>sr', function() pick.resume() end, ui('Reopen the last search'))
map('<leader>sh', function() pick.help() end, ui('Search the help'))
map('<leader>?', function() pick.keymaps() end, ui('List of keymaps'))

map('<leader>r', function() require('config.run').file() end, ui('Run the file (Python, JavaScript, shell, Lua)'))

-- The terminal opens in the folder of the file, one for each folder. The same key closes it, and
-- what was running goes on. 2 Ctrl-/ opens a second one.
local function terminal()
  local open = vim.tbl_filter(function(term) return term:valid() end, Snacks.terminal.list())
  if #open > 0 and (vim.v.count == 0 or vim.b.snacks_terminal) then
    for _, term in ipairs(open) do term:hide() end
  else
    local file = vim.bo.buftype == '' and vim.api.nvim_buf_get_name(0) or ''
    local folder = file ~= '' and vim.fs.dirname(file) or vim.fn.getcwd()
    if vim.fn.isdirectory(folder) == 0 then folder = vim.fn.getcwd() end
    local title = ' ' .. vim.fs.basename(folder):gsub('%%', '%%%%') .. ui('   Ctrl-/ closes · Esc Esc goes to Normal mode')
    Snacks.terminal.toggle(nil, { cwd = folder, win = {
      wo = { winbar = title },
      keys = { term_normal = { '<Esc><Esc>', '<C-\\><C-n>', mode = 't', desc = ui('Normal mode') } },
    } })
  end
  vim.cmd.checktime() -- a command there may have changed the open files
end
map('<C-/>', terminal, ui('Terminal'), { 'n', 't' })
map('<C-_>', terminal, ui('Terminal'), { 'n', 't' }) -- what many terminals send for Ctrl-/

-- Yandevim
map('<leader>h', function() require('yandevim').open() end, ui('Homepage'))
map('<leader>y', function() require('yandevim.talk').open() end, ui('Ask her'), { 'n', 'x' })
map('<leader>Y', function() require('yandevim.talk').review() end, ui('See her last answer'))
map('<leader>t', function() require('yandevim.practice').open() end, ui('Practice with her'))

-- Notes, in the format of Obsidian. Inside a note, Enter opens the link and Space x marks the task.
local notes = function(name) return function() require('yandevim.notes')[name]() end end
map('<leader>no', notes('open'), ui('Open a note'))
map('<leader>n/', notes('search'), ui('Search the notes'))
map('<leader>nn', notes('new'), ui('New note'))
map('<leader>nb', notes('backlinks'), ui('Links to this note'))
map('<leader>ni', notes('paste'), ui('Paste an image in the note'))
map('<leader>nr', notes('rename'), ui('Rename the note and its links'))

-- Code. Neovim already has K (documentation), grn (rename), gra (actions),
-- grr (references), gri (implementations), ]d and [d (diagnostics).
map('gd', function() pick.lsp_definitions() end, ui('Go to definition'))
map('gD', function() pick.lsp_declarations() end, ui('Go to declaration'))
map('grr', function() pick.lsp_references() end, ui('References'))
map('<leader>ss', function() pick.lsp_symbols() end, ui('Symbols in the file'))
map('<leader>cr', vim.lsp.buf.rename, ui('Rename'))
map('<leader>ca', vim.lsp.buf.code_action, ui('Code actions'), { 'n', 'x' })
map('<leader>cf', function() vim.lsp.buf.format() end, ui('Format'), { 'n', 'x' })
map('<leader>cd', vim.diagnostic.open_float, ui('Diagnostic of the line'))
map('<leader>sd', function() pick.diagnostics() end, ui('Diagnostics of the project'))
