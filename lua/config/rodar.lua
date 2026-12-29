-- Roda o arquivo aberto em um terminal embaixo, a partir da pasta do projeto.
local M = {}

--- O Python do projeto: o ambiente virtual mais próximo, o ativo no terminal, o uv ou o do sistema.
function M.python(arquivo)
  for _, nome in ipairs { '.venv', 'venv' } do
    local raiz = vim.fs.root(arquivo, nome)
    local py = raiz and vim.fs.joinpath(raiz, nome, 'bin', 'python')
    if py and vim.fn.executable(py) == 1 then return { py } end
  end
  local ativo = vim.env.VIRTUAL_ENV and vim.env.VIRTUAL_ENV .. '/bin/python'
  if ativo and vim.fn.executable(ativo) == 1 then return { ativo } end
  if vim.fn.executable('uv') == 1 and vim.fs.root(arquivo, 'pyproject.toml') then return { 'uv', 'run', 'python' } end
  return { 'python3' }
end

local COMO = {
  python = M.python,
  javascript = function() return { 'node' } end,
  typescript = function() return { 'node' } end,
  sh = function() return { 'sh' } end,
  bash = function() return { 'bash' } end,
  zsh = function() return { 'zsh' } end,
  lua = function() return { vim.v.progpath, '-l' } end,
}

local aberto -- a janela da última vez

function M.arquivo()
  local buf = vim.api.nvim_get_current_buf()
  local como, nome = COMO[vim.bo[buf].filetype], vim.api.nvim_buf_get_name(buf)
  if not como then return vim.notify('Eu rodo Python, JavaScript, TypeScript, shell e Lua. Isto aqui não.', vim.log.levels.WARN) end
  if nome == '' then return vim.notify('Salve com :w nome.py antes.', vim.log.levels.WARN) end
  vim.cmd('silent update')
  local comando = vim.list_extend(como(nome), { nome })
  if vim.fn.executable(comando[1]) == 0 then return vim.notify('Falta instalar: ' .. comando[1], vim.log.levels.WARN) end
  if aberto and vim.api.nvim_win_is_valid(aberto) then vim.api.nvim_win_close(aberto, true) end

  vim.cmd('botright ' .. math.max(8, math.floor(vim.o.lines * 0.35)) .. 'new')
  local janela, saida = vim.api.nvim_get_current_win(), vim.api.nvim_get_current_buf()
  aberto = janela
  vim.bo[saida].bufhidden = 'wipe'
  vim.wo[janela].number, vim.wo[janela].relativenumber, vim.wo[janela].signcolumn = false, false, 'no'
  vim.wo[janela].winbar = ' ' .. vim.fn.fnamemodify(nome, ':.') .. '   q fecha · Ctrl-c interrompe'
  vim.fn.jobstart(comando, {
    term = true,
    on_exit = function()
      -- Terminou: volta ao modo Normal, para ler, copiar e fechar.
      if vim.api.nvim_win_is_valid(janela) and vim.api.nvim_get_current_win() == janela then vim.cmd.stopinsert() end
    end,
  })
  vim.keymap.set('n', 'q', '<cmd>close<cr>', { buffer = saida, desc = 'Fechar a saída' })
  vim.cmd.startinsert() -- para o programa que pede algo com input()
end

return M
