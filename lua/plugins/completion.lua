-- Autocomplete. A linha 1.x é a estável: a 2 ainda muda bastante.
vim.pack.add({
  'https://github.com/rafamadriz/friendly-snippets',
  { src = 'https://github.com/saghen/blink.cmp', version = vim.version.range('1') },
})

require('blink.cmp').setup({
  -- Tab ou Enter aceita, Ctrl-n e Ctrl-p escolhem, Ctrl-e fecha, Ctrl-Espaço abre.
  keymap = {
    preset = 'super-tab',
    ['<CR>'] = { 'accept', 'fallback' },
  },
  completion = {
    -- Nada vem marcado: o Enter só aceita depois de uma escolha com Ctrl-n.
    -- O Tab aceita o primeiro da lista.
    list = { selection = { preselect = false, auto_insert = false } },
    documentation = { auto_show = true, auto_show_delay_ms = 200 },
  },
  signature = { enabled = true }, -- parâmetros da função enquanto você digita
  sources = { default = { 'lsp', 'path', 'snippets', 'buffer' } },
})
