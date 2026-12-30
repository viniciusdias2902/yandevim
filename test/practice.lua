-- Types the reference solution of each course exercise and of rounds of each game, in the real Yandevim, with the whole configuration.
-- Usage: nvim --clean -l test/practice.lua [pt | en]   (her language, Portuguese by default)
local root = vim.fs.dirname(vim.fs.dirname(vim.fs.normalize(vim.fn.fnamemodify(arg[0], ':p'))))
local part, PARTS = tonumber(arg[1]), 7
local language = arg[part and 2 or 1] == 'en' and 'en' or 'pt'
local function L(pt, en) return language == 'pt' and pt or en end

-- With no argument, this process only splits the work.
if not part then
  local procs, bad = {}, false
  for i = 0, PARTS do procs[i + 1] = vim.system({ 'sh', '-c', 'ulimit -t 60; exec "$0" "$@"', vim.v.progpath, '--clean', '-l', arg[0], tostring(i), language }, { text = true }) end
  for _, p in ipairs(procs) do local r = p:wait(58000); io.write(r.stdout, r.stderr); bad = bad or r.code ~= 0 end
  io.write(bad and '✗ there are failures\n' or '✓ practice is right\n')
  io.stdout:flush() os.exit(bad and 1 or 0)
end

local tmp = vim.fn.tempname()
vim.fn.mkdir(tmp, 'p')
vim.fn.mkdir(tmp .. '/config', 'p') vim.uv.fs_symlink(root, tmp .. '/config/yandevim') -- tests this tree, not the installed one
vim.fn.writefile({ vim.json.encode({ language = 'en', speech = language }) }, tmp .. '/settings.json')
local n, failures = 0, 0
local last = 'the start'
-- A Neovim stuck on a prompt stops answering: better to say where than to wait forever.
vim.uv.new_timer():start(50000, 0, function() io.write(('✗ part %d stopped after "%s"\n'):format(part, last)) io.stdout:flush() os.exit(1) end)
local function expect(name, ok, extra)
  n = n + 1
  last = name
  if not ok then failures = failures + 1; io.write('✗ ', name, extra and '\n' .. extra or '', '\n') end
end
local setup_code = ([[package.preload['config.personal'] = function() return {} end local before = require
  function require(name)
    local fresh = not package.loaded[name]
    local r = before(name)
    if fresh and name == 'yandevim.mood' then r.path = '%s/mood.json' r.legacy = '' end
    if fresh and name == 'yandevim.settings' then r.path = '%s/settings.json' end
    if fresh and name == 'yandevim.records' then r.path, r.course, r.legacy = '%s/practice.json', '%s/course.json', '' end
    if fresh and name == 'config.yande' then r.watch = false r.greet = false r.drawing = 'text' end
    if fresh and name == 'blink.cmp.fuzzy.download' then r.ensure_downloaded = function(cb) cb(nil, 'lua') end end
    return r
  end]]):format(tmp, tmp, tmp, tmp):gsub('\n%s*', ' ')
local id = vim.fn.jobstart({ vim.v.progpath, '--embed', '--cmd', 'lua ' .. setup_code }, { rpc = true, cwd = tmp, env = {
  NVIM_APPNAME = 'yandevim', XDG_CONFIG_HOME = tmp .. '/config', XDG_STATE_HOME = tmp .. '/state', NVIM_LOG_FILE = tmp .. '/log', ANTHROPIC_API_KEY = '', ANTHROPIC_AUTH_TOKEN = '', PATH = '/usr/bin:/bin:/opt/homebrew/bin' } })
local warnings = 0
local function rq(...)
  if (...) == 'nvim_input' then return vim.rpcrequest(id, ...) end
  -- A "Press ENTER" on the screen would leave any request waiting forever.
  if vim.rpcrequest(id, 'nvim_get_mode').blocking and not vim.wait(1500, function() return not vim.rpcrequest(id, 'nvim_get_mode').blocking end, 20) then
    warnings = warnings + 1
    vim.rpcrequest(id, 'nvim_input', '<CR>')
    vim.wait(100)
    if warnings < 3 and not vim.rpcrequest(id, 'nvim_get_mode').blocking then io.write('✗ a prompt stopped the screen: ', vim.rpcrequest(id, 'nvim_exec_lua', [[return vim.fn.execute('messages')]], {}), '\n') end
  end
  return vim.rpcrequest(id, ...)
end
local function lua(c, ...) return rq('nvim_exec_lua', c, { ... }) end
rq('nvim_ui_attach', 160, 42, { rgb = true })
vim.wait(15000, function() return lua('return vim.v.vim_did_enter == 1') end, 30)
local function screen() return lua([[vim.cmd.redraw() local o = {} for y = 1, vim.o.lines do local s = '' for x = 1, vim.o.columns do s = s .. vim.fn.screenstring(y, x) end o[y] = (s:gsub('%s+$', '')) end return table.concat(o, '\n')]]) end
local function sees(text, ms) return vim.wait(ms or 3000, function() return screen():find(text, 1, true) ~= nil end, 30) end
local function type_keys(sol)
  for _, k in ipairs(vim.fn.split(sol, [[\(<C-.>\|<\a\+>\|.\)\zs]])) do
    rq('nvim_input', k == '<' and '<lt>' or k)
    vim.wait(k:match('^<') and 25 or 20) -- keys closer than this would be read together, and nobody types that fast
  end
end
lua([[P, F, S = require('yandevim.practice'), require('yandevim.figure'), require('yandevim.practice.state')
  H, C = require('yandevim.practice.her'), require('yandevim.practice.content')]])
sees('open file', 20000)
rq('nvim_input', ' t')
expect('Space t opens the practice', sees(L('Dez rodadas contra o relógio', 'Ten rounds against the clock')), screen())
lua([[vim.o.clipboard = '']]) -- nothing from the test goes to the clipboard

--- Opens a menu line by its text.
local function choose(name, nth)
  lua([[P.menu()
    local nth = select(2, ...)
    for i, l in ipairs(vim.api.nvim_buf_get_lines(S.buf.menu, 0, -1, false)) do
      if vim.startswith(l, '  ' .. ...) then nth = nth - 1 if nth == 0 then vim.api.nvim_win_set_cursor(0, { i, 2 }) end end
    end]], name, nth or 1)
  rq('nvim_input', '<CR>')
  return vim.wait(3000, function() return lua('return S.game ~= nil and S.game.round ~= nil') end, 20)
end

if part == 0 then
  -- The interface
  expect('the startofline option changes in the practice', lua('return vim.o.startofline') == true)
  rq('nvim_input', ':curso<CR>')
  expect(':curso opens the index', sees(L('Curso de Vim', 'Vim course')) and sees(L('0 de 100', '0 of 100')) and lua('return S.course'), screen())
  vim.fn.writefile({ '{"done":{"1-1-1":40},"best":{},"best60":{}}' }, tmp .. '/course.json')
  type_keys('q'); vim.wait(300); rq('nvim_input', 'v')
  expect('what was done in the course counts', sees(L('1 de 100', '1 of 100')) and sees(L('1 de 6', '1 of 6')), screen())
  type_keys('<CR>')
  expect('the lesson, the exercise and her show up', sees(L('Um editor com modos', 'An editor with modes')) and sees(L('referência', 'reference')) and sees('Yandevim') and screen():find('Yandevim', 1, true), screen())
  expect('starts at what is missing', lua('return S.game.i') == 2)
  expect('as a teacher, with the pointer', lua([[F.outfit = 'teacher_' local s = F.scene(H.mood()) F.outfit = '' return s == 'teacher' and P.teaching() and #vim.api.nvim_buf_get_extmarks(S.buf.her, -1, 0, -1, {}) > 50]]))
  lua('S.game:open(1)')
  type_keys(' d'); vim.wait(150)
  expect('Space d shows the hint and does not count', lua('return S.game.help == 1 and #S.game.round.typed == 0'), lua('return vim.inspect(S.game.round.typed)'))
  type_keys(lua('return S.game.round.ex.sol'))
  expect('on a hit, she laughs', vim.wait(1000, function() return lua('return S.game.round.done and F.reacting()') == 'thrilled' end, 10), screen())
  expect('with hearts', sees('♥', 1500) and sees(L('Feito em', 'Done in')), screen())
  local seen = {}
  vim.wait(1500, function() seen[lua([[return table.concat(vim.api.nvim_buf_get_lines(S.buf.her, 0, 22, false), '\n')]])] = true return false end, 40)
  expect('and jumps', vim.tbl_count(seen) >= 6, vim.tbl_count(seen) .. ' frames')
  type_keys('<CR>')
  expect('Enter goes to the next one', vim.wait(1000, function() return lua('return S.game.i == 2 and not S.game.round.done') end, 20))
  expect('she calms down', lua('return F.reacting() == nil'))
  type_keys('jk r'); vim.wait(100); type_keys('jk r'); vim.wait(100)
  expect('after two mistakes she loses her patience', lua('return S.mistakes') == 2, lua('return S.mistakes'))
  type_keys('jk r'); vim.wait(100); type_keys('jk r'); vim.wait(100)
  expect('and on the fourth she swaps the pointer for the knife', lua('return S.mistakes') == 4 and lua('return H.mood()') == 'furious')
  type_keys(lua('return S.game.round.ex.sol')); vim.wait(300)
  expect('getting it right brings the pointer back', lua('return S.mistakes == 0 and H.mood()') == 'happy')
  type_keys('<CR>'); vim.wait(100)
  type_keys(' s'); vim.wait(150)
  expect('asking for the solution makes her suspicious', lua('return F.reacting()') == 'suspicious' and sees(L('Uma solução:', 'One solution:')), screen())
  local c = lua('return P.context()')
  expect('she knows the lesson and the exercise', c:find('Reference: ', 1, true) and c:find('give a clue', 1, true) and c:find('with the cursor on line', 1, true) and c:find('<lesson>', 1, true), c)
  type_keys(' y'); vim.wait(300); rq('nvim_input', 'help<CR>')
  expect('and answers on the side, with no panel', sees(L('você: help', 'you: help')) and lua([[return require('yandevim.panel').current == nil and #S.game.round.typed == 0]]), screen())
  type_keys('<C-w>h')
  expect('Ctrl-w h goes to the lesson', lua('return vim.api.nvim_get_current_win() == S.win.lesson'))
  type_keys(L('gg/Próxima lição<CR><CR>', 'gg/Next lesson<CR><CR>'))
  expect('and Enter on the link opens the next one', sees(L('hjkl e as janelas', 'hjkl and windows')) and lua('return S.game.lesson') == 2, screen())
  type_keys(' i')
  expect('Space i goes back to the index', sees(L('Depois da aula', 'After class')) and lua('return S.game == nil'), screen())
  -- Finishing a lesson and the whole course
  lua([[local r, d = require('yandevim.records'), C.get()
    for _, l in ipairs(d.lessons) do for i, e in ipairs(l.list) do if not (l.id == '1-3' and i == #l.list) and e.id ~= '7-1-1' then r.store('done', e.id, 99) end end end]])
  rq('nvim_input', ':curso 1.3<CR>'); sees(L('Entrar no lugar certo', 'Entering in the right place'))
  type_keys(lua('return S.game.round.ex.sol'))
  expect('completing a lesson is a party', vim.wait(1500, function() local f = lua([[return require('yandevim.session').state.saying]]) return f:find(L('LIÇÃO COMPLETA', 'LESSON COMPLETE')) or f:find(L('Terminou a lição', 'You finished the whole lesson')) end, 20), screen())
  local points = lua([[return require('yandevim.session').state.reading.points]])
  rq('nvim_input', ':curso 7-1<CR>'); sees('Macros'); vim.wait(100)
  type_keys(lua('return S.game.round.ex.sol'))
  expect('finishing the course is a bigger party', sees(L('VOCÊ TERMINOU O CURSO', 'YOU FINISHED THE COURSE')) and sees(L('Você concluiu os 100', 'You finished the 100')), screen())
  expect('and she is happier for good', lua([[return require('yandevim.session').state.reading.points]]) >= points + 20 and lua([[return require('yandevim.session').state.reading.mood]]) == 'happy')
  type_keys('<CR>')
  expect('then goes back to the index', sees(L('100 de 100', '100 of 100')), screen())
  -- Exercises with files
  rq('nvim_input', ':curso 6-1<CR>'); sees(L('Abrir, salvar, sair', 'Open, save, quit'))
  lua('S.game:open(2)'); vim.wait(100)
  type_keys(':q<CR>'); vim.wait(400)
  expect('with files, :q does not close the course', lua('return S.tab ~= nil and vim.api.nvim_win_is_valid(S.win.main)'), screen())
  lua('S.game:open(1)'); vim.wait(100)
  expect('and the folder is the one of the project', lua('return vim.fn.getcwd()'):find('loja$') ~= nil)
  type_keys(' p')
  expect('Space p goes to the practice', sees(L('Dez rodadas contra o relógio', 'Ten rounds against the clock')) and lua('return S.game == nil and not S.course'), screen())
  expect('and the folder goes back', not lua('return vim.fn.getcwd()'):find('loja$'))
  -- Leaving with :q, and the options going back
  choose(L('Golfe', 'Golf')); type_keys(':q<CR>'); vim.wait(300)
  expect(':q leaves the practice', lua([[return S.tab == nil and #vim.api.nvim_list_tabpages() == 1 and vim.bo.filetype]]) == 'yandevim', screen())
  expect('and the options go back', lua('return vim.o.startofline == false and vim.o.confirm'))
  rq('nvim_input', 't')
  expect('t on the homepage opens it again', sees(L('Dez rodadas contra o relógio', 'Ten rounds against the clock')))
  -- Snake
  lua([[require('yandevim.practice.snake').pace = { first = 60, minimum = 60, step = 1 }]])
  choose(L('Cobrinha', 'Snake')); vim.wait(200)
  expect('the fruits are in her language', sees(L('0 frutas', '0 fruits')), screen())
  lua([[S.game.snake.food = { 6, 6 }]])
  type_keys('k'); lua([[S.game.snake.turns = {} S.game.snake.food = { S.game.snake.body[1][1], S.game.snake.body[1][2] - 1 } S.game.snake.dir = { 0, -1 }]])
  expect('a fruit makes her happy', vim.wait(1500, function() return lua('return F.reacting()') == 'happy' end, 5))
  expect('and crashing ends the game', vim.wait(4000, function() return lua('return S.game.over') end, 20) and sees(L('jogar de novo', 'play again')), screen())
  type_keys(' p')
  -- Sixty seconds, shortened
  choose(L('Andar com hjkl', 'Walk with hjkl'), 2); lua('S.game.ms = 900')
  type_keys(lua('return S.game.round.ex.sol'))
  expect('the clock runs out', sees(L('em 60 s', 'in 60 s')) and lua('return S.game.over'), screen())
  type_keys(' p'); vim.wait(100)
  expect('and the record stays in the menu', sees(L('Sessenta segundos', 'Sixty seconds')) and #vim.fn.readfile(tmp .. '/practice.json') == 1)
  for _, t in ipairs { { 80, 24 }, { 100, 30 }, { 150, 37 }, { 200, 60 } } do
    rq('nvim_input', 'q'); vim.wait(200)
    rq('nvim_ui_try_resize', t[1], t[2]); vim.wait(100)
    rq('nvim_input', 't'); vim.wait(200); choose(L('Golfe', 'Golf'))
    expect(('the practice fits in %dx%d'):format(t[1], t[2]), sees(L('Espaço d', 'Space d')) and lua([[return vim.api.nvim_win_get_height(S.win.main) >= 5]]), screen())
    rq('nvim_input', ':curso 3-1<CR>')
    expect(('the course fits in %dx%d'):format(t[1], t[2]), sees(L('Operador e movimento', 'Operator and motion')) and lua([[return vim.api.nvim_win_get_height(S.win.main) >= 5]]), screen())
    type_keys(' p'); vim.wait(100)
  end
else
  -- The exercises
  local d = lua([[return C.get()]])
  local lists = { { 'golf', d.golf } }
  for _, l in ipairs(d.lessons) do lists[#lists + 1] = { l.id, l.list } end
  local k = 0
  for _, g in ipairs(lists) do
    for i, ex in ipairs(g[2]) do
      k = k + 1
      if k % PARTS + 1 == part then
        if g[1] == 'golf' then choose(L('Golfe', 'Golf')) else lua('P.open_lesson(...)', g[1]) end
        last = 'before ' .. ex.id; if os.getenv('TRACE') then io.write('> ', ex.id, '\n'); io.stdout:flush() end
        lua('S.game:open(...)', i); vim.wait(ex.project and 400 or 20)
        if ex.project then
          -- The searches and the explorer are asynchronous: type slowly. A search only takes text once its window is in insert mode.
          local before
          for _, key in ipairs(vim.fn.split(ex.sol, [[\(<C-.>\|<\a\+>\|.\)\zs]])) do
            if key == '<CR>' then vim.wait(450) end
            rq('nvim_input', key)
            vim.wait(key:match('^<CR>') and 450 or key:match('^<') and 60 or 15)
            if before == '<Space>' and (key == '/' or key == '<Space>') then vim.wait(1500, function() return lua('return vim.fn.mode()') == 'i' end, 10) end
            before = key
          end
        else type_keys(ex.sol) end
        local ok = vim.wait(ex.project and 2500 or 800, function() return lua('return S.game.round.done == true') end, 10)
        local used = lua('return #S.game.round.typed')
        expect(ex.id .. ' ' .. ex.sol, ok and (ex.par or ex.project or used == lua('return S.game.round.par')), used .. ' keys\n' .. screen())
        type_keys('<Esc>')
        local e = lua('return vim.v.errmsg')
        -- The completion plugin tries the incomplete command line and leaves an E476.
        if e ~= '' and not e:find('^E4[78]6') then expect('no errors in ' .. ex.id, false, e) lua([[vim.v.errmsg = '']]) end
      end
    end
  end
  -- A match of each game, with the reference solutions
  for j, g in ipairs(d.games) do
    if j % PARTS + 1 == part then
      choose(g.name)
      if g.id == 'projeto' then vim.wait(300) end
      for r = 1, g.id == 'projeto' and 0 or 10 do
        vim.wait(1000, function() return lua('return S.game.rounds_done == ... and not S.game.round.done', r - 1) end, 10)
        type_keys(lua('return S.game.round.ex.sol'))
        if not vim.wait(800, function() return lua('return S.game.rounds_done') == r end, 10) then expect(g.id .. ' round ' .. r, false, screen()) break end
      end
      expect(g.id .. ' ends', g.id == 'projeto' and sees(L('Abra', 'Open')) or sees(L('referência de', 'reference of')) and lua('return S.game.over and S.game.spent == S.game.par'), screen())
    end
  end
end
expect('no errors', (lua('return vim.v.errmsg') == '' or lua('return vim.v.errmsg'):find('^E4[78]6') ~= nil), lua([[return vim.v.errmsg .. vim.fn.execute('messages')]]))
vim.fn.jobstop(id)
io.write(('part %d: %d checks, %d failures\n'):format(part, n, failures))
io.stdout:flush() os.exit(failures == 0 and 0 or 1)
