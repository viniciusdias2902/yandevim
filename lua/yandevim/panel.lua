--- Her face and the answer, over the code. The cursor stays in the file.
local figure, lang, options = require('yandevim.figure'), require('yandevim.lang'), require('yandevim.options')
local screen, session = require('yandevim.screen'), require('yandevim.session')
local api = vim.api
local M = { current = nil } -- { buf, win, on_top, height, goal } while it is open

local HIGHLIGHTS = 'NormalFloat:Normal,FloatBorder:YandeBorder,FloatTitle:YandeName,FloatFooter:YandeDim'

function M.alive() return M.current ~= nil end
M.visible = M.alive

function M.draw()
  local p = M.current
  if not p then return end
  if not api.nvim_win_is_valid(p.win) then M.current = nil return end
  local size = figure.size('face', 14)
  if vim.o.columns < 80 or vim.o.lines < size.height + 8 then size = nil end
  local beside = size and size.width + 2 or 0 -- what she takes from the width
  local width = math.min(62, vim.o.columns - 6 - beside)

  local right = session.question_lines(width)
  right[#right + 1] = {}
  vim.list_extend(right, screen.paragraph(session.spoken(), width))
  local room = vim.o.lines - 6
  if #right > room then right = vim.list_slice(right, #right - room + 1) end

  p.goal = math.max(p.goal, size and size.height or 3, #right)
  p.height = options.animate and session.focused and math.min(p.goal, p.height + 3) or p.goal -- she rises little by little
  local lines, face = {}, size and figure.lines(session.mood(), session.speaking(), size) or {}
  for i = 1, p.goal do
    local line = { { ' ' } }
    if size then
      vim.list_extend(line, face[i] or { { (' '):rep(size.width) } })
      line[#line + 1] = { '  ' }
    end
    lines[i] = vim.list_extend(line, right[i] or {})
  end
  screen.write(p.buf, lines)
  api.nvim_win_set_config(p.win, {
    relative = 'editor', anchor = p.on_top and 'NE' or 'SE', row = p.on_top and 0 or vim.o.lines - vim.o.cmdheight - 1, col = vim.o.columns,
    width = width + 2 + beside, height = p.height,
  })
end

--- Opens it in the half of the screen where the cursor is not.
function M.open()
  local on_top = api.nvim_win_get_position(0)[1] + vim.fn.winline() > vim.o.lines / 2
  if M.current and api.nvim_win_is_valid(M.current.win) then M.current.on_top = on_top
  else
    local buf = api.nvim_create_buf(false, true)
    vim.bo[buf].bufhidden, vim.bo[buf].filetype = 'wipe', 'yandevim-panel'
    local win = api.nvim_open_win(buf, false, {
      relative = 'editor', row = 0, col = 0, width = 1, height = 1, style = 'minimal', focusable = false, zindex = 45, noautocmd = true,
      border = 'single', title = ' ' .. options.name .. ' ', footer = lang.ui(' Esc closes · Space y asks again '), footer_pos = 'right',
    })
    vim.wo[win].wrap, vim.wo[win].winhighlight = false, HIGHLIGHTS
    M.current = { buf = buf, win = win, on_top = on_top, height = 1, goal = 1 }
  end
  M.draw()
  session.animate()
end

function M.close()
  local p = M.current
  M.current = nil
  if p and api.nvim_win_is_valid(p.win) then api.nvim_win_close(p.win, true) end
end

return M
