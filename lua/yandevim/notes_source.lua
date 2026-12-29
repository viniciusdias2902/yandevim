--- A source for blink.cmp: the names of the notes after [[ and also the images after ![[.
local notes = require('yandevim.notes')
local api, fn = vim.api, vim.fn
local M = {}
M.__index = M
function M.new() return setmetatable({}, M) end

--- What was typed after [[, if the cursor is inside a link.
function M.typing()
  local col = api.nvim_win_get_cursor(0)[2]
  local before = api.nvim_get_current_line():sub(1, col)
  local bang, text = before:match('(!?)%[%[([^%[%]|#]*)$')
  return text, bang == '!', col
end

function M:enabled() return vim.bo.filetype == 'markdown' and notes.root() ~= nil end
function M:get_trigger_characters() return { '[', ' ', '-' } end
function M:get_completions(context, callback)
  local text, picture, col = M.typing()
  local items, root = {}, notes.root()
  if text and root then
    local here, seen, names = vim.fs.normalize(api.nvim_buf_get_name(0)), {}, {}
    for _, path in ipairs(notes.files(root)) do
      local name = picture and vim.fs.basename(path) or notes.stem(path)
      if path ~= here and not seen[name] and (picture and notes.IMAGES[(path:match('%.(%w+)$') or ''):lower()] or not picture and path:match('%.md$')) then
        seen[name] = vim.fs.dirname(path):sub(#root + 2)
        names[#names + 1] = name
      end
    end
    table.sort(names)
    if text ~= '' then names = fn.matchfuzzy(names, text) end
    local row, rest = context.cursor[1] - 1, api.nvim_get_current_line():sub(col + 1)
    -- Names have spaces and blink filters by word, so the filtering is done here.
    local word = text:match('[%w_\128-\255-]*$')
    for i, name in ipairs(names) do
      items[i] = {
        label = name, filterText = word, sortText = ('%05d'):format(i), kind = require('blink.cmp.types').CompletionItemKind.File,
        labelDetails = { description = seen[name] },
        textEdit = { newText = name .. (rest:match('^%]%]') and '' or ']]'), range = { start = { line = row, character = col - #text }, ['end'] = { line = row, character = col } } },
      }
    end
  end
  callback({ items = items, is_incomplete_forward = true, is_incomplete_backward = true })
end

return M
