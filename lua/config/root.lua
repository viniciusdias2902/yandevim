-- The project folder. Many terminals always open in the home folder, and `vim project` or `vim project/file`
-- would leave the explorer and the searches there. Once chosen, the folder no longer changes on its own.
local MARKERS = { '.git', 'pyproject.toml', 'requirements.txt', '.venv', 'package.json', 'Cargo.toml', 'go.mod', 'Makefile' }
local home = vim.fs.normalize(vim.uv.os_homedir())
local group = vim.api.nvim_create_augroup('project_root', {})

-- Stored before anything else, because the explorer clears the folder name when it opens.
local arg = vim.fn.argc() == 1 and vim.fn.fnamemodify(vim.fn.argv(0), ':p') or ''
if vim.fn.isdirectory(arg) == 1 then
  vim.api.nvim_create_autocmd('VimEnter', { group = group, once = true, callback = function() vim.fn.chdir(arg) end })
end

vim.api.nvim_create_autocmd('BufEnter', {
  group = group,
  desc = 'In the home folder, adopt the project folder of the open file',
  callback = function(ev)
    if vim.v.vim_did_enter == 0 or vim.fs.normalize(vim.fn.getcwd()) ~= home then return end
    local name = vim.fs.normalize(vim.api.nvim_buf_get_name(ev.buf))
    if vim.bo[ev.buf].buftype ~= '' or not vim.startswith(name, home .. '/') or vim.fn.isdirectory(name) == 1 then return end
    if vim.startswith(name, vim.fs.normalize(vim.fn.stdpath('config')) .. '/') then return end
    local root = vim.fs.root(name, MARKERS)
    if not root or not vim.startswith(root, home .. '/') then root = vim.fs.dirname(name) end
    if root ~= home and vim.fn.isdirectory(root) == 1 then vim.fn.chdir(root) end
  end,
})
-- The first file enters before VimEnter.
vim.api.nvim_create_autocmd('VimEnter', { group = group, once = true, callback = function() vim.api.nvim_exec_autocmds('BufEnter', { group = group, buffer = 0 }) end })
