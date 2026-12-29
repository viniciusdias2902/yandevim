--- O desenho dela em movimento: pisca, respira, fala, reage e solta corações.
local arte = require('yandevim.arte')
local M = { roupa = '', PASSO = 80, t = 0, animar = true, linhas_todas = arte.linhas, colunas_todas = arte.colunas }
local pisca_em, brilho_em, reacao, coracoes = 2500, 5000, nil, {}

-- Só o rosto, para quando falta espaço.
M.ROSTO = { linhas = { 4, 17 }, colunas = { 8, 37 } }
M.TUDO = { linhas = { 1, arte.linhas }, colunas = { 1, arte.colunas } }
-- O rosto e a mão, com o giz ou a faca, para a aula.
M.CLASSE = { linhas = { 4, 17 }, colunas = { 8, 47 } }
for _, r in ipairs { M.ROSTO, M.TUDO, M.CLASSE } do r.largura, r.altura = r.colunas[2] - r.colunas[1] + 1, r.linhas[2] - r.linhas[1] + 1 end

--- Passa um quadro.
function M.avancar()
  M.t = M.t + M.PASSO
  if M.t >= pisca_em + 2 * M.PASSO then pisca_em = M.t + math.random(2200, 5500) end
  if M.t >= brilho_em + 14 * M.PASSO then brilho_em = M.t + math.random(5000, 9000) end
  if reacao and M.t >= reacao.ate then reacao = nil end
  coracoes = vim.tbl_filter(function(c) return M.t < c.ate end, coracoes)
end

--- Muda a expressão por um tempo. o = { pulo, coracoes = quantos }.
function M.reagir(expressao, ms, o)
  o = o or {}
  reacao = { expressao = expressao, ate = M.t + ms, desde = M.t, pulo = o.pulo }
  if not M.animar then return end
  for i = 1, o.coracoes or 0 do
    local espera = i * 110
    coracoes[#coracoes + 1] = { x = math.random(2, arte.colunas - 2), y = math.random(12, arte.linhas), de = M.t + espera, ate = M.t + espera + math.random(1300, 2100), fase = math.random() * 6 }
  end
end
function M.calma() reacao, coracoes = nil, {} end
function M.reagindo() return reacao and reacao.expressao end

--- O nome do quadro de agora. Uma reação vence o humor.
local function quadro(humor, falando)
  local e = reacao and reacao.expressao or humor
  if not M.animar then return M.roupa .. e .. '000' end
  local pisca, boca, baixa = M.t >= pisca_em, falando and M.t % (4 * M.PASSO) < 2 * M.PASSO, M.t % 2400 >= 1200
  if reacao and reacao.pulo then
    local passou = M.t - reacao.desde
    pisca, boca, baixa = e == 'feliz', true, passou % 320 < 160 -- olhinhos fechados e pulando
  end
  local function n(x) return x and '1' or '0' end
  return M.roupa .. e .. n(pisca) .. n(boca) .. n(baixa)
end

--- Troca a letra de uma coluna, se ali estiver vazio ou for cabelo liso.
local function por(linha, coluna)
  local c = 0
  for i, p in ipairs(linha) do
    local n = vim.fn.strchars(p[1])
    if coluna <= c + n then
      local k = coluna - c - 1
      local letra = vim.fn.strcharpart(p[1], k, 1)
      local vazio, cabelo = not p[2], p[2] == 'Yande_cabelo' and letra == '█'
      if not vazio and not cabelo then return end
      table.remove(linha, i)
      local partes = { { vim.fn.strcharpart(p[1], 0, k), p[2] }, { '♥', vazio and 'YandeCoracao' or 'YandeCoracaoCabelo' }, { vim.fn.strcharpart(p[1], k + 1), p[2] } }
      for j = 3, 1, -1 do if partes[j][1] ~= '' then table.insert(linha, i, partes[j]) end end
      return
    end
    c = c + n
  end
end

--- As linhas do desenho agora, em pedaços { texto, estilo }.
function M.linhas(humor, falando, corte)
  corte = corte or M.TUDO
  local luz = math.floor((M.t - brilho_em) / M.PASSO)
  luz = M.animar and luz >= 0 and 5 + luz or nil
  local figura, out = arte[quadro(humor, falando)], {}
  for y = corte.linhas[1], corte.linhas[2] do
    local linha, c = {}, 0
    for _, p in ipairs(figura[y] or { { (' '):rep(arte.colunas) } }) do
      local n = vim.fn.strchars(p[1])
      local a, b = math.max(corte.colunas[1], c + 1), math.min(corte.colunas[2], c + n)
      if a <= b then
        local estilo = p[2] and (y == luz and p[2]:match('^lamina') and 'YandeBrilho' or 'Yande_' .. p[2]:gsub(' ', '_')) or nil
        linha[#linha + 1] = { vim.fn.strcharpart(p[1], a - c - 1, b - a + 1), estilo }
      end
      c = c + n
    end
    for _, k in ipairs(coracoes) do
      if M.t >= k.de then
        local vida = (M.t - k.de) / 1000
        local cy, cx = math.floor(k.y - vida * 9), math.floor(k.x + 2 * math.sin(vida * 4 + k.fase))
        if cy == y and cx >= corte.colunas[1] and cx <= corte.colunas[2] then por(linha, cx - corte.colunas[1] + 1) end
      end
    end
    out[#out + 1] = linha
  end
  return out
end

--- Um grupo de cores para cada par que o desenho usa.
function M.cores()
  local hl = require('tema').hl
  for _, linhas in pairs(arte) do
    if type(linhas) == 'table' and linhas[1] then
      for _, linha in ipairs(linhas) do for _, p in ipairs(linha) do
        local a, b = (p[2] or ''):match('^(%w+) ?(%w*)$')
        if a then hl('Yande_' .. p[2]:gsub(' ', '_'), arte.cores[a], arte.cores[b]) end
      end end
    end
  end
  hl('YandeCoracaoCabelo', '#ffffff', arte.cores.cabelo)
end

return M
