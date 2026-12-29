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
