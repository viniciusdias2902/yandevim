-- Gera os temas de terminal em terminais/, com as cores de lua/tema.lua.
-- Uso: nvim --clean -l ferramentas/terminais.lua  (o do Terminal da Apple só sai no macOS)
local raiz = vim.fs.dirname(vim.fs.dirname(vim.fs.abspath(debug.getinfo(1, 'S').source:sub(2))))
vim.opt.rtp:prepend(raiz)
local tema = require('tema')
local c, ansi, cursor = tema.cores, tema.ansi, tema.cursor
local NOMES = { 'black', 'red', 'green', 'yellow', 'blue', 'magenta', 'cyan', 'white' }

local function gravar(caminho, linhas)
  caminho = raiz .. '/terminais/' .. caminho
  vim.fn.mkdir(vim.fs.dirname(caminho), 'p')
  vim.fn.writefile(type(linhas) == 'string' and vim.split(linhas, '\n') or linhas, caminho)
end

-- Ghostty
local l = { '# Yandevim para o Ghostty' }
for i, cor in ipairs(ansi) do l[#l + 1] = ('palette = %d=%s'):format(i - 1, cor) end
vim.list_extend(l, { 'background = ' .. c.bg, 'foreground = ' .. c.fg, 'cursor-color = ' .. cursor, 'cursor-text = ' .. c.bg,
  'selection-background = ' .. c.region, 'selection-foreground = ' .. c.fg })
gravar('ghostty/yandevim', l)

-- kitty
l = { '# Yandevim para o kitty', 'background ' .. c.bg, 'foreground ' .. c.fg, 'cursor ' .. cursor, 'cursor_text_color ' .. c.bg,
  'selection_background ' .. c.region, 'selection_foreground ' .. c.fg, 'url_color ' .. c.red,
  'active_border_color ' .. c.red, 'inactive_border_color ' .. c.border, 'bell_border_color ' .. c.yellow,
  'active_tab_background ' .. c.bar, 'active_tab_foreground ' .. c.fg, 'inactive_tab_background ' .. c.bar_off, 'inactive_tab_foreground ' .. c.fg_bar_off, 'tab_bar_background ' .. c.bg }
for i, cor in ipairs(ansi) do l[#l + 1] = ('color%d %s'):format(i - 1, cor) end
gravar('kitty/yandevim.conf', l)

-- Alacritty
l = { '# Yandevim para o Alacritty', '[colors.primary]', ('background = "%s"'):format(c.bg), ('foreground = "%s"'):format(c.fg),
  '', '[colors.cursor]', ('cursor = "%s"'):format(cursor), ('text = "%s"'):format(c.bg),
  '', '[colors.selection]', ('background = "%s"'):format(c.region), ('text = "%s"'):format(c.fg) }
for k, grupo in ipairs { 'normal', 'bright' } do
  vim.list_extend(l, { '', ('[colors.%s]'):format(grupo) })
  for i, nome in ipairs(NOMES) do l[#l + 1] = ('%s = "%s"'):format(nome, ansi[(k - 1) * 8 + i]) end
end
gravar('alacritty/yandevim.toml', l)

local CABECA = '<?xml version="1.0" encoding="UTF-8"?>\n<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">\n<plist version="1.0">\n<dict>\n'
local function partes(cor) return tonumber(cor:sub(2, 3), 16) / 255, tonumber(cor:sub(4, 5), 16) / 255, tonumber(cor:sub(6, 7), 16) / 255 end

-- iTerm2
local cores = { ['Background Color'] = c.bg, ['Foreground Color'] = c.fg, ['Bold Color'] = c.fg, ['Cursor Color'] = cursor, ['Cursor Text Color'] = c.bg,
  ['Selection Color'] = c.region, ['Selected Text Color'] = c.fg, ['Link Color'] = c.red, ['Cursor Guide Color'] = c.line, ['Badge Color'] = c.goal }
for i, cor in ipairs(ansi) do cores[('Ansi %d Color'):format(i - 1)] = cor end
local x = CABECA
for _, nome in ipairs(vim.fn.sort(vim.tbl_keys(cores))) do
  local r, g, b = partes(cores[nome])
  x = x .. ('\t<key>%s</key>\n\t<dict>\n\t\t<key>Alpha Component</key>\n\t\t<real>1</real>\n\t\t<key>Blue Component</key>\n\t\t<real>%.6f</real>\n\t\t<key>Color Space</key>\n\t\t<string>sRGB</string>\n\t\t<key>Green Component</key>\n\t\t<real>%.6f</real>\n\t\t<key>Red Component</key>\n\t\t<real>%.6f</real>\n\t</dict>\n'):format(nome, b, g, r)
end
gravar('iterm2/Yandevim.itermcolors', x .. '</dict>\n</plist>')

-- Terminal da Apple: cada cor é um NSColor arquivado, e só o próprio macOS monta isso.
if vim.fn.has('mac') == 0 then return end
cores = { BackgroundColor = c.bg, TextColor = c.fg, TextBoldColor = c.fg, CursorColor = cursor, SelectionColor = c.region }
for i, cor in ipairs(ansi) do
  local nome = NOMES[(i - 1) % 8 + 1]
  cores[('ANSI%s%sColor'):format(i > 8 and 'Bright' or '', nome:sub(1, 1):upper() .. nome:sub(2))] = cor
end
local entrada = {}
for nome, cor in pairs(cores) do entrada[nome] = { partes(cor) } end
local r = vim.system({ 'osascript', '-l', 'JavaScript', '-e', [[
ObjC.import('AppKit')
function run(argv) {
  const cores = JSON.parse(argv[0]), saida = {}
  for (const n in cores) {
    const cor = $.NSColor.colorWithSRGBRedGreenBlueAlpha(...cores[n], 1)
    saida[n] = $.NSKeyedArchiver.archivedDataWithRootObjectRequiringSecureCodingError(cor, true, null).base64EncodedStringWithOptions(0).js
  }
  return JSON.stringify(saida)
}]], vim.json.encode(entrada) }, { text = true }):wait()
assert(r.code == 0, r.stderr)
local dados = vim.json.decode(r.stdout)
x = CABECA
for _, nome in ipairs(vim.fn.sort(vim.tbl_keys(dados))) do x = x .. ('\t<key>%s</key>\n\t<data>%s</data>\n'):format(nome, dados[nome]) end
gravar('terminal-app/Yandevim.terminal', x .. '\t<key>ProfileCurrentVersion</key>\n\t<real>2.07</real>\n\t<key>name</key>\n\t<string>Yandevim</string>\n\t<key>type</key>\n\t<string>Window Settings</string>\n</dict>\n</plist>')
