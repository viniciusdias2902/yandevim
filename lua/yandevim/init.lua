--- A homepage: o título, a Yande, o que ela diz e os atalhos.
local claude, falas, figura, tela = require('yandevim.claude'), require('yandevim.falas'), require('yandevim.figura'), require('yandevim.tela')
local humor, rivais, contexto = require('yandevim.humor'), require('yandevim.rivais'), require('yandevim.contexto')
local pratica, recordes = require('yandevim.pratica'), require('yandevim.recordes')
local api = vim.api
local M = { opcoes = {}, buf = nil, abertos = {} }

local TITULO = {
  '██╗   ██╗ █████╗ ███╗   ██╗██████╗ ███████╗██╗   ██╗██╗███╗   ███╗',
  '╚██╗ ██╔╝██╔══██╗████╗  ██║██╔══██╗██╔════╝██║   ██║██║████╗ ████║',
  ' ╚████╔╝ ███████║██╔██╗ ██║██║  ██║█████╗  ██║   ██║██║██╔████╔██║',
  '  ╚██╔╝  ██╔══██║██║╚██╗██║██║  ██║██╔══╝  ╚██╗ ██╔╝██║██║╚██╔╝██║',
  '   ██║   ██║  ██║██║ ╚████║██████╔╝███████╗ ╚████╔╝ ██║██║ ╚═╝ ██║',
  '   ╚═╝   ╚═╝  ╚═╝╚═╝  ╚═══╝╚═════╝ ╚══════╝  ╚═══╝  ╚═╝╚═╝     ╚═╝',
}
local TEXTO = 52 -- largura da coluna da direita

-- ── Ações ───────────────────────────────────────────────────────────────────

local function abrir_pasta()
  vim.ui.input({ prompt = 'Abrir pasta (Tab completa)', default = vim.fn.fnamemodify(vim.fn.getcwd(), ':~'):gsub('/?$', '/'), completion = 'dir' }, function(p)
    if not p or p == '' then return end
    p = vim.fs.normalize(p)
    if vim.fn.isdirectory(p) == 0 then return vim.notify('Essa pasta não existe: ' .. p, vim.log.levels.WARN) end
    vim.fn.chdir(p)
    Snacks.explorer({ cwd = p })
  end)
end

M.menu = {
  { 'a', 'abrir arquivo', function() Snacks.picker.files() end },
  { 'o', 'abrir pasta', abrir_pasta },
  { 'r', 'arquivos recentes', function() Snacks.picker.recent() end },
  { 'p', 'projetos', function() Snacks.picker.projects() end },
  { 'b', 'buscar texto', function() Snacks.picker.grep() end },
  { 'n', 'arquivo novo', function() vim.cmd.enew() end },
  { 'c', 'conversar com ela', function() M.conversar() end },
  { 't', 'treinar com ela', function() pratica.abrir() end },
  { 'v', 'curso de Vim com ela', function() pratica.abrir_curso() end },
  { 'i', 'escolher a IA', function() M.escolher_ia() end },
  { 's', 'configuração', function() Snacks.picker.files({ cwd = vim.fn.stdpath('config') }) end },
  { 'q', 'sair', function() vim.cmd.quit() end },
}

-- ── Animação ────────────────────────────────────────────────────────────────

local PASSO = figura.PASSO
local anima = { texto = nil, visto = 0 } -- quanto da fala já apareceu
local foco, guardado = true, nil

function M.falando() return M.opcoes.animar and M.estado.fala ~= '...' and anima.visto < vim.fn.strchars(M.estado.fala) end

--- O humor que aparece. Com um editor rival aberto, não há histórico que segure.
function M.humor_agora(normal) return #M.abertos > 0 and 'furiosa' or normal or M.estado.medida.humor end

--- O que já apareceu da fala. Ela "digita" o texto.
function M.dito()
  if M.estado.fala == '...' then return ('.'):rep(1 + math.floor(figura.t / 320) % 3) end
  return M.opcoes.animar and vim.fn.strcharpart(M.estado.fala, 0, anima.visto) or M.estado.fala
end

--- Troca a fala na hora, onde ela estiver. Uma resposta que está chegando tem preferência.
function M.falar_aqui(texto)
  if claude.ocupada then return end
  M.estado.fala, M.estado.voce = texto, nil
  anima.texto, anima.visto = texto, foco and 0 or vim.fn.strchars(texto) -- com a animação parada, aparece de uma vez
  M.desenhar()
end

local function na_homepage() return M.buf ~= nil and api.nvim_buf_is_valid(M.buf) and vim.fn.bufwinid(M.buf) ~= -1 end

function M.passo()
  local viva = M.buf and api.nvim_buf_is_valid(M.buf) or M.painel or pratica.aba
  if not viva then return M.parar() end
  if not (M.painel or na_homepage() or pratica.visivel()) then return end
  figura.avancar()
  local fala = M.estado.fala
  -- Uma fala que só cresceu, como a da API, continua de onde estava.
  if anima.texto ~= fala then
    if not (anima.texto and vim.startswith(fala, anima.texto)) then anima.visto = 0 end
    anima.texto = fala
  end
  anima.visto = math.min(anima.visto + 3, vim.fn.strchars(fala))
  M.desenhar()
end

function M.parar() if anima.relogio then anima.relogio:stop() end end
function M.animar()
  if not M.opcoes.animar then return end
  anima.relogio = anima.relogio or vim.uv.new_timer()
  anima.relogio:start(PASSO, PASSO, vim.schedule_wrap(M.passo))
end

-- ── Desenho ─────────────────────────────────────────────────────────────────

--- O humor, a fala e o menu, como linhas de { { texto, estilo }... }. `espaco` é quantas linhas cabem.
local function coluna(largura, espaco)
  local e, linhas = M.estado, {}
  local function add(...) linhas[#linhas + 1] = { ... } end
  local cheios = math.floor(e.medida.pontos / 20 + 0.5)
  add({ M.opcoes.nome .. '  ', 'YandeNome' }, { ('♥'):rep(cheios), 'YandeCoracao' }, { ('♡'):rep(5 - cheios), 'YandeDim' }, { '  ' .. M.humor_agora(), 'YandeDim' })
  local d = e.medida.seguidos
  add({ ('%d %s · %d min hoje'):format(d, d == 1 and 'dia seguido' or 'dias seguidos', e.medida.hoje), 'YandeDim' })
  add()
  local menu = {}
  for i, item in ipairs(M.menu) do menu[i] = { { item[1], 'YandeTecla', item = i }, { '  ' .. item[2], 'YandeFala' } } end
  local livre = math.max(1, espaco - #linhas - #menu - 1)
  local fala = {}
  if e.voce then for i, l in ipairs(tela.quebrar('você: ' .. e.voce, largura)) do if i <= 2 then fala[#fala + 1] = { { l, 'YandeVoce' } } end end end
  for _, l in ipairs(tela.quebrar(M.dito(), largura)) do fala[#fala + 1] = tela.partes(l) end
  if e.ameaca then
    fala[#fala + 1] = {}
    for _, l in ipairs(tela.quebrar(e.ameaca, largura - 2)) do fala[#fala + 1] = { { ' ' .. l .. ' ', 'YandeAmeaca' } } end
  end
  -- Uma resposta comprida mostra o fim, como em um terminal.
  for i = math.max(1, #fala - livre + 1), #fala do linhas[#linhas + 1] = fala[i] end
  -- O menu fica parado enquanto a fala cresce.
  while #linhas < espaco - #menu do add() end
  return vim.list_extend(linhas, menu)
end

-- ── Painel ──────────────────────────────────────────────────────────────────
-- O rosto dela e a resposta, por cima do código. O cursor continua no arquivo.

local ROSTO = figura.ROSTO

local function desenhar_painel()
  local p = M.painel
  if not p then return end
  if not api.nvim_win_is_valid(p.win) then M.painel = nil return end
  local com_rosto = vim.o.columns >= 80 and vim.o.lines >= ROSTO.altura + 8
  local largura = math.min(62, vim.o.columns - 6 - (com_rosto and ROSTO.largura + 2 or 0))
  local direita = {}
  if M.estado.voce then for i, l in ipairs(tela.quebrar('você: ' .. M.estado.voce, largura)) do if i <= 2 then direita[i] = { { l, 'YandeVoce' } } end end end
  direita[#direita + 1] = {}
  for _, l in ipairs(tela.quebrar(M.dito(), largura)) do direita[#direita + 1] = tela.partes(l) end
  local cabe = vim.o.lines - 6
  if #direita > cabe then direita = vim.list_slice(direita, #direita - cabe + 1) end
  p.alvo = math.max(p.alvo, com_rosto and ROSTO.altura or 3, #direita)
  p.altura = M.opcoes.animar and foco and math.min(p.alvo, p.altura + 3) or p.alvo -- ela sobe aos poucos
  local linhas, rosto = {}, figura.linhas(M.humor_agora(), M.falando(), ROSTO)
  for i = 1, p.alvo do
    local linha = { { ' ' } }
    if com_rosto then
      if rosto[i] then vim.list_extend(linha, rosto[i]) else linha[2] = { (' '):rep(ROSTO.largura) } end
      linha[#linha + 1] = { '  ' }
    end
    linhas[i] = vim.list_extend(linha, direita[i] or {})
  end
  tela.escrever(p.buf, linhas)
  api.nvim_win_set_config(p.win, {
    relative = 'editor', anchor = p.em_cima and 'NE' or 'SE', row = p.em_cima and 0 or vim.o.lines - vim.o.cmdheight - 1, col = vim.o.columns,
    width = largura + 2 + (com_rosto and ROSTO.largura + 2 or 0), height = p.altura,
  })
end

--- Abre o painel na metade da tela em que o cursor não está.
local function abrir_painel()
  local em_cima = api.nvim_win_get_position(0)[1] + vim.fn.winline() > vim.o.lines / 2
  if M.painel and api.nvim_win_is_valid(M.painel.win) then M.painel.em_cima = em_cima
  else
    local buf = api.nvim_create_buf(false, true)
    vim.bo[buf].bufhidden, vim.bo[buf].filetype = 'wipe', 'yandevim-painel'
    local win = api.nvim_open_win(buf, false, {
      relative = 'editor', row = 0, col = 0, width = 1, height = 1, style = 'minimal', focusable = false, zindex = 45, noautocmd = true, border = 'single',
      title = ' ' .. M.opcoes.nome .. ' ', footer = ' Esc fecha · Espaço y pergunta de novo ', footer_pos = 'right',
    })
    vim.wo[win].wrap, vim.wo[win].winhighlight = false, 'NormalFloat:Normal,FloatBorder:YandeBorda,FloatTitle:YandeNome,FloatFooter:YandeDim'
    M.painel = { buf = buf, win = win, em_cima = em_cima, altura = 1, alvo = 1 }
  end
  desenhar_painel()
  M.animar()
end

function M.fechar()
  local p = M.painel
  M.painel = nil
  if p and api.nvim_win_is_valid(p.win) then api.nvim_win_close(p.win, true) end
end

-- ── Homepage ────────────────────────────────────────────────────────────────

function M.desenhar()
  desenhar_painel()
  pratica.desenhar()
  local buf = M.buf
  if not buf or not api.nvim_buf_is_valid(buf) then return end
  local win = vim.fn.bufwinid(buf)
  if win == -1 then return end
  local W, H = api.nvim_win_get_width(win), api.nvim_win_get_height(win)
  local T = figura.TUDO
  local com_figura = W >= T.largura + 4 + 36 and H >= T.altura
  local com_titulo = W >= 68 and H >= #TITULO + 2 + (com_figura and T.altura or #M.menu + 8)
  local sobra = H - (com_titulo and #TITULO + 1 or 0)
  local largura = math.min(TEXTO, W - 2 - (com_figura and T.largura + 4 or 0))
  local direita = coluna(largura, com_figura and T.altura or math.min(sobra, #M.menu + 8))
  local linhas = {}
  if com_titulo then
    local recuo = (' '):rep(math.floor((W - vim.fn.strdisplaywidth(TITULO[1])) / 2))
    for _, t in ipairs(TITULO) do linhas[#linhas + 1] = { { recuo .. t, 'YandeTitulo' } } end
    linhas[#linhas + 1] = {}
  end
  local bloco = largura + (com_figura and T.largura + 4 or 0)
  local recuo = (' '):rep(math.max(0, math.floor((W - bloco) / 2)))
  local ela = com_figura and figura.linhas(M.humor_agora(), M.falando()) or {}
  for i = 1, math.max(#direita, #ela) do
    local linha = { { recuo } }
    if com_figura then
      vim.list_extend(linha, ela[i] or { { (' '):rep(T.largura) } })
      linha[#linha + 1] = { '    ' }
    end
    linhas[#linhas + 1] = vim.list_extend(linha, direita[i] or {})
  end
  local topo = math.max(0, math.floor((H - #linhas) / 2))
  M.itens = tela.escrever(buf, linhas, topo)
  M.ir(M.item or 1)
end

--- Põe o cursor em um item do menu.
function M.ir(i)
  M.item = math.max(1, math.min(#M.menu, i))
  if not M.itens then return end
  local win, pos = vim.fn.bufwinid(M.buf), M.itens[M.item]
  if win ~= -1 and pos then api.nvim_win_set_cursor(win, pos) end
end

-- ── Conversa ────────────────────────────────────────────────────────────────

local novo_estado

local function perguntar(texto, ao_errar, pergunta)
  -- Vai junto da mensagem porque a persona não pode mudar no meio da conversa.
  if #M.abertos > 0 then texto = texto .. '\n\n(aberto agora mesmo no computador: ' .. table.concat(M.abertos, ', ') .. '. Você está furiosa com isso)' end
  local o = M.opcoes
  if pergunta then
    -- A configuração vai uma vez só: a conversa lembra.
    if not M.estado.conhece then texto = contexto.configuracao() .. '\n\n' .. texto end
    o = vim.tbl_extend('force', o, { esforco = 'medium' })
  end
  claude.falar(o, M.estado.persona, texto, function(parcial)
    if parcial ~= '' then M.estado.fala = parcial; M.desenhar() end
  end, function(resposta, erro)
    if resposta and pergunta then M.estado.conhece = true end
    M.estado.fala = resposta or ao_errar(erro)
    M.desenhar()
  end)
end

function M.conversar()
  if claude.ocupada then return vim.notify('Espera. Ela ainda está falando.') end
  M.preparar()
  -- Na homepage ela responde ali mesmo. Em um arquivo, no painel, e vê o código em volta do cursor.
  local treino = pratica.visivel()
  local em_casa = treino and pratica.cabe_fala() or api.nvim_get_current_buf() == M.buf
  local codigo = treino and pratica.contexto() or not em_casa and M.opcoes.ver_codigo and contexto.codigo() or nil
  pratica.perguntando = true -- a pergunta não conta como teclas do exercício
  vim.ui.input({ prompt = em_casa and 'Falar com ' .. M.opcoes.nome or 'Como eu faço para...' }, function(texto)
    vim.schedule(function() pratica.perguntando = false end)
    texto = vim.trim(texto or '')
    if texto == '' or claude.ocupada then return end
    M.estado.voce, M.estado.fala, M.estado.ameaca = texto, '...', nil
    if em_casa then M.desenhar() else abrir_painel() end
    perguntar(codigo and texto .. '\n\n' .. codigo or texto, function(erro)
      if erro == 'sem credencial' then return falas.de('calada') end
      vim.notify(claude.NOMES[claude.via(M.opcoes)] .. ': ' .. erro, vim.log.levels.WARN)
      return falas.de('erro')
    end, true)
  end)
end

--- Escolhe quem fala por ela: Claude Code, Codex ou a API.
function M.escolher_ia(depois)
  local tem = claude.instalados()
  local lista = vim.list_extend(vim.list_slice(tem), { 'api' })
  vim.ui.select(lista, { prompt = 'Quem fala por ' .. M.opcoes.nome .. '?', format_item = function(v) return claude.NOMES[v] .. (v == claude.via(M.opcoes) and '  (em uso)' or '') end }, function(v)
    if v then
      claude.escolher(v)
      if M.estado then M.estado.conhece = nil end
      if claude.NOMES[M.opcoes.via] then vim.notify("Em lua/config/yande.lua, `via` está fixo em '" .. M.opcoes.via .. "'. Troque por 'auto' para valer a escolha.", vim.log.levels.WARN) end
    end
    if depois then depois() end
  end)
end

--- Garante que há um estado: quem abre um arquivo direto não passou pela homepage.
function M.preparar() M.estado = M.estado or novo_estado() end

--- Mostra de novo a última resposta, em cima do código.
function M.rever()
  if M.estado and api.nvim_get_current_buf() ~= M.buf and not pratica.visivel() then abrir_painel() end
end

-- ── Vigia ───────────────────────────────────────────────────────────────────

local function avisar(texto, nivel)
  if not foco then guardado = { texto, nivel } return end -- espera você voltar para ver
  vim.notify(texto, nivel, { title = M.opcoes.nome, id = 'yande', timeout = 8000 })
end

--- Diz algo por conta própria: na homepage, se ela estiver na tela, ou em um aviso.
local function dizer(texto, nivel, ameaca)
  local na_tela = M.estado and (na_homepage() or pratica.visivel())
  if M.estado and ameaca then M.estado.ameaca = ameaca end
  if na_tela and not claude.ocupada then M.falar_aqui(texto)
  else
    avisar(texto, nivel)
    if na_tela then M.desenhar() end
  end
end

--- Olha o que está aberto e reage só ao que mudou.
function M.olhar(depois)
  rivais.abertos(function(nomes)
    if nomes then
      local antes = M.abertos
      M.abertos = nomes
      local novos = vim.tbl_filter(function(n) return not vim.tbl_contains(antes, n) end, nomes)
      if novos[1] then
        local caminho = novos[1]
        for _, r in ipairs(rivais.procurar()) do if r.nome == novos[1] then caminho = r.caminho end end
        if pratica.na_aula() then figura.reagir('furiosa', 8000) end -- na aula o susto passa e ela volta a ensinar
        dizer(falas.de('flagra'):format(novos[1]), vim.log.levels.ERROR, ('$ rm -rf "%s"'):format(caminho))
      elseif #nomes == 0 and antes[1] then
        dizer(falas.de('fechou'):format(antes[1]), vim.log.levels.INFO)
      end
    end
    if depois then depois() end
  end)
end

local function vigiar()
  M.olhar()
  M.relogio = vim.uv.new_timer()
  M.relogio:start(4000, 4000, vim.schedule_wrap(function() M.olhar() end))
end

-- ── Início ──────────────────────────────────────────────────────────────────

function novo_estado()
  local r = rivais.procurar()
  local m = humor.medir(humor.ler(), #r, nil, recordes.do_curso() / recordes.TOTAL)
  local e = { medida = m, rivais = r, fala = falas.abertura(m, r), persona = claude.persona(M.opcoes, m, r) }
  -- É só um texto na tela. Nada aqui executa comando: ela ameaça, você decide.
  if #r > 0 then e.ameaca = ('$ rm -rf "%s"'):format(r[math.random(#r)].caminho) end
  return e
end

--- Mede de novo o humor, com o que mudou desde a abertura.
function M.medir() M.estado.medida = humor.medir(humor.ler(), #M.estado.rivais, nil, recordes.do_curso() / recordes.TOTAL) end

--- Mostra a homepage na janela atual. `calada` não pede a fala de abertura.
function M.abrir(calada)
  local primeira = M.estado == nil
  if primeira then M.estado = novo_estado()
  else M.medir() end
  if not (M.buf and api.nvim_buf_is_valid(M.buf)) then
    local buf = api.nvim_create_buf(false, true)
    M.buf = buf
    vim.bo[buf].bufhidden, vim.bo[buf].filetype = 'wipe', 'yandevim'
    local function map(tecla, f, desc) vim.keymap.set('n', tecla, f, { buffer = buf, nowait = true, silent = true, desc = desc }) end
    for i, item in ipairs(M.menu) do map(item[1], function() M.ir(i); item[3]() end, item[2]) end
    map('j', function() M.ir(M.item + vim.v.count1) end, 'Próximo item')
    map('k', function() M.ir(M.item - vim.v.count1) end, 'Item anterior')
    map('<Down>', function() M.ir(M.item + 1) end)
    map('<Up>', function() M.ir(M.item - 1) end)
    map('gg', function() M.ir(1) end)
    map('G', function() M.ir(#M.menu) end)
    map('<CR>', function() M.menu[M.item][3]() end, 'Escolher')
  end
  local win = api.nvim_get_current_win()
  api.nvim_win_set_buf(win, M.buf)
  tela.limpa(win)
  M.desenhar()
  M.animar()
  if primeira and M.opcoes.fala_ao_abrir and not calada then
    local function abertura() perguntar('(a pessoa acabou de abrir o editor)', function() return M.estado.fala end) end
    local function comecar() if M.opcoes.vigiar then M.olhar(abertura) else abertura() end end
    -- Com os dois programas instalados, a primeira pergunta é qual usar.
    if M.opcoes.via == 'auto' and #claude.instalados() > 1 and not claude.escolhida() then vim.schedule(function() M.escolher_ia(comecar) end) else comecar() end
  end
end

function M.setup(opcoes)
  M.opcoes = vim.tbl_extend('force', { nome = 'Yande', modelo = 'claude-opus-5-6', fala_ao_abrir = true, animar = true, vigiar = true, via = 'auto', ver_codigo = true }, opcoes or {})
  figura.animar = M.opcoes.animar
  figura.cores()
  api.nvim_create_autocmd('ColorScheme', { callback = figura.cores })
  math.randomseed(vim.uv.hrtime() % 2 ^ 31)
  api.nvim_create_user_command('Yandevim', function() M.abrir() end, { desc = 'Abre a homepage' })
  api.nvim_create_user_command('Curso', function(o) pratica.abrir_curso(o.args) end, { nargs = '?', desc = 'Abre o curso de Vim' })
  api.nvim_create_user_command('Treino', function() pratica.abrir() end, { desc = 'Abre o treino' })
  -- O Neovim só aceita comandos com inicial maiúscula. Escrever :curso também vale.
  for curto, inteiro in pairs { curso = 'Curso', treino = 'Treino', yandevim = 'Yandevim' } do
    vim.keymap.set('ca', curto, function() return vim.fn.getcmdtype() == ':' and vim.fn.getcmdline() == curto and inteiro or curto end, { expr = true })
  end
  vim.keymap.set('n', '<leader>h', M.abrir, { desc = 'Homepage' })
  vim.keymap.set({ 'n', 'x' }, '<leader>y', M.conversar, { desc = 'Perguntar para ela' })
  vim.keymap.set('n', '<leader>t', pratica.abrir, { desc = 'Treinar com ela' })
  vim.keymap.set('n', '<leader>Y', M.rever, { desc = 'Ver a última resposta dela' })
  local grupo = api.nvim_create_augroup('yandevim', {})
  -- Sem ninguém olhando, ela para.
  api.nvim_create_autocmd('FocusLost', { group = grupo, callback = function() foco = false; M.parar() end })
  api.nvim_create_autocmd('FocusGained', { group = grupo, callback = function()
    foco = true
    if M.painel or pratica.aba or M.buf and api.nvim_buf_is_valid(M.buf) then M.animar() end
    if guardado then local g = guardado; guardado = nil; avisar(g[1], g[2]) end
  end })
  local entrada = false
  api.nvim_create_autocmd('StdinReadPre', { group = grupo, callback = function() entrada = true end })
  api.nvim_create_autocmd({ 'VimResized', 'WinResized' }, { group = grupo, callback = function() M.desenhar() end })
  api.nvim_create_autocmd('VimEnter', { group = grupo, once = true, callback = function()
    local vazio = vim.fn.argc() == 0 and not entrada and api.nvim_buf_get_name(0) == '' and api.nvim_buf_line_count(0) == 1 and api.nvim_get_current_line() == ''
    -- Mede antes de marcar o dia de hoje, para ela saber se é a primeira vez.
    if vazio then M.abrir() end
    humor.acompanhar()
    if M.opcoes.vigiar then vigiar() end
  end })
end

return M
