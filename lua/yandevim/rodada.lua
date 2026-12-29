--- Um exercício em jogo: monta o texto, conta teclas e sabe quando acabou. Veio do curso de Vim.
local api = vim.api
local ns = api.nvim_create_namespace('yandevim.rodada')
local tipos = { js = 'javascript', txt = 'text' }
local LONGO = 12

local R = {}
R.__index = R
local M = {}

--- Quantas teclas há em "ciwfoo<Esc>".
function M.contar(teclas) return vim.fn.strchars((teclas:gsub('<C%-.>', '.'):gsub('<%a+>', '.'))) end

--- Posição { linha, coluna } de "agulha" ou "agulha#2", a segunda ocorrência.
local function achar(texto, agulha)
  if not agulha then return { 1, 0 } end
  local palavra, n = agulha:match('^(.*)#(%d+)$')
  palavra = palavra or agulha
  local em = 0
  for _ = 1, tonumber(n or 1) do em = assert(texto:find(palavra, em + 1, true), 'não achei ' .. agulha) end
  local antes = texto:sub(1, em - 1)
  local _, linhas = antes:gsub('\n', '')
  return { linhas + 1, #antes:match('[^\n]*$') }
end

local function parado() return api.nvim_get_mode().mode == 'n' end

--- `janela` devolve a janela do exercício: em um projeto ela pode ser fechada e reaberta. `arquivos` são os do projeto.
function M.nova(janela, ex, ao_acabar, arquivos)
  local r = setmetatable({ janela = janela, ex = ex, ao_acabar = ao_acabar, digitadas = {}, alvos = {}, passo = 0, par = ex.par or M.contar(ex.sol or '') }, R)
  local win = janela()
  if ex.project then
    r.projeto = require('yandevim.projeto').abrir(ex.project, arquivos, janela)
    -- Os exercícios do jogo do projeto não têm lista própria: a tarefa é chegar ao arquivo entre crases.
    r.tarefas = ex.id:match('^projeto%-') and { function(p) return p.current() == ex.tasks[1]:match('`(.-)`') end } or require('yandevim.tarefas')[ex.id] or {}
    api.nvim_win_call(win, function()
      vim.cmd.edit(vim.fn.fnameescape(ex.open))
      api.nvim_win_set_cursor(0, achar(r.projeto.text(ex.open), ex.start))
      vim.cmd('clearjumps')
    end)
    vim.cmd.nohlsearch()
    return r
  end
  local buf = api.nvim_create_buf(false, true)
  r.buf = buf
  -- acwrite: o Vim aceita o :w e nada vai para o disco.
  vim.bo[buf].buftype, vim.bo[buf].swapfile = 'acwrite', false
  api.nvim_buf_set_name(buf, ('treino-%d.%s'):format(buf, ex.lang or 'txt'))
  vim.bo[buf].undolevels = -1
  api.nvim_buf_set_lines(buf, 0, -1, false, vim.split(ex.text, '\n', { plain = true }))
  vim.bo[buf].undolevels = vim.go.undolevels
  api.nvim_create_autocmd('BufWriteCmd', { buffer = buf, callback = function() vim.bo[buf].modified = false end })
  vim.b[buf].completion = false -- as sugestões entrariam no meio da resposta
  api.nvim_win_set_buf(win, buf)
  vim.bo[buf].filetype = tipos[ex.lang or 'txt'] or ex.lang
  vim.bo[buf].shiftwidth, vim.bo[buf].tabstop, vim.bo[buf].smartindent = 2, 2, false
  vim.bo[buf].formatoptions = vim.bo[buf].formatoptions:gsub('[ro]', '')
  vim.bo[buf].modified = false
  if ex.targets then vim.bo[buf].modifiable = false end
  r.alvos = vim.tbl_map(function(t) return achar(ex.text, t) end, ex.targets or {})
  api.nvim_win_set_cursor(win, achar(ex.text, ex.start))
  api.nvim_win_call(win, function() vim.cmd('clearjumps') end)
  vim.cmd.nohlsearch()
  r:pintar()
  return r
end

function R:texto() return table.concat(api.nvim_buf_get_lines(self.buf, 0, -1, false), '\n') end

function R:conferir()
  local win = self.janela()
  if self.feito or not (win and api.nvim_win_is_valid(win)) then return end
  if self.projeto then
    while self.tarefas[self.passo + 1] and self.tarefas[self.passo + 1](self.projeto) do self.passo = self.passo + 1 end
    if #self.tarefas > 0 and self.passo >= #self.tarefas and parado() then self:acabar() end
    return
  end
  if not api.nvim_buf_is_valid(self.buf) or api.nvim_win_get_buf(win) ~= self.buf then return end
  if self.ex.targets then
    local agora, alvo = api.nvim_win_get_cursor(win), self.alvos[self.passo + 1]
    if parado() and agora[1] == alvo[1] and agora[2] == alvo[2] then self.passo = self.passo + 1 end
    if self.passo >= #self.alvos then return self:acabar() end
  else
    self.certo = self:texto() == self.ex.target
    if self.certo and parado() then return self:acabar() end
  end
  self:pintar()
end

function R:acabar()
  self.feito = true
  self:pintar()
  self.ao_acabar()
end

function R:fechar()
  if self.projeto then self.projeto.fechar() else pcall(api.nvim_buf_delete, self.buf, { force = true }) end
end

--- Marca no texto o que falta e guarda em `meta` as linhas do resultado para o painel.
function R:pintar()
  if self.projeto then return end
  local ex, buf = self.ex, self.buf
  if not api.nvim_buf_is_valid(buf) then return end
  api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  if ex.targets then
    local m = self.alvos[self.passo + 1]
    if m then
      local n = #vim.fn.strpart(api.nvim_buf_get_lines(buf, m[1] - 1, m[1], false)[1], m[2], 1, true)
      api.nvim_buf_set_extmark(buf, ns, m[1] - 1, m[2], { end_col = m[2] + math.max(1, n), hl_group = 'YandeAmeaca', priority = 200 })
    end
    return
  end
  local alvo = vim.split(ex.target, '\n', { plain = true })
  local novas, longo, alguma = {}, #alvo > LONGO, false
  for _, h in ipairs(vim.text.diff(self:texto() .. '\n', ex.target .. '\n', { result_type = 'indices' })) do
    for i = h[1], h[1] + h[2] - 1 do api.nvim_buf_set_extmark(buf, ns, i - 1, 0, { line_hl_group = 'YandeErrada', priority = 5 }) end
    for i = h[3], h[3] + h[4] - 1 do novas[i], alguma = true, true end
  end
  -- Em um texto longo em que só falta apagar, o resultado não teria nada a mostrar.
  if self.mostrar == nil then self.mostrar = not ex.hideGoal and (not longo or alguma) end
  self.meta = nil
  if not self.mostrar then return end
  self.meta = {}
  for i, linha in ipairs(alvo) do
    if not longo or novas[i - 1] or novas[i] or novas[i + 1] then self.meta[#self.meta + 1] = { n = i, texto = linha, nova = novas[i] }
    elseif self.meta[#self.meta] ~= 'corte' then self.meta[#self.meta + 1] = 'corte' end
  end
end

return M
