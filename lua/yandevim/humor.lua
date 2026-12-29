--- Quanto a Yande gosta de você. Depende dos dias e minutos de uso e dos outros editores instalados.
--- Fica em um arquivo desta máquina: minutos por dia, sem nome de arquivo nem de projeto.
local M = { caminho = vim.fs.joinpath(vim.fn.stdpath('data'), 'yande.json') }
local DIA = 86400

local function dia(t) return os.date('%Y-%m-%d', t) end
--- O dia de n dias atrás. Conta a partir do meio-dia, por causa do horário de verão.
local function atras(n, hoje)
  local d = os.date('*t', hoje)
  return dia(os.time({ year = d.year, month = d.month, day = d.day, hour = 12 }) - n * DIA)
end

function M.ler()
  local ok, d = pcall(function() return vim.json.decode(table.concat(vim.fn.readfile(M.caminho), '\n')) end)
  local dias = {}
  for k, v in pairs(ok and type(d) == 'table' and type(d.dias) == 'table' and d.dias or {}) do
    if type(k) == 'string' and type(v) == 'number' then dias[k] = v end
  end
  return dias
end

--- Soma minutos ao dia de hoje. Lê de novo antes, porque pode haver outra janela aberta.
function M.somar(minutos)
  local dias, hoje = M.ler(), dia(os.time())
  dias[hoje] = (dias[hoje] or 0) + minutos
  return pcall(function()
    vim.fn.mkdir(vim.fs.dirname(M.caminho), 'p')
    local novo = M.caminho .. '.' .. vim.fn.getpid()
    vim.fn.writefile({ vim.json.encode({ dias = dias }) }, novo)
    assert(vim.uv.fs_rename(novo, M.caminho))
  end)
end

--- { pontos = 0..100, humor, seguidos, hoje, semana, ausente }. `ausente` são os dias sem aparecer antes de hoje.
--- `curso` é quanto do curso já foi feito, de 0 a 1. Concluir vale um bônus que não se perde.
function M.medir(dias, rivais, agora, curso)
  agora = agora or os.time()
  local r = { hoje = dias[dia(agora)] or 0, semana = 0, seguidos = 1, ausente = 0, novo = next(dias) == nil, curso = math.floor(100 * (curso or 0) + 0.5) }
  for i = 0, 6 do r.semana = r.semana + (dias[atras(i, agora)] or 0) end
  while dias[atras(r.seguidos, agora)] do r.seguidos = r.seguidos + 1 end
  if r.seguidos == 1 then
    local ultimo
    for k in pairs(dias) do if k < dia(agora) and (not ultimo or k > ultimo) then ultimo = k end end
    if ultimo then
      local n = 1
      while atras(n, agora) > ultimo do n = n + 1 end
      r.ausente = n - 1
    end
  end
  local p = 45 + 6 * math.min(r.seguidos - 1, 6) + math.floor(math.min(r.semana, 300) / 10) - 6 * math.min(r.ausente, 5) - (rivais > 0 and 20 or 0)
    + math.floor(15 * (curso or 0)) + ((curso or 0) >= 1 and 30 or 0)
  r.pontos = math.max(0, math.min(100, p))
  r.humor = r.pontos >= 65 and 'feliz' or r.pontos >= 40 and 'desconfiada' or 'furiosa'
  return r
end

--- Conta um minuto quando houve alguma tecla nele e grava de cinco em cinco.
function M.acompanhar()
  local ativo, guardados = false, 0
  local function gravar() if guardados > 0 and M.somar(guardados) then guardados = 0 end end
  vim.on_key(function() ativo = true end)
  M.somar(0) -- abrir já conta como um dia de uso
  vim.uv.new_timer():start(60000, 60000, vim.schedule_wrap(function()
    if ativo then ativo, guardados = false, guardados + 1 end
    if guardados >= 5 then gravar() end
  end))
  vim.api.nvim_create_autocmd('VimLeavePre', { callback = gravar })
end

return M
