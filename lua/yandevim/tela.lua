--- Texto com estilo: quebra, separa o que é tecla e escreve em um buffer.
local M = {}
local api = vim.api
local ns = api.nvim_create_namespace('yandevim')
local largo = vim.fn.strdisplaywidth

--- Quebra um texto em linhas de até `largura` colunas. O que está em um bloco de código não é refeito.
function M.quebrar(texto, largura)
  largura = math.max(largura, 10) -- uma janela espremida não pode virar um laço sem fim
  local out, codigo = {}, false
  for _, par in ipairs(vim.split(texto, '\n', { plain = true })) do
    local linha = ''
    if par:match('^%s*```') then codigo, par = not codigo, ''
    elseif codigo then out[#out + 1] = '`' .. vim.fn.strcharpart(par, 0, largura) .. '`'; par = '' end
    for palavra in par:gmatch('%S+') do
      while largo(palavra) > largura do
        if linha ~= '' then out[#out + 1] = linha; linha = '' end
        out[#out + 1] = vim.fn.strcharpart(palavra, 0, largura)
        palavra = vim.fn.strcharpart(palavra, largura)
      end
      if linha ~= '' and largo(linha .. ' ' .. palavra) > largura then out[#out + 1] = linha; linha = '' end
      linha = linha == '' and palavra or linha .. ' ' .. palavra
    end
    if linha ~= '' then out[#out + 1] = linha end
  end
  return out
end

--- Separa o que está entre crases, que são teclas e código, do resto.
function M.partes(linha, estilo)
  local out = {}
  for normal, tecla in (linha .. '``'):gmatch('([^`]*)`([^`]*)`') do
    if normal ~= '' then out[#out + 1] = { normal, estilo or 'YandeFala' } end
    if tecla ~= '' then out[#out + 1] = { tecla, 'YandeCodigo' } end
  end
  return out
end

--- Um texto inteiro já quebrado, em linhas de { { texto, estilo }... }.
function M.paragrafo(texto, largura, estilo)
  return vim.tbl_map(function(l) return M.partes(l, estilo) end, M.quebrar(texto, largura))
end

--- Pedaços separados por espaço, quebrados na largura e alinhados depois do rótulo.
function M.fluxo(rotulo, pedacos, largura)
  local inicio, out = largo(rotulo), {}
  local linha, usado = { { rotulo, 'YandeDim' } }, inicio
  for _, p in ipairs(pedacos) do
    local espaco = usado > inicio and not p.junto and 1 or 0
    if espaco == 1 and usado + 1 + largo(p[1]) > largura then
      out[#out + 1] = linha
      linha, usado, espaco = { { (' '):rep(inicio) } }, inicio, 0
    end
    if espaco == 1 then linha[#linha + 1] = { ' ' } end
    linha[#linha + 1] = p
    usado = usado + espaco + largo(p[1])
  end
  out[#out + 1] = linha
  return out
end

local antes = {} -- o que cada buffer mostra, para não reescrever o mesmo

--- Escreve as linhas no buffer. `topo` são linhas vazias antes. Devolve onde ficou cada pedaço com `item`.
function M.escrever(buf, linhas, topo)
  local texto, marcas, itens = {}, {}, {}
  for _ = 1, topo or 0 do texto[#texto + 1] = '' end
  for _, linha in ipairs(linhas) do
    local s = ''
    for _, p in ipairs(linha) do
      if p[2] then marcas[#marcas + 1] = { #texto, #s, #s + #p[1], p[2] } end
      if p.item then itens[p.item] = { #texto + 1, #s } end
      s = s .. p[1]
    end
    texto[#texto + 1] = s
  end
  local chave = table.concat(texto, '\n') .. table.concat(vim.tbl_map(function(m) return m[1] .. ' ' .. m[2] .. ' ' .. m[4] end, marcas), '\n')
  if antes[buf] == chave then return itens end
  if not antes[buf] then api.nvim_buf_attach(buf, false, { on_detach = function() antes[buf] = nil end }) end
  antes[buf] = chave
  vim.bo[buf].modifiable = true
  api.nvim_buf_set_lines(buf, 0, -1, false, texto)
  vim.bo[buf].modifiable, vim.bo[buf].modified = false, false
  api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  for _, m in ipairs(marcas) do api.nvim_buf_set_extmark(buf, ns, m[1], m[2], { end_col = m[3], hl_group = m[4] }) end
  return itens
end

local estilos = { ['p-h1'] = 'YandeNome', ['p-h2'] = 'YandeSecao', ['p-h3'] = 'YandeSecao', ['p-key'] = 'YandeTexto', ['p-bold'] = 'YandeForte', ['p-code'] = 'YandeBloco', ['p-link'] = 'YandeLink', ['p-arrow'] = 'YandeDim', ['p-dim'] = 'YandeDim', ['p-note'] = 'YandeNota' }
local fundo = { ['p-code'] = true, ['p-note'] = true, ['p-h1'] = true, ['p-h2'] = true, ['p-link'] = true }

--- Uma página do curso, que já vem quebrada e com as marcas prontas.
function M.pagina(buf, pagina)
  antes[buf] = nil
  vim.bo[buf].modifiable = true
  api.nvim_buf_set_lines(buf, 0, -1, false, pagina.lines)
  vim.bo[buf].modifiable, vim.bo[buf].modified = false, false
  api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  for _, m in ipairs(pagina.marks) do
    api.nvim_buf_set_extmark(buf, ns, m[1], m[2], { end_col = math.min(m[3], #pagina.lines[m[1] + 1]), hl_group = estilos[m[4]], priority = fundo[m[4]] and 10 or 20 })
  end
end

local modos = {
  n = { 'NORMAL', 'YandeModoN' }, i = { 'INSERT', 'YandeModoI' }, R = { 'REPLACE', 'YandeModoR' }, c = { 'COMMAND', 'YandeModoC' }, v = { 'VISUAL', 'YandeModoV' },
  V = { 'V-LINE', 'YandeModoV' }, ['\22'] = { 'V-BLOCK', 'YandeModoV' }, s = { 'SELECT', 'YandeModoV' }, S = { 'SELECT', 'YandeModoV' }, t = { 'TERMINAL', 'YandeModoI' },
}
--- A barra das janelas do curso: o modo, com uma cor para cada um, o nome e a posição.
function M.barra()
  -- Dentro de %{% %}, a janela atual é a dona da barra.
  local win = api.nvim_get_current_win()
  if vim.w[win].titulo == ' ' then return ' ' end -- a dela e a do painel ficam vazias
  local modo = api.nvim_get_mode().mode
  local m = modo:sub(1, 2) == 'no' and { 'OPERATOR', 'YandeModoC' } or modos[modo:sub(1, 1)] or modos.n
  local gravando = vim.fn.reg_recording()
  local ativa = win == tonumber(vim.g.actual_curwin)
  return (ativa and ('%%#%s# %s %%*'):format(m[2], m[1]) or '') .. ' ' .. (vim.w[win].titulo or '%{fnamemodify(bufname(), ":.")}%{&modified && &buftype == "" ? " [+]" : ""}')
    .. '%=' .. (ativa and gravando ~= '' and 'gravando @' .. gravando .. '  ' or '') .. '%l:%c '
end

--- Uma janela só de leitura, sem números nem colunas. Com [0] vale só para este buffer nela.
function M.limpa(win)
  for nome, valor in pairs { number = false, relativenumber = false, cursorline = false, signcolumn = 'no', list = false, wrap = false, scrolloff = 0, foldcolumn = '0', fillchars = 'eob: ' } do
    vim.wo[win][0][nome] = valor
  end
end

return M
