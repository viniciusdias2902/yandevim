--- Um projeto de exercício: arquivos de verdade em uma pasta temporária, que o próprio Neovim apaga quando fecha.
local api = vim.api
local M = {}

local function ler(caminho)
  local f = io.open(caminho, 'rb')
  if not f then return end
  local s = f:read('*a')
  f:close()
  return (s:gsub('\n$', ''))
end

local P = {}

--- Cria a pasta e muda para ela só nesta aba. As funções recebem caminhos relativos, como 'src/app.js'.
--- `janela` devolve a janela do exercício.
function M.abrir(nome, arquivos, janela)
  local base = vim.fn.tempname()
  vim.fn.mkdir(base .. '/' .. nome, 'p')
  local dir = vim.fs.normalize(vim.uv.fs_realpath(base .. '/' .. nome))
  for caminho, texto in pairs(arquivos) do
    vim.fn.mkdir(vim.fs.dirname(dir .. '/' .. caminho), 'p')
    local f = assert(io.open(dir .. '/' .. caminho, 'wb'))
    f:write(texto, '\n')
    f:close()
  end
  local p = { dir = dir, janela = janela, volta = vim.fn.getcwd() }
  for k, fn in pairs(P) do p[k] = function(...) return fn(p, ...) end end
  vim.cmd.tcd(vim.fn.fnameescape(dir))
  vim.opt.shada:append('r' .. vim.fs.dirname(dir)) -- fora dos arquivos recentes
  -- O que se apaga em um exercício não precisa ir para a sua lixeira.
  p.lixeira = Snacks.explorer.config.trash
  Snacks.explorer.config.trash = false
  return p
end

--- O caminho de um buffer dentro do projeto, ou nil.
function P.rel(p, buf)
  local nome = vim.fs.normalize(api.nvim_buf_get_name(buf))
  if vim.startswith(nome, p.dir .. '/') then return nome:sub(#p.dir + 2) end
end
function P.buffers(p)
  return vim.tbl_filter(function(b) return api.nvim_buf_is_loaded(b) and vim.bo[b].buftype == '' and p.rel(b) ~= nil end, api.nvim_list_bufs())
end
local function buffer(p, caminho)
  for _, b in ipairs(p.buffers()) do if p.rel(b) == caminho then return b end end
end
function P.read(p, caminho) return ler(p.dir .. '/' .. caminho) end
function P.text(p, caminho)
  local b = buffer(p, caminho)
  return b and table.concat(api.nvim_buf_get_lines(b, 0, -1, false), '\n') or p.read(caminho) or ''
end
function P.has(p, caminho) return vim.fn.filereadable(p.dir .. '/' .. caminho) == 1 end
function P.is_dir(p, caminho) return vim.fn.isdirectory(p.dir .. '/' .. caminho) == 1 end
function P.loaded(p, caminho) return buffer(p, caminho) ~= nil end
function P.current(p) local w = p.janela(); return w and api.nvim_win_is_valid(w) and p.rel(api.nvim_win_get_buf(w)) or nil end
function P.saved(p) return #vim.tbl_filter(function(b) return vim.bo[b].modified end, p.buffers()) == 0 end
function P.is_open(p, caminho)
  local ok, arvore = pcall(require, 'snacks.explorer.tree')
  return ok and #Snacks.picker.get({ source = 'explorer' }) > 0 and p.is_dir(caminho) and arvore:find(p.dir .. '/' .. caminho).open == true
end

local function aberto() return Snacks.picker.get({ source = 'explorer', tab = false })[1] end

--- Abre o explorador sem ir para ele. É o desta configuração, sem as teclas que saem da pasta do exercício.
function P.mostrar(p, focar)
  if aberto() then return end
  local function voltar() local w = p.janela(); if w and api.nvim_win_is_valid(w) then api.nvim_set_current_win(w) end end
  Snacks.explorer.open({ cwd = p.dir, focus = focar and 'list' or false, enter = focar or false, git_status = false, diagnostics = false, layout = { layout = { width = 32, min_width = 32 } },
    win = { list = { keys = { ['<BS>'] = false, ['.'] = false, ['<c-c>'] = false, ['o'] = false, ['<c-t>'] = false, ['<leader>/'] = false, ['<leader>e'] = voltar } } } })
end

--- Espaço e: vai para o explorador.
function P.explorador(p)
  local e = aberto()
  if e then e:focus('list') else p.mostrar(true) end
end

--- Fecha o explorador e os buffers do projeto e volta para a pasta de antes.
function P.fechar(p)
  for _, x in ipairs(Snacks.picker.get({ tab = false })) do x:close() end
  for _, b in ipairs(api.nvim_list_bufs()) do
    if api.nvim_buf_is_valid(b) and p.rel(b) then pcall(api.nvim_buf_delete, b, { force = true }) end
  end
  Snacks.explorer.config.trash = p.lixeira
  if vim.fs.normalize(vim.fn.getcwd()) == p.dir then vim.cmd.tcd(vim.fn.fnameescape(p.volta)) end
end

--- Procura a declaração pelo texto, sem servidor de linguagem.
local function declarada(linha, nome)
  local n = vim.pesc(nome)
  for _, palavra in ipairs { 'function%*?', 'const', 'let', 'var', 'class', 'def' } do
    local em = linha:match('%f[%w_]' .. palavra .. '%s+()' .. n .. '%f[^%w_]')
    if em then return em end
  end
  return linha:match('^%s*()' .. n .. '%s*%([^)]*%)%s*{') or linha:match('^%s*async%s+()' .. n .. '%s*%([^)]*%)%s*{')
end
function P.definicao(p)
  local nome, caminhos = vim.fn.expand('<cword>'), {}
  for caminho, tipo in vim.fs.dir(p.dir, { depth = 20 }) do if tipo == 'file' then caminhos[#caminhos + 1] = caminho end end
  table.sort(caminhos)
  for _, caminho in ipairs(caminhos) do
    for i, linha in ipairs(vim.split(p.text(caminho), '\n', { plain = true })) do
      local em = nome ~= '' and declarada(linha, nome)
      if em then
        vim.cmd.normal({ "m'", bang = true })
        if p.current() ~= caminho then vim.cmd.edit(vim.fn.fnameescape(caminho)) end
        return api.nvim_win_set_cursor(0, { i, em - 1 })
      end
    end
  end
  vim.notify(('Não achei a definição de "%s"'):format(nome), vim.log.levels.WARN)
end

return M
