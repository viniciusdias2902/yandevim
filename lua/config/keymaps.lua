-- Todos os atalhos próprios. Espaço ? mostra a lista dentro do Neovim.
local map = function(keys, action, desc, mode)
  vim.keymap.set(mode or 'n', keys, action, { desc = desc })
end
local pick = Snacks.picker

map('<Esc>', function()
  vim.cmd.nohlsearch()
  require('yandevim').fechar()
end, 'Limpar o destaque da busca e fechar a resposta da Yande')

-- Janelas, sem o Ctrl-w
map('<C-h>', '<C-w>h', 'Janela da esquerda')
map('<C-j>', '<C-w>j', 'Janela de baixo')
map('<C-k>', '<C-w>k', 'Janela de cima')
map('<C-l>', '<C-w>l', 'Janela da direita')

-- Buffers
map('H', '<cmd>bprevious<cr>', 'Buffer anterior')
map('L', '<cmd>bnext<cr>', 'Próximo buffer')
map('<leader>bd', function() Snacks.bufdelete() end, 'Fechar o buffer')

-- Arquivos e busca
map('<leader>e', function() Snacks.explorer() end, 'Explorador')
map('<leader><space>', function() pick.files() end, 'Abrir arquivo pelo nome')
map('<leader>/', function() pick.grep() end, 'Buscar texto no projeto')
map('<leader>,', function() pick.buffers() end, 'Buffers abertos')
map('<leader>fr', function() pick.recent() end, 'Arquivos recentes')
map('<leader>fc', function() pick.files({ cwd = vim.fn.stdpath('config') }) end, 'Arquivos desta configuração')
map('<leader>sw', function() pick.grep_word() end, 'Buscar a palavra do cursor', { 'n', 'x' })
map('<leader>sr', function() pick.resume() end, 'Reabrir a última busca')
map('<leader>sh', function() pick.help() end, 'Buscar na ajuda')
map('<leader>?', function() pick.keymaps() end, 'Lista de atalhos')

map('<leader>r', function() require('config.rodar').arquivo() end, 'Rodar o arquivo (Python, JavaScript, shell, Lua)')

-- Código. O Neovim já traz K (documentação), grn (renomear), gra (ações),
-- grr (referências), gri (implementações), ]d e [d (avisos).
map('gd', function() pick.lsp_definitions() end, 'Ir para a definição')
map('gD', function() pick.lsp_declarations() end, 'Ir para a declaração')
map('grr', function() pick.lsp_references() end, 'Referências')
map('<leader>ss', function() pick.lsp_symbols() end, 'Símbolos do arquivo')
map('<leader>cr', vim.lsp.buf.rename, 'Renomear')
map('<leader>ca', vim.lsp.buf.code_action, 'Ações de código', { 'n', 'x' })
map('<leader>cf', function() vim.lsp.buf.format() end, 'Formatar', { 'n', 'x' })
map('<leader>cd', vim.diagnostic.open_float, 'Aviso da linha')
map('<leader>sd', function() pick.diagnostics() end, 'Avisos do projeto')
