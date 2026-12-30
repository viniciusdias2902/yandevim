--- The options: what is in lua/config/yande.lua over these defaults.
return vim.tbl_extend('force', {
  name = 'Yandevim',
  language = 'auto', speech = 'auto',
  girl = 'auto', theme = 'auto', transparent = false,
  drawing = 'auto', blocks = 'auto', animate = true,
  provider = 'auto', model = 'claude-opus-5-6', codex_model = nil, greet = true, send_code = true,
  arrows = true, watch = true,
}, require('config.yande'))
