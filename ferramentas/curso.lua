-- Traz as lições, os exercícios e os jogos do curso de Vim para dados/curso.json, com o texto ajustado ao Yandevim.
-- Uso: nvim --clean -l ferramentas/curso.lua ~/.config/curso-vim
local raiz = vim.fs.dirname(vim.fs.dirname(vim.fs.normalize(vim.fn.fnamemodify(arg[0], ':p'))))
local d = vim.json.decode(table.concat(vim.fn.readfile(vim.fs.normalize(arg[1]) .. '/nvim/dados.json'), '\n'))

--- Troca linhas de uma página, na mesma quantidade, a partir da que começa com `inicio`.
local function trocar(pagina, inicio, novas)
  local em
  for i, l in ipairs(pagina.lines) do if vim.startswith(vim.trim(l), inicio) then em = em or i end end
  assert(em, 'o curso mudou: não achei "' .. inicio .. '"')
  for k, l in ipairs(novas) do pagina.lines[em + k - 1] = l end
  local marcas = {}
  for _, m in ipairs(pagina.marks) do
    local k = m[1] - em + 2
    if not novas[k] or k < 1 then marcas[#marcas + 1] = m
    elseif m[4] == 'p-note' then marcas[#marcas + 1] = { m[1], 0, #novas[k], m[4] } end
  end
  for k, l in ipairs(novas) do
    for a, b in l:gmatch('()Espaço [%a?]()%f[%A]') do marcas[#marcas + 1] = { em + k - 2, a - 1, b - 1, 'p-key' } end
  end
  pagina.marks = marcas
end
local licao = {}
for _, l in ipairs(d.lessons) do licao[l.id] = l.page end
trocar(licao['1-1'], 'O mouse funciona nesta', { 'O mouse continua funcionando. Mesmo assim, faça os exercícios', 'só com o teclado, para as mãos se acostumarem.', '' })
trocar(licao['1-2'], 'Neste curso, Espaço h', { ' No Yandevim, Ctrl-h e Ctrl-l fazem o mesmo.' })
trocar(licao['1-2'], 'Espaço, como a do LazyVim', { 'Espaço, como a do LazyVim. Aqui também é assim: Espaço d', 'mostra a dica, Espaço s a solução, Espaço r recomeça e', 'Espaço y faz uma pergunta para a Yande.' })
trocar(licao['1-2'], 'Quando você terminar os', { 'Espaço i volta ao índice e Espaço p abre o treino. Fora do', 'curso, Espaço ? mostra todos os atalhos do Yandevim.', '' })
trocar(licao['7-3'], '• Neovim. É o editor', { '• Yandevim. É o editor em que você está agora. Os atalhos do', '  curso já são os da sua configuração, então nada muda', '  quando ele acaba.', '' })
trocar(d.cheat, 'Espaço             menu', { '  Espaço d           dica' })
trocar(d.cheat, ':set mouse=a       religa', { '  Espaço s           solução' })
trocar(d.cheat, 'Espaço c           escolhe', { '  Espaço r           recomeça o exercício', '  Espaço n           pula o exercício' })
trocar(d.cheat, 'Espaço o           troca', { '  Espaço y           pergunta para a Yande', '  Espaço p           abre o treino' })

local out = { dias = d.days, licoes = {}, golfe = d.golf, jogos = {}, cola = d.cheat, projetos = d.projects }
for i, l in ipairs(d.lessons) do out.licoes[i] = { id = l.id, dia = l.day, nome = l.title, pagina = l.page, lista = l.exercises } end
for i, g in ipairs(d.games) do out.jogos[i] = { id = g.id, nome = g.title, rodadas = g.rounds } end
vim.fn.writefile({ vim.json.encode(out, { sort_keys = true }) }, raiz .. '/dados/curso.json')
print(#out.licoes .. ' lições, ' .. #out.golfe .. ' de golfe, ' .. #out.jogos .. ' jogos')
