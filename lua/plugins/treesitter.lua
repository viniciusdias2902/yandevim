-- Syntax highlighting. O destaque é do próprio Neovim; o plugin instala as gramáticas.
-- Para outra linguagem, acrescente o nome aqui e reabra o Neovim.
local parsers = { 'python', 'html', 'css', 'javascript', 'typescript', 'tsx', 'jsdoc', 'json', 'yaml', 'toml', 'bash' }

-- Plugin e gramáticas têm de andar juntos. Fica antes do add() para valer também na instalação.
vim.api.nvim_create_autocmd('PackChanged', {
  callback = function(ev)
    if ev.data.spec.name ~= 'nvim-treesitter' or ev.data.kind ~= 'update' then return end
    if not ev.data.active then vim.cmd.packadd('nvim-treesitter') end
    vim.cmd('TSUpdate')
  end,
})

vim.pack.add({ { src = 'https://github.com/nvim-treesitter/nvim-treesitter', version = 'main' } })

require('nvim-treesitter').install(parsers) -- não faz nada se já estiverem instaladas

vim.api.nvim_create_autocmd('FileType', {
  desc = 'Liga o destaque quando há gramática para o arquivo',
  callback = function(ev) pcall(vim.treesitter.start, ev.buf) end,
})
