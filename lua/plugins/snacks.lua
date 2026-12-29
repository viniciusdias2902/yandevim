-- Explorador de arquivos e buscas. Os atalhos estão em config/keymaps.lua.
vim.pack.add({
  'https://github.com/nvim-mini/mini.icons',
  { src = 'https://github.com/folke/snacks.nvim', version = vim.version.range('2') }, -- só versões lançadas
})

require('mini.icons').setup()

require('snacks').setup({
  explorer = { enabled = true },
  picker = {
    enabled = true,
    sources = {
      -- Mostra arquivos ocultos, como .env e .gitignore. Na árvore, H alterna.
      explorer = { hidden = true },
      files = { hidden = true },
      grep = { hidden = true },
    },
  },
  indent = { enabled = true, animate = { enabled = false } }, -- guias de recuo
  input = { enabled = true }, -- caixa para digitar nomes
  notifier = { enabled = true }, -- avisos no canto da tela
  bigfile = { enabled = true }, -- desliga recursos pesados em arquivos enormes
})
