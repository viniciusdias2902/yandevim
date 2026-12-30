-- Tests Yandevim in a real Neovim, with its data in a temporary folder and a fake API.
-- Usage: nvim --clean -l test/all.lua   (the plugins have to be installed)
local root = vim.fs.dirname(vim.fs.dirname(vim.fs.normalize(vim.fn.fnamemodify(arg[0], ':p'))))
local part, PARTS = tonumber(arg[1]), 8

-- With no argument, this process only splits the work.
if not part then
  local procs, bad = {}, false
  for i = 1, PARTS do procs[i] = vim.system({ 'sh', '-c', 'ulimit -t 60; exec "$0" "$@"', vim.v.progpath, '--clean', '-l', arg[0], tostring(i) }, { text = true }) end
  for _, p in ipairs(procs) do local r = p:wait(58000); io.write(r.stdout, r.stderr); bad = bad or r.code ~= 0 end
  io.write(bad and '✗ there are failures\n' or '✓ all good\n')
  io.stdout:flush() os.exit(bad and 1 or 0)
end
local n, failures, tmp = 0, 0, vim.fn.tempname()
vim.fn.mkdir(tmp, 'p')
local last = 'the start'
-- A Neovim stuck on a prompt stops answering: better to say where than to wait forever.
vim.uv.new_timer():start(50000, 0, function() io.write(('✗ part %d stopped after "%s"\n'):format(part, last)) io.stdout:flush() os.exit(1) end)
local function expect(name, ok, extra)
  n = n + 1
  last = name
  if not ok then failures = failures + 1; io.write('✗ ', name, extra and '\n' .. extra or '', '\n') end
end
package.path = root .. '/lua/?.lua;' .. root .. '/lua/?/init.lua;' .. package.path

if part == 1 then
-- ── Without a screen ──────────────────────────────────────────────────────
local mood, picture, figure, theme = require('yandevim.mood'), require('yandevim.picture'), require('yandevim.figure'), require('yandevim.theme')
local film, image = require('yandevim.film'), require('yandevim.image')
local now = os.time { year = 2026, month = 12, day = 29, hour = 10 }
local function days(list) local d = {} for k, v in pairs(list) do d['2026-12-' .. k] = v end return d end
local m = mood.measure({}, 0, now)
expect('the first time', m.fresh and m.mood == 'suspicious' and m.away == 0)
expect('another editor makes her furious', mood.measure({}, 1, now).mood == 'furious')
m = mood.measure(days { ['28'] = 40, ['27'] = 40, ['26'] = 40 }, 0, now)
expect('regular use makes her happy', m.streak == 4 and m.week == 120 and m.mood == 'happy', vim.inspect(m))
expect('a lot of use makes up for a rival installed', mood.measure(days { ['28'] = 90, ['27'] = 90, ['26'] = 90, ['25'] = 60 }, 1, now).mood == 'happy')
m = mood.measure(days { ['24'] = 60 }, 0, now)
expect('disappearing has a price', m.away == 4 and m.streak == 1 and m.mood == 'furious', vim.inspect(m))
expect('finishing the course makes her happy', mood.measure({}, 0, now, 1).mood == 'happy' and mood.measure({}, 0, now, 0.99).mood ~= 'happy')
expect('today does not count as away', mood.measure(days { ['28'] = 1 }, 0, now).away == 0)

for _, girl in ipairs(figure.GIRLS) do
  expect(girl .. ' has a palette', #picture.palette(girl) == 63)
  for _, name in ipairs { 'calm', 'close', 'impatient', 'knife', 'laughing', 'teacher', 'teacher_impatient', 'teacher_knife', 'teacher_laughing', 'arrows', 'putaway', 'blood', 'putaway_blood' } do
    local ok, s = pcall(film.open, girl .. '-' .. name)
    expect(('%s: the scene %s opens'):format(girl, name), ok and s.n == (name:match('^putaway') and 24 or 94) and s.size == 480, s)
    for _, octants in ipairs { true, false } do
      local lines = picture.cells(girl, name, 8, 48, 20, { octants = octants, talking = true })
      local right, painted = #lines == 20, 0
      for _, line in ipairs(lines) do
        local w = 0
        for _, p in ipairs(line) do
          local n = vim.fn.strdisplaywidth(p[1])
          w = w + n
          if p[2] or p[3] then painted = painted + n end
          right = right and (p[2] or 1) <= 63 and (p[3] or 1) <= 63
        end
        right = right and w == 48
      end
      expect(('%s, %s: the picture is whole, with %s'):format(girl, name, octants and 'octants' or 'quadrants'), right and painted > 300 and painted < 900, painted)
    end
  end
end
do
  -- Each film to its last picture: one wrong bit in the middle and the end does not match
  local s = film.open('goth-putaway')
  film.seek(s, s.n - 1)
  local z, colors = s.size, {}
  for i = 0, z * z - 1 do colors[s.points[i]] = true end
  expect('the last picture has only colors of the palette', vim.tbl_count(colors) > 20 and math.max(unpack(vim.tbl_keys(colors))) <= 63)
  expect('and the film was read to the end', s.length - s.pos < 8, s.length - s.pos)
  local again = require('ffi').string(s.points, z * z)
  film.seek(s, 3) film.seek(s, s.n - 1)
  expect('going back gives the same picture', require('ffi').string(s.points, z * z) == again)
  -- Leaving a scene halfway, with a picture half made, and coming back
  local fresh = film.open('goth-arrows')
  local want = require('ffi').string(film.seek(fresh, 14).points, z * z)
  package.loaded['yandevim.film'] = nil
  local other = require('yandevim.film')
  s = other.seek(other.open('goth-arrows'), 9)
  other.ahead('goth-arrows', false, 20)
  for _ = 1, 400 do if other.ahead('goth-arrows', true, 5) then break end end
  other.seek(s, 0)
  expect('a scene left halfway continues right', require('ffi').string(other.seek(s, 14).points, z * z) == want)
  film.path = tmp
  local f = assert(io.open(root .. '/data/yande/goth-calm.film', 'rb'))
  local short = assert(io.open(tmp .. '/short.film', 'wb'))
  short:write(f:read(5000))
  short:close()
  f:close()
  expect('a file that ends too early is an error, not a freeze', not pcall(function() film.seek(film.open('short'), 93) end))
  film.path = root .. '/data/yande'

  -- The image, as the terminal receives it
  local sent = {}
  vim.api.nvim_ui_send = function(text) sent[#sent + 1] = text end
  local lines = image.cells('goth', 'calm', 0, 48, 20, { see_through = true })
  local data = {}
  for head, piece in sent[1]:gmatch('\27_G([^;\27]*);?([^\27]*)\27\\') do data[#data + 1] = piece; expect('no piece is bigger than the terminal accepts', #piece <= 4096 and head:find('q=2')) end
  local png = vim.base64.decode(table.concat(data))
  expect('the image is a whole PNG', png:sub(1, 8) == '\137PNG\r\n\26\n' and png:sub(-8, -5) == 'IEND')
  local right, painted = #lines == 20, 0
  for _, line in ipairs(lines) do
    local w = 0
    for _, p in ipairs(line) do w = w + vim.fn.strdisplaywidth(p[1]); if p.cells then painted = painted + #p.cells end end
    right = right and w == 48
  end
  expect('each piece of the image takes one cell', right and painted > 300 and painted < 900, painted)
  image.cells('goth', 'calm', 0, 48, 20, {})
  expect('the same picture is not sent twice', #sent == 1)
  image.cells('goth', 'calm', 0, 48, 20, { alpha = 0.5 })
  expect('fading sends it again, in the same place', #sent == 2 and sent[2]:match('i=(%d+)') == sent[1]:match('i=(%d+)'))
  image.clean(true)
  expect('on leaving, the terminal gets its memory back', sent[3]:find('a=d', 1, true) ~= nil)
end

local function luminance(h)
  local out = {}
  for i = 2, 6, 2 do local v = tonumber(h:sub(i, i + 1), 16) / 255; out[#out + 1] = v <= 0.03928 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4 end
  return 0.2126 * out[1] + 0.7152 * out[2] + 0.0722 * out[3]
end
for _, name in ipairs(theme.ORDER) do
  local colors, ansi = theme.themes[name].colors, theme.themes[name].ansi
  local function contrast(a, b) a, b = luminance(colors[a] or a), luminance(colors[b] or b); return (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05) end
  for _, c in ipairs { 'fg', 'fg_dim', 'fg_alt', 'accent', 'red', 'green', 'yellow', 'blue', 'teal', 'keyword', 'string', 'regexp', 'comment', 'constant', 'fnname', 'property', 'type', 'builtin' } do
    expect(('%s: contrast of %s'):format(name, c), contrast(c, 'bg') >= 7, contrast(c, 'bg'))
  end
  for _, p in ipairs { { 'fg', 'bar' }, { 'fg_bar_off', 'bar_off' }, { 'fg', 'line' }, { 'on_goal', 'goal' }, { 'fg', 'pick' }, { 'fg', 'region' }, { 'fg', 'popup' }, { 'fg', 'search' }, { 'fg', 'removed' }, { 'fg', 'added' } } do
    expect(('%s: contrast %s/%s'):format(name, p[1], p[2]), contrast(p[1], p[2]) >= 7, contrast(p[1], p[2]))
  end
  -- This gray is the one of Modus Vivendi itself, so there it stays.
  expect(name .. ': dim text over the dim background', contrast('fg_dim', 'dim') >= (name == 'modus' and 5.5 or 7), contrast('fg_dim', 'dim'))
  -- Color 0 is a background. Color 8 is for dim text.
  expect(name .. ' has the 16 colors', #ansi == 16)
  for i, color in ipairs(ansi) do if i > 1 then expect(('%s: contrast of color %d of the terminal'):format(name, i - 1), contrast(color, 'bg') >= (i == 9 and 5.5 or 7), contrast(color, 'bg')) end end
  for key in pairs(theme.themes.redhead.colors) do expect(name .. ' has ' .. key, colors[key] ~= nil) end
  if name ~= 'modus' then
    local suffix = name == 'redhead' and '' or '-' .. name
    for _, f in ipairs { 'ghostty/yandevim' .. suffix, 'kitty/yandevim' .. suffix .. '.conf', 'alacritty/yandevim' .. suffix .. '.toml' } do
      local text = table.concat(vim.fn.readfile(root .. '/terminals/' .. f), '\n')
      for i, color in ipairs(ansi) do expect(f .. ' has color ' .. i - 1, text:find(color, 1, true)) end
      expect(f .. ' has the background', text:find(colors.bg, 1, true))
    end
  end
end

local ps = require('yandevim.rivals').from_processes
expect('sees VS Code open on macOS', vim.deep_equal(ps('/sbin/launchd\n/Applications/Visual Studio Code.app/Contents/MacOS/Code\n'), { 'VS Code' }))
expect('Obsidian counts too', vim.deep_equal(ps('/Applications/Obsidian.app/Contents/MacOS/Obsidian\n/Applications/Obsidian.app/Contents/Frameworks/Obsidian Helper.app/Contents/MacOS/Obsidian Helper\n'), { 'Obsidian' }) and vim.deep_equal(ps('obsidian\n'), { 'Obsidian' }))
expect('and on Linux', vim.deep_equal(ps('systemd\ncode\nzeditor\n'), { 'VS Code', 'Zed' }))
expect('without mistaking it for others', #ps('/Applications/MaCursor.app/Contents/MacOS/MaCursor\n/Applications/Visual Studio Code.app/Contents/Frameworks/x\ncodesign\n') == 0)

-- A name that is not local by mistake, as when a function moves to another file, only fails when that line runs.
local GLOBALS = {}
for _, name in ipairs(vim.split('vim require pairs ipairs type tonumber tostring pcall unpack string table math setmetatable assert error select next package os io debug coroutine Snacks', ' ')) do GLOBALS[name] = true end
for name in vim.fs.dir(root .. '/lua', { depth = 4 }) do if name:match('%.lua$') and not name:match('personal') then
  local listing = {}
  require('jit.bc').dump(assert(loadfile(root .. '/lua/' .. name)), { write = function(_, ...) vim.list_extend(listing, { ... }) end, flush = function() end, close = function() end }, true)
  for kind, global in table.concat(listing):gmatch('(G[GS]ET)[^\n]*; "([%w_]+)"') do expect(('%s: %s of the global %s'):format(name, kind, global), kind == 'GGET' and GLOBALS[global]) end
end end

-- She only threatens. She writes her own data and, only when asked, renames notes and saves pasted images.
-- The only programs are curl, claude, codex, the login, ps and the ones for the images of the notes.
for name, kind in vim.fs.dir(root .. '/lua/yandevim', { depth = 2 }) do if kind == 'file' then
  local code = table.concat(vim.fn.readfile(root .. '/lua/yandevim/' .. name), '\n')
  for _, bad in ipairs { 'os%.remove', 'os%.execute', 'io%.popen', 'fs_unlink', 'fs_rmdir', 'vim%.fn%.delete', 'vim%.fs%.rm', 'vim%.fn%.system', 'vim%.cmd[^\n]*!' } do
    expect(name .. ' does not use ' .. bad, not code:find(bad))
  end
end end

end

-- ── On screen ─────────────────────────────────────────────────────────────
vim.fn.mkdir(tmp .. '/config', 'p') vim.uv.fs_symlink(root, tmp .. '/config/yandevim') -- tests this tree, not the installed one
-- The tests read the screen in Portuguese, which goes through the translations. Part 7 tests the choice of language.
vim.fn.writefile({ '{"language":"pt","speech":"pt"}' }, tmp .. '/settings.json')
local requests = tmp .. '/requests'
local port
local server = vim.fn.jobstart({ 'python3', root .. '/test/server.py', requests }, { on_stdout = function(_, d) port = port or tonumber(d[1]) end })
vim.wait(10000, function() return port end, 20)

local function open(api_key, columns, lines, prepare, args, cwd)
  local id = vim.fn.jobstart(vim.list_extend({ vim.v.progpath, '--embed', '--cmd', 'lua ' .. (prepare or '') }, args or {}), { rpc = true, cwd = cwd or tmp, env = {
    NVIM_APPNAME = 'yandevim', XDG_CONFIG_HOME = tmp .. '/config', XDG_STATE_HOME = tmp .. '/state', NVIM_LOG_FILE = tmp .. '/log', ANTHROPIC_API_KEY = api_key, ANTHROPIC_AUTH_TOKEN = '', PATH = tmp .. '/bin:/usr/bin:/bin:/opt/homebrew/bin',
  } })
  local t = { id = id }
  function t.rq(...) return vim.rpcrequest(id, ...) end
  function t.lua(c, ...) return t.rq('nvim_exec_lua', c, { ... }) end
  function t.screen() return t.lua([[vim.cmd.redraw() local o = {} for y = 1, vim.o.lines do local s = '' for x = 1, vim.o.columns do s = s .. vim.fn.screenstring(y, x) end o[y] = (s:gsub('%s+$', '')) end return table.concat(o, '\n')]]) end
  function t.sees(text, ms) return vim.wait(ms or 5000, function() return t.screen():find(text, 1, true) ~= nil end, 40) end
  function t.close() vim.fn.jobstop(id) end
  t.rq('nvim_ui_attach', columns or 140, lines or 37, { rgb = true })
  vim.wait(15000, function() return t.lua([[return vim.v.vim_did_enter == 1]]) end, 30)
  return t
end
-- The completion plugin checks and downloads a file on startup. A test interrupted halfway would leave it broken.
-- The tests use their own data files, so they do not count as use.
local setup_code = ([[package.preload['config.personal'] = function() vim.g.personal = vim.g.colors_name return {} end package.preload['yandevim.rivals'] = function() return { search = function() return RIVALS end, running = function(cb) cb(RUNNING or {}) end } end
  local before = require
  function require(name)
    local fresh = not package.loaded[name]
    local r = before(name)
    if fresh and name == 'yandevim.mood' then r.path, r.legacy = '%s/mood' .. #RIVALS .. '.json', LEGACY and LEGACY .. '/yande.json' or '' end
    if fresh and name == 'config.yande' then r.drawing = DRAWING or 'text' end
    if fresh and name == 'yandevim.settings' then r.path = SETTINGS or '%s/settings.json' end
    if fresh and name == 'blink.cmp.fuzzy.download' then r.ensure_downloaded = function(cb) cb(nil, 'lua') end end
    if fresh and name == 'yandevim.chat' then r.url = 'http://127.0.0.1:%d/v1/messages' end
    if fresh and name == 'yandevim.records' then r.path, r.course, r.legacy = '%s/practice.json', '', LEGACY and LEGACY .. '/pratica.json' or '' end
    return r
  end]]):format(tmp, tmp, port, tmp):gsub('\n%s*', ' ')
local with_rival = "RIVALS = { { name = 'VS Code', path = '/Applications/Visual Studio Code.app' } } " .. setup_code
local without_rival = 'RIVALS = {} ' .. setup_code

local t
if part == 2 then
t = open('', nil, nil, with_rival)
expect('the homepage opens', t.sees('██╗   ██╗ █████╗') and t.sees('abrir pasta'), t.screen())
expect('she threatens VS Code', t.sees('rm -rf "/Applications/Visual Studio Code.app"') and t.sees('furiosa'), t.screen())
expect('the personal file comes last', t.lua('return vim.g.personal') == 'yandere')
expect('the theme is the red one', t.lua('return vim.g.colors_name') == 'yandere')
expect('without a key, no request goes out', vim.fn.filereadable(requests) == 0)
local frames = {}
vim.wait(4500, function() frames[t.lua([[return table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), '\n'):gsub('[%w%p ]', '')]])] = true; return false end, 50)
expect('she moves', vim.tbl_count(frames) >= 3, vim.tbl_count(frames) .. ' frames')
local line = t.lua('return vim.fn.line(".")')
t.rq('nvim_input', '2j'); vim.wait(100)
expect('j moves through the menu', t.lua('return vim.fn.line(".")') == line + 2)
local function scene() return t.lua([[return require('yandevim.figure').playing() or 'normal']]) end
t.rq('nvim_input', '<Up>'); vim.wait(300)
expect('an arrow still moves, and she takes the knife', t.lua('return vim.fn.line(".")') == line + 1 and scene() == 'arrows')
expect('and says something about it', t.lua([[local y = require('yandevim.session') return vim.tbl_contains(require('yandevim.lang').words('pt').speech.arrows, y.state.saying)]]))
t.rq('nvim_input', 'k'); vim.wait(200)
expect('k makes her put it away', scene() == 'putaway')
expect('and she goes back to normal', vim.wait(5000, function() return t.lua([[return require('yandevim.arrows').state == nil]]) end, 50) and vim.wait(1000, function() return scene() == 'normal' end, 30))
expect('with no window over the homepage', t.lua('return #vim.api.nvim_list_wins()') == 1)
t.rq('nvim_input', 'gg'); vim.wait(100); t.rq('nvim_input', 'c'); vim.wait(300)
t.rq('nvim_input', 'oi<CR>')
expect('without a key she complains', vim.wait(5000, function() local s = t.screen() return s:find('ensaiei') or s:find('IA') or s:find('Claude') end, 40) and t.sees('você: oi'), t.screen())
t.lua([[RUNNING = { 'VS Code' }]])
expect('she catches VS Code open', vim.wait(9000, function() return t.lua([[local y = require('yandevim.session') return #y.running == 1 and y.state.saying:find('VS Code') ~= nil and y.state.you == nil]]) end, 50) and t.sees('furiosa'), t.screen())
t.lua([[RUNNING = {} require('yandevim.watch').look()]])
expect('and calms down when it closes', t.lua([[local y = require('yandevim.session') return #y.running == 0 and (y.state.saying:find('Fechou') or y.state.saying:find('morreu')) ~= nil]]))
t.rq('nvim_input', '<Esc>n'); vim.wait(300)
t.lua([[vim.cmd('doautocmd FocusLost') NOTICES = {} vim.notify = function(m) NOTICES[#NOTICES + 1] = m end RUNNING = { 'VS Code' } require('yandevim.watch').look()]])
expect('out of the homepage, the notice waits for you to come back', t.lua('return #NOTICES') == 0)
t.lua([[vim.cmd('doautocmd FocusGained') require('yandevim.watch').look()]])
expect('and shows up only once', t.lua('return #NOTICES') == 1 and t.lua('return NOTICES[1]'):find('VS Code') ~= nil)
t.lua([[RUNNING = {} require('yandevim.watch').look()]])
expect('a new file is back to normal', t.lua([[return vim.wo.number and vim.bo.filetype == '' and vim.bo.modifiable]]))
t.rq('nvim_input', ' h'); vim.wait(300)
expect('Space h goes back to her', t.lua('return vim.bo.filetype') == 'yandevim')
t.rq('nvim_input', 'o')
expect('open folder asks which one', t.sees('Abrir pasta'), t.screen())
vim.fn.mkdir(tmp .. '/project'); vim.fn.writefile({ 'x' }, tmp .. '/project/found.txt')
t.rq('nvim_input', '<C-u>' .. tmp .. '/project<CR>')
expect('and shows her files', t.sees('found.txt'), t.screen())
expect('no errors', t.lua([[return vim.v.errmsg]]) == '', t.lua([[return vim.fn.execute('messages')]]))
t.close()

t = open('', nil, nil, "RUNNING = { 'VS Code' } " .. with_rival)
expect('starts furious if it is already open', vim.wait(5000, function() return t.lua([[local y = require('yandevim.session') return #y.running == 1 and y.state.saying:find('VS Code') ~= nil]]) end, 40) and t.sees('furiosa'), t.screen())
t.close()

end
if part == 3 then
-- Questions in the middle of the code
t = open('test-key', nil, nil, without_rival)
vim.wait(8000, function() return t.sees('Até o coração parou.', 50) and not t.lua([[return require('yandevim.chat').busy]]) end, 40)
vim.fn.writefile({ 'local a = 1', 'local function soma(x, y)', '  return x + y', 'end' }, tmp .. '/soma.lua')
vim.fn.writefile({ 'SENHA=abc123' }, tmp .. '/.env')
local function last_request() return vim.json.decode(vim.fn.readfile(requests)[#vim.fn.readfile(requests)]).body.messages end
local function question(keys, text)
  local n0 = #vim.fn.readfile(requests)
  t.rq('nvim_input', keys); vim.wait(400); t.rq('nvim_input', text .. '<CR>')
  vim.wait(6000, function() return #vim.fn.readfile(requests) > n0 end, 40)
  vim.wait(5000, function() return not t.lua([[return require('yandevim.chat').busy]]) end, 40)
  local m = last_request()
  return m[#m].content
end
t.rq('nvim_command', 'edit ' .. tmp .. '/soma.lua'); t.rq('nvim_win_set_cursor', 0, { 2, 6 })
-- The arrows, over the code
local function visit() return t.lua([[local n = 0 for _, w in ipairs(vim.api.nvim_list_wins()) do if vim.bo[vim.api.nvim_win_get_buf(w)].filetype == 'yandevim-visit' then n = n + 1 end end return { n, require('yandevim.arrows').state or 'away' }]]) end
t.rq('nvim_input', 'l'); vim.wait(200)
expect('with the letters she stays away', visit()[1] == 0)
t.rq('nvim_input', ':<Up><Esc>'); vim.wait(200)
expect('on the command line there is no other way than the arrows', visit()[1] == 0)
t.rq('nvim_input', '<Right>'); vim.wait(300)
expect('with an arrow she comes, with something to say', visit()[1] == 2 and visit()[2] == 'angry', vim.inspect(visit()))
expect('and the cursor stays in the code', t.lua([[return vim.fn.expand('%:t') .. vim.fn.line('.')]]) == 'soma.lua2')
t.rq('nvim_input', 'fj'); vim.wait(200)
expect('a letter that is being searched is not a movement', visit()[2] == 'angry')
t.rq('nvim_input', 'ij<Left><Right><Esc>u'); vim.wait(200)
expect('nor is one that is being typed', visit()[2] == 'angry')
t.rq('nvim_input', 'h'); vim.wait(300)
expect('h makes her put the knife away', visit()[2] == 'calming')
expect('and she leaves little by little', vim.wait(4000, function() return visit()[2] == 'leaving' end, 40) and visit()[1] >= 1 and vim.wait(4000, function() return visit()[2] == 'away' end, 40) and visit()[1] == 0)
t.rq('nvim_input', 'i<Left><Right><Esc>'); vim.wait(300)
expect('while inserting text the arrows are free', visit()[2] == 'away')
-- And if you insist
local function dead() return t.lua([[return require('yandevim.arrows').dead]]) end
local function at() return t.lua([[return vim.fn.line('.') .. ':' .. vim.fn.col('.')]]) end
t.rq('nvim_input', 'gg<Down><Down><Down><Up><Up>'); vim.wait(300)
expect('many arrows at once are forgiven', not dead() and at():match('^2:'), at())
vim.wait(2600); t.rq('nvim_input', '<Down>'); vim.wait(300)
expect('going on with them is not', dead() and t.lua([[return require('yandevim.figure').playing()]]) == 'blood')
t.rq('nvim_input', 'gg0'); vim.wait(50); t.rq('nvim_input', '<Down><Right>'); vim.wait(200)
expect('from then on they do nothing', at() == '1:1', at())
t.rq('nvim_input', 'i<Right><Esc>'); vim.wait(200)
expect('but inserting text they still move', at() == '1:1' and t.lua([[return vim.fn.getline(1)]]) == 'local a = 1', at())
t.rq('nvim_input', 'i<Right><Right><Esc>'); vim.wait(200)
expect('one for each press', at() == '1:2', at())
t.rq('nvim_input', 'j'); vim.wait(300)
expect('the letters still move and send her away', at():match('^2:') and vim.wait(6000, function() return visit()[2] == 'away' end, 40), at())
t.rq('nvim_input', '<Up>'); vim.wait(300)
expect('a dead arrow brings her back, with the knife as it was', visit()[2] == 'angry' and at():match('^2:') and t.lua([[return require('yandevim.figure').playing()]]) == 'blood', at())
t.rq('nvim_input', 'l'); vim.wait(6000, function() return visit()[2] == 'away' end, 40)
t.lua([[require('yandevim').open()]]); vim.wait(200)
local item = t.lua([[return require('yandevim.homepage').item]])
t.rq('nvim_input', '<Down>'); vim.wait(200)
expect('on the homepage too', t.lua([[return require('yandevim.homepage').item]]) == item)
t.rq('nvim_input', 'j'); vim.wait(100)
expect('where j still works', t.lua([[return require('yandevim.homepage').item]]) == item + 1)
t.rq('nvim_command', 'edit ' .. tmp .. '/soma.lua'); vim.wait(6000, function() return visit()[2] == 'away' end, 40)
expect('no errors with the arrows', t.lua([[return vim.v.errmsg]]) == '' and visit()[1] == 0, t.lua([[return vim.fn.execute('messages')]]))
t.rq('nvim_win_set_cursor', 0, { 2, 6 })
local p1 = question(' y', 'como apago isto?')
expect('the question takes the code and the cursor', p1:find('como apago isto?', 1, true) and p1:find('>   2  local function soma', 1, true) and p1:find('Cursor on line 2 (marked with >), column 7, on top of "f"', 1, true), p1:sub(-900))
expect('and the configuration, with the keymaps', p1:find('<Space>e  Explorador', 1, true) and p1:find("map('H'", 1, true) and p1:find('grn', 1, true), p1:sub(1, 3000))
expect('the panel shows up with her face', t.sees('Até o coração parou.') and t.sees('Esc fecha') and t.lua([[return #vim.api.nvim_buf_get_extmarks(require('yandevim.panel').current.buf, -1, 0, -1, {})]]) > 100, t.screen())
expect('and the cursor stays in the code', t.lua([[return vim.fn.expand('%:t') .. vim.fn.line('.') .. vim.fn.mode()]]) == 'soma.lua2n')
local faces = {}
vim.wait(3500, function() faces[t.lua([[return table.concat(vim.api.nvim_buf_get_lines(require('yandevim.panel').current.buf, 0, -1, false), '\n')]])] = true return false end, 50)
expect('the face moves', vim.tbl_count(faces) >= 3, vim.tbl_count(faces) .. ' frames')
t.rq('nvim_input', '<Esc>'); vim.wait(200)
expect('Esc closes it', t.lua([[return require('yandevim.panel').current == nil and #vim.api.nvim_list_wins() == 1]]))
t.rq('nvim_input', ' Y'); vim.wait(200)
expect('Space Y shows it again', t.sees('Até o coração parou.'), t.screen())
local p2 = question('jVj y', 'e isto?')
expect('the selection goes along and the configuration is not repeated', p2:find('Selection (by lines): from line 3 to 4', 1, true) and not p2:find('<config>', 1, true), p2)
t.rq('nvim_command', 'edit ' .. tmp .. '/.env')
local p3 = question(' y', 'e aqui?')
expect('a .env is never sent', p3:find('e aqui?', 1, true) and not p3:find('abc123', 1, true), p3)
expect('no errors in the questions', t.lua([[return vim.v.errmsg]]) == '', t.lua([[return vim.fn.execute('messages')]]))
t.close()
end
if part == 4 then

t = open('test-key', nil, nil, without_rival)
expect('with a key she talks on startup', t.sees('Até o coração parou.'), t.screen())
expect('with no rival there is no threat', not t.screen():find('rm -rf', 1, true) and t.screen():find('desconfiada', 1, true), t.screen())
t.rq('nvim_input', 'c'); vim.wait(300)
t.rq('nvim_input', [[diz "oi" \o/<CR>]])
expect('the message goes out with quotes and backslashes', vim.wait(8000, function() return vim.fn.filereadable(requests) == 1 and #vim.fn.readfile(requests) == 2 end, 40), t.screen())
local p = vim.tbl_map(vim.json.decode, vim.fn.readfile(requests))
if p[2] then
  local msgs = p[2].body.messages
  expect('with the right text', msgs[3] and vim.endswith(msgs[3].content, [[diz "oi" \o/]]), vim.inspect(msgs))
  expect('and what she said goes back whole', msgs[2] and msgs[2].content[1].signature == 'abc' and msgs[2].content[2].text == [[Você voltou. "Eu" sabia\o. Até o coração parou.]], vim.inspect(msgs[2]))
  expect('the persona does not change halfway', p[1].body.system == p[2].body.system)
  expect('key, version and model', p[1].key == 'test-key' and p[1].version == '2026-10-21' and p[1].body.model == 'claude-opus-5-6')
end
vim.wait(5000, function() return not t.lua([[return require('yandevim.chat').busy]]) end, 40)
t.rq('nvim_input', 'c'); vim.wait(300); t.rq('nvim_input', 'error please<CR>')
expect('an API error shows up', t.sees('invalid x-api-key') and t.sees('conexão'), t.screen())
t.close()

-- A wrong copy of the file, in what Neovim keeps for the language servers
t = open('', nil, nil, without_rival)
t.lua([[
  vim.cmd('enew') vim.api.nvim_buf_set_lines(0, 0, -1, false, { 'one', 'two', 'three' })
  _G.opened = {}
  vim.lsp.start({ name = 'fake', cmd = function()
    return {
      request = function(method, _, done) done(nil, method == 'initialize' and { capabilities = { textDocumentSync = { openClose = true, change = 2 } } } or nil) return true, 1 end,
      notify = function(method, params) if method == 'textDocument/didOpen' then table.insert(_G.opened, params.textDocument.text) end return true end,
      is_closing = function() return false end, terminate = function() end,
    }
  end })
  vim.wait(1000, function() return #_G.opened > 0 end)
  function _G.copy()
    for i = 1, 9 do
      local name, groups = debug.getupvalue(require('vim.lsp._changetracking').init, i)
      if name == 'state_by_group' then for _, group in pairs(groups) do if group.buffers[vim.fn.bufnr()] then return group.buffers[vim.fn.bufnr()] end end end
    end
  end
  copy().lines, copy().refs = { 'old' }, 5]])
t.rq('nvim_input', 'Gofour'); vim.wait(400)
expect('a wrong copy gives no error', t.lua('return vim.v.errmsg') == '' and t.lua([[return vim.fn.getline('$')]]) == 'four', t.screen())
expect('the server receives the file again', t.lua('return _G.opened[#_G.opened]') == 'one\ntwo\nthree\nfour\n', t.lua('return vim.inspect(_G.opened)'))
expect('and the copy is right', t.lua('return vim.deep_equal(copy().lines, vim.api.nvim_buf_get_lines(0, 0, -1, false))'))
t.close()
end
if part == 5 then
-- With Claude Code installed, she uses the plan. This `claude` is a fake.
vim.fn.mkdir(tmp .. '/bin')
vim.fn.writefile({ '#!/bin/sh', 'd=' .. vim.fn.shellescape(tmp), 'm=$(cat)', '{ echo "key=[$ANTHROPIC_API_KEY]"; for a in "$@"; do echo "$a" | tr "\\n" " "; echo; done; echo "msg=$m"; echo ---; } >> "$d/claude.txt"',
  'case "$m" in *deslogar*) echo \'{"type":"result","is_error":true,"result":"Not logged in · Please run /login"}\'; exit 1;; esac',
  [[echo '{"type":"system","subtype":"init"}']], [[echo '{"type":"stream_event","event":{"type":"message_start"}}']],
  [[echo '{"type":"stream_event","event":{"type":"content_block_start","index":0,"content_block":{"type":"text","text":""}}}']],
  [[echo '{"type":"stream_event","event":{"type":"content_block_delta","index":0,"delta":{"type":"text_delta","text":"Pelo plano, meu bem."}}}']],
  [[echo '{"type":"result","is_error":false,"result":"Pelo plano, meu bem."}']] }, tmp .. '/bin/claude')
vim.uv.fs_chmod(tmp .. '/bin/claude', 493)
local before = 0
t = open('test-key', nil, nil, without_rival)
expect('with Claude Code she talks through the plan', t.sees('Pelo plano, meu bem.'), t.screen())
vim.wait(5000, function() return not t.lua([[return require('yandevim.chat').busy]]) end, 40)
t.rq('nvim_input', 'c'); vim.wait(300); t.rq('nvim_input', 'oi de novo<CR>')
local uses
vim.wait(8000, function()
  local text = table.concat(vim.fn.readfile(tmp .. '/claude.txt'), '\n') .. '\n'
  uses = vim.split(text, '\n---\n', { plain = true, trimempty = true })
  return select(2, text:gsub('\n%-%-%-\n', '')) == 2 -- both records complete
end, 40)
expect('the persona ends properly', uses[1]:find('É a primeira vez que a pessoa abre o editor. \n--model', 1, true) or uses[1]:find('nenhum. \n--model', 1, true), uses[1])
expect('with no key, no tools and no settings', uses[2] and uses[2]:find('key=[]', 1, true) and uses[2]:find('--tools \n \n', 1, true) and uses[2]:find('--safe-mode', 1, true) and uses[2]:find('msg=<config>', 1, true) and vim.endswith(uses[2], 'oi de novo'), vim.inspect(uses))
expect('the conversation goes on', uses[2] and uses[1]:match('%-%-session%-id%s+(%S+)') == uses[2]:match('%-%-resume%s+(%S+)') and uses[2]:match('%-%-resume%s+(%S+)') ~= nil, vim.inspect(uses))
vim.wait(5000, function() return not t.lua([[return require('yandevim.chat').busy]]) end, 40)
t.rq('nvim_input', 'c'); vim.wait(300); t.rq('nvim_input', 'deslogar<CR>')
expect('with no login she complains', vim.wait(5000, function() local s = t.screen() return s:find('ensaiei') or s:find('IA') or s:find('Claude') end, 40), t.screen())
expect('and the API is not used', vim.fn.filereadable(requests) == before)
t.close()

-- With both programs, she asks which one to use. This `codex` is a fake too.
vim.fn.writefile({ '#!/bin/sh', 'd=' .. vim.fn.shellescape(tmp), 'm=$(cat)', '{ for a in "$@"; do echo "$a" | tr "\\n" " "; echo; done; echo "msg=$m"; echo ---; } >> "$d/codex.txt"',
  'case "$m" in *deslogar*) echo \'{"type":"turn.failed","error":{"message":"unexpected status 401 Unauthorized"}}\'; exit 1;; esac',
  [[echo '{"type":"thread.started","thread_id":"conversation-1"}']], [[echo '{"type":"turn.started"}']],
  [[echo '{"type":"item.completed","item":{"id":"item_0","type":"reasoning","text":"hm"}}']],
  [[echo '{"type":"item.completed","item":{"id":"item_1","type":"agent_message","text":"Pelo Codex, meu bem."}}']],
  [[echo '{"type":"turn.completed","usage":{"input_tokens":1,"output_tokens":1}}']] }, tmp .. '/bin/codex')
vim.uv.fs_chmod(tmp .. '/bin/codex', 493)
t = open('', nil, nil, without_rival)
expect('with both, she asks which one to use', t.sees('Quem fala por') and t.sees('Codex') and t.sees('Claude Code'), t.screen())
vim.wait(300); t.rq('nvim_input', 'Codex'); vim.wait(400); t.rq('nvim_input', '<CR>')
expect('and talks through the chosen one', t.sees('Pelo Codex, meu bem.'), t.screen())
vim.wait(5000, function() return not t.lua([[return require('yandevim.chat').busy]]) end, 40)
t.rq('nvim_input', 'c'); vim.wait(300); t.rq('nvim_input', 'oi de novo<CR>')
local cx
vim.wait(8000, function()
  local text = table.concat(vim.fn.readfile(tmp .. '/codex.txt'), '\n') .. '\n'
  cx = vim.split(text, '\n---\n', { plain = true, trimempty = true })
  return select(2, text:gsub('\n%-%-%-\n', '')) == 2
end, 40)
expect('Codex goes with no shell, read-only and continues the conversation', cx[2] and cx[1]:find('read-only', 1, true) and cx[1]:find('features.shell_tool=false', 1, true) and cx[1]:find('developer_instructions="Você é Yandevim', 1, true)
  and not cx[1]:find('resume', 1, true) and cx[2]:find('resume \nconversation-1 \n- \n', 1, true) and vim.endswith(cx[2], 'oi de novo'), vim.inspect(cx))
vim.wait(5000, function() return not t.lua([[return require('yandevim.chat').busy]]) end, 40)
t.rq('nvim_input', 'c'); vim.wait(300); t.rq('nvim_input', 'deslogar<CR>'); vim.wait(800)
expect('with no login in Codex she uses the canned lines', t.lua([[local y = require('yandevim.session') for i = 1, 40 do if vim.tbl_contains({ require('yandevim.speech').line('quiet') }, y.state.saying) then return true end end return false]]), t.screen())
expect('no errors with both', t.lua([[return vim.v.errmsg]]) == '', t.lua([[return vim.fn.execute('messages')]]))
t.close()
t = open('', nil, nil, without_rival)
expect('the choice is kept', t.sees('Pelo Codex, meu bem.') and not t.screen():find('Quem fala por', 1, true), t.screen())
t.close()
end
if part == 6 then

for _, size in ipairs { { 80, 24 }, { 60, 20 }, { 120, 28 }, { 200, 60 } } do
  t = open('', size[1], size[2], with_rival)
  expect(('fits in %dx%d'):format(size[1], size[2]), t.sees('sair') and t.sees('abrir arquivo') and t.lua([[return vim.fn.line('w$') == vim.fn.line('$') and vim.fn.line('w0') == 1]]), t.screen())
  t.close()
end

-- The project folder and Space r, with a fake home where Vim is called from.
local home = vim.uv.fs_realpath(tmp) .. '/home'
vim.fn.mkdir(home .. '/loja/.git', 'p') vim.fn.mkdir(home .. '/loja/src', 'p')
vim.fn.writefile({ 'name = input("name? ")', 'print("hi,", name)' }, home .. '/loja/src/app.py')
local at_home = ([[vim.uv.os_homedir = function() return '%s' end]]):format(home)
for _, goal in ipairs { 'loja', 'loja/src/app.py' } do
  t = open('', nil, nil, without_rival .. ' ' .. at_home, { goal }, home)
  expect(goal .. ' leads to the project folder', t.lua('return vim.fn.getcwd()') == home .. '/loja', t.lua('return vim.fn.getcwd()'))
  if goal ~= 'loja' then
    t.rq('nvim_input', ' r')
    expect('Space r runs Python', t.sees('name?'), t.screen())
    vim.wait(200); t.rq('nvim_input', 'Ana<CR>')
    expect('and the program answers', t.sees('hi, Ana'), t.screen())
    vim.wait(2000, function() return t.lua('return vim.api.nvim_get_mode().mode') == 'nt' end, 30)
    t.rq('nvim_input', 'q'); vim.wait(300)
    local function closed() return t.lua([[return #vim.api.nvim_list_wins() == 1 and vim.fn.expand('%:t') == 'app.py']]) end
    expect('q closes the output', closed(), t.screen())
    t.rq('nvim_input', ' r'); t.sees('name?'); vim.wait(200); t.rq('nvim_input', 'Bia<CR>')
    expect('Space r runs it again', t.sees('hi, Bia'), t.screen())
    vim.wait(2000, function() return t.lua('return vim.api.nvim_get_mode().mode') == 'nt' end, 30)
    t.rq('nvim_input', ' r'); vim.wait(300)
    expect('and closes the output too', closed(), t.screen())
    local function rulers() return t.lua('return vim.wo.colorcolumn') end
    expect('code has rulers at 80 and 120', rulers() == '80,120', rulers())
    t.lua([[vim.cmd('silent edit notes.md')]])
    expect('and notes do not', rulers() == '', rulers())
    t.lua([[vim.cmd('silent edit #') vim.cmd('silent bwipeout notes.md')]])
    expect('they come back with the code', rulers() == '80,120', rulers())
    -- The terminal
    t.lua([[vim.cmd.vsplit()]])
    expect('and a split has them too', rulers() == '80,120', rulers())
    t.lua([[vim.cmd.close()]])
    local function mode() return t.lua('return vim.api.nvim_get_mode().mode') end
    local function type_in(k) t.rq('nvim_input', k) vim.wait(400) end
    t.lua([[vim.o.shell = '/bin/sh' vim.env.PS1 = '$ ' vim.o.autoread = true]])
    type_in('<C-/>')
    expect('without rulers in the terminal', rulers() == '', rulers())
    expect('Ctrl-/ opens a terminal, ready to type', mode() == 't' and #t.lua('return vim.api.nvim_list_wins()') == 2, t.screen())
    type_in('kept=yes; pwd; echo "# new" >> app.py<CR>')
    expect('in the folder of the file', t.sees(home .. '/loja/src'), t.screen())
    type_in('<C-/>')
    expect('Ctrl-/ closes it from inside', closed(), t.screen())
    expect('and the file it changed is read again', t.lua([[return vim.fn.getline('$')]]) == '# new', t.screen())
    type_in('<C-_>'); type_in('echo is-$kept<CR>')
    expect('it comes back as it was', t.sees('is-yes'), t.screen())
    type_in('<Esc><Esc>')
    expect('Esc Esc goes to Normal mode', vim.wait(2000, function() return mode() == 'nt' end, 30), mode())
    type_in('<C-/>'); type_in('2<C-/>'); type_in('echo second-$kept.<CR>')
    expect('2 Ctrl-/ opens another', t.sees('second-.'), t.screen())
    type_in('<C-/>')
    expect('which closes itself', closed(), t.screen())
    vim.fn.mkdir(home .. '/loja/100% new', 'p')
    t.lua([[vim.cmd.edit(vim.fn.fnameescape(...))]], home .. '/loja/100% new/other.py')
    type_in('<C-/>'); type_in('pwd; echo other-$kept.<CR>')
    expect('another folder has its own terminal', t.sees('/loja/100% new') and t.sees('other-.') and t.sees('100% new   Ctrl-/'), t.screen())
    type_in('<Esc><Esc>'); type_in('<C-k>'); type_in('<C-/>')
    expect('Ctrl-/ also closes it from the code', #t.lua('return vim.api.nvim_list_wins()') == 1, t.screen())
    t.lua([[vim.cmd.edit(...)]], home .. '/loja/src/app.py')
    type_in('<C-/>'); type_in('echo again-$kept<CR>')
    expect('and the first one is still there, with every letter', t.sees('again-yes'), t.screen())
    type_in('cat -v<CR>'); type_in('<Esc>'); type_in('<CR>')
    expect('a single Esc goes to the program', t.sees('^['), t.screen())
    type_in('<C-c>'); type_in('<C-/>')
    expect('and the wait for keys is the usual one outside', t.lua('return vim.o.timeoutlen') == 1000, tostring(t.lua('return vim.o.timeoutlen')))
  end
  t.close()
end
end
if part == 7 then
-- ── Pairs ───────────────────────────────────────────────────────────────────
t = open('', nil, nil, without_rival)
for _, case in ipairs {
  { 'py', 'print("hi")', 'print("hi")' }, -- typing the closing ones does not repeat them
  { 'py', 'print("hi', 'print("hi")' },
  { 'py', 'f("a", [1, {"b": 2', 'f("a", [1, {"b": 2}])' },
  { 'py', 'x = f"{y', 'x = f"{y}"' },
  { 'py', '"""doc', '"""doc"""' },
  { 'py', '"""doc"""', '"""doc"""' },
  { 'py', 'x = ""', 'x = ""' },
  { 'py', "# don't", "# don't" },
  { 'py', 'word<Esc>I(', '(word' },
  { 'py', '"a"<Esc>I(', '("a"' },
  { 'py', '(<BS>', '' },
  { 'py', '"<BS>a', 'a' },
  { 'py', '"\\"', '"\\""' },
  { 'py', 'a(b<Esc>u', '' },
  { 'py', 'a(b<Esc>.', 'a(a(b)b)' },
  { 'py', 'x = [<CR>1,', 'x = [\n    1,\n]' },
  { 'js', 'if (a) {<CR>b()', 'if (a) {\n  b()\n}' },
  { 'js', 'if (a > b && c < d) x', 'if (a > b && c < d) x' },
  { 'html', '<p class="a">hi', '<p class="a">hi</p>' },
  { 'html', '<br>hi', '<br>hi' },
  { 'html', '<ul><CR><li>a', '<ul>\n  <li>a</li>\n</ul>' },
  { 'tsx', 'x = <A b={() => c} />', 'x = <A b={() => c} />' },
  { 'tsx', 'x = <A.B b={() => c}>d', 'x = <A.B b={() => c}>d</A.B>' },
  { 'tsx', 'useState<string>()', 'useState<string>()' },
  { 'txt', 'olá (é', 'olá (é)' },
} do
  t.lua('vim.cmd("enew! | setlocal noswapfile") vim.api.nvim_buf_set_name(0, vim.fn.tempname() .. "." .. ...) vim.cmd("filetype detect") vim.o.clipboard = ""', case[1])
  t.rq('nvim_input', 'i' .. case[2]:gsub('<', '<lt>'):gsub('<lt>(%u%u?%l*>)', '<%1') .. '<Esc>')
  vim.wait(120)
  local got = t.lua([[return table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), '\n')]])
  expect('pairs, ' .. case[1] .. ': ' .. case[2], got == case[3], got)
end
expect('no errors with pairs', t.lua([[return vim.v.errmsg]]) == '', t.lua([[return vim.v.errmsg]]))
t.close()
-- ── Languages ───────────────────────────────────────────────────────────────
local en, pt = require('yandevim.lang.en'), require('yandevim.lang.pt')
local function formats(s) return table.concat(vim.iter(s:gmatch('%%[%d.]*[sdf%%]')):totable(), ' ') end
local used = {}
local everything = ''
for _, folder in ipairs { '/lua/yandevim', '/lua/config' } do
  for name in vim.fs.dir(root .. folder, { depth = 2 }) do
    if name:match('%.lua$') and not name:match('^lang/') then
      local code = table.concat(vim.fn.readfile(root .. folder .. '/' .. name), '\n')
      everything = everything .. code
      for _, quote in ipairs { "'", '"' } do
        for _, f in ipairs { 'ui', 'her' } do for text in code:gmatch('%f[%w_]' .. f .. '%(' .. quote .. '([^' .. quote .. '\n]*)' .. quote .. '%)') do used[text] = name end end
      end
    end
  end
end
for _, item in ipairs { 'happy', 'suspicious', 'furious' } do used[item] = 'mood.lua' end
for _, item in ipairs(require('yandevim.menu')) do used[item[2]] = 'menu.lua' end
expect('finds the texts of the interface', vim.tbl_count(used) > 100, vim.tbl_count(used))
for text, name in pairs(used) do
  local same = vim.tbl_contains({ 'Homepage', 'Cheatsheet', 'cheatsheet', 'Modus Vivendi' }, text)
  expect(('%s: "%s" has a translation'):format(name, text), same or pt.strings[text] and formats(pt.strings[text]) == formats(text))
end
for text in pairs(pt.strings) do expect(('"%s" is still used'):format(text), everything:find(text, 1, true) or everything:find((text:gsub("'", "\\'")), 1, true)) end
for kind, lines in pairs(pt.speech) do
  expect('English has ' .. kind, en.speech[kind] and #en.speech[kind] > 0)
  for _, l in ipairs(vim.list_extend(vim.list_slice(lines), en.speech[kind] or {})) do expect(kind .. ' has one format: ' .. l, formats(l) == formats(lines[1])) end
end
expect('and nothing else', vim.tbl_count(en.speech) == vim.tbl_count(pt.speech))
expect('the persona has the same parts', #en.persona == #pt.persona and formats(en.facts) == formats(pt.facts))

local function languages(name, editor, speech)
  local path = tmp .. '/' .. name .. '.json'
  vim.fn.writefile({ vim.json.encode({ language = editor, speech = speech }) }, path)
  return ("SETTINGS = '%s' "):format(path)
end
t = open('', nil, nil, languages('mixed', 'en', 'pt') .. with_rival)
expect('the menu in English and her in Portuguese', t.sees('open folder') and t.sees('furiosa') and t.sees('min hoje') and not t.screen():find('abrir pasta', 1, true), t.screen())
expect('the keymaps are in English', t.lua([[return vim.fn.maparg('<leader>e', 'n', false, true).desc .. vim.fn.maparg('<leader>y', 'n', false, true).desc]]) == 'ExplorerAsk her')
expect('and the persona in Portuguese', t.lua([[return require('yandevim.session').state.persona]]):find('português do Brasil', 1, true))
t.rq('nvim_input', 'v')
expect('the course follows her', t.sees('Curso de Vim') and t.sees('modos e movimento básico'), t.screen())
t.rq('nvim_input', 'q'); vim.wait(200)
t.rq('nvim_input', 'l')
expect('l asks for the language of the editor', t.sees('Language of the editor') and t.sees('Português'), t.screen())
vim.wait(300); t.rq('nvim_input', 'Portu'); vim.wait(400); t.rq('nvim_input', '<CR>')
expect('and then for hers', t.sees('Language she speaks'), t.screen())
vim.wait(300); t.rq('nvim_input', 'Engl'); vim.wait(400); t.rq('nvim_input', '<CR>')
expect('and changes both right away', t.sees('abrir pasta') and t.sees('furious') and t.sees('min today'), t.screen())
expect('the keymaps too', t.lua([[return vim.fn.maparg('<leader>e', 'n', false, true).desc]]) == 'Explorador')
expect('the menu still works', t.lua([[return vim.bo.filetype == 'yandevim' and #vim.fn.maparg('l', 'n') >= 0]]) and t.lua([[return #vim.api.nvim_list_wins()]]) == 1)
expect('and the choice is saved', vim.deep_equal(vim.json.decode(vim.fn.readfile(tmp .. '/mixed.json')[1]), { language = 'pt', speech = 'en' }))
t.rq('nvim_input', ':course 6.1<CR>')
expect(':course opens the lesson in English', t.sees('Done') or t.sees('reference') and t.sees('Space d'), t.screen())
expect('no errors with languages', t.lua([[return vim.v.errmsg]]) == '', t.lua([[return vim.fn.execute('messages')]]))
t.close()

-- ── Which Yandevim and which theme ────────────────────────────────────────────
vim.fn.writefile({ '{"language":"pt","speech":"pt"}' }, tmp .. '/looks.json')
local looks = ("SETTINGS = '%s/looks.json' "):format(tmp)
local function look() return t.lua([[local f, h = require('yandevim.figure'), require('yandevim.theme') return { f.girl(), h.current, ('#%06x'):format(vim.api.nvim_get_hl(0, { name = 'YandeTitle' }).fg) }]]) end
local function is(girl, name) return vim.wait(3000, function() return vim.deep_equal(look(), { girl, name, require('yandevim.theme').themes[name].colors.accent }) end, 40) end
t = open('', nil, nil, looks .. without_rival)
expect('starts as the redhead, in her theme', t.sees('yandevim e tema') and is('redhead', 'redhead'), vim.inspect(look()))
t.rq('nvim_input', 'y')
expect('y asks which Yandevim', t.sees('Qual Yandevim') and t.sees('Gótica') and t.sees('Vizinha'), t.screen())
vim.wait(300); t.rq('nvim_input', 'Gót')
expect('the list already shows her, with her theme', is('goth', 'goth'), vim.inspect(look()))
t.rq('nvim_input', '<Esc>'); vim.wait(150); t.rq('nvim_input', '<Esc>')
expect('giving up puts everything back', is('redhead', 'redhead') and vim.json.decode(vim.fn.readfile(tmp .. '/looks.json')[1]).girl == nil, vim.inspect(look()))
vim.wait(200); t.rq('nvim_input', 'y'); t.sees('Qual Yandevim'); vim.wait(300); t.rq('nvim_input', 'Gót'); vim.wait(400); t.rq('nvim_input', '<CR>')
expect('then it asks for the theme', t.sees('O dela (Gótica)') and t.sees('Modus Vivendi'), t.screen())
vim.wait(300); t.rq('nvim_input', 'Viz'); vim.wait(400); t.rq('nvim_input', '<CR>')
expect('and one can wear the theme of another', is('goth', 'neighbor'), vim.inspect(look()))
vim.wait(200)
expect('both choices are saved', vim.deep_equal(vim.json.decode(vim.fn.readfile(tmp .. '/looks.json')[1]), { language = 'pt', speech = 'pt', girl = 'goth', theme = 'neighbor' }), vim.fn.readfile(tmp .. '/looks.json')[1])
t.lua([[vim.cmd('Yandevim gotica')]])
expect('commands need no accents', look()[1] == 'goth', vim.inspect(look()))
t.lua([[vim.cmd('Yandevim vizinha') vim.cmd('Yandevim GÓTICA')]])
expect('but take them', look()[1] == 'goth', vim.inspect(look()))
expect('and suggest the names without them', t.lua([[return table.concat(vim.fn.getcompletion('Yandevim go', 'cmdline'), ' ')]]):find('gotica') and not t.lua([[return table.concat(vim.fn.getcompletion('Yandevim ', 'cmdline'), ' ')]]):find('ó'))
t.rq('nvim_input', ':yandevim vizinha<CR>')
expect(':yandevim changes only the girl', is('neighbor', 'neighbor'), vim.inspect(look()))
t.rq('nvim_input', ':tema modus<CR>')
expect(':tema changes only the theme', is('neighbor', 'modus'), vim.inspect(look()))
t.rq('nvim_input', ':theme nothing<CR>')
expect('a theme that does not exist changes nothing', t.sees('Essa opção não existe') and is('neighbor', 'modus'), t.screen())
expect('no errors with the looks', t.lua([[return vim.v.errmsg]]) == '', t.lua([[return vim.fn.execute('messages')]]))
t.close()
t = open('', nil, nil, looks .. without_rival)
expect('the next time, they are the same', is('neighbor', 'modus'), vim.inspect(look()))
t.rq('nvim_input', ':tema auto<CR>')
expect('auto goes back to her own theme', is('neighbor', 'neighbor'), vim.inspect(look()))
t.close()

-- What older versions saved still counts.
vim.fn.mkdir(tmp .. '/old')
vim.fn.writefile({ ('{"dias":{"%s":30}}'):format(os.date('%Y-%m-%d', os.time() - 86400)) }, tmp .. '/old/yande.json')
vim.fn.writefile({ '{"done":{"1-1-1":4,"1-1-2":9},"best":{},"best60":{"cobrinha":7}}' }, tmp .. '/old/pratica.json')
local before = vim.fn.readfile(tmp .. '/old/yande.json')
t = open('', nil, nil, ("LEGACY = '%s/old' "):format(tmp) .. languages('old-user', 'en', 'en') .. with_rival:gsub('/mood', '/old-user-mood'):gsub('/practice%.json', '/old-user-practice.json'))
expect('the days of an older version count', t.sees('2 days in a row'), t.screen())
expect('and the exercises too', t.lua([[return require('yandevim.records').course_count()]]) == 2)
t.lua([[require('yandevim.records').store('done', '1-1-3', 5) require('yandevim.mood').add(1)]])
expect('they are copied to the new file', t.lua([[local r = require('yandevim.records') r.legacy = '' local m = require('yandevim.mood') m.legacy = '' return r.course_count() == 3 and vim.tbl_count(m.read()) == 2]]))
expect('and the old one is left alone', vim.deep_equal(before, vim.fn.readfile(tmp .. '/old/yande.json')))
t.close()
end
if part == 8 then
-- ── Notes ───────────────────────────────────────────────────────────────────
local vault = vim.uv.fs_realpath(tmp) .. '/vault'
local function put(name, lines) vim.fn.mkdir(vim.fs.dirname(vault .. '/' .. name), 'p') vim.fn.writefile(lines, vault .. '/' .. name) end
local function get(name) return table.concat(vim.fn.readfile(vault .. '/' .. name), '\n') end
put('.obsidian/app.json', { '{}' })
put('1 - Projetos/Curso/Curso.md', { '---', 'tipo: projeto', '---', '# Curso', '', '![[Capa do curso.png|400]]', '', '- [ ] [[01 - Início & fim]] · hoje', '- [x] [[02 - Não existe]]', '- [[01 - Início & fim|apelido]] e [[Outra#Parte dois]]', '\t- `código`', 'veja [[01 - Início & fim#Um]]' })
put('1 - Projetos/Curso/01 - Início & fim.md', { '---', 'projeto: "[[Curso]]"', '---', '# Um', '- item' })
put('Outra.md', { 'a', '', '# Parte dois', '[[Curso/Curso]]' })
vim.fn.mkdir(vault .. '/Imagens')
vim.uv.fs_copyfile(root .. '/images/terminal-themes.png', vault .. '/Imagens/Capa do curso.png')
local before = get('1 - Projetos/Curso/Curso.md')

t = open('', nil, nil, without_rival, { vault .. '/1 - Projetos/Curso/Curso.md' }, vault)
local name = function() return vim.fs.basename(t.lua('return vim.api.nvim_buf_get_name(0)')) end
local function keys(k, ms) t.rq('nvim_input', k) vim.wait(ms or 200) end
local function on(line, col) t.rq('nvim_win_set_cursor', 0, { line, col or 0 }) vim.wait(120) end
local function text() return t.lua([[return table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), '\n')]]) end
expect('a note hides the marks', t.sees('01 - Início & fim · hoje') and t.sees('apelido e Outra#Parte dois') and not t.screen():find('[[01', 1, true) and not t.screen():find('[ ]', 1, true), t.screen())
on(8)
expect('except on the line of the cursor', t.sees('- [ ] [[01 - Início & fim]] · hoje'), t.screen())
-- Code blocks and tables
put('Bloco.md', { 'x', '```python', 'def f():', '    pass', '```', 'depois', '', '| a | nome |', '| --- | --- |', '| `len` | **b** |', '| maior ainda | c |', '', '---', '~~~', '```', '~~~', 'fim' })
t.lua([[vim.cmd('silent edit ' .. ...)]], vault .. '/Bloco.md')
expect('a code block says its language', t.sees(' python') and not t.screen():find('```python', 1, true), t.screen())
local function height() return t.lua([[return vim.fn.screenpos(0, 6, 1).row]]) end
local outside = height()
on(2)
expect('shows the marks on the line of the cursor', t.sees('```python'), t.screen())
expect('and nothing moves', height() == outside)
expect('the line of the cursor shows inside a block', t.lua([[return #vim.api.nvim_buf_get_extmarks(0, vim.api.nvim_create_namespace('yandevim.markdown.cursor'), 0, -1, {})]]) == 1)
on(17)
expect('and only there', t.lua([[return #vim.api.nvim_buf_get_extmarks(0, vim.api.nvim_create_namespace('yandevim.markdown.cursor'), 0, -1, {})]]) == 0)
expect('the columns of a table line up', t.sees('│ a           │ nome │') and t.sees('├─────────────┼──────┤') and t.sees('│ len         │ b    │') and t.sees('│ maior ainda │ c    │'), t.screen())
expect('a --- is a line', t.sees(('─'):rep(60)), t.screen())
expect('and the file is the same', not t.lua('return vim.bo.modified'))
t.lua([[vim.cmd('silent edit #')]])
expect('finds the image of the note', t.lua([[return require('yandevim.notes').find('Capa do curso.png', vim.api.nvim_buf_get_name(0))]]) == vault .. '/Imagens/Capa do curso.png')
local converted = t.lua([[return require('yandevim.notes').image(vim.api.nvim_buf_get_name(0), 'Capa do curso.png')]])
expect('and gives it to the terminal as PNG', converted and vim.fn.readblob(converted, 0, 4) == vim.fn.readblob(root .. '/images/lesson-page.png', 0, 4), converted)
keys('<CR>')
expect('Enter opens the link', name() == '01 - Início & fim.md', name())
keys('<C-o>')
expect('and Ctrl-o comes back', name() == 'Curso.md', name())
on(10, 45); keys('<CR>')
expect('a link to a heading goes to it', name() == 'Outra.md' and t.lua('return vim.fn.line(".")') == 3, name())
on(4); keys('<CR>')
expect('a link with a folder works', name() == 'Curso.md', name())
on(9); keys('<CR>')
expect('a missing note opens empty and is not created', name() == '02 - Não existe.md' and vim.fn.filereadable(vault .. '/1 - Projetos/Curso/02 - Não existe.md') == 0, name())
keys('<C-o>'); on(8); keys(' x')
expect('Space x marks the task', text():find('- [x] [[01', 1, true), text())
keys(' x')
expect('and unmarks it', text() == before, text())
on(12); keys('o- a<CR>b<CR><Tab>c<CR><CR><CR>[[iníc', 700)
expect('lists go on by themselves and [[ suggests the notes', text():find('\n- a\n- b\n\t- c\n', 1, true) and t.sees('01 - Início & fim 1 - Projetos') , t.screen())
keys('<Tab>', 400); keys('<Esc>')
expect('Tab completes the link', text():match('\n([^\n]*)$') == '[[01 - Início & fim]]', text())
keys('o[[01 - ', 600)
expect('names with spaces still have suggestions', t.lua([[return require('blink.cmp').is_visible()]]), t.screen())
keys('<Esc>'); t.lua([[vim.cmd('silent edit!')]]); vim.wait(100)
on(8); keys('<CR>'); keys(' nb', 900)
expect('Space n b lists the notes that link here', t.sees('Links para esta nota') and t.sees('apelido'), t.screen())
keys('<Esc>'); keys('<Esc>'); keys(' no', 800)
expect('Space n o lists the notes', t.sees('Outra.md') and not t.screen():find('app.json', 1, true), t.screen())
keys('<Esc>'); keys('<Esc>')
t.lua([[require('yandevim.notes').rename('Outra')]])
expect('renaming never overwrites a note', name() == '01 - Início & fim.md' and get('Outra.md'):find('Parte dois', 1, true))
t.lua([[require('yandevim.notes').rename('01 - Começo % 100')]]); vim.wait(200)
expect('renaming fixes the links', name() == '01 - Começo % 100.md' and get('1 - Projetos/Curso/Curso.md') == before:gsub('Início & fim', function() return 'Começo %% 100' end):gsub('%%%%', '%%'), get('1 - Projetos/Curso/Curso.md'))
expect('and keeps the content', get('1 - Projetos/Curso/01 - Começo % 100.md') == '---\nprojeto: "[[Curso]]"\n---\n# Um\n- item')
expect('and the old file is gone', vim.fn.filereadable(vault .. '/1 - Projetos/Curso/01 - Início & fim.md') == 0)
expect('the notes folder of Obsidian is found', t.lua([[return require('yandevim.notes').root()]]) == vault)
-- E31 comes from Neovim itself, when :edit loads the Markdown settings again.
expect('no errors with notes', vim.tbl_contains({ '', 'E31: No such mapping' }, t.lua([[return vim.v.errmsg]])), t.lua([[return vim.v.errmsg .. vim.fn.execute('messages')]]))
t.close()
end
vim.fn.jobstop(server)
io.write(('part %d: %d checks, %d failures\n'):format(part, n, failures))
io.stdout:flush() os.exit(failures == 0 and 0 or 1)
