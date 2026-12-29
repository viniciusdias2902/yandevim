--- What she needs to know to help: this configuration and the code around the cursor.
local M = {}
local api = vim.api
local AROUND = 40 -- lines before and after the cursor

local function shortcuts(list)
  local out = {}
  for _, m in ipairs(list) do
    if m.desc and not m.lhs:find('^<Plug>') then
      out[#out + 1] = ('%s  %s  %s'):format(m.mode == ' ' and 'nvo' or m.mode, (m.lhs:gsub('^ ', '<Space>'):gsub(' ', '<Space>')), (m.desc:gsub('%s+', ' ')))
    end
  end
  table.sort(out)
  return table.concat(out, '\n')
end

--- The configuration files and the keymaps in effect, including those from plugins and from Neovim itself.
function M.configuration()
  local root, parts, v = vim.fn.stdpath('config'), {}, vim.version()
  for _, pattern in ipairs { 'lua/config/*.lua', 'lua/plugins/*.lua', 'after/lsp/*.lua' } do
    for _, p in ipairs(vim.fn.globpath(root, pattern, true, true)) do
      if vim.fs.basename(p) ~= 'yande.lua' then parts[#parts + 1] = '--- ' .. p:sub(#root + 2) .. '\n' .. table.concat(vim.fn.readfile(p), '\n') end
    end
  end
  local list = {}
  for _, mode in ipairs { 'n', 'x', 'o', 'i' } do vim.list_extend(list, vim.tbl_map(function(m) m.mode = mode return m end, api.nvim_get_keymap(mode))) end
  return ('<config>\nNeovim %d.%d.%d. The leader key is Space.\n\n%s\n\nKeymaps in effect (mode, keys, what they do):\n%s\n</config>'):format(v.major, v.minor, v.patch, table.concat(parts, '\n\n'), shortcuts(list))
end

--- Files that usually hold passwords or keys are never sent.
function M.secret(name)
  local n = vim.fs.basename(name):lower()
  return n:find('^%.env') or n:find('%.env$') or n:find('%.pem$') or n:find('%.key$') or n:find('%.p12$') or n:find('^id_%w+$') or n:find('^%.netrc') or n:find('^%.npmrc') or n:find('credential') or n:find('secret') or name:find('/%.ssh/') or name:find('/%.aws/') or false
end

--- The file in the current window, around the cursor. It has to run before the question box opens.
function M.code()
  local buf, name = api.nvim_get_current_buf(), api.nvim_buf_get_name(0)
  if vim.bo[buf].buftype ~= '' then return '(the user is not in a file right now)' end
  local short = name == '' and 'unnamed' or vim.fs.basename(name)
  if M.secret(name) then return ('(the open file is %s, which may hold secrets, so its content was not sent)'):format(short) end
  local mode, l, c = vim.fn.mode(), vim.fn.line('.'), vim.fn.col('.')
  local visual, extra = mode:match('^[vV\22]$'), {}
  local from, upto = l, l
  if visual then
    local v = vim.fn.getpos('v')
    from, upto = math.min(l, v[2]), math.max(l, v[2])
    extra[1] = ('Selection (%s): from line %d to %d.'):format(mode == 'V' and 'by lines' or mode == 'v' and 'by characters' or 'block', from, upto)
    if mode == 'v' then extra[1] = extra[1] .. ' Text: ' .. table.concat(vim.fn.getregion(v, vim.fn.getpos('.'), { type = 'v' }), '\n'):sub(1, 2000) end
  end
  for _, d in ipairs(vim.diagnostic.get(buf, { lnum = l - 1 })) do extra[#extra + 1] = 'Diagnostic on this line: ' .. d.message end
  local buffer_shortcuts = shortcuts(vim.tbl_map(function(m) m.mode = 'n' return m end, api.nvim_buf_get_keymap(buf, 'n')))
  if buffer_shortcuts ~= '' then extra[#extra + 1] = 'Keymaps of this file only:\n' .. buffer_shortcuts end
  local a, lines = math.max(1, l - AROUND), {}
  for i, t in ipairs(api.nvim_buf_get_lines(buf, a - 1, l + AROUND, false)) do
    lines[i] = ('%s%4d  %s'):format(a + i - 1 == l and '>' or ' ', a + i - 1, vim.fn.strcharpart(t, 0, 300))
  end
  local under_cursor = vim.fn.strpart(vim.fn.getline('.'), c - 1, 1, true)
  return ('<file name="%s" type="%s" lines="%d">\nCursor on line %d (marked with >), column %d, on top of "%s".%s\n\n%s\n</file>'):format(
    short, vim.bo[buf].filetype, api.nvim_buf_line_count(buf), l, c, under_cursor, #extra > 0 and '\n' .. table.concat(extra, '\n') or '', table.concat(lines, '\n'))
end

return M
