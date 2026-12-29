--- O curso e o treino, os dois em uma aba. A janela principal mostra a lista ou o exercício e o painel diz o que fazer.
--- No treino ela assiste do lado. No curso ela é a professora: fica embaixo do exercício e o texto da lição, à esquerda.
local falas, figura, recordes = require('yandevim.falas'), require('yandevim.figura'), require('yandevim.recordes')
local rodada, solucao, tela = require('yandevim.rodada'), require('yandevim.solucao'), require('yandevim.tela')
local api = vim.api
local M = { aba = nil, win = {}, buf = {}, jogo = nil, sequencia = 0, erros = 0, curso = false, linha = {} }

local dados
local function conteudo()
  if not dados then
    local p = api.nvim_get_runtime_file('dados/curso.json', false)[1]
    dados = vim.json.decode(table.concat(vim.fn.readfile(p), '\n'))
  end
  return dados
end

local function casa() return require('yandevim') end
local function vale(win) return win ~= nil and api.nvim_win_is_valid(win) end
local function plural(n, um, varios) return ('%d %s'):format(n, n == 1 and um or varios) end
local function teclas(n) return plural(n, 'tecla', 'teclas') end
local function segundos(ms) return (('%.1f'):format(ms / 1000):gsub('%.', ',')) end

local function principal() return M.win.principal end
local function contar(ex) return ex.par or rodada.contar(ex.sol) end

function M.visivel() return vale(M.win.principal) and M.aba == api.nvim_get_current_tabpage() end

-- ── Ela ─────────────────────────────────────────────────────────────────────

local function dizer(texto) casa().falar_aqui(texto) end

-- Na aula ela segura um giz. A cada erro perde um pouco da paciência e, no quarto seguido, troca o giz pela faca.
local IMPACIENTE, FACA = 2, 4
local function humor()
  if not M.curso then return casa().humor_agora('feliz') end
  return M.erros >= FACA and 'furiosa' or M.erros >= IMPACIENTE and 'desconfiada' or 'feliz'
end
M.humor, M.conteudo = humor, conteudo
local function errou()
  if not M.curso then return end
  M.erros = M.erros + 1
  if M.erros == IMPACIENTE then dizer(falas.de('impaciente')) elseif M.erros == FACA then dizer(falas.de('faca')) end
end

--- Festa. Quanto melhor a solução e maior a sequência, mais corações.
local function comemorar(r, rapido)
  M.sequencia = M.sequencia + 1
  local n, par = #r.digitadas, r.par
  M.erros = n <= par * 1.5 + 1 and 0 or math.max(0, M.erros - 1)
  local otimo = n <= par
  figura.reagir(otimo and 'amando' or 'feliz', rapido and 1300 or 3200, { pulo = true, coracoes = math.min(18, (rapido and 3 or 7) + M.sequencia + (otimo and 4 or 0)) })
  if rapido then dizer(falas.de('acerto_rapido'))
  elseif n < par then dizer(falas.de('acerto_melhor'):format(par - n))
  elseif otimo then dizer(falas.de('acerto_igual'))
  else dizer(falas.de('acerto')) end
end

local function desenhar_ela()
  if not vale(M.win.ela) then return end
  local largura, altura = api.nvim_win_get_width(M.win.ela), api.nvim_win_get_height(M.win.ela)
  figura.roupa = M.curso and 'prof_' or ''
  if M.modo == 'aula' then
    -- Ela à esquerda e a fala à direita.
    -- Com o explorador aberto sobra menos espaço: só o rosto.
    local corte, linhas = largura >= figura.CLASSE.largura + 23 and figura.CLASSE or figura.ROSTO, {}
    local cabe = largura - corte.largura - 3
    local fala = { { { casa().opcoes.nome, 'YandeNome' }, { M.sequencia > 1 and ('  ♥ %d seguidos'):format(M.sequencia) or '', 'YandeCoracao' } } }
    if casa().estado.voce then for i, l in ipairs(tela.quebrar('você: ' .. casa().estado.voce, cabe)) do if i <= 2 then fala[#fala + 1] = { { l, 'YandeVoce' } } end end end
    vim.list_extend(fala, tela.paragrafo(casa().dito(), cabe))
    if #fala > altura then fala = vim.list_slice(fala, #fala - altura + 1) end
    local desenho = figura.linhas(humor(), casa().falando(), corte)
    for i = 1, math.max(#fala, #desenho) do
      linhas[i] = vim.list_extend(vim.list_extend({ { ' ' } }, desenho[i] or { { (' '):rep(corte.largura) } }), vim.list_extend({ { ' ' } }, fala[i] or {}))
    end
    figura.roupa = ''
    return tela.escrever(M.buf.ela, linhas)
  end
  local inteira = tela.quebrar(casa().estado.fala, largura - 4)
  local corte = largura >= figura.TUDO.largura + 2 and altura >= figura.TUDO.altura + 5 + math.min(#inteira, 40) and figura.TUDO or figura.ROSTO
  local linhas, recuo = {}, (' '):rep(math.max(0, math.floor((largura - corte.largura) / 2)))
  for _, l in ipairs(figura.linhas(humor(), casa().falando(), corte)) do
    linhas[#linhas + 1] = vim.list_extend({ { recuo } }, l)
  end
  linhas[#linhas + 1] = {}
  local nome = { { '  ' .. casa().opcoes.nome, 'YandeNome' } }
  if M.sequencia > 1 then nome[2] = { ('  ♥ %d seguidos'):format(M.sequencia), 'YandeCoracao' } end
  linhas[#linhas + 1] = nome
  local fala = {}
  if casa().estado.voce then for i, l in ipairs(tela.quebrar('você: ' .. casa().estado.voce, largura - 4)) do if i <= 2 then fala[i] = { { l, 'YandeVoce' } } end end end
  vim.list_extend(fala, tela.paragrafo(casa().dito(), largura - 4))
  for i = math.max(1, #fala - (altura - #linhas) + 1), #fala do linhas[#linhas + 1] = vim.list_extend({ { '  ' } }, fala[i]) end
  figura.roupa = ''
  local sobra = altura - corte.altura - 2 - #inteira
  tela.escrever(M.buf.ela, linhas, math.max(0, math.min(math.floor(sobra / 2), 4)))
end

-- ── Janelas ─────────────────────────────────────────────────────────────────

local function rascunho(nome)
  local buf = api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden, vim.bo[buf].filetype, vim.bo[buf].modifiable = 'hide', 'yandevim-' .. nome, false
  return buf
end

local function largura_dela()
  local c = vim.o.columns
  return c >= 130 and figura.TUDO.largura + 2 or c >= 95 and figura.ROSTO.largura + 2 or nil
end

local BARRA = "%{%v:lua.require'yandevim.tela'.barra()%}"
local function vestir(win, titulo) vim.wo[win].statusline, vim.w[win].titulo = BARRA, titulo end

local function dividir(nome, perto, titulo, config)
  local win = api.nvim_open_win(M.buf[nome], false, vim.tbl_extend('force', { win = perto }, config))
  M.win[nome] = win
  tela.limpa(win)
  vestir(win, titulo)
  vim.wo[win].winfixheight, vim.wo[win].winfixwidth = config.height ~= nil, config.width ~= nil
end

--- lista: ela e a lista. treino: ela, o painel e o exercício. aula: a lição, o painel, o exercício e ela embaixo.
local LICAO, CLASSE = 63, 15
local function arrumar(modo)
  if M.modo == modo then return end
  M.modo, M.mexendo = modo, true
  for _, nome in ipairs { 'ela', 'painel', 'licao' } do
    if vale(M.win[nome]) then api.nvim_win_close(M.win[nome], true) end
    M.win[nome] = nil
  end
  local p, C, L = M.win.principal, vim.o.columns, vim.o.lines
  if modo == 'aula' then
    if C >= 110 then dividir('licao', p, 'lição', { split = 'left', width = LICAO }) else dividir('licao', p, 'lição', { split = 'above', height = math.floor(L * 0.3) }) end
    vim.wo[M.win.licao].cursorline, vim.wo[M.win.licao].scrolloff = true, 2
    if C >= LICAO + 62 and L >= 34 then dividir('ela', p, ' ', { split = 'below', height = CLASSE }) end
  elseif largura_dela() then dividir('ela', p, ' ', { split = 'left', width = largura_dela() }) end
  if modo ~= 'lista' then dividir('painel', p, ' ', { split = 'above', height = 8 }) end
  M.mexendo = false
end

--- O explorador abre e fecha ao lado e o Neovim redistribui a largura. A lição volta à dela.
local function ajustar()
  if M.modo ~= 'aula' or not M.visivel() or vim.o.columns < 110 or not vale(M.win.licao) then return end
  local e = Snacks.picker.get({ source = 'explorer' })[1]
  local w = e and e.list and e.list.win and e.list.win.win
  if vale(w) and api.nvim_win_get_width(w) ~= 32 then api.nvim_win_set_width(w, 32) end
  if api.nvim_win_get_width(M.win.licao) ~= LICAO then api.nvim_win_set_width(M.win.licao, LICAO) end
end

local function montar()
  vim.cmd('tabnew')
  M.aba, M.win, M.modo = api.nvim_get_current_tabpage(), { principal = api.nvim_get_current_win() }, nil
  local vazio = api.nvim_get_current_buf()
  M.buf = { menu = rascunho('treino'), painel = rascunho('tarefa'), ela = rascunho('ela'), licao = rascunho('licao'), cola = rascunho('cola') }
  api.nvim_win_set_buf(M.win.principal, M.buf.menu)
  pcall(api.nvim_buf_delete, vazio, {})
end

-- O treino usa as opções com que os exercícios foram feitos. Fora da aba valem as suas.
local guardadas
local function opcoes(treino)
  if treino and not guardadas then
    guardadas = {}
    for nome, valor in pairs { clipboard = '', startofline = true, confirm = false, showtabline = 0 } do guardadas[nome], vim.o[nome] = vim.o[nome], valor end
  elseif not treino and guardadas then
    for nome, valor in pairs(guardadas) do vim.o[nome] = valor end
    guardadas = nil
  end
end

-- ── Jogo ────────────────────────────────────────────────────────────────────
-- jogo = { rodada, tecla(k), painel(largura), seguir(), repetir(), dica(), resolver(), acabou, fechar() }

local mudou

local function encerrar_jogo()
  local j = M.jogo
  M.jogo = nil
  if not j then return end
  if j.relogio then j.relogio:stop(); j.relogio:close(); j.relogio = nil end
  if j.rodada then
    if vale(M.win.principal) then api.nvim_win_set_buf(M.win.principal, M.buf.menu) end
    j.rodada:fechar()
  end
end

local function comando(tecla, nome, desc, buf)
  vim.keymap.set('n', '<leader>' .. tecla, function()
    local j = M.jogo
    -- As teclas de comando não contam no exercício.
    vim.schedule(function()
      local d = j and j.rodada and j.rodada.digitadas
      if d and not j.rodada.feito and d[#d] == tecla and d[#d - 1] == '<Space>' then d[#d], d[#d - 1] = nil, nil; mudou() end
    end)
    if nome == 'menu' then return M.menu() elseif nome == 'indice' then return M.indice() elseif nome == 'perguntar' then return casa().conversar() end
    if j and j[nome] then j[nome](j); mudou() end
  end, { buffer = buf, nowait = true, desc = desc })
end

--- As teclas do Espaço que valem em um exercício.
local function comandos(buf)
  comando('d', 'dica', 'Dica', buf)
  comando('s', 'resolver', 'Solução', buf)
  comando('r', 'repetir', 'Recomeçar', buf)
  comando('n', 'seguir', 'Pular', buf)
  comando('y', 'perguntar', 'Perguntar para ela', buf)
  comando('p', 'menu', 'Treino', buf)
  if M.curso then comando('i', 'indice', 'Índice do curso', buf) end
end

--- Prepara um buffer de exercício: as teclas e o que esta configuração faria no meio da resposta.
local function preparar_buffer(buf)
  if vim.b[buf].yandevim_pronto then return end
  vim.b[buf].yandevim_pronto, vim.b[buf].completion = true, false
  comandos(buf)
  -- Nesta configuração H e L trocam de buffer. Aqui elas são as do Vim.
  vim.keymap.set('n', 'H', 'H', { buffer = buf })
  vim.keymap.set('n', 'L', 'L', { buffer = buf })
  local p = M.jogo.rodada and M.jogo.rodada.projeto
  if not p then return end
  vim.bo[buf].undofile = false
  vim.keymap.set('n', 'gd', p.definicao, { buffer = buf, nowait = true })
  vim.keymap.set('n', '<leader>e', p.explorador, { buffer = buf })
end

--- Troca a rodada em jogo por outra.
local function por(j, ex, ao_acabar)
  local win = M.win.principal
  if vim.fn.mode() ~= 'n' then vim.cmd.stopinsert() end
  api.nvim_set_current_win(win)
  if j.rodada then api.nvim_win_set_buf(win, M.buf.menu); j.rodada:fechar(); j.rodada = nil end
  j.rodada = rodada.nova(principal, ex, ao_acabar, ex.project and vim.tbl_extend('force', conteudo().projetos[ex.project], ex.extra or {}))
  for nome, valor in pairs { number = true, relativenumber = true, cursorline = true, signcolumn = 'no' } do vim.wo[win][nome] = valor end
  vestir(win, not ex.project and (ex.title ~= '' and ex.title or 'exercício') or nil)
  preparar_buffer(api.nvim_win_get_buf(win))
  if ex.project and ex.tree ~= false and j.lista then j.rodada.projeto.mostrar() end
  mudou()
end

--- Com o exercício feito, Enter segue e r repete.
local function teclas_do_fim(j)
  local buf = api.nvim_win_get_buf(M.win.principal)
  vim.keymap.set('n', '<CR>', function() j:seguir() end, { buffer = buf })
  vim.keymap.set('n', 'r', function() j:repetir() end, { buffer = buf })
end

local function acoes(linhas, lista)
  local espaco = vale(M.win.painel) and api.nvim_win_get_width(M.win.painel) < 78 and '  ' or '   '
  local linha = {}
  for i, a in ipairs(lista) do
    if i > 1 then linha[#linha + 1] = { espaco } end
    linha[#linha + 1] = { a[1], 'YandeTecla' }
    linha[#linha + 1] = { ' ' .. a[2], 'YandeDim' }
  end
  linhas[#linhas + 1] = {}
  linhas[#linhas + 1] = linha
end

local function meta(linhas, r)
  if not r.meta then return end
  vim.list_extend(linhas, { {}, { { 'Deixe assim:', 'YandeDim' } } })
  for _, m in ipairs(r.meta) do
    linhas[#linhas + 1] = m == 'corte' and { { '   ⋮', 'YandeDim' } } or { { ('%3d '):format(m.n), 'YandeDim' }, { m.texto == '' and ' ' or m.texto, m.nova and 'YandeCerta' or 'YandeFala' } }
  end
end

-- As duas soluções lado a lado: verde para a que gasta menos teclas, vermelho para a outra.
local function comparar(linhas, r, largura)
  local c = solucao.compare(r.digitadas, solucao.tokens(r.ex.sol))
  local a_mais = 0
  for _, m in ipairs(c.changes) do a_mais = a_mais + m.saved end
  local minha, dela = 'YandeCodigo', 'YandeCodigo'
  if a_mais > 0 then minha, dela = 'YandeErrada', 'YandeCerta' elseif a_mais < 0 then minha, dela = 'YandeCerta', 'YandeErrada' end
  local function pedacos(lista, estilo)
    local out = {}
    for i, p in ipairs(lista) do
      if i > 40 then out[#out + 1] = { '…', 'YandeDim' } break end
      local junto = table.concat(vim.tbl_map(function(k) return k == '<Space>' and #p.keys > 1 and ' ' or k end, p.keys))
      out[#out + 1] = { junto, p.only and estilo or 'YandeCodigo' }
      if p.times > 1 then out[#out + 1] = { '×' .. p.times, 'YandeDim', junto = true } end
    end
    return out
  end
  linhas[#linhas + 1] = {}
  vim.list_extend(linhas, tela.fluxo('Sua solução  ', pedacos(c.mine, minha), largura))
  if not c.same then vim.list_extend(linhas, tela.fluxo('Referência   ', pedacos(c.ref, dela), largura)) end
end

-- Exercícios em sequência ---------------------------------------------------

local Exercicios = {}
Exercicios.__index = Exercicios

function Exercicios:abrir(i)
  self.i, self.ajuda = i, 0
  figura.calma()
  local ex = self.lista[i]
  por(self, ex, function()
    local n = #self.rodada.digitadas
    local antes = recordes.guardar('done', ex.id, n)
    if self.ajuda > 1 then
      -- Com a solução na tela, ela gosta, mas não esquece.
      M.sequencia = 0
      figura.reagir('feliz', 1500, { pulo = true, coracoes = 3 })
      dizer(falas.de('acerto_com_cola'))
    else comemorar(self.rodada) end
    if self.licao and not antes then self:concluir() end
    teclas_do_fim(self)
  end)
end
--- A lição ou o curso acabou agora?
function Exercicios:concluir()
  local feitos = recordes.ler().done
  for _, ex in ipairs(self.lista) do if not feitos[ex.id] then return end end
  if recordes.do_curso() >= recordes.TOTAL then
    self.formatura = true
    figura.reagir('amando', 20000, { pulo = true, coracoes = 60 })
    dizer(falas.de('formatura'))
    casa().medir()
  else
    figura.reagir('amando', 5000, { pulo = true, coracoes = 24 })
    dizer(falas.de('aula_feita'))
  end
end
function Exercicios:seguir()
  if not self.rodada.feito then M.sequencia = 0 end
  if self.formatura then return M.indice() end
  if self.lista[self.i + 1] then return self:abrir(self.i + 1) end
  if not self.licao then return M.menu() end
  if not conteudo().licoes[self.licao + 1] then return M.indice() end
  M.aula(self.licao + 1)
end
--- Gastar muito mais teclas que a referência conta como erro.
function Exercicios:tecla()
  if #self.rodada.digitadas % (self.rodada.par * 3 + 12) == 0 then vim.schedule(errou) end
end
function Exercicios:repetir()
  local errado = not self.rodada.feito and #self.rodada.digitadas > 0
  self:abrir(self.i)
  if errado then errou() end
end
function Exercicios:dica()
  self.ajuda = math.max(1, self.ajuda)
  dizer(falas.de('dica'))
end
function Exercicios:resolver()
  self.ajuda = 2
  figura.reagir('desconfiada', 3000)
  dizer(falas.de('solucao'))
  errou()
end

function Exercicios:painel(largura)
  local r, ultimo = self.rodada, self.i == #self.lista
  local ex, n = r.ex, #r.digitadas
  local conta = ('  %d de %d · %s · referência %d'):format(self.i, #self.lista, teclas(n), r.par)
  if r.feito and r.projeto then conta = ('  %d de %d'):format(self.i, #self.lista) end
  if #r.alvos > 1 then conta = conta .. (' · alvo %d de %d'):format(math.min(r.passo + 1, #r.alvos), #r.alvos) end
  local linhas = { { { ex.title, 'YandeNome' }, { conta, 'YandeDim' } }, {} }
  if r.feito then
    local nota = n == r.par and 'O mesmo número de teclas da referência.' or n < r.par and ('Mais curta que a referência, que usa %d.'):format(r.par) or ('A referência usa %d, %s a menos.'):format(r.par, teclas(n - r.par))
    vim.list_extend(linhas, tela.paragrafo(('Feito em %s. %s'):format(teclas(n), nota), largura, 'YandeOk'))
    if self.formatura then vim.list_extend(linhas, tela.paragrafo('Você concluiu os 100 exercícios do curso. O treino continua em `Espaço p`.', largura, 'YandeOk')) end
    if r.projeto then vim.list_extend(linhas, tela.paragrafo('Referência: `' .. ex.sol .. '`', largura)) elseif not ex.par then comparar(linhas, r, largura) end
    acoes(linhas, { { 'Enter', self.formatura and 'índice' or not ultimo and 'próximo' or self.licao and 'próxima lição' or 'voltar ao treino' }, { 'r', 'repetir' }, { 'Espaço y', 'perguntar para ela' } })
    return linhas
  end
  vim.list_extend(linhas, tela.paragrafo(ex.brief, largura))
  for i, tarefa in ipairs(ex.project and ex.tasks or {}) do
    local ok = i <= r.passo
    vim.list_extend(linhas, tela.paragrafo((ok and '✓ ' or '· ') .. tarefa, largura, ok and 'YandeOk' or 'YandeFala'))
  end
  if r.certo then linhas[#linhas + 1] = { { 'Texto certo. Falta voltar ao modo Normal: Esc', 'YandeOk' } } end
  if self.ajuda > 0 then linhas[#linhas + 1] = {}; vim.list_extend(linhas, tela.paragrafo(ex.hint, largura, 'YandeDica')) end
  if self.ajuda > 1 then linhas[#linhas + 1] = { { 'Uma solução: ', 'YandeDica' }, { ex.sol, 'YandeCodigo' } } end
  meta(linhas, r)
  acoes(linhas, { { 'Espaço d', 'dica' }, { 's', 'solução' }, { 'r', 'recomeçar' }, { 'n', 'pular' }, self.licao and { 'i', 'índice' } or { 'p', 'treino' }, { 'y', 'perguntar' } })
  return linhas
end

-- Rodadas contra o relógio ---------------------------------------------------

local Corrida = {}
Corrida.__index = Corrida

function Corrida:comecar()
  self.acabou, self.inicio, self.feitas, self.gastas, self.par = false, nil, 0, 0, 0
  -- Sorteia os grupos de quatro, para manter a alternância dos jogos que têm quatro tipos de rodada.
  self.ordem = {}
  for g = 0, math.floor(#self.jogo.rodadas / 4) - 1 do table.insert(self.ordem, math.random(#self.ordem + 1), g) end
  self:abrir()
end
function Corrida:abrir()
  local g = self.ordem[math.floor(self.feitas / 4) % #self.ordem + 1]
  por(self, self.jogo.rodadas[g * 4 + self.feitas % 4 + 1], function() self:acertou() end)
end
function Corrida:passado() return self.inicio and (vim.uv.hrtime() - self.inicio) / 1e6 or 0 end
function Corrida:tecla()
  if self.inicio then return end
  self.inicio = vim.uv.hrtime()
  if not self.ms then return end
  self.relogio = self.relogio or vim.uv.new_timer()
  self.relogio:start(200, 200, vim.schedule_wrap(function()
    if M.jogo ~= self or self.acabou or not self.inicio then return end
    if self:passado() >= self.ms then self:fim() else mudou() end
  end))
end
function Corrida:acertou()
  local r = self.rodada
  self.feitas, self.gastas, self.par = self.feitas + 1, self.gastas + #r.digitadas, self.par + r.par
  if not self.ms and self.feitas >= 10 then return self:fim() end
  comemorar(r, true)
  -- Um instante para ver que acertou.
  vim.defer_fn(function() if M.jogo == self and self.rodada == r and not self.acabou then self:abrir() end end, 120)
end
function Corrida:fim()
  self.acabou, self.rodada.feito = true, true
  if self.relogio then self.relogio:stop() end
  self.tempo = self.ms or self:passado()
  local valor = self.ms and self.feitas or self.tempo
  local antes = recordes.guardar(self.ms and 'best60' or 'best', self.jogo.id, valor)
  local novo = self.feitas > 0 and (not antes or self.ms and valor > antes or not self.ms and valor < antes)
  self.antes, self.recorde = antes, novo
  figura.reagir(novo and 'amando' or 'feliz', 4500, { pulo = true, coracoes = novo and 18 or 8 })
  dizer(falas.de(novo and 'recorde' or 'fim_de_jogo'))
  teclas_do_fim(self)
  mudou()
end
function Corrida:repetir() M.sequencia = 0; self:comecar() end
function Corrida:seguir() if self.acabou then self:repetir() end end

function Corrida:painel(largura)
  local linhas = { { { self.jogo.nome, 'YandeNome' } }, {} }
  if self.acabou then
    linhas[3] = { { self.ms and plural(self.feitas, 'rodada', 'rodadas') .. ' em 60 s' or segundos(self.tempo) .. ' s', 'YandeOk' } }
    vim.list_extend(linhas, tela.paragrafo(('%s, com referência de %d.'):format(teclas(self.gastas), self.par), largura))
    local antes = self.antes and (self.ms and plural(self.antes, 'rodada', 'rodadas') or segundos(self.antes) .. ' s')
    linhas[#linhas + 1] = { { self.recorde and (antes and 'Recorde novo. O anterior era ' .. antes .. '.' or 'Primeira partida registrada.') or antes and 'Seu recorde é ' .. antes .. '.' or '', 'YandeFala' } }
    acoes(linhas, { { 'Enter', 'jogar de novo' }, { 'Espaço p', 'voltar ao treino' } })
    return linhas
  end
  linhas[1][2] = { self.ms and ('  %d s · %s'):format(math.max(0, math.ceil((self.ms - self:passado()) / 1000)), plural(self.feitas, 'feita', 'feitas')) or ('  rodada %d de 10'):format(math.min(10, self.feitas + 1)), 'YandeDim' }
  vim.list_extend(linhas, tela.paragrafo(self.rodada.ex.brief, largura))
  meta(linhas, self.rodada)
  return linhas
end

-- Cobrinha --------------------------------------------------------------------

local Cobrinha = {}
Cobrinha.__index = Cobrinha
local ns = api.nvim_create_namespace('yandevim.cobrinha')
M.ritmo = { primeiro = 260, minimo = 90, passo = 0.96 } -- ms entre um passo e outro

function Cobrinha:comecar()
  local regras = require('yandevim.cobrinha')
  local velha, buf = self.rodada, api.nvim_create_buf(false, true)
  self.cobra, self.acabou, self.andando = regras.new(), false, false
  vim.bo[buf].undolevels = -1
  self.rodada = { buf = buf, digitadas = {}, conferir = function() self:cabeca() end, fechar = function() pcall(api.nvim_buf_delete, buf, { force = true }) end }
  api.nvim_win_set_buf(M.win.principal, buf)
  tela.limpa(M.win.principal)
  vestir(M.win.principal, 'Cobrinha')
  if velha then pcall(api.nvim_buf_delete, velha.buf, { force = true }) end
  comando('r', 'repetir', 'Recomeçar', buf)
  comando('p', 'menu', 'Voltar ao treino', buf)
  api.nvim_set_current_win(M.win.principal)
  self:pintar()
  mudou()
end
function Cobrinha:tecla(k)
  if self.acabou or not require('yandevim.cobrinha').dirs[k] then return end
  self.cobra:turn(k)
  if not self.andando then self.andando = true; self:marcar() end
end
function Cobrinha:marcar()
  self.relogio = self.relogio or vim.uv.new_timer()
  self.relogio:start(math.floor(math.max(M.ritmo.minimo, M.ritmo.primeiro * M.ritmo.passo ^ self.cobra.eaten)), 0, vim.schedule_wrap(function()
    if M.jogo == self and not self.acabou and self.andando then self:passo() end
  end))
end
function Cobrinha:passo()
  if api.nvim_get_current_win() ~= M.win.principal then return self:marcar() end -- em outra janela, o jogo espera
  local antes = self.cobra.eaten
  self.cobra:step()
  local comeu = self.cobra.eaten
  if comeu > antes then figura.reagir('feliz', 900, { pulo = true, coracoes = math.min(12, 2 + comeu) }) end
  if self.cobra.alive then self:pintar(); self:marcar()
  else
    self.acabou, self.andando = true, false
    self.antes = recordes.guardar('best60', 'cobrinha', comeu) or 0
    local novo = comeu > self.antes
    if novo then figura.reagir('amando', 4500, { pulo = true, coracoes = 18 }) else figura.reagir('desconfiada', 2500) end
    dizer(falas.de(novo and 'recorde' or 'cobrinha_fim'))
    teclas_do_fim(self)
  end
  mudou()
end
function Cobrinha:pintar()
  local buf, lugar = self.rodada.buf, require('yandevim.cobrinha').place
  vim.bo[buf].modifiable = true
  api.nvim_buf_set_lines(buf, 0, -1, false, self.cobra:draw())
  vim.bo[buf].modifiable = false
  api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  local function marca(casa_, estilo)
    local l, c = lugar(casa_)
    api.nvim_buf_set_extmark(buf, ns, l, c, { end_col = c + 2, hl_group = estilo })
  end
  for _, c in ipairs(self.cobra.body) do marca(c, 'YandeCerta') end
  if self.cobra.food then marca(self.cobra.food, 'YandeAmeaca') end
  self:cabeca()
end
--- Quem anda é o jogo: o cursor sempre volta para a cabeça.
function Cobrinha:cabeca()
  if not vale(M.win.principal) or api.nvim_win_get_buf(M.win.principal) ~= self.rodada.buf then return end
  local l, c = require('yandevim.cobrinha').place(self.cobra.body[1])
  local agora = api.nvim_win_get_cursor(M.win.principal)
  if agora[1] ~= l + 1 or agora[2] ~= c then api.nvim_win_set_cursor(M.win.principal, { l + 1, c }) end
end
function Cobrinha:repetir()
  if self.relogio then self.relogio:stop() end
  self:comecar()
end
function Cobrinha:seguir() if self.acabou then self:repetir() end end
function Cobrinha:painel(largura)
  local n = self.cobra.eaten
  if self.acabou then
    local linhas = { { { plural(n, 'fruta', 'frutas'), 'YandeOk' } }, { { n > self.antes and ('Recorde novo. O anterior era %d.'):format(self.antes) or ('Seu recorde é %d.'):format(self.antes), 'YandeFala' } } }
    acoes(linhas, { { 'Enter', 'jogar de novo' }, { 'Espaço p', 'voltar ao treino' } })
    return linhas
  end
  local linhas = { { { 'Cobrinha', 'YandeNome' }, { '  ' .. plural(n, 'fruta', 'frutas'), 'YandeDim' } }, {} }
  vim.list_extend(linhas, tela.paragrafo('`h` esquerda, `j` baixo, `k` cima, `l` direita. Coma as frutas e não bata na parede nem no próprio corpo. Começa na primeira tecla.', largura))
  acoes(linhas, { { 'Espaço p', 'voltar ao treino' } })
  return linhas
end

-- ── Menu ────────────────────────────────────────────────────────────────────

local function iniciar(modo, classe, campos)
  encerrar_jogo()
  M.sequencia = 0
  casa().estado.voce = nil
  arrumar(modo)
  M.jogo = setmetatable(campos, classe)
  if campos.lista then M.jogo:abrir(campos.i or 1) else M.jogo:comecar() end
end
local function jogar(classe, campos) return function() iniciar('treino', classe, campos()) end end

--- Quantos exercícios da lista já foram feitos e qual é o primeiro que falta.
local function feitos(lista, done)
  local n, falta = 0, nil
  for i, ex in ipairs(lista) do if done[ex.id] then n = n + 1 else falta = falta or i end end
  return n, falta
end

--- Os exercícios já feitos com mais folga em relação à referência, com um pouco de sorteio.
local function revisao(r)
  local out = {}
  for _, l in ipairs(conteudo().licoes) do for _, ex in ipairs(l.lista) do
    if r.done[ex.id] then out[#out + 1] = { ex = ex, folga = r.done[ex.id] / contar(ex) + math.random() * 0.3 } end
  end end
  table.sort(out, function(a, b) return a.folga > b.folga end)
  return vim.tbl_map(function(x) return x.ex end, vim.list_slice(out, 1, 8))
end

--- Uma lista em que cada linha faz algo com Enter.
local function lista(titulo, nota)
  local l = { linhas = { { { titulo, 'YandeNome' }, { '   ' .. nota, 'YandeDim' } } }, acao = {} }
  function l.titulo(t) vim.list_extend(l.linhas, { {}, { { t, 'YandeDim' } } }) end
  function l.item(nome, extra, f, completo)
    l.linhas[#l.linhas + 1] = { { '  ' .. nome .. (' '):rep(math.max(1, 40 - vim.fn.strdisplaywidth(nome))), 'YandeFala' }, { extra, completo and 'YandeOk' or 'YandeDim' } }
    l.acao[#l.linhas] = f
  end
  return l
end

local function itens_do_treino()
  local d, r = conteudo(), recordes.ler()
  local l = lista('Treino', 'Enter escolhe · q volta para a homepage')
  l.titulo('Para hoje')
  if #revisao(r) > 0 then l.item('Revisão', 'oito exercícios para refazer com menos teclas', jogar(Exercicios, function() return { lista = revisao(recordes.ler()) } end)) end
  local n, falta = feitos(d.golfe, r.done)
  l.item('Golfe', ('mesmo resultado, menos teclas · %d de %d'):format(n, #d.golfe), jogar(Exercicios, function() return { lista = d.golfe, i = falta } end))
  l.item('Cobrinha', r.best60.cobrinha and 'recorde ' .. r.best60.cobrinha or 'hjkl sem parar', jogar(Cobrinha, function() return {} end))
  l.item('Curso', ('as lições, com ela de professora · %d de %d'):format(recordes.do_curso(), recordes.TOTAL), function() M.indice() end)
  l.titulo('Dez rodadas contra o relógio')
  for _, g in ipairs(d.jogos) do l.item(g.nome, r.best[g.id] and 'recorde ' .. segundos(r.best[g.id]) .. ' s' or '', jogar(Corrida, function() return { jogo = g } end)) end
  l.titulo('Sessenta segundos')
  for _, g in ipairs(d.jogos) do l.item(g.nome, r.best60[g.id] and 'recorde ' .. r.best60[g.id] or '', jogar(Corrida, function() return { jogo = g, ms = 60000 } end)) end
  vim.list_extend(l.linhas, { {}, { { 'Os jogos Andar com hjkl, Salto relativo, Mira na linha, Troca de palavra,', 'YandeDim' } }, { { 'Dentro dos pares e Cobrinha são inspirados no vim-be-good, de ThePrimeagen.', 'YandeDim' } } })
  return l, 4
end

local function itens_do_curso()
  local d, done, atual = conteudo(), recordes.ler().done, nil
  local l = lista('Curso de Vim', ('%d de %d exercícios · Enter abre · q volta para a homepage'):format(recordes.do_curso(), recordes.TOTAL))
  for numero, nome in ipairs(d.dias) do
    l.titulo(('Dia %d: %s'):format(numero, nome))
    for i, x in ipairs(d.licoes) do
      if x.dia == numero then
        local n = feitos(x.lista, done)
        l.item(x.id:gsub('-', '.') .. '  ' .. x.nome, n == #x.lista and '✓ completa' or ('%d de %d'):format(n, #x.lista), function() M.aula(i) end, n == #x.lista)
        if n < #x.lista then atual = atual or #l.linhas end
      end
    end
  end
  l.titulo('Depois da aula')
  l.item('Cheatsheet', 'os comandos do curso em uma página', function() M.cola() end)
  l.item('Treino', 'golfe, jogos contra o relógio e revisão', function() M.menu() end)
  return l, atual or 4
end

--- Mostra uma lista na janela principal, com o cursor onde estava da última vez.
local function mostrar(itens, curso)
  encerrar_jogo()
  M.curso, M.erros = curso, 0
  arrumar('lista')
  if vim.fn.mode() ~= 'n' then vim.cmd.stopinsert() end
  local win, buf = M.win.principal, M.buf.menu
  api.nvim_win_set_buf(win, buf)
  tela.limpa(win)
  vim.wo[win][0].cursorline = true
  vestir(win, curso and 'curso' or 'treino')
  local l, linha = itens()
  tela.escrever(buf, l.linhas)
  M.acao = l.acao
  api.nvim_set_current_win(win)
  pcall(api.nvim_win_set_cursor, win, { not curso and M.linha.treino or linha, 2 })
  casa().desenhar()
end

--- Garante a aba aberta e avisa se ela acabou de abrir.
local function entrar()
  if M.aba and api.nvim_tabpage_is_valid(M.aba) then api.nvim_set_current_tabpage(M.aba) return false end
  M.montar()
  return true
end
function M.menu() entrar(); mostrar(itens_do_treino, false) end
function M.indice() entrar(); mostrar(itens_do_curso, true) end

local function seguir_link(pagina)
  local l = vim.fn.line('.')
  for _, x in ipairs(pagina.links) do
    if x[1] == l then
      local id = x[2]:match('^/licao/(.+)$')
      if id then return M.aula(id) elseif x[2] == '/pratica' then return M.menu() else return M.indice() end
    end
  end
end

--- Uma página do curso em um buffer só de leitura.
local function pagina(nome, p)
  local buf = M.buf[nome]
  tela.pagina(buf, p)
  vim.b[buf].completion = false
  vim.keymap.set('n', '<CR>', function() seguir_link(p) end, { buffer = buf })
  comando('i', 'indice', 'Índice do curso', buf)
  return buf
end

function M.cola()
  entrar()
  mostrar(itens_do_curso, true)
  local win = M.win.principal
  api.nvim_win_set_buf(win, pagina('cola', conteudo().cola))
  tela.limpa(win)
  vim.wo[win][0].cursorline = true
  vestir(win, 'cheatsheet')
  vim.keymap.set('n', 'q', M.indice, { buffer = M.buf.cola, nowait = true })
  api.nvim_win_set_cursor(win, { 1, 0 })
end

--- Abre uma lição, pelo número na lista ou pelo nome, como '2-1', no primeiro exercício que falta.
function M.aula(qual)
  local i, licoes = tonumber(qual), conteudo().licoes
  for k, l in ipairs(licoes) do if l.id == qual then i = k end end
  local l = licoes[i]
  if not l then return vim.notify('Não existe a lição ' .. tostring(qual), vim.log.levels.WARN) end
  entrar()
  M.curso, M.erros = true, 0
  local _, falta = feitos(l.lista, recordes.ler().done)
  pagina('licao', l.pagina)
  comandos(M.buf.licao)
  iniciar('aula', Exercicios, { lista = l.lista, i = falta, licao = i })
  vim.w[M.win.licao].titulo = l.id:gsub('-', '.') .. '  ' .. l.nome
  api.nvim_win_set_cursor(M.win.licao, { 1, 0 })
  dizer(falas.de('aula'))
end

function M.fechar()
  if not M.aba then return end
  local aba = M.aba
  encerrar_jogo()
  M.aba, M.mexendo, M.curso, M.modo = nil, true, false, nil
  if api.nvim_tabpage_is_valid(aba) then
    if #api.nvim_list_tabpages() == 1 then vim.cmd('tabnew') end
    vim.cmd.tabclose(api.nvim_tabpage_get_number(aba))
  end
  for _, b in pairs(M.buf) do pcall(api.nvim_buf_delete, b, { force = true }) end
  M.win, M.buf, M.mexendo = {}, {}, false
  opcoes(false)
  figura.calma()
  casa().desenhar()
end

-- ── Início ──────────────────────────────────────────────────────────────────

function M.desenhar()
  if not M.visivel() then return end
  if vale(M.win.ela) then desenhar_ela() else mudou() end
end
--- Há onde mostrar uma resposta dela nesta aba?
function M.cabe_fala() return vale(M.win.ela) or vale(M.win.painel) end
function M.na_aula() return M.curso and M.visivel() end

--- Redesenha o painel da tarefa.
function mudou()
  local j = M.jogo
  if not j or not j.rodada or not vale(M.win.painel) then return end
  local largura = api.nvim_win_get_width(M.win.painel) - 3
  local linhas = j:painel(largura)
  -- Sem espaço para ela do lado, a fala vai no painel.
  if not vale(M.win.ela) then linhas[#linhas + 1] = {}; vim.list_extend(linhas, tela.paragrafo(casa().estado.fala, largura)) end
  linhas = vim.tbl_map(function(l) return vim.list_extend({ { ' ' } }, l) end, linhas)
  tela.escrever(M.buf.painel, linhas)
  -- O exercício fica com pelo menos cinco linhas.
  local coluna = api.nvim_win_get_height(M.win.painel) + api.nvim_win_get_height(M.win.principal)
  local altura = math.max(1, math.min(#linhas, coluna - 5))
  if api.nvim_win_get_height(M.win.painel) ~= altura then api.nvim_win_set_height(M.win.painel, altura) end
end

--- O exercício em jogo, para ela responder sobre ele.
function M.contexto()
  local r = M.jogo and M.jogo.rodada
  if not r or not r.ex then return nil end
  local ex, cursor = r.ex, api.nvim_win_get_cursor(M.win.principal)
  local buf = api.nvim_win_get_buf(M.win.principal)
  local linhas = {}
  for i, l in ipairs(api.nvim_buf_get_lines(buf, 0, 120, false)) do linhas[i] = ('%s%3d  %s'):format(i == cursor[1] and '>' or ' ', i, l) end
  local alvos = r.projeto and ('É um projeto com arquivos de verdade em uma pasta temporária. Tarefas (%d já feitas):\n- %s\nNeste exercício, `Espaço e` vai para o explorador, `Espaço Espaço` abre pelo nome, `Espaço /` busca e `gd` vai para a definição. O arquivo aberto é %s.'):format(r.passo, table.concat(ex.tasks, '\n- '), r.projeto.current() or 'nenhum')
    or ex.targets and 'O objetivo é levar o cursor até: ' .. table.concat(vim.tbl_map(function(a) return ('linha %d, coluna %d'):format(a[1], a[2] + 1) end, r.alvos), '; ') or 'O texto precisa ficar assim:\n' .. ex.target
  local licao = M.jogo.licao and conteudo().licoes[M.jogo.licao]
  local aula = licao and ('(você está de professora, dando a lição "%s" do curso de Vim)\n<licao>\n%s\n</licao>\n\n'):format(licao.nome, table.concat(licao.pagina.lines, '\n')) or ''
  return aula .. ('<exercicio titulo="%s" feito="%s">\n%s\n%s\n\nO texto agora, com o cursor na linha %d, coluna %d:\n%s\n\nTeclas já digitadas: %s\nReferência: %s\n</exercicio>\n%s'):format(
    ex.title, r.feito and 'sim' or 'não', ex.brief, alvos, cursor[1], cursor[2] + 1, table.concat(linhas, '\n'), table.concat(r.digitadas), ex.sol,
    r.feito and '(o exercício já foi feito: pode comentar as duas soluções)' or '(a pessoa está treinando: dê uma pista que a faça pensar e só entregue a solução inteira se ela pedir)')
end

local function eventos()
  local grupo = api.nvim_create_augroup('yandevim.pratica', {})
  local function conferir()
    if M.jogo and M.jogo.rodada and M.visivel() then M.jogo.rodada:conferir(); mudou() end
  end
  api.nvim_create_autocmd({ 'CursorMoved', 'TextChanged', 'TextChangedI', 'ModeChanged', 'BufEnter', 'BufWritePost' }, { group = grupo, callback = function()
    if M.jogo and api.nvim_get_current_win() == M.win.principal then vim.schedule(conferir) end
  end })
  -- As janelas dela e do painel são só para ver.
  api.nvim_create_autocmd('WinEnter', { group = grupo, callback = function()
    local w = api.nvim_get_current_win()
    if M.visivel() and not M.mexendo and (w == M.win.ela or w == M.win.painel) and vale(M.win.principal) then api.nvim_set_current_win(M.win.principal) end
  end })
  api.nvim_create_autocmd('WinResized', { group = grupo, callback = function() vim.schedule(function() ajustar(); mudou() end) end })
  local function projeto() return M.jogo and M.jogo.rodada and M.jogo.rodada.projeto end
  api.nvim_create_autocmd('BufWinEnter', { group = grupo, callback = function(e)
    local p = projeto()
    if p and p.rel(e.buf) then preparar_buffer(e.buf) end
  end })
  -- Os exercícios não precisam de servidor de linguagem.
  api.nvim_create_autocmd('LspAttach', { group = grupo, callback = function(e)
    local p = projeto()
    if p and p.rel(e.buf) then vim.schedule(function() pcall(vim.lsp.buf_detach_client, e.buf, e.data.client_id) end) end
  end })
  -- :q em qualquer janela sai. Em um exercício com arquivos, fecha só o arquivo: a janela volta com outro.
  local function reabrir(p, buf)
    if api.nvim_buf_is_valid(buf) and p.rel(buf) and not vim.bo[buf].modified then pcall(api.nvim_buf_delete, buf, {}) end
    if not M.aba or not vale(M.win.painel) or projeto() ~= p then return end
    local resto = p.buffers()
    M.win.principal = api.nvim_open_win(resto[#resto] or api.nvim_create_buf(true, false), true, { win = M.win.painel, split = 'below' })
    vestir(M.win.principal, nil)
    comandos(api.nvim_win_get_buf(M.win.principal))
    if M.jogo.rodada.feito then teclas_do_fim(M.jogo) end
    mudou()
  end
  api.nvim_create_autocmd('WinClosed', { group = grupo, callback = function(e)
    if not M.aba or M.mexendo then return end
    local p, fechada = projeto(), tonumber(e.match)
    if p and fechada == M.win.principal then local buf = e.buf return vim.schedule(function() reabrir(p, buf) end) end
    for _, w in pairs(M.win) do if w == fechada then return vim.schedule(M.fechar) end end
  end })
  api.nvim_create_autocmd('TabLeave', { group = grupo, callback = function() if M.visivel() then opcoes(false) end end })
  api.nvim_create_autocmd('TabEnter', { group = grupo, callback = function() if M.visivel() then opcoes(true) end; casa().desenhar() end })
  api.nvim_create_autocmd('CursorMoved', { group = grupo, callback = function() if not M.jogo and not M.curso and M.visivel() then M.linha.treino = vim.fn.line('.') end end })
  vim.on_key(function(_, tecla)
    local j = M.jogo
    if not j or not j.rodada or not tecla or tecla == '' or j.rodada.feito or j.acabou or M.perguntando or not M.visivel() then return end
    -- Com arquivos, o explorador e as buscas também são parte da resposta.
    local w = api.nvim_get_current_win()
    if w == M.win.licao or w ~= M.win.principal and not j.rodada.projeto then return end
    for _, k in ipairs(solucao.tokens(vim.fn.keytrans(tecla))) do
      if not (#k > 1 and (k:match('Mouse') or k:match('Scroll') or k:match('Release') or k:match('Drag'))) then
        k = solucao.plain(k)
        table.insert(j.rodada.digitadas, k)
        if j.tecla then j:tecla(k) end
      end
    end
  end)
end

local pronto = false
function M.montar()
  if not pronto then
    pronto = true
    eventos()
    -- O que muda no disco e no explorador não gera evento de cursor.
    vim.uv.new_timer():start(200, 200, vim.schedule_wrap(function()
      local r = M.jogo and M.jogo.rodada
      if not r or not r.projeto or r.feito or not M.visivel() then return end
      local antes = r.passo
      r:conferir()
      if r.feito or r.passo ~= antes then mudou() end
    end))
  end
  casa().preparar()
  montar()
  opcoes(true)
  M.sequencia = 0
  casa().estado.voce = nil
  local function map(tecla, f) vim.keymap.set('n', tecla, f, { buffer = M.buf.menu, nowait = true }) end
  map('<CR>', function() local f = M.acao[vim.fn.line('.')]; if f then f() end end)
  map('q', M.fechar)
  casa().animar()
end

--- Abre o treino, ou volta para o que estava aberto.
function M.abrir()
  local nova = entrar()
  if nova or M.curso then mostrar(itens_do_treino, false); dizer(falas.de('treino')) end
end

--- Abre o curso no índice, ou volta para a lição que estava aberta. Com o nome de uma lição, como 2-1, vai direto.
function M.abrir_curso(qual)
  if (qual or '') ~= '' then return M.aula((qual:gsub('%.', '-'))) end
  local nova = entrar()
  if nova or not M.curso then mostrar(itens_do_curso, true); dizer(falas.de('indice')) end
end

return M
