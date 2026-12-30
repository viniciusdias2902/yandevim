-- Brings the lessons, exercises and games of the Vim course to data/, in both languages, with the text adjusted to Yandevim.
-- Usage: nvim --clean -l tools/course.lua ~/.config/curso-vim
local root = vim.fs.dirname(vim.fs.dirname(vim.fs.normalize(vim.fn.fnamemodify(arg[0], ':p'))))

--- Replaces lines of a page, the same number of them, from the one that starts with `start`.
local function replace(page, start, new, space)
  local at
  for i, l in ipairs(page.lines) do if vim.startswith(vim.trim(l), start) then at = at or i end end
  assert(at, 'the course changed: could not find "' .. start .. '"')
  for k, l in ipairs(new) do page.lines[at + k - 1] = l end
  local marks = {}
  for _, m in ipairs(page.marks) do
    local k = m[1] - at + 2
    if not new[k] or k < 1 then marks[#marks + 1] = m
    elseif m[4] == 'p-note' then marks[#marks + 1] = { m[1], 0, #new[k], m[4] } end
  end
  for k, l in ipairs(new) do
    for a, b in l:gmatch('()' .. space .. ' [%a?]()%f[%A]') do marks[#marks + 1] = { at + k - 2, a - 1, b - 1, 'p-key' } end
  end
  page.marks = marks
end

local LANGUAGES = {
  pt = { file = 'dados.json', space = 'Espaço', changes = {
    { '1-1', 'O mouse funciona nesta', { 'O mouse continua funcionando. Mesmo assim, faça os exercícios', 'só com o teclado, para as mãos se acostumarem.', '' } },
    { '1-2', 'Neste curso, Espaço h', { ' No Yandevim, Ctrl-h e Ctrl-l fazem o mesmo.' } },
    { '1-2', 'Espaço, como a do LazyVim', { 'Espaço, como a do LazyVim. Aqui também é assim: Espaço d', 'mostra a dica, Espaço s a solução, Espaço r recomeça e', 'Espaço y faz uma pergunta para a Yandevim.' } },
    { '1-2', 'Quando você terminar os', { 'Espaço i volta ao índice e Espaço p abre o treino. Fora do', 'curso, Espaço ? mostra todos os atalhos do Yandevim.', '' } },
    { '7-3', '• Neovim. É o editor', { '• Yandevim. É o editor em que você está agora. Os atalhos do', '  curso já são os da sua configuração, então nada muda', '  quando ele acaba.', '' } },
    { 'cheat', 'Espaço             menu', { '  Espaço d           dica' } },
    { 'cheat', 'Espaço t           mostra', { '  Espaço i           volta ao índice' } },
    { 'cheat', 'Espaço q           sai', { '  :q                 sai do curso' } },
    { 'cheat', ':set mouse=a       religa', { '  Espaço s           solução' } },
    { 'cheat', 'Espaço c           escolhe', { '  Espaço r           recomeça o exercício', '  Espaço n           pula o exercício' } },
    { 'cheat', 'Espaço o           troca', { '  Espaço y           pergunta para a Yandevim', '  Espaço p           abre o treino' } },
  } },
  en = { file = 'dados-en.json', space = 'Space', changes = {
    { '1-1', 'The mouse works in this', { 'The mouse keeps working. Even so, do the exercises with the', 'keyboard only, so your hands get used to it.', '' } },
    { '1-2', 'In this course, Space h', { ' In Yandevim, Ctrl-h and Ctrl-l do the same.' } },
    { '1-2', 'use Space, LazyVim among', { 'use Space, LazyVim among them. It is the same here: Space d', 'shows the hint, Space s the solution, Space r restarts and', 'Space y asks Yandevim a question.' } },
    { '1-2', 'When you finish the', { 'Space i goes back to the index and Space p opens the', 'practice. Outside the course, Space ? shows all the keymaps', 'of Yandevim.' } },
    { '7-3', '• Neovim. It is the editor', { '• Yandevim. It is the editor you are using now. The course', '  shortcuts are already the ones in your configuration, so', '  nothing changes when it ends.', '' } },
    { 'cheat', 'Space              menu', { '  Space d            hint' } },
    { 'cheat', 'Space t            shows', { '  Space i            goes back to the index' } },
    { 'cheat', 'Space q            quits', { '  :q                 quits the course' } },
    { 'cheat', ':set mouse=a       turns', { '  Space s            solution', '  Space r            restarts the exercise' } },
    { 'cheat', 'Space c            picks', { '  Space n            skips the exercise', '  Space y            asks Yandevim a question' } },
    { 'cheat', 'Space o            changes', { '  Space p            opens the practice', '  Space ?            all the keymaps, outside the course' } },
  } },
}

for name, language in pairs(LANGUAGES) do
  local d = vim.json.decode(table.concat(vim.fn.readfile(vim.fs.joinpath(vim.fs.normalize(arg[1]), 'nvim', language.file)), '\n'))
  local pages = { cheat = d.cheat }
  for _, l in ipairs(d.lessons) do pages[l.id] = l.page end
  for _, c in ipairs(language.changes) do replace(pages[c[1]], c[2], c[3], language.space) end

  local out = { days = d.days, lessons = {}, golf = d.golf, games = {}, cheat = d.cheat, projects = d.projects }
  for i, l in ipairs(d.lessons) do out.lessons[i] = { id = l.id, day = l.day, name = l.title, page = l.page, list = l.exercises } end
  for i, g in ipairs(d.games) do out.games[i] = { id = g.id, name = g.title, rounds = g.rounds } end
  vim.fn.writefile({ vim.json.encode(out, { sort_keys = true }) }, root .. '/data/course.' .. name .. '.json')
  print(('%s: %d lessons, %d golf, %d games'):format(name, #out.lessons, #out.golf, #out.games))
end
