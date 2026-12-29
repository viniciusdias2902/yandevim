--- O que ela precisa saber para ajudar: esta configuração e o trecho de código em volta do cursor.
local M = {}
local api = vim.api
local EM_VOLTA = 40 -- linhas antes e depois do cursor

local function atalhos(lista)
  local out = {}
  for _, m in ipairs(lista) do
    if m.desc and not m.lhs:find('^<Plug>') then
      out[#out + 1] = ('%s  %s  %s'):format(m.mode == ' ' and 'nvo' or m.mode, (m.lhs:gsub('^ ', '<Espaço>'):gsub(' ', '<Espaço>')), (m.desc:gsub('%s+', ' ')))
    end
  end
  table.sort(out)
  return table.concat(out, '\n')
end

--- Os arquivos da configuração e os atalhos que valem agora, inclusive os dos plugins e os do próprio Neovim.
function M.configuracao()
  local raiz, partes, v = vim.fn.stdpath('config'), {}, vim.version()
  for _, padrao in ipairs { 'lua/config/*.lua', 'lua/plugins/*.lua', 'after/lsp/*.lua' } do
    for _, p in ipairs(vim.fn.globpath(raiz, padrao, true, true)) do
      if vim.fs.basename(p) ~= 'yande.lua' then partes[#partes + 1] = '--- ' .. p:sub(#raiz + 2) .. '\n' .. table.concat(vim.fn.readfile(p), '\n') end
    end
  end
  local lista = {}
  for _, modo in ipairs { 'n', 'x', 'o', 'i' } do vim.list_extend(lista, vim.tbl_map(function(m) m.mode = modo return m end, api.nvim_get_keymap(modo))) end
  return ('<configuracao>\nNeovim %d.%d.%d. A tecla líder é Espaço.\n\n%s\n\nAtalhos em vigor (modo, teclas, o que faz):\n%s\n</configuracao>'):format(v.major, v.minor, v.patch, table.concat(partes, '\n\n'), atalhos(lista))
end

--- Arquivos que costumam ter senhas ou chaves nunca vão.
function M.secreto(nome)
  local n = vim.fs.basename(nome):lower()
  return n:find('^%.env') or n:find('%.env$') or n:find('%.pem$') or n:find('%.key$') or n:find('%.p12$') or n:find('^id_%w+$') or n:find('^%.netrc') or n:find('^%.npmrc') or n:find('credential') or n:find('secret') or nome:find('/%.ssh/') or nome:find('/%.aws/') or false
end

--- O arquivo da janela atual, em volta do cursor. Precisa rodar antes de a caixa da pergunta abrir.
function M.codigo()
  local buf, nome = api.nvim_get_current_buf(), api.nvim_buf_get_name(0)
  if vim.bo[buf].buftype ~= '' then return '(a pessoa não está em um arquivo agora)' end
  local curto = nome == '' and 'sem nome' or vim.fs.basename(nome)
  if M.secreto(nome) then return ('(o arquivo aberto é %s, que pode ter senhas, então o conteúdo não foi enviado)'):format(curto) end
  local modo, l, c = vim.fn.mode(), vim.fn.line('.'), vim.fn.col('.')
  local visual, extra = modo:match('^[vV\22]$'), {}
  local de, ate = l, l
  if visual then
    local v = vim.fn.getpos('v')
    de, ate = math.min(l, v[2]), math.max(l, v[2])
    extra[1] = ('Seleção (%s): da linha %d até a %d.'):format(modo == 'V' and 'por linhas' or modo == 'v' and 'por caracteres' or 'em bloco', de, ate)
    if modo == 'v' then extra[1] = extra[1] .. ' Texto: ' .. table.concat(vim.fn.getregion(v, vim.fn.getpos('.'), { type = 'v' }), '\n'):sub(1, 2000) end
  end
  for _, d in ipairs(vim.diagnostic.get(buf, { lnum = l - 1 })) do extra[#extra + 1] = 'Aviso nesta linha: ' .. d.message end
  local locais = atalhos(vim.tbl_map(function(m) m.mode = 'n' return m end, api.nvim_buf_get_keymap(buf, 'n')))
  if locais ~= '' then extra[#extra + 1] = 'Atalhos só deste arquivo:\n' .. locais end
  local a, linhas = math.max(1, l - EM_VOLTA), {}
  for i, t in ipairs(api.nvim_buf_get_lines(buf, a - 1, l + EM_VOLTA, false)) do
    linhas[i] = ('%s%4d  %s'):format(a + i - 1 == l and '>' or ' ', a + i - 1, vim.fn.strcharpart(t, 0, 300))
  end
  local sobre = vim.fn.strpart(vim.fn.getline('.'), c - 1, 1, true)
  return ('<arquivo nome="%s" tipo="%s" linhas="%d">\nCursor na linha %d (marcada com >), coluna %d, em cima de "%s".%s\n\n%s\n</arquivo>'):format(
    curto, vim.bo[buf].filetype, api.nvim_buf_line_count(buf), l, c, sobre, #extra > 0 and '\n' .. table.concat(extra, '\n') or '', table.concat(linhas, '\n'))
end

return M
