-- Syntax highlighting. Neovim itself does it; the plugin installs the grammars.
-- For another language, add its name here and reopen Neovim.
local parsers = { 'python', 'html', 'css', 'javascript', 'typescript', 'tsx', 'jsdoc', 'json', 'yaml', 'toml', 'bash' }

-- Plugin and grammars have to match. This comes before add() so it also applies on install.
vim.api.nvim_create_autocmd('PackChanged', {
  callback = function(ev)
    if ev.data.spec.name ~= 'nvim-treesitter' or ev.data.kind ~= 'update' then return end
    if not ev.data.active then vim.cmd.packadd('nvim-treesitter') end
    vim.cmd('TSUpdate')
  end,
})

vim.pack.add({ { src = 'https://github.com/nvim-treesitter/nvim-treesitter', version = 'main' } })

require('nvim-treesitter').install(parsers) -- does nothing if they are already installed

vim.api.nvim_create_autocmd('FileType', {
  desc = 'Turn on highlighting when there is a grammar for the file',
  callback = function(ev) pcall(vim.treesitter.start, ev.buf) end,
})
