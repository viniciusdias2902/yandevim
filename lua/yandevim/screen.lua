--- Styled text: wraps it, separates what is a key and writes it to a buffer.
local her = require('yandevim.lang').her
local M = {}
local api = vim.api
local ns = api.nvim_create_namespace('yandevim')
local cells = vim.fn.strdisplaywidth

--- Wraps a text into lines of up to `width` columns. What is inside a code block is not reflowed.
function M.wrap(text, width)
  width = math.max(width, 10) -- a squeezed window must not become an endless loop
  local out, in_code = {}, false
  for _, para in ipairs(vim.split(text, '\n', { plain = true })) do
    local line = ''
    if para:match('^%s*```') then in_code, para = not in_code, ''
    elseif in_code then out[#out + 1] = '`' .. vim.fn.strcharpart(para, 0, width) .. '`'; para = '' end
    for word in para:gmatch('%S+') do
      while cells(word) > width do
        if line ~= '' then out[#out + 1] = line; line = '' end
        out[#out + 1] = vim.fn.strcharpart(word, 0, width)
        word = vim.fn.strcharpart(word, width)
      end
      if line ~= '' and cells(line .. ' ' .. word) > width then out[#out + 1] = line; line = '' end
      line = line == '' and word or line .. ' ' .. word
    end
    if line ~= '' then out[#out + 1] = line end
  end
  return out
end

--- Separates what is between backticks, which is keys and code, from the rest.
function M.parts(line, style)
  local out = {}
  for normal, key in (line .. '``'):gmatch('([^`]*)`([^`]*)`') do
    if normal ~= '' then out[#out + 1] = { normal, style or 'YandeText' } end
    if key ~= '' then out[#out + 1] = { key, 'YandeCode' } end
  end
  return out
end

--- A whole text already wrapped, in lines of { { text, style }... }.
function M.paragraph(text, width, style)
  return vim.tbl_map(function(l) return M.parts(l, style) end, M.wrap(text, width))
end

--- Pieces separated by spaces, wrapped to the width and aligned after the label.
function M.flow(label, chunks, width)
  local indent, out = cells(label), {}
  local line, used = { { label, 'YandeDim' } }, indent
  for _, p in ipairs(chunks) do
    local space = used > indent and not p.glued and 1 or 0
    if space == 1 and used + 1 + cells(p[1]) > width then
      out[#out + 1] = line
      line, used, space = { { (' '):rep(indent) } }, indent, 0
    end
    if space == 1 then line[#line + 1] = { ' ' } end
    line[#line + 1] = p
    used = used + space + cells(p[1])
  end
  out[#out + 1] = line
  return out
end

local before = {} -- what each buffer shows, to avoid writing the same thing again

--- Writes the lines to the buffer. A style is a group or, with a `key`, a list of them. `top` is how many empty lines come first. Returns where each piece with `item` ended up.
function M.write(buf, lines, top)
  local text, marks, items = {}, {}, {}
  for _ = 1, top or 0 do text[#text + 1] = '' end
  for _, line in ipairs(lines) do
    local s = ''
    for _, p in ipairs(line) do
      if p[2] then marks[#marks + 1] = { #text, #s, #s + #p[1], p[2] } end
      if p.item then items[p.item] = { #text + 1, #s } end
      s = s .. p[1]
    end
    text[#text + 1] = s
  end
  local key = table.concat(text, '\n') .. table.concat(vim.tbl_map(function(m) return m[1] .. ' ' .. m[2] .. ' ' .. (type(m[4]) == 'table' and m[4].key or m[4]) end, marks), '\n')
  if before[buf] == key then return items end
  if not before[buf] then api.nvim_buf_attach(buf, false, { on_detach = function() before[buf] = nil end }) end
  before[buf] = key
  vim.bo[buf].modifiable = true
  api.nvim_buf_set_lines(buf, 0, -1, false, text)
  vim.bo[buf].modifiable, vim.bo[buf].modified = false, false
  api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  for _, m in ipairs(marks) do api.nvim_buf_set_extmark(buf, ns, m[1], m[2], { end_col = m[3], hl_group = type(m[4]) == 'table' and vim.list_slice(m[4]) or m[4] }) end
  return items
end

local styles = { ['p-h1'] = 'YandeName', ['p-h2'] = 'YandeSection', ['p-h3'] = 'YandeSection', ['p-key'] = 'YandeTerm', ['p-bold'] = 'YandeStrong', ['p-code'] = 'YandeBlock', ['p-link'] = 'YandeLink', ['p-arrow'] = 'YandeDim', ['p-dim'] = 'YandeDim', ['p-note'] = 'YandeNote' }
local backdrop = { ['p-code'] = true, ['p-note'] = true, ['p-h1'] = true, ['p-h2'] = true, ['p-link'] = true }

--- A course page, which comes already wrapped and with its marks.
function M.page(buf, page)
  before[buf] = nil
  vim.bo[buf].modifiable = true
  api.nvim_buf_set_lines(buf, 0, -1, false, page.lines)
  vim.bo[buf].modifiable, vim.bo[buf].modified = false, false
  api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  for _, m in ipairs(page.marks) do
    api.nvim_buf_set_extmark(buf, ns, m[1], m[2], { end_col = math.min(m[3], #page.lines[m[1] + 1]), hl_group = styles[m[4]], priority = backdrop[m[4]] and 10 or 20 })
  end
end

local modes = {
  n = { 'NORMAL', 'YandeModeN' }, i = { 'INSERT', 'YandeModeI' }, R = { 'REPLACE', 'YandeModeR' }, c = { 'COMMAND', 'YandeModeC' }, v = { 'VISUAL', 'YandeModeV' },
  V = { 'V-LINE', 'YandeModeV' }, ['\22'] = { 'V-BLOCK', 'YandeModeV' }, s = { 'SELECT', 'YandeModeV' }, S = { 'SELECT', 'YandeModeV' }, t = { 'TERMINAL', 'YandeModeI' },
}
--- The statusline of the course windows: the mode, with a color for each one, the name and the position.
function M.statusline()
  -- Inside %{% %}, the current window is the owner of the statusline.
  local win = api.nvim_get_current_win()
  if vim.w[win].title == ' ' then return ' ' end -- hers and the panel's stay empty
  local mode = api.nvim_get_mode().mode
  local m = mode:sub(1, 2) == 'no' and { 'OPERATOR', 'YandeModeC' } or modes[mode:sub(1, 1)] or modes.n
  local recording = vim.fn.reg_recording()
  local active = win == tonumber(vim.g.actual_curwin)
  return (active and ('%%#%s# %s %%*'):format(m[2], m[1]) or '') .. ' ' .. (vim.w[win].title or '%{fnamemodify(bufname(), ":.")}%{&modified && &buftype == "" ? " [+]" : ""}')
    .. '%=' .. (active and recording ~= '' and her('recording @') .. recording .. '  ' or '') .. '%l:%c '
end

--- A read-only window, with no numbers or columns. With [0] it only applies to this buffer in it.
function M.bare(win)
  for name, value in pairs { number = false, relativenumber = false, cursorline = false, signcolumn = 'no', list = false, wrap = false, scrolloff = 0, foldcolumn = '0', fillchars = 'eob: ' } do
    vim.wo[win][0][name] = value
  end
end

return M
