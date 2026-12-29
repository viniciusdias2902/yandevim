-- Completion. The 1.x line is the stable one: version 2 still changes a lot.
vim.pack.add({
  'https://github.com/rafamadriz/friendly-snippets',
  { src = 'https://github.com/saghen/blink.cmp', version = vim.version.range('1') },
})

require('blink.cmp').setup({
  -- Tab or Enter accepts, Ctrl-n and Ctrl-p choose, Ctrl-e closes, Ctrl-Space opens.
  keymap = {
    preset = 'super-tab',
    ['<CR>'] = { 'accept', 'fallback' },
  },
  completion = {
    -- Nothing is preselected: Enter only accepts after a choice with Ctrl-n.
    -- Tab accepts the first of the list.
    list = { selection = { preselect = false, auto_insert = false } },
    documentation = { auto_show = true, auto_show_delay_ms = 200 },
  },
  signature = { enabled = true }, -- function parameters while you type
  sources = { default = { 'lsp', 'path', 'snippets', 'buffer' } },
})
