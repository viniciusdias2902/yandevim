--- O que você já fez no treino. O que foi feito no curso, se ele estiver instalado, entra junto: é só lido, nunca alterado.
local M = { caminho = vim.fs.joinpath(vim.fn.stdpath('data'), 'pratica.json') }
M.curso = vim.fs.joinpath(vim.fs.dirname(vim.fn.stdpath('data')), 'curso-vim', 'nvim', 'progresso.json')

M.TOTAL = 100 -- exercícios do curso

local menor, maior = function(a, b) return a < b end, function(a, b) return a > b end
local melhor = { done = menor, best = menor, best60 = maior } -- teclas por exercício, ms em dez rodadas, rodadas em 60 s

function M.ler()
  local out = { done = {}, best = {}, best60 = {} }
  for _, p in ipairs { M.curso, M.caminho } do
    local ok, d = pcall(function() return vim.json.decode(table.concat(vim.fn.readfile(p), '\n')) end)
    for tipo, lista in pairs(out) do
      for id, v in pairs(ok and type(d) == 'table' and type(d[tipo]) == 'table' and d[tipo] or {}) do
        if type(v) == 'number' and (not lista[id] or melhor[tipo](v, lista[id])) then lista[id] = v end
      end
    end
  end
  return out
end

--- Quantos exercícios do curso já foram feitos. Os do golfe e dos jogos têm outros nomes.
function M.do_curso()
  local n = 0
  for id in pairs(M.ler().done) do if id:match('^%d%-%d%-%d$') then n = n + 1 end end
  return n
end

local function gravar(d)
  local ok = pcall(function()
    vim.fn.mkdir(vim.fs.dirname(M.caminho), 'p')
    local novo = M.caminho .. '.' .. vim.fn.getpid()
    vim.fn.writefile({ vim.json.encode(d) }, novo)
    assert(vim.uv.fs_rename(novo, M.caminho))
  end)
  if not ok then vim.notify('Não consegui gravar o progresso em ' .. M.caminho, vim.log.levels.WARN) end
end

--- Copia para cá o progresso do curso, para não depender mais dele.
function M.importar() gravar(M.ler()) end

--- Guarda o melhor valor e devolve o anterior. Lê de novo antes, porque pode haver outra janela aberta.
function M.guardar(tipo, id, valor)
  local d = M.ler()
  local antes = d[tipo][id]
  if antes and not melhor[tipo](valor, antes) then return antes end
  d[tipo][id] = valor
  gravar(d)
  return antes
end

return M
