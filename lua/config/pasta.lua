-- A pasta do projeto. Muitos terminais abrem sempre na home, e `vim projeto` ou `vim projeto/arquivo`
-- deixaria o explorador e as buscas nela. Depois de escolhida, a pasta não muda mais sozinha.
local MARCAS = { '.git', 'pyproject.toml', 'requirements.txt', '.venv', 'package.json', 'Cargo.toml', 'go.mod', 'Makefile' }
local home = vim.fs.normalize(vim.uv.os_homedir())
local grupo = vim.api.nvim_create_augroup('pasta', {})

-- Guardado antes de tudo, porque o explorador apaga o nome da pasta ao abrir.
local arg = vim.fn.argc() == 1 and vim.fn.fnamemodify(vim.fn.argv(0), ':p') or ''
if vim.fn.isdirectory(arg) == 1 then
  vim.api.nvim_create_autocmd('VimEnter', { group = grupo, once = true, callback = function() vim.fn.chdir(arg) end })
end

vim.api.nvim_create_autocmd('BufEnter', {
  group = grupo,
  desc = 'Na home, adota a pasta do projeto do arquivo aberto',
  callback = function(ev)
    if vim.v.vim_did_enter == 0 or vim.fs.normalize(vim.fn.getcwd()) ~= home then return end
    local nome = vim.fs.normalize(vim.api.nvim_buf_get_name(ev.buf))
    if vim.bo[ev.buf].buftype ~= '' or not vim.startswith(nome, home .. '/') or vim.fn.isdirectory(nome) == 1 then return end
    if vim.startswith(nome, vim.fs.normalize(vim.fn.stdpath('config')) .. '/') then return end
    local raiz = vim.fs.root(nome, MARCAS)
    if not raiz or not vim.startswith(raiz, home .. '/') then raiz = vim.fs.dirname(nome) end
    if raiz ~= home and vim.fn.isdirectory(raiz) == 1 then vim.fn.chdir(raiz) end
  end,
})
-- O primeiro arquivo entra antes do VimEnter.
vim.api.nvim_create_autocmd('VimEnter', { group = grupo, once = true, callback = function() vim.api.nvim_exec_autocmds('BufEnter', { group = grupo, buffer = 0 }) end })
