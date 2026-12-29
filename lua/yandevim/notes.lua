--- Notes in the format of Obsidian: a folder of Markdown files with [[links]], ![[images]], tasks and properties.
--- The files stay as they are, so Obsidian and this can be used on the same folder.
local ui = require('yandevim.lang').ui
local settings = require('yandevim.settings')
local api, fn = vim.api, vim.fn
local M = {}
local ns = api.nvim_create_namespace('yandevim.notes')
M.IMAGES = { png = true, jpg = true, jpeg = true, gif = true, webp = true, bmp = true, heic = true, avif = true, tiff = true, svg = true }
local ATTACHMENTS = { 'Imagens', 'Images', 'Anexos', 'Attachments', 'assets' }

local function notice(text, level) vim.notify(text, level or vim.log.levels.INFO) end
function M.stem(path) return (vim.fs.basename(path):gsub('%.md$', '')) end
local function extension(name) return (name:match('%.(%w+)$') or ''):lower() end

-- ── The folder ──────────────────────────────────────────────────────────────

--- The notes folder a file belongs to: the chosen one or any folder used by Obsidian.
function M.root(path)
  path = vim.fs.normalize(path or api.nvim_buf_get_name(0))
  local chosen = settings.read().notes
  chosen = chosen and vim.fs.normalize(chosen)
  if chosen and vim.startswith(path:lower(), chosen:lower() .. '/') then return chosen end
  return path ~= '' and vim.fs.root(path, '.obsidian') or nil
end

--- Calls f with the notes folder: the one of the open note, the chosen one, or asks for it.
local function with_root(f)
  local root = M.root() or settings.read().notes
  if root and fn.isdirectory(fn.expand(root)) == 1 then return f(vim.fs.normalize(root)) end
  vim.ui.input({ prompt = ui('Folder of your notes'), default = '~/', completion = 'dir' }, function(answer)
    if not answer or answer == '' then return end
    local path = vim.fs.normalize(fn.fnamemodify(fn.expand(answer), ':p')):gsub('/$', '')
    if fn.isdirectory(path) == 0 then return notice(ui('Not a folder: ') .. answer, vim.log.levels.WARN) end
    settings.save({ notes = path })
    f(path)
  end)
end

--- All the files of the folder, without the hidden ones.
function M.files(root)
  local out = {}
  for name, kind in vim.fs.dir(root, { depth = 20, skip = function(d) return not vim.fs.basename(d):match('^%.') end }) do
    if kind == 'file' and not vim.fs.basename(name):match('^%.') then out[#out + 1] = root .. '/' .. name end
  end
  return out
end

local function notes(root) return vim.tbl_filter(function(p) return extension(p) == 'md' end, M.files(root)) end

--- The file of a link such as "Note", "Folder/Note", "Note#Heading" or "image.png|400". Next to the open note comes first.
function M.find(target, from, list)
  local name = vim.trim((target:gsub('[|#].*$', '')))
  local root = M.root(from)
  if name == '' or not root then return end
  local wanted = { ('/' .. name):lower(), ('/' .. name .. '.md'):lower() }
  local here, found = vim.fs.dirname(from), nil
  for _, path in ipairs(list or M.files(root)) do
    local lower = path:lower()
    if vim.endswith(lower, wanted[1]) or vim.endswith(lower, wanted[2]) then
      if vim.fs.dirname(path) == here then return path end
      found = found or path
    end
  end
  return found
end

-- ── Links ───────────────────────────────────────────────────────────────────

--- The links of a line: { from, to, target, web }. Columns start at 1.
local function links(line)
  local out = {}
  for a, target, b in line:gmatch('()!?%[%[([^%[%]]+)%]%]()') do out[#out + 1] = { a, b - 1, target } end
  for a, target, b in line:gmatch('()!?%[[^%[%]]*%]%(([^()%s]+)%)()') do out[#out + 1] = { a, b - 1, target, target:match('^%a[%w+.-]*:') ~= nil } end
  if #out == 0 then for a, target, b in line:gmatch('()(https?://[^%s<>)]+)()') do out[#out + 1] = { a, b - 1, target, true } end end
  table.sort(out, function(x, y) return x[1] < y[1] end)
  return out
end

--- Opens the link under the cursor or, if there is none, the next one on the line. A note that does not exist is only created by :w.
function M.follow()
  local col, link = api.nvim_win_get_cursor(0)[2] + 1, nil
  for _, l in ipairs(links(api.nvim_get_current_line())) do if l[2] >= col then link = l break end end
  if not link then return false end
  if link[4] then vim.ui.open(link[3]) return true end
  local from = vim.fs.normalize(api.nvim_buf_get_name(0))
  local target = link[3]:gsub('%%(%x%x)', function(h) return string.char(tonumber(h, 16)) end)
  local path = M.find(target, from)
  if path and M.IMAGES[extension(path)] then vim.ui.open(path) return true end
  local name = vim.trim((target:gsub('[|#].*$', '')))
  if not path and M.IMAGES[extension(name)] then notice(ui('Image not found: ') .. name, vim.log.levels.WARN) return true end
  if name ~= '' then
    if not path then notice(ui('New note. It is created when you save.')) end
    vim.cmd.edit(fn.fnameescape(path or vim.fs.dirname(from) .. '/' .. name .. '.md'))
  end
  local heading = target:match('#([^|]+)')
  if heading then fn.search('\\c^#\\+\\s\\+\\V' .. fn.escape(vim.trim(heading), '\\'), name == '' and 'csw' or 'cw') end
  return true
end

--- Marks and unmarks a task. A list item without a box gets one.
function M.toggle()
  local line = api.nvim_get_current_line()
  local before, mark, after = line:match('^(%s*[-*+] %[)(.)(%].*)$')
  local bullet, text = line:match('^(%s*[-*+] )(.*)$')
  if mark then api.nvim_set_current_line(before .. (mark == ' ' and 'x' or ' ') .. after)
  elseif bullet then api.nvim_set_current_line(bullet .. '[ ] ' .. text) end
end

-- ── Pickers ─────────────────────────────────────────────────────────────────

function M.open() with_root(function(root) Snacks.picker.files({ cwd = root, ft = 'md', hidden = false, title = ui('Notes') }) end) end
function M.search() with_root(function(root) Snacks.picker.grep({ cwd = root, glob = '*.md', hidden = false, title = ui('Search the notes') }) end) end

--- The notes that link to this one.
function M.backlinks()
  local root = M.root()
  if not root then return notice(ui('This file is not in a notes folder.'), vim.log.levels.WARN) end
  local name = M.stem(api.nvim_buf_get_name(0)):gsub('[\\.+*?()|%[%]{}^$]', '\\%0')
  Snacks.picker.grep({ cwd = root, glob = '*.md', hidden = false, live = false, regex = true, search = '\\[\\[([^\\]|]*/)?' .. name .. '(\\]\\]|\\||#)', title = ui('Links to this note') })
end

--- A new note, next to the open one or in the notes folder.
function M.new()
  with_root(function(root)
    local here = M.root() and vim.fs.dirname(vim.fs.normalize(api.nvim_buf_get_name(0))) or root
    vim.ui.input({ prompt = ui('Name of the note') }, function(name)
      name = name and vim.trim(name):gsub('%.md$', '')
      if not name or name == '' then return end
      if name:find('[/\\:]') then return notice(ui('The name cannot have slashes or colons.'), vim.log.levels.WARN) end
      vim.cmd.edit(fn.fnameescape(here .. '/' .. name .. '.md'))
    end)
  end)
end

-- ── Renaming ────────────────────────────────────────────────────────────────

--- Renames the note and fixes the links to it in the whole folder.
function M.rename(new)
  local old, root = vim.fs.normalize(api.nvim_buf_get_name(0)), M.root()
  if not root or extension(old) ~= 'md' or fn.filereadable(old) == 0 then return notice(ui('This file is not a saved note.'), vim.log.levels.WARN) end
  if not new then
    return vim.ui.input({ prompt = ui('New name of the note'), default = M.stem(old) }, function(name) if name and vim.trim(name) ~= '' then M.rename((vim.trim(name):gsub('%.md$', ''))) end end)
  end
  local from, list = M.stem(old), notes(root)
  if new == from then return end
  if new:find('[/\\:|#%[%]^]') then return notice(ui('The name cannot have slashes nor any of these: : | # ^ [ ]'), vim.log.levels.WARN) end
  local same = 0
  for _, path in ipairs(list) do
    if M.stem(path):lower() == from:lower() then same = same + 1 end
    if M.stem(path):lower() == new:lower() and path ~= old then return notice(ui('There is already a note with this name.'), vim.log.levels.WARN) end
  end
  if same > 1 then return notice(ui('Two notes have this name, so the links would be ambiguous.'), vim.log.levels.WARN) end
  for _, buf in ipairs(api.nvim_list_bufs()) do
    if api.nvim_buf_is_loaded(buf) and vim.bo[buf].modified and vim.bo[buf].buftype == '' and M.root(api.nvim_buf_get_name(buf)) == root then
      return notice(ui('Save your notes first, with :wa'), vim.log.levels.WARN)
    end
  end
  local target = vim.fs.dirname(old) .. '/' .. new .. '.md'
  local ok, problem = vim.uv.fs_rename(old, target)
  if not ok then return notice(problem, vim.log.levels.ERROR) end
  local changed, count = 0, 0
  for _, path in ipairs(list) do
    path = path == old and target or path
    local lines, here = fn.readfile(path, 'b'), 0
    for i, line in ipairs(lines) do
      lines[i] = line:gsub('(%[%[)([^%[%]|#]+)', function(open, name)
        local folder, last = name:match('^(.*/)([^/]+)$')
        if (last or name) ~= from then return end
        here = here + 1
        return open .. (folder or '') .. new
      end)
    end
    if here > 0 and fn.writefile(lines, path, 'b') == 0 then changed, count = changed + 1, count + here end
  end
  api.nvim_buf_set_name(0, target)
  vim.cmd('silent edit')
  pcall(vim.cmd.checktime)
  notice(ui('Renamed. Links fixed: %d, in %d notes.'):format(count, changed))
end

-- ── Images ──────────────────────────────────────────────────────────────────

--- Where pasted images go: the folder set in Obsidian, one with a usual name or the folder of the note.
local function attachments(root, note)
  local ok, app = pcall(function() return vim.json.decode(table.concat(fn.readfile(root .. '/.obsidian/app.json'), '\n')) end)
  local set = ok and app.attachmentFolderPath
  if set and set:match('^%.') then return vim.fs.normalize(vim.fs.dirname(note) .. '/' .. set) end
  if set and set ~= '/' then return root .. '/' .. set end
  for _, name in ipairs(ATTACHMENTS) do if fn.isdirectory(root .. '/' .. name) == 1 then return root .. '/' .. name end end
  return vim.fs.dirname(note)
end

local MAC = [[
on run argv
  set imageData to the clipboard as «class PNGf»
  set f to open for access POSIX file (item 1 of argv) with write permission
  write imageData to f
  close access f
end run]]

--- Saves the image of the clipboard in the notes folder and links it below the cursor.
function M.paste()
  local note, root = vim.fs.normalize(api.nvim_buf_get_name(0)), M.root()
  if not root then return notice(ui('This file is not in a notes folder.'), vim.log.levels.WARN) end
  local folder, name = attachments(root, note), ('%s - %s.png'):format(M.stem(note), os.date('%Y-%m-%d %H%M%S'))
  local path, result = folder .. '/' .. name, nil
  fn.mkdir(folder, 'p')
  if fn.has('mac') == 1 then
    result = vim.system({ 'osascript', '-e', MAC, path }):wait()
  else
    result = vim.system(vim.env.WAYLAND_DISPLAY and { 'wl-paste', '-t', 'image/png' } or { 'xclip', '-selection', 'clipboard', '-t', 'image/png', '-o' }):wait()
    if result.code == 0 and #result.stdout > 0 then local f = assert(io.open(path, 'wb')) f:write(result.stdout) f:close() end
  end
  if result.code ~= 0 or fn.getfsize(path) <= 0 then return notice(ui('There is no image in the clipboard.'), vim.log.levels.WARN) end
  api.nvim_buf_set_lines(0, fn.line('.'), fn.line('.'), false, { '![[' .. name .. ']]' })
  api.nvim_win_set_cursor(0, { fn.line('.') + 1, 0 })
end

--- For snacks: the file of an image link. Without ImageMagick, macOS itself converts it to PNG, in the size the note asks for.
function M.image(note, src)
  local path = M.find(src, note)
  if not path or fn.executable('magick') == 1 or fn.executable('sips') == 0 then return path end
  local width
  local buf = fn.bufnr(note)
  for _, line in ipairs(buf > 0 and api.nvim_buf_get_lines(buf, 0, -1, false) or {}) do
    local at = line:find('![[' .. src .. '|', 1, true)
    width = width or at and line:sub(at + #src + 4):match('^(%d+)')
  end
  if not width and extension(path) == 'png' then return path end
  local folder = fn.stdpath('cache') .. '/notes'
  local out = ('%s/%s.png'):format(folder, fn.sha256(path .. fn.getftime(path) .. (width or '')):sub(1, 20))
  if fn.filereadable(out) == 1 then return out end
  fn.mkdir(folder, 'p')
  local command = { 'sips', '-s', 'format', 'png', path, '--out', out }
  if width then vim.list_extend(command, { '--resampleWidth', tostring(math.min(2000, tonumber(width) * 2)) }) end -- twice, for high density screens
  return vim.system(command):wait().code == 0 and out or path
end

-- ── Looks ───────────────────────────────────────────────────────────────────

local BULLETS = { '•', '◦', '▪' }

--- Hides the marks, except on the line of the cursor: links, tasks, bullets and headings.
function M.draw(buf)
  if not api.nvim_buf_is_valid(buf) then return end
  api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  local from, root = vim.fs.normalize(api.nvim_buf_get_name(buf)), nil
  root = M.root(from)
  local list = root and M.files(root) or {}
  local fence, properties = false, false
  local function hide(row, a, b, with, hl) api.nvim_buf_set_extmark(buf, ns, row, a, { end_col = b, conceal = with or '', hl_group = hl, priority = 200 }) end
  for i, line in ipairs(api.nvim_buf_get_lines(buf, 0, -1, false)) do
    local row = i - 1
    if line == '---' and (i == 1 or properties) then
      properties = i == 1
    elseif line:match('^%s*```') then
      fence = not fence
    elseif fence then
      api.nvim_buf_set_extmark(buf, ns, row, 0, { line_hl_group = 'YandeNoteCode' })
    elseif not properties then
      local marks = line:match('^(#+) ')
      if marks and #marks <= 6 then
        hide(row, 0, #marks + 1)
        if #marks == 1 then api.nvim_buf_set_extmark(buf, ns, row, 0, { line_hl_group = 'YandeNoteTitle' }) end
      end
      local indent, state = line:match('^(%s*)[-*+] %[(.)%] ')
      if indent then
        hide(row, #indent, #indent + 2)
        hide(row, #indent + 2, #indent + 5, state == ' ' and '󰄱' or '󰄲', state == ' ' and 'YandeKey' or 'YandeOk')
        if state ~= ' ' then api.nvim_buf_set_extmark(buf, ns, row, #indent + 6, { end_col = #line, hl_group = 'YandeNoteDone', priority = 210 }) end
      else
        indent = line:match('^(%s*)[-*+] ')
        if indent then
          local level = math.floor(fn.strdisplaywidth(indent) / math.max(1, vim.bo[buf].tabstop))
          hide(row, #indent, #indent + 1, BULLETS[level % #BULLETS + 1], 'YandeKey')
        end
      end
      for a, bang, target, b in line:gmatch('()(!?)%[%[([^%[%]]+)%]%]()') do
        local picture, shown = bang == '!', target:find('|', 1, true)
        local start, finish = a - 1 + #bang + 2, b - 3
        if picture then
          hide(row, a - 1, start)
          hide(row, shown and start + shown - 1 or finish, b - 1)
        else
          hide(row, a - 1, shown and start + shown or start)
          hide(row, finish, b - 1)
        end
        local exists = not root or target:match('^#') or M.find(target, from, list)
        api.nvim_buf_set_extmark(buf, ns, row, start, { end_col = finish, hl_group = exists and 'YandeLink' or 'YandeNoteMissing', priority = 190 })
      end
    end
  end
end

local function window_options()
  local o = vim.wo[0][0]
  o.wrap, o.linebreak, o.conceallevel, o.concealcursor = true, true, 2, ''
end

--- Prepares a Markdown file. Outside a notes folder it only gets the looks and the writing help.
function M.attach(buf)
  if vim.bo[buf].buftype ~= '' or vim.b[buf].completion == false then return end
  vim.opt_local.comments = { 'b:- [ ]', 'b:-', 'b:*', 'b:+', 'n:>' }
  vim.opt_local.formatoptions:append('o') -- `o` on a list item starts another one
  vim.opt_local.formatoptions:remove('t') -- lines are not broken while you type
  if M.root() then vim.bo[buf].expandtab = false end -- Obsidian indents lists with tabs
  if vim.b[buf].yandevim_notes then return end -- :edit only sets the options again
  vim.b[buf].yandevim_notes = true
  local group = api.nvim_create_augroup('yandevim.notes.' .. buf, {})
  local waiting = false
  local function later()
    if waiting then return end
    waiting = true
    vim.defer_fn(function() waiting = false M.draw(buf) end, 60)
  end
  api.nvim_create_autocmd({ 'TextChanged', 'TextChangedI', 'BufEnter', 'BufWritePost' }, { group = group, buffer = buf, callback = later })
  api.nvim_create_autocmd('BufWinEnter', { group = group, buffer = buf, callback = window_options })
  window_options()
  M.draw(buf)

  local function map(keys, action, desc, opts) vim.keymap.set('n', keys, action, vim.tbl_extend('force', { buffer = buf, desc = desc }, opts or {})) end
  map('<CR>', function() if not M.follow() then api.nvim_feedkeys('j', 'n', false) end end, ui('Open the link'))
  map('<leader>x', M.toggle, ui('Mark the task'))
  -- Long lines wrap, so j and k go by what is on the screen. With a count, as in 5j, they go by real lines.
  for _, key in ipairs { 'j', 'k' } do map(key, function() return vim.v.count == 0 and 'g' .. key or key end, nil, { expr = true }) end
end

function M.colors()
  local set = function(name, o) api.nvim_set_hl(0, name, o) end
  set('YandeNoteMissing', { link = 'YandeDim' })
  local dim, block = api.nvim_get_hl(0, { name = 'YandeDim', link = false }), api.nvim_get_hl(0, { name = 'YandeBlock', link = false })
  set('YandeNoteTitle', { bg = block.bg, ctermbg = block.ctermbg, bold = true })
  set('YandeNoteCode', { bg = block.bg, ctermbg = block.ctermbg })
  set('YandeNoteDone', { fg = dim.fg, ctermfg = dim.ctermfg, strikethrough = true })
end

function M.setup()
  local group = api.nvim_create_augroup('yandevim.notes', {})
  api.nvim_create_autocmd('FileType', { group = group, pattern = 'markdown', callback = function(ev) M.colors() M.attach(ev.buf) end })
end

return M
