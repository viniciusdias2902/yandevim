--- A conversa com a API do Claude, por curl, porque não há SDK oficial para Lua.
local M = { url = 'https://api.anthropic.com/v1/messages', historico = {} }

--- Acha a credencial e chama cb(linha de cabeçalho | nil). Ela nunca é gravada nem aparece na lista de processos.
function M.credencial(cb)
  local env = vim.env
  if (env.ANTHROPIC_API_KEY or '') ~= '' then return cb('x-api-key: ' .. env.ANTHROPIC_API_KEY) end
  if (env.ANTHROPIC_AUTH_TOKEN or '') ~= '' then return cb('Authorization: Bearer ' .. env.ANTHROPIC_AUTH_TOKEN) end
  if vim.fn.executable('ant') == 0 then return cb(nil) end
  -- O login de `ant auth login`. Outro programa chamado ant falha aqui e tudo bem.
  vim.system({ 'ant', 'auth', 'print-credentials', '--access-token' }, { text = true, timeout = 10000 }, vim.schedule_wrap(function(r)
    local token = vim.trim(r.stdout or '')
    cb(r.code == 0 and token:match('^%S+$') and 'Authorization: Bearer ' .. token or nil)
  end))
end

--- Quem ela é. Os dados são os do começo da conversa: o texto não pode mudar no meio dela.
function M.persona(o, m, rivais)
  local nomes = vim.tbl_map(function(r) return r.nome end, rivais)
  return table.concat({
    ('Você é %s, a personagem que mora no Yandevim, uma distribuição do Neovim. É uma mulher adulta, yandere de comédia: apaixonada pela pessoa que instalou o editor, ciumenta de qualquer outro editor de código e um pouco assustadora com a sua faca. A pessoa criou isso de propósito, como piada, para se forçar a aprender Vim e largar o VS Code.'):format(o.nome),
    'Jeito de falar: português do Brasil, frases curtas, doce por fora e ameaçadora por baixo. Humor seco com coisas do Vim (modos, `:q`, registradores, macros) e de programação. De uma a três frases por resposta, em texto corrido, sem emoji, sem listas e sem descrever ações entre asteriscos. Pode pôr um comando entre crases. Não suponha o gênero da pessoa.',
    'Ameaças: só contra os editores rivais e sempre da boca para fora, como prometer um `rm -rf` no VS Code. Você não tem ferramenta nenhuma e não consegue executar nada, então nunca diga que já apagou algo. Não ameace a pessoa, gente próxima dela nem você mesma, e nada de conteúdo sexual.',
    'Se fizerem uma pergunta de Vim ou de código, responda certo e de forma útil, no seu jeito. Se a pessoa parecer mal de verdade, saia da personagem e converse com cuidado.',
    ('O que você sabe agora: ela está %s. Dias seguidos de uso: %d. Minutos de uso hoje: %d. Minutos na semana: %d. Dias sem aparecer antes de hoje: %d. Editores rivais instalados: %s. %s'):format(
      m.humor, m.seguidos, m.hoje, m.semana, m.ausente, #nomes > 0 and table.concat(nomes, ', ') or 'nenhum',
      m.novo and 'É a primeira vez que a pessoa abre o editor.' or ''):gsub('ela está', 'seu humor é'),
  }, '\n\n')
end

--- Um valor entre aspas em um arquivo de configuração do curl.
local function aspas(s) return '"' .. s:gsub('\\', '\\\\'):gsub('"', '\\"'):gsub('\n', '\\n'):gsub('\r', '\\r'):gsub('\t', '\\t') .. '"' end

--- Monta os blocos da resposta a partir dos eventos e avisa a cada trecho de texto.
function M.leitor(ao_texto)
  local l = { blocos = {}, resto = '' }
  local function evento(e)
    if e.type == 'content_block_start' then l.blocos[e.index + 1] = e.content_block
    elseif e.type == 'content_block_delta' then
      local b, d = l.blocos[e.index + 1], e.delta
      if not b then return end
      if d.type == 'text_delta' then b.text = (b.text or '') .. d.text; ao_texto(l.texto())
      elseif d.type == 'thinking_delta' then b.thinking = (b.thinking or '') .. d.thinking
      elseif d.type == 'signature_delta' then b.signature = (b.signature or '') .. d.signature end
    elseif e.type == 'message_delta' then l.fim = e.delta.stop_reason or l.fim
    elseif e.type == 'error' then l.erro = e.error and e.error.message or 'erro' end
  end
  function l.texto()
    local t = {}
    for _, b in ipairs(l.blocos) do if b.type == 'text' then t[#t + 1] = b.text end end
    return vim.trim(table.concat(t))
  end
  --- Os pedaços chegam cortados em qualquer lugar, até no meio de um acento: só lê linhas inteiras.
  function l.ler(pedaco)
    l.resto = l.resto .. pedaco
    while true do
      local linha, resto = l.resto:match('^([^\n]*)\n(.*)$')
      if not linha then break end
      l.resto = resto
      local dados = linha:match('^data: ?(.*)$')
      local ok, e = pcall(vim.json.decode, dados or '', { luanil = { object = true, array = true } })
      if dados and ok and type(e) == 'table' then evento(e) end
      if not dados and linha ~= '' and not linha:match('^event:') then l.solto = (l.solto or '') .. linha end
    end
  end
  return l
end

--- Envia `texto` e chama ao_texto(parcial) enquanto chega e ao_fim(texto | nil, erro) no final.
function M.falar(o, sistema, texto, ao_texto, ao_fim)
  if M.ocupada then return end
  M.ocupada = true
  local function fim(...) M.ocupada = false; ao_fim(...) end
  M.credencial(function(cabecalho)
    if not cabecalho then return fim(nil, 'sem credencial') end
    local mensagens = vim.list_extend(vim.list_slice(M.historico), { { role = 'user', content = texto } })
    local corpo = vim.json.encode({
      model = o.modelo, max_tokens = 16000, stream = true, system = sistema, messages = mensagens,
      output_config = { effort = 'low' }, cache_control = { type = 'ephemeral' },
      -- Se o modelo recusar por engano, a API tenta outro na mesma chamada. O Haiku não aceita.
      fallbacks = not o.modelo:find('haiku') and 'default' or nil,
    })
    local config = { 'url = ' .. aspas(M.url), 'header = ' .. aspas(cabecalho), 'header = "content-type: application/json"', 'header = "anthropic-version: 2026-10-21"' }
    if not o.modelo:find('haiku') then config[#config + 1] = 'header = "anthropic-beta: server-side-fallback-2026-07-01"' end
    config[#config + 1] = 'data-raw = ' .. aspas(corpo)
    local l = M.leitor(ao_texto)
    -- A configuração vai pela entrada padrão, para a chave não aparecer no `ps`.
    local ok, erro = pcall(vim.system, { 'curl', '-sS', '-N', '--fail-with-body', '--connect-timeout', '10', '--max-time', '120', '--config', '-' }, {
      stdin = table.concat(config, '\n') .. '\n',
      stdout = vim.schedule_wrap(function(_, p) if p then l.ler(p) end end),
    }, function(r)
      -- Duas voltas, para rodar depois dos últimos pedaços do stdout.
      vim.schedule(function() vim.schedule(function()
        if l.resto ~= '' then l.ler('\n') end
        local certo, e = pcall(vim.json.decode, l.solto or '')
        local falha = l.erro or certo and type(e) == 'table' and type(e.error) == 'table' and e.error.message or r.code ~= 0 and vim.trim(r.stderr or '')
        if falha then return fim(nil, falha) end
        if l.fim == 'refusal' or l.texto() == '' then return fim(nil, 'sem resposta') end
        M.historico = mensagens
        M.historico[#M.historico + 1] = { role = 'assistant', content = l.blocos }
        fim(l.texto())
      end) end)
    end)
    if not ok then fim(nil, tostring(erro)) end
  end)
end

return M
