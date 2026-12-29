-- Digita a solução de referência de cada exercício do curso e de rodadas de cada jogo, no Yandevim de verdade, com a configuração inteira.
-- Uso: nvim --clean -l test/pratica.lua
local raiz = vim.fs.dirname(vim.fs.dirname(vim.fs.normalize(vim.fn.fnamemodify(arg[0], ':p'))))
local parte, PARTES = tonumber(arg[1]), 7

-- Sem argumento, este processo só divide o trabalho.
if not parte then
  local procs, ruim = {}, false
  for i = 0, PARTES do procs[i + 1] = vim.system({ 'sh', '-c', 'ulimit -t 60; exec "$0" "$@"', vim.v.progpath, '--clean', '-l', arg[0], tostring(i) }, { text = true }) end
  for _, p in ipairs(procs) do local r = p:wait(58000); io.write(r.stdout, r.stderr); ruim = ruim or r.code ~= 0 end
  io.write(ruim and '✗ há falhas\n' or '✓ treino certo\n')
  io.stdout:flush() os.exit(ruim and 1 or 0)
end

local tmp = vim.fn.tempname()
vim.fn.mkdir(tmp, 'p')
local n, falhas = 0, 0
local ultima = 'o começo'
-- Um Neovim parado em um aviso não responde mais: melhor dizer onde do que esperar para sempre.
vim.uv.new_timer():start(50000, 0, function() io.write(('✗ parte %d parou depois de "%s"\n'):format(parte, ultima)) io.stdout:flush() os.exit(1) end)
local function espera(nome, ok, extra)
  n = n + 1
  ultima = nome
  if not ok then falhas = falhas + 1; io.write('✗ ', nome, extra and '\n' .. extra or '', '\n') end
end
local prepara = ([[local antes = require
  function require(nome)
    local novo = not package.loaded[nome]
    local r = antes(nome)
    if novo and nome == 'yandevim.humor' then r.caminho = '%s/yande.json' end
    if novo and nome == 'yandevim.recordes' then r.caminho, r.curso = '%s/pratica.json', '%s/curso.json' end
    if novo and nome == 'config.yande' then r.vigiar = false r.fala_ao_abrir = false end
    if novo and nome == 'blink.cmp.fuzzy.download' then r.ensure_downloaded = function(cb) cb(nil, 'lua') end end
    return r
  end]]):format(tmp, tmp, tmp):gsub('\n%s*', ' ')
local id = vim.fn.jobstart({ vim.v.progpath, '--embed', '--cmd', 'lua ' .. prepara }, { rpc = true, cwd = tmp, env = {
  NVIM_APPNAME = 'yandevim', XDG_STATE_HOME = tmp .. '/estado', NVIM_LOG_FILE = tmp .. '/log', ANTHROPIC_API_KEY = '', ANTHROPIC_AUTH_TOKEN = '', PATH = '/usr/bin:/bin:/opt/homebrew/bin' } })
local avisos = 0
local function rq(...)
  if (...) == 'nvim_input' then return vim.rpcrequest(id, ...) end
  -- Um "Press ENTER" na tela deixaria qualquer pedido esperando para sempre.
  if vim.rpcrequest(id, 'nvim_get_mode').blocking and not vim.wait(1500, function() return not vim.rpcrequest(id, 'nvim_get_mode').blocking end, 20) then
    avisos = avisos + 1
    vim.rpcrequest(id, 'nvim_input', '<CR>')
    vim.wait(100)
    if avisos < 3 and not vim.rpcrequest(id, 'nvim_get_mode').blocking then io.write('✗ um aviso parou a tela: ', vim.rpcrequest(id, 'nvim_exec_lua', [[return vim.fn.execute('messages')]], {}), '\n') end
  end
  return vim.rpcrequest(id, ...)
end
local function lua(c, ...) return rq('nvim_exec_lua', c, { ... }) end
rq('nvim_ui_attach', 160, 42, { rgb = true })
vim.wait(15000, function() return lua('return vim.v.vim_did_enter == 1') end, 30)
local function tela() return lua([[vim.cmd.redraw() local o = {} for y = 1, vim.o.lines do local s = '' for x = 1, vim.o.columns do s = s .. vim.fn.screenstring(y, x) end o[y] = (s:gsub('%s+$', '')) end return table.concat(o, '\n')]]) end
local function ve(texto, ms) return vim.wait(ms or 3000, function() return tela():find(texto, 1, true) ~= nil end, 30) end
local function digitar(sol)
  for _, k in ipairs(vim.fn.split(sol, [[\(<C-.>\|<\a\+>\|.\)\zs]])) do
    rq('nvim_input', k == '<' and '<lt>' or k)
    vim.wait(k:match('^<') and 25 or 10)
  end
end
lua([[P, F = require('yandevim.pratica'), require('yandevim.figura')]])
ve('abrir arquivo', 20000)
rq('nvim_input', ' t')
espera('Espaço t abre o treino', ve('Dez rodadas contra o relógio'), tela())
lua([[vim.o.clipboard = '']]) -- nada do teste vai para a área de transferência

--- Abre uma linha do menu pelo texto.
local function escolher(nome, vez)
  lua([[P.menu()
    local vez = select(2, ...)
    for i, l in ipairs(vim.api.nvim_buf_get_lines(P.buf.menu, 0, -1, false)) do
      if vim.startswith(l, '  ' .. ...) then vez = vez - 1 if vez == 0 then vim.api.nvim_win_set_cursor(0, { i, 2 }) end end
    end]], nome, vez or 1)
  rq('nvim_input', '<CR>')
  return vim.wait(3000, function() return lua('return P.jogo ~= nil and P.jogo.rodada ~= nil') end, 20)
end

if parte == 0 then
  -- A interface
  espera('a opção startofline muda no treino', lua('return vim.o.startofline') == true)
  rq('nvim_input', ':curso<CR>')
  espera(':curso abre o índice', ve('Curso de Vim') and ve('0 de 100') and lua('return P.curso'), tela())
  vim.fn.writefile({ '{"done":{"1-1-1":40},"best":{},"best60":{}}' }, tmp .. '/curso.json')
  digitar('q'); vim.wait(300); rq('nvim_input', 'v')
  espera('o que foi feito no curso conta', ve('1 de 100') and ve('1 de 6'), tela())
  digitar('<CR>')
  espera('a lição, o exercício e ela aparecem', ve('Um editor com modos') and ve('referência') and ve('▟') and tela():find('Yande', 1, true), tela())
  espera('começa no que falta', lua('return P.jogo.i') == 2)
  espera('de professora, com giz', lua([[local v = {} for _, l in ipairs(F.linhas('feliz', false)) do for _, p in ipairs(l) do v[#v + 1] = p[2] end end return F.roupa == '' and P.na_aula()]]))
  lua('P.jogo:abrir(1)')
  digitar(' d'); vim.wait(150)
  espera('Espaço d mostra a dica e não conta', lua('return P.jogo.ajuda == 1 and #P.jogo.rodada.digitadas == 0'), lua('return vim.inspect(P.jogo.rodada.digitadas)'))
  digitar(lua('return P.jogo.rodada.ex.sol'))
  espera('ao acertar, ela fica com os olhos de coração', vim.wait(1000, function() return lua('return P.jogo.rodada.feito and F.reagindo()') == 'amando' end, 10), tela())
  espera('com corações', ve('♥', 1500) and ve('Feito em'), tela())
  local vistos = {}
  vim.wait(1500, function() vistos[lua([[return table.concat(vim.api.nvim_buf_get_lines(P.buf.ela, 0, 22, false), '\n')]])] = true return false end, 40)
  espera('e pula', vim.tbl_count(vistos) >= 6, vim.tbl_count(vistos) .. ' quadros')
  digitar('<CR>')
  espera('Enter vai para o próximo', vim.wait(1000, function() return lua('return P.jogo.i == 2 and not P.jogo.rodada.feito') end, 20))
  espera('ela se acalma', lua('return F.reagindo() == nil'))
  digitar('jk r'); vim.wait(100); digitar('jk r'); vim.wait(100)
  espera('depois de dois erros ela perde a paciência', lua('return P.erros') == 2, lua('return P.erros'))
  digitar('jk r'); vim.wait(100); digitar('jk r'); vim.wait(100)
  espera('e no quarto troca o giz pela faca', lua('return P.erros') == 4 and lua('return P.humor()') == 'furiosa')
  digitar(lua('return P.jogo.rodada.ex.sol')); vim.wait(300)
  espera('acertar traz o giz de volta', lua('return P.erros == 0 and P.humor()') == 'feliz')
  digitar('<CR>'); vim.wait(100)
  digitar(' s'); vim.wait(150)
  espera('pedir a solução a deixa desconfiada', lua('return F.reagindo()') == 'desconfiada' and ve('Uma solução:'), tela())
  local c = lua('return P.contexto()')
  espera('ela sabe qual é a lição e o exercício', c:find('Referência: ', 1, true) and c:find('dê uma pista', 1, true) and c:find('com o cursor na linha', 1, true) and c:find('<licao>', 1, true), c)
  digitar(' y'); vim.wait(300); rq('nvim_input', 'ajuda<CR>')
  espera('e responde do lado, sem painel', ve('você: ajuda') and lua([[return require('yandevim').painel == nil and #P.jogo.rodada.digitadas == 0]]), tela())
  digitar('<C-w>h')
  espera('Ctrl-w h vai para a lição', lua('return vim.api.nvim_get_current_win() == P.win.licao'))
  digitar('gg/Próxima lição<CR><CR>')
  espera('e Enter no link abre a próxima', ve('hjkl e as janelas') and lua('return P.jogo.licao') == 2, tela())
  digitar(' i')
  espera('Espaço i volta ao índice', ve('Depois da aula') and lua('return P.jogo == nil'), tela())
  -- Concluir uma lição e o curso inteiro
  lua([[local r, d = require('yandevim.recordes'), P.conteudo()
    for _, l in ipairs(d.licoes) do for i, e in ipairs(l.lista) do if not (l.id == '1-3' and i == #l.lista) and e.id ~= '7-1-1' then r.guardar('done', e.id, 99) end end end]])
  rq('nvim_input', ':curso 1.3<CR>'); ve('Entrar no lugar certo')
  digitar(lua('return P.jogo.rodada.ex.sol'))
  espera('completar uma lição é uma festa', vim.wait(1500, function() local f = lua([[return require('yandevim').estado.fala]]) return f:find('LIÇÃO COMPLETA') or f:find('Terminou a lição') end, 20), tela())
  local pontos = lua([[return require('yandevim').estado.medida.pontos]])
  rq('nvim_input', ':curso 7-1<CR>'); ve('Macros'); vim.wait(100)
  digitar(lua('return P.jogo.rodada.ex.sol'))
  espera('concluir o curso é uma festa maior', ve('VOCÊ TERMINOU O CURSO') and ve('Você concluiu os 100'), tela())
  espera('e ela fica mais feliz de vez', lua([[return require('yandevim').estado.medida.pontos]]) >= pontos + 20 and lua([[return require('yandevim').estado.medida.humor]]) == 'feliz')
  digitar('<CR>')
  espera('depois volta ao índice', ve('100 de 100'), tela())
  -- Exercícios com arquivos
  rq('nvim_input', ':curso 6-1<CR>'); ve('Abrir, salvar, sair')
  lua('P.jogo:abrir(2)'); vim.wait(100)
  digitar(':q<CR>'); vim.wait(400)
  espera('com arquivos, :q não fecha o curso', lua('return P.aba ~= nil and vim.api.nvim_win_is_valid(P.win.principal)'), tela())
  lua('P.jogo:abrir(1)'); vim.wait(100)
  espera('e a pasta é a do projeto', lua('return vim.fn.getcwd()'):find('loja$') ~= nil)
  digitar(' p')
  espera('Espaço p vai para o treino', ve('Dez rodadas contra o relógio') and lua('return P.jogo == nil and not P.curso'), tela())
  espera('e a pasta volta', not lua('return vim.fn.getcwd()'):find('loja$'))
  -- Sair com :q, com a opção de volta
  escolher('Golfe'); digitar(':q<CR>'); vim.wait(300)
  espera(':q sai do treino', lua([[return P.aba == nil and #vim.api.nvim_list_tabpages() == 1 and vim.bo.filetype]]) == 'yandevim', tela())
  espera('e as opções voltam', lua('return vim.o.startofline == false and vim.o.confirm'))
  rq('nvim_input', 't')
  espera('t na homepage abre de novo', ve('Dez rodadas contra o relógio'))
  -- Cobrinha
  lua([[P.ritmo = { primeiro = 60, minimo = 60, passo = 1 }]])
  escolher('Cobrinha'); vim.wait(200)
  lua([[P.jogo.cobra.food = { 6, 6 }]])
  digitar('k'); lua([[P.jogo.cobra.turns = {} P.jogo.cobra.food = { P.jogo.cobra.body[1][1], P.jogo.cobra.body[1][2] - 1 } P.jogo.cobra.dir = { 0, -1 }]])
  espera('uma fruta a deixa feliz', vim.wait(1500, function() return lua('return F.reagindo()') == 'feliz' end, 5))
  espera('e bater acaba o jogo', vim.wait(4000, function() return lua('return P.jogo.acabou') end, 20) and ve('jogar de novo'), tela())
  digitar(' p')
  -- Sessenta segundos, encurtados
  escolher('Andar com hjkl', 2); lua('P.jogo.ms = 900')
  digitar(lua('return P.jogo.rodada.ex.sol'))
  espera('o relógio acaba', ve('em 60 s') and lua('return P.jogo.acabou'), tela())
  digitar(' p'); vim.wait(100)
  espera('e o recorde fica no menu', ve('Sessenta segundos') and #vim.fn.readfile(tmp .. '/pratica.json') == 1)
  for _, t in ipairs { { 80, 24 }, { 100, 30 }, { 150, 37 }, { 200, 60 } } do
    rq('nvim_input', 'q'); vim.wait(200)
    rq('nvim_ui_try_resize', t[1], t[2]); vim.wait(100)
    rq('nvim_input', 't'); vim.wait(200); escolher('Golfe')
    espera(('o treino cabe em %dx%d'):format(t[1], t[2]), ve('Espaço d') and lua([[return vim.api.nvim_win_get_height(P.win.principal) >= 5]]), tela())
    rq('nvim_input', ':curso 3-1<CR>')
    espera(('o curso cabe em %dx%d'):format(t[1], t[2]), ve('Operador e movimento') and lua([[return vim.api.nvim_win_get_height(P.win.principal) >= 5]]), tela())
    digitar(' p'); vim.wait(100)
  end
else
  -- Os exercícios
  local d = lua([[return vim.json.decode(table.concat(vim.fn.readfile(vim.api.nvim_get_runtime_file('dados/curso.json', false)[1]), '\n'))]])
  local listas = { { 'golfe', d.golfe } }
  for _, l in ipairs(d.licoes) do listas[#listas + 1] = { l.id, l.lista } end
  local k = 0
  for _, g in ipairs(listas) do
    for i, ex in ipairs(g[2]) do
      k = k + 1
      if k % PARTES + 1 == parte then
        if g[1] == 'golfe' then escolher('Golfe') else lua('P.aula(...)', g[1]) end
        ultima = 'antes de ' .. ex.id; if os.getenv('RASTRO') then io.write('> ', ex.id, '\n'); io.stdout:flush() end
        lua('P.jogo:abrir(...)', i); vim.wait(ex.project and 400 or 20)
        if ex.project then
          -- As buscas e o explorador são assíncronos: digita com calma.
          for _, tecla in ipairs(vim.fn.split(ex.sol, [[\(<C-.>\|<\a\+>\|.\)\zs]])) do
            if tecla == '<CR>' then vim.wait(450) end
            rq('nvim_input', tecla)
            vim.wait(tecla:match('^<CR>') and 450 or tecla:match('^<') and 60 or 15)
          end
        else digitar(ex.sol) end
        local ok = vim.wait(ex.project and 2500 or 800, function() return lua('return P.jogo.rodada.feito == true') end, 10)
        local usadas = lua('return #P.jogo.rodada.digitadas')
        espera(ex.id .. ' ' .. ex.sol, ok and (ex.par or ex.project or usadas == lua('return P.jogo.rodada.par')), usadas .. ' teclas\n' .. tela())
        digitar('<Esc>')
        local e = lua('return vim.v.errmsg')
        -- O autocomplete testa a linha de comando incompleta e deixa um E476.
        if e ~= '' and not e:find('^E4[78]6') then espera('sem erro em ' .. ex.id, false, e) lua([[vim.v.errmsg = '']]) end
      end
    end
  end
  -- Uma partida de cada jogo, com as soluções de referência
  for j, g in ipairs(d.jogos) do
    if j % PARTES + 1 == parte then
      escolher(g.nome)
      if g.id == 'projeto' then vim.wait(300) end
      for r = 1, g.id == 'projeto' and 0 or 10 do
        vim.wait(1000, function() return lua('return P.jogo.feitas == ... and not P.jogo.rodada.feito', r - 1) end, 10)
        digitar(lua('return P.jogo.rodada.ex.sol'))
        if not vim.wait(800, function() return lua('return P.jogo.feitas') == r end, 10) then espera(g.id .. ' rodada ' .. r, false, tela()) break end
      end
      espera(g.id .. ' acaba', g.id == 'projeto' and ve('Abra') or ve('referência de') and lua('return P.jogo.acabou and P.jogo.gastas == P.jogo.par'), tela())
    end
  end
end
espera('sem erros', (lua('return vim.v.errmsg') == '' or lua('return vim.v.errmsg'):find('^E4[78]6') ~= nil), lua([[return vim.v.errmsg .. vim.fn.execute('messages')]]))
vim.fn.jobstop(id)
io.write(('parte %d: %d conferências, %d falhas\n'):format(parte, n, falhas))
io.stdout:flush() os.exit(falhas == 0 and 0 or 1)
