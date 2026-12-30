--- The themes: one for each Yandevim and Modus Vivendi itself. All of them follow the idea of Modus Vivendi, by Protesilaos Stavrou:
--- an almost black flat background, white text and at least 7:1 of contrast. The accents are colors of its palette, chosen to suit each girl.
--- test/all.lua checks the contrast. tools/terminals.lua generates the themes in terminals/ from here.
local M = { ORDER = { 'redhead', 'neighbor', 'goth', 'modus' }, NAMES = { redhead = 'Redhead', neighbor = 'Neighbor', goth = 'Goth', modus = 'Modus Vivendi' } }

--- With true, the background is the one of the terminal, which may be transparent.
M.transparent = require('yandevim.options').transparent

M.themes = {
  redhead = {
    colors = {
      bg = '#0a0203', dim = '#1f1214', popup = '#12070a', line = '#33161c', region = '#57212c', pick = '#651b2b', search = '#73202f',
      paren = '#8a2740', goal = '#9d1f1f', on_goal = '#ffffff', note = '#2e1318', added = '#00381f', removed = '#4f1119',
      fg = '#ffffff', fg_dim = '#b7a7a9', fg_alt = '#ffd0cc', border = '#6d454b', bar = '#5e1a28', bar_off = '#2b1a1d', fg_bar_off = '#b9a5a8',
      accent = '#ff7f86', red = '#ff7f86', green = '#88ca9f', yellow = '#fec43f', blue = '#feacd0', teal = '#dfaf7a',
      keyword = '#ff7f86', string = '#dfaf7a', regexp = '#fec43f', comment = '#b7a7a9', constant = '#feacd0', fnname = '#ff9580',
      property = '#f0c5cc', type = '#d09dc0', builtin = '#ff8f6b',
    },
    -- The 16 colors of a terminal, in ANSI order.
    ansi = {
      '#1f1214', '#ff7f86', '#88ca9f', '#dfaf7a', '#82b0ec', '#feacd0', '#9ac8e0', '#d9cccd',
      '#978689', '#ff9580', '#9cd6b0', '#fec43f', '#c6daff', '#f0b9d4', '#bfe3e6', '#ffffff',
    },
    cursor = '#ff5f59',
  },
  neighbor = {
    colors = {
      bg = '#090502', dim = '#1f1813', popup = '#120c07', line = '#33251a', region = '#523826', pick = '#623628', search = '#6e4420',
      paren = '#7f4a2f', goal = '#8f2f2a', on_goal = '#ffffff', note = '#2f2216', added = '#1c3512', removed = '#4f1119',
      fg = '#ffffff', fg_dim = '#b5a99d', fg_alt = '#ffe2c0', border = '#6f5a48', bar = '#5a3524', bar_off = '#2b221b', fg_bar_off = '#bcae9f',
      accent = '#ffa28f', red = '#ff7f86', green = '#9cbd6f', yellow = '#fec43f', blue = '#dfaf7a', teal = '#88ca9f',
      keyword = '#ffa28f', string = '#9cbd6f', regexp = '#fec43f', comment = '#b5a99d', constant = '#feacd0', fnname = '#f3c98b',
      property = '#ecd9bd', type = '#dfaf7a', builtin = '#ff9580',
    },
    ansi = {
      '#1f1813', '#ff7f86', '#9cbd6f', '#dfaf7a', '#82b0ec', '#ffa28f', '#88ca9f', '#dcd0c2',
      '#96897c', '#ff9580', '#b5d389', '#fec43f', '#c6daff', '#feacd0', '#a8dcbb', '#ffffff',
    },
    cursor = '#ff9580',
  },
  goth = {
    colors = {
      bg = '#05030b', dim = '#17141f', popup = '#0c0914', line = '#241d38', region = '#3d2f5c', pick = '#432c72', search = '#4f2f7a',
      paren = '#613a8f', goal = '#5b2f96', on_goal = '#ffffff', note = '#1f1833', added = '#00382a', removed = '#4f1131',
      fg = '#ffffff', fg_dim = '#aca7ba', fg_alt = '#ddd0ff', border = '#585070', bar = '#3a2a5c', bar_off = '#221d2e', fg_bar_off = '#aea8bf',
      accent = '#b6a0ff', red = '#ff7f9f', green = '#6ae4b9', yellow = '#d2b580', blue = '#79a8ff', teal = '#9ac8e0',
      keyword = '#b6a0ff', string = '#79a8ff', regexp = '#f78fe7', comment = '#aca7ba', constant = '#9ac8e0', fnname = '#feacd0',
      property = '#cfc6f0', type = '#caa6df', builtin = '#f78fe7',
    },
    ansi = {
      '#17141f', '#ff7f9f', '#6ae4b9', '#d2b580', '#79a8ff', '#b6a0ff', '#9ac8e0', '#cfcad9',
      '#8b8499', '#ff9ab3', '#93efcf', '#f0d59f', '#a5c3ff', '#f78fe7', '#bfe3f2', '#ffffff',
    },
    cursor = '#b6a0ff',
  },
  modus = {
    colors = {
      bg = '#000000', dim = '#1e1e1e', popup = '#0f0f0f', line = '#2f3849', region = '#4a4a4a', pick = '#2f447f', search = '#625a00',
      paren = '#1f5f7f', goal = '#1640b0', threat = '#9d1f1f', on_goal = '#ffffff', note = '#2f3849', added = '#00381f', removed = '#4f1119',
      fg = '#ffffff', fg_dim = '#989898', fg_alt = '#c6daff', border = '#646464', bar = '#505050', bar_off = '#2d2d2d', fg_bar_off = '#bfbfbf',
      accent = '#2fafff', red = '#ff7f86', green = '#44bc44', yellow = '#d0bc00', blue = '#79a8ff', teal = '#6ae4b9',
      keyword = '#b6a0ff', string = '#79a8ff', regexp = '#6ae4b9', comment = '#989898', constant = '#00bcff', fnname = '#feacd0',
      property = '#00d3d0', type = '#6ae4b9', builtin = '#f78fe7',
    },
    ansi = {
      '#1e1e1e', '#ff7f86', '#44bc44', '#d0bc00', '#79a8ff', '#feacd0', '#00d3d0', '#d0d0d0',
      '#8a8a8a', '#ff9580', '#88ca9f', '#fec43f', '#b6a0ff', '#f78fe7', '#6ae4b9', '#ffffff',
    },
    cursor = '#ffffff',
  },
}

--- The theme in use and what was chosen: a name or 'auto', which is the one of the girl on screen.
function M.choice()
  return require('yandevim.settings').choice('theme', M.themes) or 'auto'
end
function M.resolve(choice)
  return M.themes[choice] and choice or require('yandevim.figure').girl()
end

--- The closest of the 256 colors, for terminals without 24-bit color.
local function cterm(hex)
  local rgb = { tonumber(hex:sub(2, 3), 16), tonumber(hex:sub(4, 5), 16), tonumber(hex:sub(6, 7), 16) }
  local steps, best, dist = { 0, 95, 135, 175, 215, 255 }, 0, math.huge
  local function try(index, r, g, b)
    local d = (r - rgb[1]) ^ 2 + (g - rgb[2]) ^ 2 + (b - rgb[3]) ^ 2
    if d < dist then best, dist = index, d end
  end
  for r = 0, 5 do for g = 0, 5 do for b = 0, 5 do
    try(16 + 36 * r + 6 * g + b, steps[r + 1], steps[g + 1], steps[b + 1])
  end end end
  for i = 0, 23 do try(232 + i, 8 + i * 10, 8 + i * 10, 8 + i * 10) end
  return best
end

function M.hl(name, fg, bg, extra)
  local o = vim.tbl_extend('force', { fg = fg, bg = bg }, extra or {})
  o.ctermfg, o.ctermbg = fg and cterm(fg), bg and cterm(bg)
  vim.api.nvim_set_hl(0, name, o)
end

--- The homepage, the panel, the course and the practice. For another theme, call it with its colors after loading it.
function M.yande(c)
  local hl, bold, under, accent = M.hl, { bold = true }, { underline = true }, c.accent or c.red
  hl('YandeTitle', accent, nil, bold)
  hl('YandeName', accent, nil, bold)
  hl('YandeText', c.fg)
  hl('YandeThreat', c.on_goal, c.threat or c.goal, bold)
  hl('YandeYou', c.fg_dim, nil, { italic = true })
  hl('YandeKey', accent, nil, bold)
  hl('YandeDim', c.fg_dim)
  hl('YandeHeart', accent)
  hl('YandeCode', c.yellow, c.dim, bold)
  hl('YandeBorder', accent)
  hl('YandeOk', c.green, nil, bold)
  hl('YandeHint', c.blue)
  hl('YandeSection', c.fg_alt, nil, bold)
  hl('YandeStrong', nil, nil, bold)
  hl('YandeTerm', c.yellow)
  hl('YandeBlock', c.fg_alt, c.dim)
  hl('YandeNote', c.fg_alt, c.note)
  hl('YandeLink', c.blue, nil, under)
  hl('YandeModeN', c.on_goal, c.goal, bold)
  hl('YandeModeI', c.bg, c.green, bold)
  hl('YandeModeV', c.bg, c.blue, bold)
  hl('YandeModeR', c.bg, c.red, bold)
  hl('YandeModeC', c.bg, c.yellow, bold)
  hl('YandeNoteTitle', nil, c.dim, bold)
  hl('YandeNoteCode', nil, c.dim)
  hl('YandeNoteLang', c.fg_dim, nil, { italic = true })
  hl('YandeNoteRule', c.border)
  hl('YandeNoteMissing', c.fg_dim)
  hl('YandeNoteDone', c.fg_dim, nil, { strikethrough = true })
  hl('YandeRight', c.green, c.added)
  hl('YandeWrong', c.fg_alt, c.removed)
end

--- Paints everything. With no name, the theme that was chosen.
function M.load(name)
  M.current = M.themes[name] and name or M.resolve(M.choice())
  local theme = M.themes[M.current]
  vim.o.background = 'dark'
  vim.cmd('highlight clear')
  vim.g.colors_name = 'yandere'
  local c, hl, bold, under = theme.colors, M.hl, { bold = true }, { underline = true }

  for i, color in ipairs(theme.ansi) do vim.g['terminal_color_' .. i - 1] = color end
  local clear = M.transparent
  hl('Normal', c.fg, not clear and c.bg or nil)
  hl('NormalFloat', c.fg, c.popup)
  hl('FloatBorder', c.fg_dim, c.popup)
  hl('FloatTitle', c.fg_alt, c.popup, bold)
  hl('WinSeparator', c.border)
  hl('CursorLine', nil, c.line)
  hl('ColorColumn', nil, c.dim)
  hl('CursorLineNr', c.fg, c.line, bold)
  hl('LineNr', c.fg_dim, not clear and c.dim or nil)
  hl('SignColumn', nil, not clear and c.dim or nil)
  hl('Folded', c.fg_dim, c.dim)
  hl('Visual', nil, c.region)
  hl('Search', c.fg, c.search)
  hl('CurSearch', c.on_goal, c.goal)
  hl('IncSearch', c.on_goal, c.goal)
  hl('Substitute', c.fg, c.removed)
  hl('MatchParen', c.fg, c.paren)
  hl('NonText', c.border)
  hl('Whitespace', c.border)
  hl('Directory', c.blue)
  hl('Title', c.fg_alt, nil, bold)
  hl('Pmenu', c.fg, c.popup)
  hl('PmenuSel', c.fg, c.pick)
  hl('PmenuThumb', nil, c.border)
  hl('Question', c.blue)
  hl('MoreMsg', c.teal)
  hl('ModeMsg', c.fg)
  hl('Cursor', c.bg, theme.cursor)
  hl('ErrorMsg', c.red)
  hl('WarningMsg', c.yellow)
  hl('StatusLine', c.fg, c.bar)
  hl('StatusLineNC', c.fg_bar_off, c.bar_off)
  hl('TabLine', c.fg_bar_off, c.bar_off)
  hl('TabLineSel', c.fg, c.bar, bold)
  hl('TabLineFill', nil, c.bar_off)

  hl('Comment', c.comment, nil, { italic = true })
  hl('String', c.string)
  hl('Constant', c.constant)
  hl('Number', c.constant)
  hl('Boolean', c.constant)
  hl('Identifier', c.fg)
  hl('Function', c.fnname)
  hl('Statement', c.keyword)
  hl('Keyword', c.keyword)
  hl('Operator', c.fg)
  hl('PreProc', c.keyword)
  hl('Type', c.type)
  hl('Special', c.builtin)
  hl('Delimiter', c.fg)
  hl('Underlined', c.blue, nil, under)
  hl('Error', c.red, nil, under)
  hl('Todo', c.yellow, nil, bold)
  hl('@variable', c.fg)
  hl('@variable.builtin', c.builtin)
  hl('@property', c.property)
  hl('@variable.member', c.property)
  hl('@tag', c.type)
  hl('@tag.attribute', c.property)
  hl('@string.regexp', c.regexp)

  hl('@markup.heading.1', c.accent, nil, bold)
  hl('@markup.heading.2', c.keyword, nil, bold)
  hl('@markup.heading.3', c.blue, nil, bold)
  hl('@markup.heading', c.fg_alt, nil, bold)
  hl('@markup.raw', c.yellow, c.dim)
  hl('@markup.raw.block', c.fg, nil)
  hl('@markup.quote', c.fg_alt, nil, { italic = true })

  hl('DiffAdd', nil, c.added)
  hl('DiffDelete', c.red, c.removed)
  hl('DiffChange', nil, c.note)
  hl('DiffText', nil, c.search)
  hl('Added', c.green)
  hl('Changed', c.blue)
  hl('Removed', c.red)
  for name, color in pairs { Error = c.red, Warn = c.yellow, Info = c.blue, Hint = c.teal, Ok = c.green } do
    hl('Diagnostic' .. name, color)
    vim.api.nvim_set_hl(0, 'DiagnosticUnderline' .. name, { undercurl = true, sp = color })
  end
  M.yande(c)
  hl('SnacksPickerDir', c.fg_dim)
  hl('SnacksPickerMatch', c.accent, nil, bold)
  hl('SnacksIndent', c.dim)
  hl('SnacksIndentScope', c.border)
end

--- Changes the theme right away, without saving. figure.lua hears ColorScheme and redoes her colors.
function M.use(name)
  M.load(name)
  vim.api.nvim_exec_autocmds('ColorScheme', { pattern = 'yandere' })
end

return M
