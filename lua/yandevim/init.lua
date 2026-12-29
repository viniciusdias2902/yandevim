--- A homepage: o título, a Yande, o que ela diz e os atalhos.
local arte, claude, falas = require('yandevim.arte'), require('yandevim.claude'), require('yandevim.falas')
local humor, rivais, contexto = require('yandevim.humor'), require('yandevim.rivais'), require('yandevim.contexto')
local api = vim.api
local ns = api.nvim_create_namespace('yandevim')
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

--- O curso é outra configuração do Neovim, então abre em um terminal, em outra aba.
local function abrir_curso()
  local pasta = (vim.env.XDG_CONFIG_HOME or vim.fn.expand('~/.config')) .. '/curso-vim/nvim'
  if vim.fn.isdirectory(pasta) == 0 then
    return vim.notify('O curso não está instalado. Para instalar:\ngit clone https://github.com/viniciusdias2902/curso-intensivo-vim ~/.config/curso-vim', vim.log.levels.WARN)
  end
  vim.cmd('tabnew')
  local buf = api.nvim_get_current_buf()
  vim.fn.jobstart({ vim.v.progpath }, { term = true, env = { NVIM_APPNAME = 'curso-vim/nvim', NVIM = '' }, on_exit = function()
    vim.schedule(function() if api.nvim_buf_is_valid(buf) then api.nvim_buf_delete(buf, { force = true }) end end)
  end })
  -- O curso usa Ctrl-h e companhia por conta própria: aqui nada deve ficar no caminho.
  vim.cmd.startinsert()
end

M.menu = {
  { 'a', 'abrir arquivo', function() Snacks.picker.files() end },
  { 'o', 'abrir pasta', abrir_pasta },
  { 'r', 'arquivos recentes', function() Snacks.picker.recent() end },
  { 'p', 'projetos', function() Snacks.picker.projects() end },
  { 'b', 'buscar texto', function() Snacks.picker.grep() end },
  { 'n', 'arquivo novo', function() vim.cmd.enew() end },
  { 'c', 'conversar com ela', function() M.conversar() end },
  { 'v', 'fazer o curso de Vim', abrir_curso },
  { 's', 'configuração', function() Snacks.picker.files({ cwd = vim.fn.stdpath('config') }) end },
  { 'q', 'sair', function() vim.cmd.quit() end },
}

-- ── Animação ────────────────────────────────────────────────────────────────

local foco, guardado = true, nil
local PASSO = 80 -- ms entre um quadro e outro
local anima = { t = 0, pisca_em = 2500, brilho_em = 5000, texto = nil, visto = 0 }

local function falando() return M.opcoes.animar and M.estado.fala ~= '...' and anima.visto < vim.fn.strchars(M.estado.fala) end

--- Com um editor rival aberto, não há histórico que segure.
local function humor_agora() return #M.abertos > 0 and 'furiosa' or M.estado.medida.humor end

--- O quadro de agora: humor, olhos fechados, boca aberta e cabeça baixa. Sem animação, é sempre o primeiro.
local function quadro()
  local pisca = anima.t >= anima.pisca_em
  local boca = falando() and anima.t % (4 * PASSO) < 2 * PASSO
  local baixa = anima.t % 2400 >= 1200
  local function n(x) return M.opcoes.animar and x and '1' or '0' end
  return humor_agora() .. n(pisca) .. n(boca) .. n(baixa)
end

--- A linha da lâmina em que o brilho está, ou nil.
local function brilho()
  local i = math.floor((anima.t - anima.brilho_em) / PASSO)
  return M.opcoes.animar and i >= 0 and 5 + i or nil
end

--- O que já apareceu da fala. Ela "digita" o texto.
local function dito()
  if M.estado.fala == '...' then return ('.'):rep(1 + math.floor(anima.t / 320) % 3) end
  return M.opcoes.animar and vim.fn.strcharpart(M.estado.fala, 0, anima.visto) or M.estado.fala
end

function M.passo()
  local casa = M.buf and api.nvim_buf_is_valid(M.buf)
  if not casa and not M.painel then return M.parar() end
  if not M.painel and vim.fn.bufwinid(M.buf) == -1 then return end
  anima.t = anima.t + PASSO
  local fala = M.estado.fala
  -- Uma fala que só cresceu, como a da API, continua de onde estava.
  if anima.texto ~= fala then
    if not (anima.texto and vim.startswith(fala, anima.texto)) then anima.visto = 0 end
    anima.texto = fala
  end
  anima.visto = math.min(anima.visto + 3, vim.fn.strchars(fala))
  if anima.t >= anima.pisca_em + 2 * PASSO then anima.pisca_em = anima.t + math.random(2200, 5500) end
  if anima.t >= anima.brilho_em + 14 * PASSO then anima.brilho_em = anima.t + math.random(5000, 9000) end
  local agora = quadro() .. dito() .. tostring(brilho())
  if agora ~= anima.antes or M.painel and M.painel.altura < M.painel.alvo then anima.antes = agora; M.desenhar() end
end

function M.parar() if anima.relogio then anima.relogio:stop() end end
function M.animar()
  if not M.opcoes.animar then return end
  anima.relogio = anima.relogio or vim.uv.new_timer()
  anima.relogio:start(PASSO, PASSO, vim.schedule_wrap(M.passo))
end

--- Um grupo de cores para cada par que o desenho usa.
local function cores()
  local vistos = {}
  for _, linhas in pairs(arte) do
    if type(linhas) == 'table' and linhas[1] then
      for _, linha in ipairs(linhas) do for _, p in ipairs(linha) do vistos[p[2] or ''] = true end end
    end
  end
  for par in pairs(vistos) do
    local a, b = par:match('^(%w+) ?(%w*)$')
    if a then require('tema').hl('Yande_' .. par:gsub(' ', '_'), arte.cores[a], arte.cores[b]) end
  end
end

-- ── Desenho ─────────────────────────────────────────────────────────────────

--- Quebra um texto em linhas de até `largura` colunas.
local function quebrar(texto, largura)
  local out = {}
  local codigo = false
  for _, par in ipairs(vim.split(texto, '\n', { plain = true })) do
    local linha = ''
    if par:match('^%s*```') then codigo, par = not codigo, ''
    elseif codigo then out[#out + 1] = '`' .. vim.fn.strcharpart(par, 0, largura) .. '`'; par = '' end
    for palavra in par:gmatch('%S+') do
      while vim.fn.strdisplaywidth(palavra) > largura do
        if linha ~= '' then out[#out + 1] = linha; linha = '' end
        out[#out + 1] = vim.fn.strcharpart(palavra, 0, largura)
        palavra = vim.fn.strcharpart(palavra, largura)
      end
      if linha ~= '' and vim.fn.strdisplaywidth(linha .. ' ' .. palavra) > largura then out[#out + 1] = linha; linha = '' end
      linha = linha == '' and palavra or linha .. ' ' .. palavra
    end
    if linha ~= '' then out[#out + 1] = linha end
  end
  return out
end

--- Separa o que está entre crases, que são teclas e código, do resto da fala.
local function partes(linha)
  local out = {}
  for normal, tecla in (linha .. '``'):gmatch('([^`]*)`([^`]*)`') do
    if normal ~= '' then out[#out + 1] = { normal, 'YandeFala' } end
    if tecla ~= '' then out[#out + 1] = { tecla, 'YandeCodigo' } end
  end
  return out
end

--- Escreve linhas de { { texto, estilo }... } em um buffer.
local function escrever(buf, linhas, topo)
  local texto, marcas = {}, {}
  for _ = 1, topo do texto[#texto + 1] = '' end
  for _, linha in ipairs(linhas) do
    local s = ''
    for _, p in ipairs(linha) do
      if p[2] then marcas[#marcas + 1] = { #texto, #s, #s + #p[1], p[2] } end
      if p.item then M.itens[p.item] = { #texto + 1, #s } end
      s = s .. p[1]
    end
    texto[#texto + 1] = s
  end
  vim.bo[buf].modifiable = true
  api.nvim_buf_set_lines(buf, 0, -1, false, texto)
  vim.bo[buf].modifiable, vim.bo[buf].modified = false, false
  api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  for _, m in ipairs(marcas) do api.nvim_buf_set_extmark(buf, ns, m[1], m[2], { end_col = m[3], hl_group = m[4] }) end
end

--- O humor, a fala e o menu, como linhas de { { texto, estilo }... }. `espaco` é quantas linhas cabem.
local function coluna(largura, espaco)
  local e, linhas = M.estado, {}
  local function add(...) linhas[#linhas + 1] = { ... } end
  local cheios = math.floor(e.medida.pontos / 20 + 0.5)
  add({ M.opcoes.nome .. '  ', 'YandeNome' }, { ('♥'):rep(cheios), 'YandeCoracao' }, { ('♡'):rep(5 - cheios), 'YandeDim' }, { '  ' .. humor_agora(), 'YandeDim' })
  local d = e.medida.seguidos
  add({ ('%d %s · %d min hoje'):format(d, d == 1 and 'dia seguido' or 'dias seguidos', e.medida.hoje), 'YandeDim' })
  add()
  local menu = {}
  for i, item in ipairs(M.menu) do menu[i] = { { item[1], 'YandeTecla', item = i }, { '  ' .. item[2], 'YandeFala' } } end
  local livre = math.max(1, espaco - #linhas - #menu - 1)
  local fala = {}
  if e.voce then for i, l in ipairs(quebrar('você: ' .. e.voce, largura)) do if i <= 2 then fala[#fala + 1] = { { l, 'YandeVoce' } } end end end
  for _, l in ipairs(quebrar(dito(), largura)) do fala[#fala + 1] = partes(l) end
  if e.ameaca then
    fala[#fala + 1] = {}
    for _, l in ipairs(quebrar(e.ameaca, largura - 2)) do fala[#fala + 1] = { { ' ' .. l .. ' ', 'YandeAmeaca' } } end
  end
  -- Uma resposta comprida mostra o fim, como em um terminal.
  for i = math.max(1, #fala - livre + 1), #fala do linhas[#linhas + 1] = fala[i] end
  -- O menu fica parado enquanto a fala cresce.
  while #linhas < espaco - #menu do add() end
  return vim.list_extend(linhas, menu)
end

-- ── Painel ──────────────────────────────────────────────────────────────────
-- O rosto dela e a resposta, por cima do código. O cursor continua no arquivo.

local ROSTO = { linhas = { 4, 17 }, colunas = { 8, 37 } } -- o pedaço do desenho que aparece
ROSTO.largura, ROSTO.altura = ROSTO.colunas[2] - ROSTO.colunas[1] + 1, ROSTO.linhas[2] - ROSTO.linhas[1] + 1

--- Uma linha do desenho, só entre as colunas do rosto.
local function recorte(linha)
  local out, c = {}, 0
  for _, p in ipairs(linha) do
    local n = vim.fn.strchars(p[1])
    local a, b = math.max(ROSTO.colunas[1], c + 1), math.min(ROSTO.colunas[2], c + n)
    if a <= b then out[#out + 1] = { vim.fn.strcharpart(p[1], a - c - 1, b - a + 1), p[2] and 'Yande_' .. p[2]:gsub(' ', '_') } end
    c = c + n
  end
  return out
end

local function desenhar_painel()
  local p = M.painel
  if not p then return end
  if not api.nvim_win_is_valid(p.win) then M.painel = nil return end
  local com_rosto = vim.o.columns >= 80 and vim.o.lines >= ROSTO.altura + 8
  local largura = math.min(62, vim.o.columns - 6 - (com_rosto and ROSTO.largura + 2 or 0))
  local direita = {}
  if M.estado.voce then for i, l in ipairs(quebrar('você: ' .. M.estado.voce, largura)) do if i <= 2 then direita[i] = { { l, 'YandeVoce' } } end end end
  direita[#direita + 1] = {}
  for _, l in ipairs(quebrar(dito(), largura)) do direita[#direita + 1] = partes(l) end
  local cabe = vim.o.lines - 6
  if #direita > cabe then direita = vim.list_slice(direita, #direita - cabe + 1) end
  p.alvo = math.max(p.alvo, com_rosto and ROSTO.altura or 3, #direita)
  p.altura = M.opcoes.animar and foco and math.min(p.alvo, p.altura + 3) or p.alvo -- ela sobe aos poucos
  local linhas, figura = {}, arte[quadro()]
  for i = 1, p.alvo do
    local linha = { { ' ' } }
    if com_rosto then
      local r = figura[ROSTO.linhas[1] + i - 1]
      if r and i <= ROSTO.altura then vim.list_extend(linha, recorte(r)) else linha[2] = { (' '):rep(ROSTO.largura) } end
      linha[#linha + 1] = { '  ' }
    end
    linhas[i] = vim.list_extend(linha, direita[i] or {})
  end
  escrever(p.buf, linhas, 0)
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
  local buf = M.buf
  if not buf or not api.nvim_buf_is_valid(buf) then return end
  local win = vim.fn.bufwinid(buf)
  if win == -1 then return end
  local W, H = api.nvim_win_get_width(win), api.nvim_win_get_height(win)
  local figura, luz = arte[quadro()], brilho()
  local com_figura = W >= arte.colunas + 4 + 36 and H >= #figura
  local com_titulo = W >= 68 and H >= #TITULO + 2 + (com_figura and #figura or 18)
  local sobra = H - (com_titulo and #TITULO + 1 or 0)
  local largura = math.min(TEXTO, W - 2 - (com_figura and arte.colunas + 4 or 0))
  local direita = coluna(largura, com_figura and #figura or math.min(sobra, 18))
  local linhas = {}
  if com_titulo then
    local recuo = (' '):rep(math.floor((W - vim.fn.strdisplaywidth(TITULO[1])) / 2))
    for _, t in ipairs(TITULO) do linhas[#linhas + 1] = { { recuo .. t, 'YandeTitulo' } } end
    linhas[#linhas + 1] = {}
  end
  local bloco = largura + (com_figura and arte.colunas + 4 or 0)
  local recuo = (' '):rep(math.max(0, math.floor((W - bloco) / 2)))
  for i = 1, math.max(#direita, com_figura and #figura or 0) do
    local linha, coluna_atual = { { recuo } }, 0
    if com_figura then
      for _, p in ipairs(figura[i] or {}) do
        linha[#linha + 1] = { p[1], p[2] and (i == luz and p[2]:match('^lamina') and 'YandeBrilho' or 'Yande_' .. p[2]:gsub(' ', '_')) }
        coluna_atual = coluna_atual + vim.fn.strchars(p[1])
      end
      linha[#linha + 1] = { (' '):rep(arte.colunas + 4 - coluna_atual) }
    end
    linhas[#linhas + 1] = vim.list_extend(linha, direita[i] or {})
  end
  local topo = math.max(0, math.floor((H - #linhas) / 2))
  M.itens = {}
  escrever(buf, linhas, topo)
  M.ir(M.item or 1)
end

--- Põe o cursor em um item do menu.
function M.ir(i)
  M.item = math.max(1, math.min(#M.menu, i))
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
  M.estado = M.estado or novo_estado()
  -- Na homepage ela responde ali mesmo. Em um arquivo, no painel, e vê o código em volta do cursor.
  local em_casa = api.nvim_get_current_buf() == M.buf
  local codigo = not em_casa and M.opcoes.ver_codigo and contexto.codigo() or nil
  vim.ui.input({ prompt = em_casa and 'Falar com ' .. M.opcoes.nome or 'Como eu faço para...' }, function(texto)
    texto = vim.trim(texto or '')
    if texto == '' or claude.ocupada then return end
    M.estado.voce, M.estado.fala, M.estado.ameaca = texto, '...', nil
    if em_casa then M.desenhar() else abrir_painel() end
    perguntar(codigo and texto .. '\n\n' .. codigo or texto, function(erro)
      if erro == 'sem credencial' then return falas.de('calada') end
      vim.notify('Claude: ' .. erro, vim.log.levels.WARN)
      return falas.de('erro')
    end, true)
  end)
end

--- Mostra de novo a última resposta, em cima do código.
function M.rever()
  if M.estado and api.nvim_get_current_buf() ~= M.buf then abrir_painel() end
end

-- ── Vigia ───────────────────────────────────────────────────────────────────

local function avisar(texto, nivel)
  if not foco then guardado = { texto, nivel } return end -- espera você voltar para ver
  vim.notify(texto, nivel, { title = M.opcoes.nome, id = 'yande', timeout = 8000 })
end

--- Diz algo por conta própria: na homepage, se ela estiver na tela, ou em um aviso.
local function dizer(texto, nivel, ameaca)
  local na_tela = M.estado and M.buf and api.nvim_buf_is_valid(M.buf) and vim.fn.bufwinid(M.buf) ~= -1
  if M.estado and ameaca then M.estado.ameaca = ameaca end
  if na_tela and not claude.ocupada then
    M.estado.voce, M.estado.fala = nil, texto
    -- Com a animação parada, o texto aparece de uma vez.
    if not foco then anima.texto, anima.visto = texto, vim.fn.strchars(texto) end
  else
    avisar(texto, nivel)
  end
  if na_tela then M.desenhar() end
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
  local m = humor.medir(humor.ler(), #r)
  local e = { medida = m, rivais = r, fala = falas.abertura(m, r), persona = claude.persona(M.opcoes, m, r) }
  -- É só um texto na tela. Nada aqui executa comando: ela ameaça, você decide.
  if #r > 0 then e.ameaca = ('$ rm -rf "%s"'):format(r[math.random(#r)].caminho) end
  return e
end

--- Mostra a homepage na janela atual. `calada` não pede a fala de abertura.
function M.abrir(calada)
  local primeira = M.estado == nil
  if primeira then M.estado = novo_estado()
  else M.estado.medida = humor.medir(humor.ler(), #M.estado.rivais) end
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
  -- Com [0] a opção vale só para este buffer nesta janela. O próximo arquivo volta ao normal.
  for nome, valor in pairs { number = false, relativenumber = false, cursorline = false, signcolumn = 'no', list = false, wrap = false, scrolloff = 0, foldcolumn = '0' } do
    vim.wo[win][0][nome] = valor
  end
  M.desenhar()
  M.animar()
  if primeira and M.opcoes.fala_ao_abrir and not calada then
    local function abertura() perguntar('(a pessoa acabou de abrir o editor)', function() return M.estado.fala end) end
    if M.opcoes.vigiar then M.olhar(abertura) else abertura() end
  end
end

function M.setup(opcoes)
  M.opcoes = vim.tbl_extend('force', { nome = 'Yande', modelo = 'claude-opus-5-6', fala_ao_abrir = true, animar = true, vigiar = true, via = 'auto', ver_codigo = true }, opcoes or {})
  cores()
  api.nvim_create_autocmd('ColorScheme', { callback = cores })
  math.randomseed(vim.uv.hrtime() % 2 ^ 31)
  api.nvim_create_user_command('Yandevim', function() M.abrir() end, { desc = 'Abre a homepage' })
  vim.keymap.set('n', '<leader>h', M.abrir, { desc = 'Homepage' })
  vim.keymap.set({ 'n', 'x' }, '<leader>y', M.conversar, { desc = 'Perguntar para ela' })
  vim.keymap.set('n', '<leader>Y', M.rever, { desc = 'Ver a última resposta dela' })
  local grupo = api.nvim_create_augroup('yandevim', {})
  -- Sem ninguém olhando, ela para.
  api.nvim_create_autocmd('FocusLost', { group = grupo, callback = function() foco = false; M.parar() end })
  api.nvim_create_autocmd('FocusGained', { group = grupo, callback = function()
    foco = true
    if M.painel or M.buf and api.nvim_buf_is_valid(M.buf) then M.animar() end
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
