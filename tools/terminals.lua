-- Generates the terminal themes in terminals/, with the colors from lua/yandevim/theme.lua.
-- Each Yandevim has one. The redhead's is the one with no suffix, because it came first.
-- Usage: nvim --clean -l tools/terminals.lua  (the Apple Terminal one only comes out on macOS)
local root = vim.fs.dirname(vim.fs.dirname(vim.fs.abspath(debug.getinfo(1, 'S').source:sub(2))))
vim.opt.rtp:prepend(root)
local theme = require('yandevim.theme')
local NAMES = { 'black', 'red', 'green', 'yellow', 'blue', 'magenta', 'cyan', 'white' }

local function save(path, lines)
  path = root .. '/terminals/' .. path
  vim.fn.mkdir(vim.fs.dirname(path), 'p')
  vim.fn.writefile(type(lines) == 'string' and vim.split(lines, '\n') or lines, path)
end

local HEADER = '<?xml version="1.0" encoding="UTF-8"?>\n<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">\n<plist version="1.0">\n<dict>\n'
local function parts(color) return tonumber(color:sub(2, 3), 16) / 255, tonumber(color:sub(4, 5), 16) / 255, tonumber(color:sub(6, 7), 16) / 255 end

for _, girl in ipairs { 'redhead', 'neighbor', 'goth' } do
local c, ansi, cursor = theme.themes[girl].colors, theme.themes[girl].ansi, theme.themes[girl].cursor
local suffix = girl == 'redhead' and '' or '-' .. girl
local title = 'Yandevim' .. (girl == 'redhead' and '' or ' ' .. theme.NAMES[girl])

-- Ghostty
local l = { '# ' .. title .. ' for Ghostty' }
for i, color in ipairs(ansi) do l[#l + 1] = ('palette = %d=%s'):format(i - 1, color) end
vim.list_extend(l, { 'background = ' .. c.bg, 'foreground = ' .. c.fg, 'cursor-color = ' .. cursor, 'cursor-text = ' .. c.bg,
  'selection-background = ' .. c.region, 'selection-foreground = ' .. c.fg })
save('ghostty/yandevim' .. suffix, l)

-- kitty
l = { '# ' .. title .. ' for kitty', 'background ' .. c.bg, 'foreground ' .. c.fg, 'cursor ' .. cursor, 'cursor_text_color ' .. c.bg,
  'selection_background ' .. c.region, 'selection_foreground ' .. c.fg, 'url_color ' .. c.accent,
  'active_border_color ' .. c.accent, 'inactive_border_color ' .. c.border, 'bell_border_color ' .. c.yellow,
  'active_tab_background ' .. c.bar, 'active_tab_foreground ' .. c.fg, 'inactive_tab_background ' .. c.bar_off, 'inactive_tab_foreground ' .. c.fg_bar_off, 'tab_bar_background ' .. c.bg }
for i, color in ipairs(ansi) do l[#l + 1] = ('color%d %s'):format(i - 1, color) end
save('kitty/yandevim' .. suffix .. '.conf', l)

-- Alacritty
l = { '# ' .. title .. ' for Alacritty', '[colors.primary]', ('background = "%s"'):format(c.bg), ('foreground = "%s"'):format(c.fg),
  '', '[colors.cursor]', ('cursor = "%s"'):format(cursor), ('text = "%s"'):format(c.bg),
  '', '[colors.selection]', ('background = "%s"'):format(c.region), ('text = "%s"'):format(c.fg) }
for k, group in ipairs { 'normal', 'bright' } do
  vim.list_extend(l, { '', ('[colors.%s]'):format(group) })
  for i, name in ipairs(NAMES) do l[#l + 1] = ('%s = "%s"'):format(name, ansi[(k - 1) * 8 + i]) end
end
save('alacritty/yandevim' .. suffix .. '.toml', l)


-- iTerm2
local colors = { ['Background Color'] = c.bg, ['Foreground Color'] = c.fg, ['Bold Color'] = c.fg, ['Cursor Color'] = cursor, ['Cursor Text Color'] = c.bg,
  ['Selection Color'] = c.region, ['Selected Text Color'] = c.fg, ['Link Color'] = c.accent, ['Cursor Guide Color'] = c.line, ['Badge Color'] = c.goal }
for i, color in ipairs(ansi) do colors[('Ansi %d Color'):format(i - 1)] = color end
local x = HEADER
for _, name in ipairs(vim.fn.sort(vim.tbl_keys(colors))) do
  local r, g, b = parts(colors[name])
  x = x .. ('\t<key>%s</key>\n\t<dict>\n\t\t<key>Alpha Component</key>\n\t\t<real>1</real>\n\t\t<key>Blue Component</key>\n\t\t<real>%.6f</real>\n\t\t<key>Color Space</key>\n\t\t<string>sRGB</string>\n\t\t<key>Green Component</key>\n\t\t<real>%.6f</real>\n\t\t<key>Red Component</key>\n\t\t<real>%.6f</real>\n\t</dict>\n'):format(name, b, g, r)
end
save('iterm2/' .. title .. '.itermcolors', x .. '</dict>\n</plist>')

-- Apple Terminal: each color is an archived NSColor, and only macOS itself can build that.
if vim.fn.has('mac') == 1 then
colors = { BackgroundColor = c.bg, TextColor = c.fg, TextBoldColor = c.fg, CursorColor = cursor, SelectionColor = c.region }
for i, color in ipairs(ansi) do
  local name = NAMES[(i - 1) % 8 + 1]
  colors[('ANSI%s%sColor'):format(i > 8 and 'Bright' or '', name:sub(1, 1):upper() .. name:sub(2))] = color
end
local input = {}
for name, color in pairs(colors) do input[name] = { parts(color) } end
local r = vim.system({ 'osascript', '-l', 'JavaScript', '-e', [[
ObjC.import('AppKit')
function run(argv) {
  const cores = JSON.parse(argv[0]), saida = {}
  for (const n in cores) {
    const cor = $.NSColor.colorWithSRGBRedGreenBlueAlpha(...cores[n], 1)
    saida[n] = $.NSKeyedArchiver.archivedDataWithRootObjectRequiringSecureCodingError(cor, true, null).base64EncodedStringWithOptions(0).js
  }
  return JSON.stringify(saida)
}]], vim.json.encode(input) }, { text = true }):wait()
assert(r.code == 0, r.stderr)
local data = vim.json.decode(r.stdout)
x = HEADER
for _, name in ipairs(vim.fn.sort(vim.tbl_keys(data))) do x = x .. ('\t<key>%s</key>\n\t<data>%s</data>\n'):format(name, data[name]) end
save('terminal-app/' .. title .. '.terminal', x .. '\t<key>ProfileCurrentVersion</key>\n\t<real>2.07</real>\n\t<key>name</key>\n\t<string>' .. title .. '</string>\n\t<key>type</key>\n\t<string>Window Settings</string>\n</dict>\n</plist>')
end
end
