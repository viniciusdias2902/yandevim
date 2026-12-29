-- File explorer and searches. The keymaps are in config/keymaps.lua.
vim.pack.add({
  'https://github.com/nvim-mini/mini.icons',
  { src = 'https://github.com/folke/snacks.nvim', version = vim.version.range('2') }, -- released versions only
})

require('mini.icons').setup()

require('snacks').setup({
  explorer = { enabled = true },
  picker = {
    enabled = true,
    sources = {
      -- Show hidden files, such as .env and .gitignore. In the tree, H toggles them.
      explorer = { hidden = true },
      files = { hidden = true },
      grep = { hidden = true },
    },
  },
  indent = { enabled = true, animate = { enabled = false } }, -- indentation guides
  words = { enabled = true }, -- shows the other uses of the name under the cursor
  -- Images inside notes, in terminals such as Ghostty and kitty. About the size of ![[image|400]].
  image = {
    enabled = true,
    doc = { max_width = 44, max_height = 18 },
    resolve = function(file, src) return require('yandevim.notes').image(file, src) end,
  },
  input = { enabled = true }, -- the box for typing names
  notifier = { enabled = true }, -- notifications in the corner of the screen
  bigfile = { enabled = true }, -- turns off heavy features in huge files
})
