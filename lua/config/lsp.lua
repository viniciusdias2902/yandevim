-- Servidores de linguagem. O nvim-lspconfig só traz a configuração padrão de cada um;
-- quem os executa é o próprio Neovim. Ajustes ficam em after/lsp/<nome>.lua.
-- Para outra linguagem: instale o servidor (Brewfile) e acrescente o nome aqui.
vim.pack.add({ 'https://github.com/neovim/nvim-lspconfig' })

vim.lsp.enable({
  'basedpyright', -- Python: tipos e navegação
  'ruff', -- Python: lint e formatação
  'tsc', -- TypeScript e JavaScript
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
