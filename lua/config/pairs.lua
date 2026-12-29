--- Closes brackets, quotes and tags while you type.
--- Typing the closing one skips over it, Backspace deletes an empty pair and Enter opens it in three lines.
local CLOSE = { ['('] = ')', ['['] = ']', ['{'] = '}' }
local TAGS = { 'html', 'xml', 'svg', 'vue', 'svelte', 'javascript', 'javascriptreact', 'typescriptreact' }
local VOID = { 'area', 'base', 'br', 'col', 'embed', 'hr', 'img', 'input', 'link', 'meta', 'source', 'track', 'wbr' }
-- <C-g>U keeps the whole insertion as one change, so `.` and `u` work as if there was no pair.
local LEFT, RIGHT = '<C-g>U<Left>', '<C-g>U<Right>'

--- The text before and after the cursor. Nothing in the exercises of the course nor in boxes that ask for a text.
local function around()
  if vim.bo.buftype ~= '' or vim.b.completion == false then return end
  local line, col = vim.api.nvim_get_current_line(), vim.api.nvim_win_get_cursor(0)[2]
  return line:sub(1, col), line:sub(col + 1)
end

--- Only pairs before a space, the end of the line or punctuation: before a word, you are probably wrapping it by hand.
local function has_room(after) return after == '' or after:match('^[%s%)%]},;:.>]') ~= nil end

local function open(key)
  local before, after = around()
  if not before or before:match('\\$') then return key end
  -- Right before the quote that ends a string there is room too, as in f"{}".
  local ending = after:match('^["\'`]')
  local in_string = ending and select(2, before:gsub(ending, '')) % 2 == 1
  if not in_string and not has_room(after) then return key end
  return key .. CLOSE[key] .. LEFT
end

local function close(key)
  local before, after = around()
  return before and after:sub(1, 1) == key and RIGHT or key
end

local function quote(key)
  local before, after = around()
  if not before or before:match('\\$') then return key end
  if after:sub(1, 1) == key then return RIGHT end
  -- The third one in a row starts a block, such as a Python docstring.
  if before:match(key .. key .. '$') then return vim.bo.filetype == 'python' and after == '' and not before:match(key:rep(3) .. '$') and key:rep(4) .. LEFT:rep(3) or key end
  -- After a letter it is an apostrophe or a closing quote, except in Python prefixes such as f"".
  local word = before:match('[%w_\128-\255]+$')
  local prefix = word and vim.bo.filetype == 'python' and word:match('^[fFrRbBuU][fFrRbB]?$')
  if word and not prefix or before:sub(-1) == key or not has_room(after) then return key end
  return key .. key .. LEFT
end

local function inside(before, after)
  local a, b = before:sub(-1), after:sub(1, 1)
  if CLOSE[a] and CLOSE[a] == b then return 'bracket' end
  if a == b and a:match('["\'`]') then return 'quote' end
end

local function backspace()
  local before, after = around()
  return before and inside(before, after) and '<BS><Del>' or '<BS>'
end

--- The start of a Markdown list item: indentation, bullet, number and task.
local function item(before)
  if vim.bo.filetype ~= 'markdown' or not before then return end
  local indent, bullet, rest = before:match('^(%s*)([-*+]) (.*)$')
  if bullet then
    local task = rest:match('^%[.%] ')
    return indent, bullet .. ' ' .. (task and '[ ] ' or ''), rest:sub(task and 5 or 1)
  end
  local number, mark
  indent, number, mark, rest = before:match('^(%s*)(%d+)([.)]) (.*)$')
  if number then return indent, tonumber(number) + 1 .. mark .. ' ', rest end
end

local function enter()
  local before, after = around()
  local indent, bullet, text = item(before)
  if indent then
    if text ~= '' or after ~= '' then return '<CR>' .. bullet end
    return indent ~= '' and '<C-d>' or '<C-o>0<C-o>"_D' -- an empty item goes back one level or ends the list
  end
  local split = before and (inside(before, after) == 'bracket' or before:match('<%w[^<]*>$') and after:match('^</'))
  return split and '<CR><C-c>O' or '<CR>'
end

--- `<div class="x"` + `>` also writes `</div>`.
local function tag()
  local before, after = around()
  if not before or not vim.tbl_contains(TAGS, vim.bo.filetype) then return '>' end
  local row = vim.api.nvim_win_get_cursor(0)[1]
  local lines = vim.api.nvim_buf_get_lines(0, math.max(0, row - 20), row - 1, false) -- a tag may take several lines
  lines[#lines + 1] = before
  local text = (' ' .. table.concat(lines, '\n')):gsub('=>', '  ')
  local name, rest = text:match('[^%w_)%]]<([%a][%w.:-]*)([^<>]*)$')
  if not name or rest:match('[/=]$') or rest:match('^%s*,') or vim.tbl_contains(VOID, name:lower()) then return '>' end
  local closing = '</' .. name .. '>'
  return after:sub(1, #closing) == closing and '>' or '>' .. closing .. LEFT:rep(#closing)
end

local function map(key, action) vim.keymap.set('i', key, function() return action(key) end, { expr = true, replace_keycodes = true }) end
for key, closing in pairs(CLOSE) do map(key, open) map(closing, close) end
for _, key in ipairs { '"', "'", '`' } do map(key, quote) end
map('<BS>', backspace)
map('<CR>', enter)
map('>', tag)
-- In Markdown lists, Tab and Shift-Tab change the level of the item.
map('<Tab>', function() return item((around())) and '<C-t>' or '<Tab>' end)
map('<S-Tab>', function() return item((around())) and '<C-d>' or '<S-Tab>' end)
