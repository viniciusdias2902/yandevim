-- Testa o Yandevim em um Neovim de verdade, com dados em uma pasta temporária e uma API de mentira.
-- Uso: nvim --clean -l test/tudo.lua   (os plugins precisam estar instalados)
local raiz = vim.fs.dirname(vim.fs.dirname(vim.fs.normalize(vim.fn.fnamemodify(arg[0], ':p'))))
local parte, PARTES = tonumber(arg[1]), 6

-- Sem argumento, este processo só divide o trabalho.
if not parte then
  local procs, ruim = {}, false
  for i = 1, PARTES do procs[i] = vim.system({ 'sh', '-c', 'ulimit -t 60; exec "$0" "$@"', vim.v.progpath, '--clean', '-l', arg[0], tostring(i) }, { text = true }) end
  for _, p in ipairs(procs) do local r = p:wait(58000); io.write(r.stdout, r.stderr); ruim = ruim or r.code ~= 0 end
  io.write(ruim and '✗ há falhas\n' or '✓ tudo certo\n')
  io.stdout:flush() os.exit(ruim and 1 or 0)
end
local n, falhas, tmp = 0, 0, vim.fn.tempname()
vim.fn.mkdir(tmp, 'p')
local ultima = 'o começo'
-- Um Neovim parado em um aviso não responde mais: melhor dizer onde do que esperar para sempre.
vim.uv.new_timer():start(50000, 0, function() io.write(('✗ parte %d parou depois de "%s"\n'):format(parte, ultima)) io.stdout:flush() os.exit(1) end)
local function espera(nome, ok, extra)
  n = n + 1
  ultima = nome
  if not ok then falhas = falhas + 1; io.write('✗ ', nome, extra and '\n' .. extra or '', '\n') end
end
package.path = raiz .. '/lua/?.lua;' .. raiz .. '/lua/?/init.lua;' .. package.path

if parte == 1 then
-- ── Sem tela ────────────────────────────────────────────────────────────────
local humor, arte, cores = require('yandevim.humor'), require('yandevim.arte'), require('tema').cores
local agora = os.time { year = 2026, month = 12, day = 29, hour = 10 }
local function dias(lista) local d = {} for k, v in pairs(lista) do d['2026-12-' .. k] = v end return d end
local m = humor.medir({}, 0, agora)
espera('a primeira vez', m.novo and m.humor == 'desconfiada' and m.ausente == 0)
espera('com outro editor ela fica furiosa', humor.medir({}, 1, agora).humor == 'furiosa')
m = humor.medir(dias { ['28'] = 40, ['27'] = 40, ['26'] = 40 }, 0, agora)
espera('usar sempre deixa feliz', m.seguidos == 4 and m.semana == 120 and m.humor == 'feliz', vim.inspect(m))
espera('usar bastante compensa um rival instalado', humor.medir(dias { ['28'] = 90, ['27'] = 90, ['26'] = 90, ['25'] = 60 }, 1, agora).humor == 'feliz')
m = humor.medir(dias { ['24'] = 60 }, 0, agora)
espera('sumir tem preço', m.ausente == 4 and m.seguidos == 1 and m.humor == 'furiosa', vim.inspect(m))
espera('concluir o curso deixa ela feliz', humor.medir({}, 0, agora, 1).humor == 'feliz' and humor.medir({}, 0, agora, 0.99).humor ~= 'feliz')
espera('hoje não conta como ausência', humor.medir(dias { ['28'] = 1 }, 0, agora).ausente == 0)

for _, h in ipairs { 'feliz', 'desconfiada', 'furiosa', 'amando', 'prof_feliz', 'prof_desconfiada', 'prof_furiosa', 'prof_amando' } do
  for i = 0, 7 do
    local nome = ('%s%d%d%d'):format(h, math.floor(i / 4), math.floor(i / 2) % 2, i % 2)
    local certo = arte[nome] and #arte[nome] == arte.linhas
    for _, linha in ipairs(arte[nome] or {}) do
      local w = 0
      for _, p in ipairs(linha) do w = w + vim.fn.strchars(p[1]) end
      certo = certo and w == arte.colunas
    end
    espera('quadro ' .. nome, certo)
  end
end

local function luz(h)
  local out = {}
  for i = 2, 6, 2 do local v = tonumber(h:sub(i, i + 1), 16) / 255; out[#out + 1] = v <= 0.03928 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4 end
  return 0.2126 * out[1] + 0.7152 * out[2] + 0.0722 * out[3]
end
local function contraste(a, b) a, b = luz(cores[a]), luz(cores[b]); return (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05) end
for _, c in ipairs { 'fg', 'fg_dim', 'fg_alt', 'red', 'green', 'yellow', 'blue', 'teal', 'keyword', 'string', 'regexp', 'comment', 'constant', 'fnname', 'property', 'type', 'builtin' } do
  espera('contraste de ' .. c, contraste(c, 'bg') >= 7)
end
for _, p in ipairs { { 'fg', 'bar' }, { 'fg_bar_off', 'bar_off' }, { 'fg_dim', 'dim' }, { 'on_goal', 'goal' }, { 'fg', 'pick' }, { 'fg', 'region' } } do espera('contraste ' .. p[1] .. '/' .. p[2], contraste(p[1], p[2]) >= 7) end

-- A cor 0 é fundo. A 8 é a dos textos apagados.
for i, cor in ipairs(require('tema').ansi) do
  cores.ansi = cor
  if i > 1 then espera('contraste da cor ' .. i - 1 .. ' do terminal', contraste('ansi', 'bg') >= (i == 9 and 5.5 or 7)) end
end
for _, f in ipairs { 'ghostty/yandevim', 'kitty/yandevim.conf', 'alacritty/yandevim.toml' } do
  local texto = table.concat(vim.fn.readfile(raiz .. '/terminais/' .. f), '\n')
  for i, cor in ipairs(require('tema').ansi) do espera(f .. ' tem a cor ' .. i - 1, texto:find(cor, 1, true)) end
end

local ps = require('yandevim.rivais').nos_processos
espera('vê o VS Code aberto no macOS', vim.deep_equal(ps('/sbin/launchd\n/Applications/Visual Studio Code.app/Contents/MacOS/Code\n'), { 'VS Code' }))
espera('e no Linux', vim.deep_equal(ps('systemd\ncode\nzeditor\n'), { 'VS Code', 'Zed' }))
espera('sem confundir com outros', #ps('/Applications/MaCursor.app/Contents/MacOS/MaCursor\n/Applications/Visual Studio Code.app/Contents/Frameworks/x\ncodesign\n') == 0)

-- Ela só ameaça. A única gravação é a do arquivo de humor e os únicos programas são o curl, o claude, o login e o ps.
for nome in vim.fs.dir(raiz .. '/lua/yandevim') do
  local codigo = table.concat(vim.fn.readfile(raiz .. '/lua/yandevim/' .. nome), '\n')
  for _, ruim in ipairs { 'os%.remove', 'os%.execute', 'io%.popen', 'fs_unlink', 'fs_rmdir', 'vim%.fn%.delete', 'vim%.fs%.rm', 'vim%.fn%.system', 'vim%.cmd[^\n]*!' } do
    espera(nome .. ' não usa ' .. ruim, not codigo:find(ruim))
  end
end

end

-- ── Na tela ─────────────────────────────────────────────────────────────────
local pedidos = tmp .. '/pedidos'
local porta
local servidor = vim.fn.jobstart({ 'python3', raiz .. '/test/servidor.py', pedidos }, { on_stdout = function(_, d) porta = porta or tonumber(d[1]) end })
vim.wait(10000, function() return porta end, 20)

local function abrir(chave, colunas, linhas, preparar, args, cwd)
  local id = vim.fn.jobstart(vim.list_extend({ vim.v.progpath, '--embed', '--cmd', 'lua ' .. (preparar or '') }, args or {}), { rpc = true, cwd = cwd or tmp, env = {
    NVIM_APPNAME = 'yandevim', XDG_STATE_HOME = tmp .. '/estado', NVIM_LOG_FILE = tmp .. '/log', ANTHROPIC_API_KEY = chave, ANTHROPIC_AUTH_TOKEN = '', PATH = tmp .. '/bin:/usr/bin:/bin:/opt/homebrew/bin',
  } })
  local t = { id = id }
  function t.rq(...) return vim.rpcrequest(id, ...) end
  function t.lua(c, ...) return t.rq('nvim_exec_lua', c, { ... }) end
  function t.tela() return t.lua([[vim.cmd.redraw() local o = {} for y = 1, vim.o.lines do local s = '' for x = 1, vim.o.columns do s = s .. vim.fn.screenstring(y, x) end o[y] = (s:gsub('%s+$', '')) end return table.concat(o, '\n')]]) end
  function t.ve(texto, ms) return vim.wait(ms or 5000, function() return t.tela():find(texto, 1, true) ~= nil end, 40) end
  function t.fechar() vim.fn.jobstop(id) end
  t.rq('nvim_ui_attach', colunas or 140, linhas or 37, { rgb = true })
  vim.wait(15000, function() return t.lua([[return vim.v.vim_did_enter == 1]]) end, 30)
  return t
end
-- O autocomplete confere e baixa um arquivo ao abrir. Um teste interrompido no meio disso o deixaria pela metade.
-- O arquivo de humor dos testes é outro, para não contar como uso.
local prepara = ([[package.preload['yandevim.rivais'] = function() return { procurar = function() return RIVAIS end, abertos = function(cb) cb(ABERTOS or {}) end } end
  vim.api.nvim_create_autocmd('SourcePost', { callback = function() end })
  local antes = require
  function require(nome)
    local novo = not package.loaded[nome]
    local r = antes(nome)
    if novo and nome == 'yandevim.humor' then r.caminho = '%s/yande' .. #RIVAIS .. '.json' end
    if novo and nome == 'blink.cmp.fuzzy.download' then r.ensure_downloaded = function(cb) cb(nil, 'lua') end end
    if novo and nome == 'yandevim.claude' then r.url, r.caminho = 'http://127.0.0.1:%d/v1/messages', '%s/escolha.json' end
    if novo and nome == 'yandevim.recordes' then r.caminho, r.curso = '%s/pratica.json', '' end
    return r
  end]]):format(tmp, porta, tmp, tmp):gsub('\n%s*', ' ')
local com_rival = "RIVAIS = { { nome = 'VS Code', caminho = '/Applications/Visual Studio Code.app' } } " .. prepara
local sem_rival = 'RIVAIS = {} ' .. prepara

local t
if parte == 2 then
t = abrir('', nil, nil, com_rival)
espera('a homepage abre', t.ve('██╗   ██╗ █████╗') and t.ve('abrir pasta'), t.tela())
espera('ela ameaça o VS Code', t.ve('rm -rf "/Applications/Visual Studio Code.app"') and t.ve('furiosa'), t.tela())
espera('o tema é o vermelho', t.lua('return vim.g.colors_name') == 'yandere')
espera('sem chave, nenhum pedido sai', vim.fn.filereadable(pedidos) == 0)
local quadros = {}
vim.wait(4500, function() quadros[t.lua([[return table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), '\n'):gsub('[%w%p ]', '')]])] = true; return false end, 50)
espera('ela se mexe', vim.tbl_count(quadros) >= 3, vim.tbl_count(quadros) .. ' quadros')
local linha = t.lua('return vim.fn.line(".")')
t.rq('nvim_input', '2j'); vim.wait(100)
espera('j anda pelo menu', t.lua('return vim.fn.line(".")') == linha + 2)
t.rq('nvim_input', 'gg'); vim.wait(100); t.rq('nvim_input', 'c'); vim.wait(300)
t.rq('nvim_input', 'oi<CR>')
espera('sem chave ela reclama', vim.wait(5000, function() local s = t.tela() return s:find('ensaiei') or s:find('IA') or s:find('Claude') end, 40) and t.ve('você: oi'), t.tela())
t.lua([[ABERTOS = { 'VS Code' }]])
espera('ela flagra o VS Code aberto', vim.wait(9000, function() return t.lua([[local y = require('yandevim') return #y.abertos == 1 and y.estado.fala:find('VS Code') ~= nil and y.estado.voce == nil]]) end, 50) and t.ve('furiosa'), t.tela())
t.lua([[ABERTOS = {} require('yandevim').olhar()]])
espera('e se acalma quando fecha', t.lua([[local y = require('yandevim') return #y.abertos == 0 and (y.estado.fala:find('Fechou') or y.estado.fala:find('morreu')) ~= nil]]))
t.rq('nvim_input', '<Esc>n'); vim.wait(300)
t.lua([[vim.cmd('doautocmd FocusLost') AVISOS = {} vim.notify = function(m) AVISOS[#AVISOS + 1] = m end ABERTOS = { 'VS Code' } require('yandevim').olhar()]])
espera('fora da homepage, o aviso espera você voltar', t.lua('return #AVISOS') == 0)
t.lua([[vim.cmd('doautocmd FocusGained') require('yandevim').olhar()]])
espera('e aparece uma vez só', t.lua('return #AVISOS') == 1 and t.lua('return AVISOS[1]'):find('VS Code') ~= nil)
t.lua([[ABERTOS = {} require('yandevim').olhar()]])
espera('arquivo novo volta ao normal', t.lua([[return vim.wo.number and vim.bo.filetype == '' and vim.bo.modifiable]]))
t.rq('nvim_input', ' h'); vim.wait(300)
espera('Espaço h volta para ela', t.lua('return vim.bo.filetype') == 'yandevim')
t.rq('nvim_input', 'o')
espera('abrir pasta pergunta qual', t.ve('Abrir pasta'), t.tela())
vim.fn.mkdir(tmp .. '/projeto'); vim.fn.writefile({ 'x' }, tmp .. '/projeto/achado.txt')
t.rq('nvim_input', '<C-u>' .. tmp .. '/projeto<CR>')
espera('e mostra os arquivos dela', t.ve('achado.txt'), t.tela())
espera('sem erros', t.lua([[return vim.v.errmsg]]) == '', t.lua([[return vim.fn.execute('messages')]]))
t.fechar()

t = abrir('', nil, nil, "ABERTOS = { 'VS Code' } " .. com_rival)
espera('já abre furiosa se ele estiver aberto', vim.wait(5000, function() return t.lua([[local y = require('yandevim') return #y.abertos == 1 and y.estado.fala:find('VS Code') ~= nil]]) end, 40) and t.ve('furiosa'), t.tela())
t.fechar()

end
if parte == 3 then
-- Perguntas no meio do código
t = abrir('chave-de-teste', nil, nil, sem_rival)
vim.wait(8000, function() return t.ve('Até o coração parou.', 50) and not t.lua([[return require('yandevim.claude').ocupada]]) end, 40)
vim.fn.writefile({ 'local a = 1', 'local function soma(x, y)', '  return x + y', 'end' }, tmp .. '/soma.lua')
vim.fn.writefile({ 'SENHA=abc123' }, tmp .. '/.env')
local function ultimo() return vim.json.decode(vim.fn.readfile(pedidos)[#vim.fn.readfile(pedidos)]).corpo.messages end
local function pergunta(teclas, texto)
  local n0 = #vim.fn.readfile(pedidos)
  t.rq('nvim_input', teclas); vim.wait(400); t.rq('nvim_input', texto .. '<CR>')
  vim.wait(6000, function() return #vim.fn.readfile(pedidos) > n0 end, 40)
  vim.wait(5000, function() return not t.lua([[return require('yandevim.claude').ocupada]]) end, 40)
  local m = ultimo()
  return m[#m].content
end
t.rq('nvim_command', 'edit ' .. tmp .. '/soma.lua'); t.rq('nvim_win_set_cursor', 0, { 2, 6 })
local p1 = pergunta(' y', 'como apago isto?')
espera('a pergunta leva o código e o cursor', p1:find('como apago isto?', 1, true) and p1:find('>   2  local function soma', 1, true) and p1:find('Cursor na linha 2 (marcada com >), coluna 7, em cima de "f"', 1, true), p1:sub(-900))
espera('e a configuração, com os atalhos', p1:find('<Espaço>e  Explorador', 1, true) and p1:find("map('H'", 1, true) and p1:find('grn', 1, true), p1:sub(1, 3000))
espera('o painel aparece com o rosto dela', t.ve('Até o coração parou.') and t.ve('Esc fecha') and t.tela():find('▀▀', 1, true), t.tela())
espera('e o cursor continua no código', t.lua([[return vim.fn.expand('%:t') .. vim.fn.line('.') .. vim.fn.mode()]]) == 'soma.lua2n')
local rostos = {}
vim.wait(3500, function() rostos[t.lua([[return table.concat(vim.api.nvim_buf_get_lines(require('yandevim').painel.buf, 0, -1, false), '\n')]])] = true return false end, 50)
espera('o rosto se mexe', vim.tbl_count(rostos) >= 3, vim.tbl_count(rostos) .. ' quadros')
t.rq('nvim_input', '<Esc>'); vim.wait(200)
espera('Esc fecha', t.lua([[return require('yandevim').painel == nil and #vim.api.nvim_list_wins() == 1]]))
t.rq('nvim_input', ' Y'); vim.wait(200)
espera('Espaço Y mostra de novo', t.ve('Até o coração parou.'), t.tela())
local p2 = pergunta('jVj y', 'e isto?')
espera('a seleção vai junto e a configuração não se repete', p2:find('Seleção (por linhas): da linha 3 até a 4', 1, true) and not p2:find('<configuracao>', 1, true), p2)
t.rq('nvim_command', 'edit ' .. tmp .. '/.env')
local p3 = pergunta(' y', 'e aqui?')
espera('um .env nunca vai', p3:find('e aqui?', 1, true) and not p3:find('abc123', 1, true), p3)
espera('sem erros nas perguntas', t.lua([[return vim.v.errmsg]]) == '', t.lua([[return vim.fn.execute('messages')]]))
t.fechar()
end
if parte == 4 then

t = abrir('chave-de-teste', nil, nil, sem_rival)
espera('com chave ela fala ao abrir', t.ve('Até o coração parou.'), t.tela())
espera('sem rival não há ameaça', not t.tela():find('rm -rf', 1, true) and t.tela():find('desconfiada', 1, true), t.tela())
t.rq('nvim_input', 'c'); vim.wait(300)
t.rq('nvim_input', [[diz "oi" \o/<CR>]])
espera('a conversa sai com aspas e barras', vim.wait(8000, function() return vim.fn.filereadable(pedidos) == 1 and #vim.fn.readfile(pedidos) == 2 end, 40), t.tela())
local p = vim.tbl_map(vim.json.decode, vim.fn.readfile(pedidos))
if p[2] then
  local msgs = p[2].corpo.messages
  espera('com o texto certo', msgs[3] and vim.endswith(msgs[3].content, [[diz "oi" \o/]]), vim.inspect(msgs))
  espera('e o que ela disse volta inteiro', msgs[2] and msgs[2].content[1].signature == 'abc' and msgs[2].content[2].text == [[Você voltou. "Eu" sabia\o. Até o coração parou.]], vim.inspect(msgs[2]))
  espera('a persona não muda no meio', p[1].corpo.system == p[2].corpo.system)
  espera('chave, versão e modelo', p[1].chave == 'chave-de-teste' and p[1].versao == '2026-10-21' and p[1].corpo.model == 'claude-opus-5-6')
end
vim.wait(5000, function() return not t.lua([[return require('yandevim.claude').ocupada]]) end, 40)
t.rq('nvim_input', 'c'); vim.wait(300); t.rq('nvim_input', 'erro<CR>')
espera('um erro da API aparece', t.ve('invalid x-api-key') and t.ve('conexão'), t.tela())
t.fechar()

end
if parte == 5 then
-- Com o Claude Code instalado, ela usa o plano. Este `claude` é de mentira.
vim.fn.mkdir(tmp .. '/bin')
vim.fn.writefile({ '#!/bin/sh', 'd=' .. vim.fn.shellescape(tmp), 'm=$(cat)', '{ echo "chave=[$ANTHROPIC_API_KEY]"; for a in "$@"; do echo "$a" | tr "\\n" " "; echo; done; echo "msg=$m"; echo ---; } >> "$d/claude.txt"',
  'case "$m" in *deslogar*) echo \'{"type":"result","is_error":true,"result":"Not logged in · Please run /login"}\'; exit 1;; esac',
  [[echo '{"type":"system","subtype":"init"}']], [[echo '{"type":"stream_event","event":{"type":"message_start"}}']],
  [[echo '{"type":"stream_event","event":{"type":"content_block_start","index":0,"content_block":{"type":"text","text":""}}}']],
  [[echo '{"type":"stream_event","event":{"type":"content_block_delta","index":0,"delta":{"type":"text_delta","text":"Pelo plano, meu bem."}}}']],
  [[echo '{"type":"result","is_error":false,"result":"Pelo plano, meu bem."}']] }, tmp .. '/bin/claude')
vim.uv.fs_chmod(tmp .. '/bin/claude', 493)
local antes = 0
t = abrir('chave-de-teste', nil, nil, sem_rival)
espera('com o Claude Code ela fala pelo plano', t.ve('Pelo plano, meu bem.'), t.tela())
vim.wait(5000, function() return not t.lua([[return require('yandevim.claude').ocupada]]) end, 40)
t.rq('nvim_input', 'c'); vim.wait(300); t.rq('nvim_input', 'oi de novo<CR>')
local usos
vim.wait(8000, function()
  local texto = table.concat(vim.fn.readfile(tmp .. '/claude.txt'), '\n') .. '\n'
  usos = vim.split(texto, '\n---\n', { plain = true, trimempty = true })
  return select(2, texto:gsub('\n%-%-%-\n', '')) == 2 -- os dois registros completos
end, 40)
espera('a persona termina direito', usos[1]:find('É a primeira vez que a pessoa abre o editor. \n--model', 1, true) or usos[1]:find('nenhum. \n--model', 1, true), usos[1])
espera('sem a chave, sem ferramentas e sem configurações', usos[2] and usos[2]:find('chave=[]', 1, true) and usos[2]:find('--tools \n \n', 1, true) and usos[2]:find('--safe-mode', 1, true) and usos[2]:find('msg=<configuracao>', 1, true) and vim.endswith(usos[2], 'oi de novo'), vim.inspect(usos))
espera('a conversa continua', usos[2] and usos[1]:match('%-%-session%-id%s+(%S+)') == usos[2]:match('%-%-resume%s+(%S+)') and usos[2]:match('%-%-resume%s+(%S+)') ~= nil, vim.inspect(usos))
vim.wait(5000, function() return not t.lua([[return require('yandevim.claude').ocupada]]) end, 40)
t.rq('nvim_input', 'c'); vim.wait(300); t.rq('nvim_input', 'deslogar<CR>')
espera('sem login ela reclama', vim.wait(5000, function() local s = t.tela() return s:find('ensaiei') or s:find('IA') or s:find('Claude') end, 40), t.tela())
espera('e a API não é usada', vim.fn.filereadable(pedidos) == antes)
t.fechar()

-- Com os dois programas, ela pergunta qual usar. Este `codex` também é de mentira.
vim.fn.writefile({ '#!/bin/sh', 'd=' .. vim.fn.shellescape(tmp), 'm=$(cat)', '{ for a in "$@"; do echo "$a" | tr "\\n" " "; echo; done; echo "msg=$m"; echo ---; } >> "$d/codex.txt"',
  'case "$m" in *deslogar*) echo \'{"type":"turn.failed","error":{"message":"unexpected status 401 Unauthorized"}}\'; exit 1;; esac',
  [[echo '{"type":"thread.started","thread_id":"conversa-1"}']], [[echo '{"type":"turn.started"}']],
  [[echo '{"type":"item.completed","item":{"id":"item_0","type":"reasoning","text":"hm"}}']],
  [[echo '{"type":"item.completed","item":{"id":"item_1","type":"agent_message","text":"Pelo Codex, meu bem."}}']],
  [[echo '{"type":"turn.completed","usage":{"input_tokens":1,"output_tokens":1}}']] }, tmp .. '/bin/codex')
vim.uv.fs_chmod(tmp .. '/bin/codex', 493)
t = abrir('', nil, nil, sem_rival)
espera('com os dois, ela pergunta qual usar', t.ve('Quem fala por') and t.ve('Codex') and t.ve('Claude Code'), t.tela())
vim.wait(300); t.rq('nvim_input', 'Codex'); vim.wait(400); t.rq('nvim_input', '<CR>')
espera('e fala pelo escolhido', t.ve('Pelo Codex, meu bem.'), t.tela())
vim.wait(5000, function() return not t.lua([[return require('yandevim.claude').ocupada]]) end, 40)
t.rq('nvim_input', 'c'); vim.wait(300); t.rq('nvim_input', 'oi de novo<CR>')
local cx
vim.wait(8000, function()
  local texto = table.concat(vim.fn.readfile(tmp .. '/codex.txt'), '\n') .. '\n'
  cx = vim.split(texto, '\n---\n', { plain = true, trimempty = true })
  return select(2, texto:gsub('\n%-%-%-\n', '')) == 2
end, 40)
espera('o Codex vai sem terminal, só leitura e continua a conversa', cx[2] and cx[1]:find('read-only', 1, true) and cx[1]:find('features.shell_tool=false', 1, true) and cx[1]:find('developer_instructions="Você é Yande', 1, true)
  and not cx[1]:find('resume', 1, true) and cx[2]:find('resume \nconversa-1 \n- \n', 1, true) and vim.endswith(cx[2], 'oi de novo'), vim.inspect(cx))
vim.wait(5000, function() return not t.lua([[return require('yandevim.claude').ocupada]]) end, 40)
t.rq('nvim_input', 'c'); vim.wait(300); t.rq('nvim_input', 'deslogar<CR>'); vim.wait(800)
espera('sem login no Codex ela usa as falas prontas', t.lua([[local y = require('yandevim') for i = 1, 40 do if vim.tbl_contains({ require('yandevim.falas').de('calada') }, y.estado.fala) then return true end end return false]]), t.tela())
espera('sem erros com os dois', t.lua([[return vim.v.errmsg]]) == '', t.lua([[return vim.fn.execute('messages')]]))
t.fechar()
t = abrir('', nil, nil, sem_rival)
espera('a escolha fica guardada', t.ve('Pelo Codex, meu bem.') and not t.tela():find('Quem fala por', 1, true), t.tela())
t.fechar()
end
if parte == 6 then

for _, tam in ipairs { { 80, 24 }, { 60, 20 }, { 120, 28 }, { 200, 60 } } do
  t = abrir('', tam[1], tam[2], com_rival)
  espera(('cabe em %dx%d'):format(tam[1], tam[2]), t.ve('sair') and t.ve('abrir arquivo') and t.lua([[return vim.fn.line('w$') == vim.fn.line('$') and vim.fn.line('w0') == 1]]), t.tela())
  t.fechar()
end

-- A pasta do projeto e o Espaço r, com uma home de mentira de onde o Vim é chamado.
local casa = vim.uv.fs_realpath(tmp) .. '/casa'
vim.fn.mkdir(casa .. '/loja/.git', 'p') vim.fn.mkdir(casa .. '/loja/src', 'p')
vim.fn.writefile({ 'nome = input("nome? ")', 'print("oi,", nome)' }, casa .. '/loja/src/app.py')
local em_casa = ([[vim.uv.os_homedir = function() return '%s' end]]):format(casa)
for _, alvo in ipairs { 'loja', 'loja/src/app.py' } do
  t = abrir('', nil, nil, sem_rival .. ' ' .. em_casa, { alvo }, casa)
  espera(alvo .. ' leva para a pasta do projeto', t.lua('return vim.fn.getcwd()') == casa .. '/loja', t.lua('return vim.fn.getcwd()'))
  if alvo ~= 'loja' then
    t.rq('nvim_input', ' r')
    espera('Espaço r roda o Python', t.ve('nome?'), t.tela())
    vim.wait(200); t.rq('nvim_input', 'Ana<CR>')
    espera('e o programa responde', t.ve('oi, Ana'), t.tela())
    vim.wait(2000, function() return t.lua('return vim.api.nvim_get_mode().mode') == 'nt' end, 30)
    t.rq('nvim_input', 'q'); vim.wait(300)
    espera('q fecha a saída', t.lua([[return #vim.api.nvim_list_wins() == 1 and vim.fn.expand('%:t') == 'app.py']]), t.tela())
  end
  t.fechar()
end
end
vim.fn.jobstop(servidor)
io.write(('parte %d: %d conferências, %d falhas\n'):format(parte, n, falhas))
io.stdout:flush() os.exit(falhas == 0 and 0 or 1)
