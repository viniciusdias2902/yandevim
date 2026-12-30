--- How Markdown looks while you edit it. The file never changes: the marks are hidden or drawn over, and the line of the cursor shows them.
--- Neovim colors the text with treesitter, and this adds code blocks, tables, headings, lists, tasks, quotes and links.
local api, fn = vim.api, vim.fn
local M = {}
local ns, here = api.nvim_create_namespace('yandevim.markdown'), api.nvim_create_namespace('yandevim.markdown.cursor')

local BULLETS = { '•', '◦', '▪' }
local RULE = 60 -- how long the line of a --- is

-- Neovim removes the ``` lines from the screen, so the text jumps when the cursor gets there and nothing tells the language.
local prepared = false
local function keep_fences(buf)
  if prepared then return end
  prepared = true
  local text = {}
  for _, path in ipairs(vim.treesitter.query.get_files('markdown', 'highlights')) do vim.list_extend(text, fn.readfile(path)) end
  local query = table.concat(text, '\n'):gsub('%(#set! conceal ""%)', ''):gsub('%(#set! conceal_lines ""%)', '')
  pcall(function()
    vim.treesitter.query.set('markdown', 'highlights', query)
    -- This file had already started with the other one, and what it hid only comes back on stop()
    vim.treesitter.stop(buf)
    vim.treesitter.start(buf, 'markdown')
  end)
end

-- ── Pieces ──────────────────────────────────────────────────────────────────

local function mark(buf, row, col, o) api.nvim_buf_set_extmark(buf, ns, row, col, o) end
local function hide(buf, row, from, to, with, hl) mark(buf, row, from, { end_col = to, conceal = with or '', hl_group = hl, priority = 200 }) end
local function paint(buf, row, from, to, hl) mark(buf, row, from, { end_col = to, hl_group = hl, priority = 190 }) end
local function insert(buf, row, col, text, hl) mark(buf, row, col, { virt_text = { { text, hl } }, virt_text_pos = 'inline', right_gravity = false }) end

local function heading(buf, row, line)
  local level = #(line:match('^(#+) ') or '')
  if level == 0 or level > 6 then return end
  hide(buf, row, 0, level + 1)
  if level == 1 then mark(buf, row, 0, { line_hl_group = 'YandeNoteTitle' }) end
end

local function rule(buf, row, line)
  for i = 0, #line - 1 do hide(buf, row, i, i + 1, '─', 'YandeNoteRule') end
  insert(buf, row, #line, ('─'):rep(RULE - #line), 'YandeNoteRule')
end

local function quote(buf, row, line)
  local marks = line:match('^[> ]*>')
  if not marks then return end
  for i = 1, #marks do if marks:sub(i, i) == '>' then hide(buf, row, i - 1, i, '▎', 'YandeKey') end end
end

local function item(buf, row, line)
  local indent, state = line:match('^(%s*)[-*+] %[(.)%] ')
  if indent then
    local open = state == ' '
    hide(buf, row, #indent, #indent + 2)
    hide(buf, row, #indent + 2, #indent + 5, open and '󰄱' or '󰄲', open and 'YandeKey' or 'YandeOk')
    if not open then mark(buf, row, #indent + 6, { end_col = #line, hl_group = 'YandeNoteDone', priority = 210 }) end
    return
  end
  indent = line:match('^(%s*)[-*+] ')
  if not indent then return end
  local level = math.floor(fn.strdisplaywidth(indent) / math.max(1, vim.bo[buf].tabstop))
  hide(buf, row, #indent, #indent + 1, BULLETS[level % #BULLETS + 1], 'YandeKey')
end

--- [[links]] and ![[images]]. exists(target) tells whether there is such a file.
local function links(buf, row, line, exists)
  for a, bang, target, b in line:gmatch('()(!?)%[%[([^%[%]]+)%]%]()') do
    local label = target:find('|', 1, true)
    local start, finish = a - 1 + #bang + 2, b - 3
    if bang == '!' then
      hide(buf, row, a - 1, start)
      hide(buf, row, label and start + label - 1 or finish, b - 1)
    else
      hide(buf, row, a - 1, label and start + label or start)
      hide(buf, row, finish, b - 1)
    end
    paint(buf, row, start, finish, exists(target) and 'YandeLink' or 'YandeNoteMissing')
  end
end

-- ── Code blocks ─────────────────────────────────────────────────────────────

--- What opens a block: { mark, size, indent }, or nil.
local function fence(line)
  local indent, ticks, rest = line:match('^(%s*)(```+)(.*)$')
  if not ticks then indent, ticks, rest = line:match('^(%s*)(~~~+)(.*)$') end
  if not ticks or ticks:sub(1, 1) == '`' and rest:find('`', 1, true) then return end
  return { mark = ticks:sub(1, 1), size = #ticks, indent = #indent, rest = vim.trim(rest) }
end
local function closes(open, line)
  local f = fence(line)
  return f and f.mark == open.mark and f.size >= open.size and f.rest == ''
end

--- A band with the name of the language on top. The marks are only hidden, so nothing moves with the cursor.
local function code(buf, row, line, edge)
  mark(buf, row, 0, { line_hl_group = 'YandeNoteCode' })
  insert(buf, row, 0, ' ', 'YandeNoteCode')
  if not edge then return end
  local from = edge.indent + edge.size
  hide(buf, row, edge.indent, from)
  if from < #line then mark(buf, row, from, { end_col = #line, hl_group = 'YandeNoteLang', priority = 210 }) end
end

-- ── Tables ──────────────────────────────────────────────────────────────────

--- How wide a cell looks, without the marks that are hidden.
local function width(text)
  text = text:gsub('!?%[%[[^%[%]|]*|([^%[%]]*)%]%]', '%1'):gsub('!?%[%[([^%[%]]*)%]%]', '%1'):gsub('!?%[([^%[%]]*)%]%([^()]*%)', '%1')
  return fn.strdisplaywidth((text:gsub('%*%*', ''):gsub('`', '')))
end

--- The places of the | in the line that are not inside code nor after a backslash.
local function bars(line)
  local out, inside = {}, false
  for i = 1, #line do
    local c = line:sub(i, i)
    if c == '`' then inside = not inside elseif c == '|' and not inside and line:sub(i - 1, i - 1) ~= '\\' then out[#out + 1] = i end
  end
  return out
end

local function is_table(line) return line:match('^%s*|.*|%s*$') ~= nil end
local function is_ruler(line) return is_table(line) and line:match('^[%s|:-]+$') ~= nil and line:find('-', 1, true) ~= nil end

--- Draws the borders and fills the cells, so the columns line up without touching the file.
local function draw_table(buf, first, lines)
  local places, widest = {}, {}
  for n, line in ipairs(lines) do
    places[n] = bars(line)
    for c = 1, #places[n] - 1 do
      local w = is_ruler(line) and 3 or width(line:sub(places[n][c] + 1, places[n][c + 1] - 1))
      widest[c] = math.max(widest[c] or 0, w)
    end
  end
  local total = #widest + 1
  for _, w in ipairs(widest) do total = total + w end
  local win = fn.bufwinid(buf)
  local fits = win == -1 or total <= api.nvim_win_get_width(win) - 6 -- a line that wraps would only get worse
  for n, line in ipairs(lines) do
    local row, at, ruler = first + n - 1, places[n], is_ruler(line)
    for c, i in ipairs(at) do
      local border = not ruler and '│' or c == 1 and '├' or c == #at and '┤' or '┼'
      hide(buf, row, i - 1, i, border, 'YandeNoteRule')
      if at[c + 1] then
        local cell = line:sub(i + 1, at[c + 1] - 1)
        if ruler then for j = i, at[c + 1] - 2 do hide(buf, row, j, j + 1, '─', 'YandeNoteRule') end end
        local missing = widest[c] - (ruler and #cell or width(cell))
        if fits and missing > 0 then insert(buf, row, at[c + 1] - 1, (ruler and '─' or ' '):rep(missing), 'YandeNoteRule') end
      end
    end
  end
end

-- ── The whole file ──────────────────────────────────────────────────────────

--- Draws everything again. exists(target) is for the links between notes.
function M.draw(buf, exists)
  if not api.nvim_buf_is_valid(buf) then return end
  api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  local lines = api.nvim_buf_get_lines(buf, 0, -1, false)
  local open, properties, blocks, i = nil, false, {}, 1
  while i <= #lines do
    local line, row = lines[i], i - 1
    if open then
      local last = closes(open, line)
      code(buf, row, line, last and fence(line))
      blocks[row] = true
      if last then open = nil end
    elseif line == '---' and (i == 1 or properties) then
      properties = i == 1
      paint(buf, row, 0, #line, 'YandeNoteRule')
    elseif properties then -- the ones of Obsidian stay as they are
    elseif fence(line) then
      open = fence(line)
      code(buf, row, line, open)
      blocks[row] = true
    elseif is_table(line) and is_ruler(lines[i + 1] or '') then
      local last = i
      while is_table(lines[last + 1] or '') do last = last + 1 end
      draw_table(buf, row, vim.list_slice(lines, i, last))
      for n = i, last do links(buf, n - 1, lines[n], exists) end
      i = last
    elseif line:match('^%-%-%-+%s*$') or line:match('^%*%*%*+%s*$') then rule(buf, row, line)
    else
      heading(buf, row, line)
      quote(buf, row, line)
      item(buf, row, line)
      links(buf, row, line, exists)
    end
    i = i + 1
  end
  vim.b[buf].yandevim_code = vim.tbl_map(tostring, vim.tbl_keys(blocks))
  M.cursor(buf)
end

--- The band of a code block would cover the line of the cursor.
function M.cursor(buf)
  api.nvim_buf_clear_namespace(buf, here, 0, -1)
  if buf ~= api.nvim_get_current_buf() or not vim.wo.cursorline then return end
  local row = api.nvim_win_get_cursor(0)[1] - 1
  if vim.tbl_contains(vim.b[buf].yandevim_code or {}, tostring(row)) then
    api.nvim_buf_set_extmark(buf, here, row, 0, { line_hl_group = 'CursorLine', priority = 5000 })
  end
end

--- Prepares the window and draws again whenever the text changes.
function M.attach(buf, exists)
  keep_fences(buf)
  vim.b[buf].snacks_indent = false -- in prose, the guides are just noise
  local group = api.nvim_create_augroup('yandevim.markdown.' .. buf, {})
  local function on(events, callback) api.nvim_create_autocmd(events, { group = group, buffer = buf, callback = callback }) end
  local function window()
    local o = vim.wo[0][0]
    o.wrap, o.linebreak, o.conceallevel, o.concealcursor = true, true, 2, ''
  end
  local waiting = false
  on({ 'TextChanged', 'TextChangedI', 'BufEnter', 'BufWritePost' }, function()
    if waiting then return end
    waiting = true
    vim.defer_fn(function() waiting = false M.draw(buf, exists) end, 60)
  end)
  on({ 'CursorMoved', 'CursorMovedI' }, function() M.cursor(buf) end)
  on('BufWinEnter', window)
  window()
  M.draw(buf, exists)
end

return M
