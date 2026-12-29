--- The Yandere theme: the idea of Modus Vivendi (flat dark background and high contrast) in red.
--- All text has a contrast of at least 7:1 with the background. test/all.lua checks it.
local M = {}

M.colors = {
  bg = '#140508', dim = '#230d12', popup = '#1b080c', line = '#38131b', region = '#5c1f2b', pick = '#6b1c2c', search = '#7d2036',
  paren = '#8f2a44', goal = '#a3001e', on_goal = '#ffffff', note = '#331019', added = '#12290f', removed = '#4a0a14',
  fg = '#ffeeee', fg_dim = '#bd9a9f', fg_alt = '#ffc9c4', border = '#7a4650', bar = '#6d1426', bar_off = '#2b1117', fg_bar_off = '#c2a0a5',
  red = '#ff7a85', green = '#8fc98a', yellow = '#f0b45c', blue = '#f5a3c0', teal = '#e8b9a0',
  keyword = '#ff7a85', string = '#f2b48c', regexp = '#f0b45c', comment = '#bd9a9f', constant = '#ff9fb8', fnname = '#ffc2a8',
  property = '#f0c5cc', type = '#f5a3c0', builtin = '#ff8f6b',
}

--- The 16 colors of a terminal, in ANSI order. Blue and cyan are the steel of the knife.
--- tools/terminals.lua generates the themes in terminals/ from here.
M.ansi = {
  '#230d12', '#ff7a85', '#8fc98a', '#f0b45c', '#a9b8dc', '#f5a3c0', '#9ccbd0', '#e8cdd1',
  '#a98389', '#ff9ea6', '#aadda5', '#ffcf85', '#c9d4ee', '#ffc2d6', '#bfe3e6', '#fff6f6',
}
M.cursor = '#ff1f3a'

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
  local hl, bold, under = M.hl, { bold = true }, { underline = true }
  hl('YandeTitle', c.red, nil, bold)
  hl('YandeName', c.red, nil, bold)
  hl('YandeText', c.fg)
  hl('YandeThreat', c.on_goal, c.goal, bold)
  hl('YandeYou', c.fg_dim, nil, { italic = true })
  hl('YandeKey', c.red, nil, bold)
  hl('YandeDim', c.fg_dim)
  hl('YandeHeart', c.red)
  hl('YandeCode', c.yellow, c.dim, bold)
  hl('YandeBorder', c.red)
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
  hl('YandeRight', c.green, c.added)
  hl('YandeWrong', c.fg_alt, c.removed)
  hl('YandeShine', '#ffffff', c.fg_alt)
end

function M.load()
  vim.o.background = 'dark'
  vim.cmd('highlight clear')
  vim.g.colors_name = 'yandere'
  local c, hl, bold, under = M.colors, M.hl, { bold = true }, { underline = true }

  for i, color in ipairs(M.ansi) do vim.g['terminal_color_' .. i - 1] = color end
  hl('Normal', c.fg, c.bg)
  hl('NormalFloat', c.fg, c.popup)
  hl('FloatBorder', c.fg_dim, c.popup)
  hl('FloatTitle', c.fg_alt, c.popup, bold)
  hl('WinSeparator', c.border)
  hl('CursorLine', nil, c.line)
  hl('CursorLineNr', c.fg, c.line, bold)
  hl('LineNr', c.fg_dim, c.dim)
  hl('SignColumn', nil, c.dim)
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
  hl('SnacksPickerMatch', c.red, nil, bold)
  hl('SnacksIndent', c.dim)
  hl('SnacksIndentScope', c.border)
end

return M
