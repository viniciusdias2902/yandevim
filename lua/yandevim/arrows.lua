--- The arrow keys. Using one makes her take the knife: where she already is, or in the corner of the screen over the code.
--- h, j, k and l make her put it away, and in the corner she leaves little by little.
--- Going on with the arrows for a few seconds has a price: they stop working until Neovim starts again. While inserting text they are free.
local figure, homepage, options = require('yandevim.figure'), require('yandevim.homepage'), require('yandevim.options')
local screen, session, speech = require('yandevim.screen'), require('yandevim.session'), require('yandevim.speech')
local api = vim.api
local M = { state = nil, dead = false } -- the state is nil, 'angry', 'calming' or 'leaving'. `dead` is about the arrows
M.PATIENCE, M.PRESSES = 2500, 4 -- how long and how many arrows she takes after she shows up
local visit = { alpha = 0 }

local ARROWS = { ['<Up>'] = true, ['<Down>'] = true, ['<Left>'] = true, ['<Right>'] = true }
local LETTERS = { h = true, j = true, k = true, l = true }
-- After these, the letter is what they look for, and not a movement.
local WAITS = { f = true, F = true, t = true, T = true, r = true, m = true, q = true, ["'"] = true, ['`'] = true, ['"'] = true, ['@'] = true }
local LEAVE, TALK = 1900, 7000

function M.alive() return M.state ~= nil end
M.visible = M.alive

local function close(name)
  local win = visit[name]
  visit[name] = nil
  if win and api.nvim_win_is_valid(win) then api.nvim_win_close(win, true) end
end

--- Where an arrow is fine: inserting text, the command line, and the prompt of a search.
local function allowed(mode)
  if mode:match('^[ctiR]') then return true end
  local buf = api.nvim_get_current_buf()
  return vim.bo[buf].buftype == 'prompt' or vim.bo[buf].filetype:match('input$') ~= nil
end

local function tell(kind)
  visit.saying, visit.upto = speech.line(kind), figure.t + TALK
  if homepage.visible() then session.speak(visit.saying) end
end

function M.angry()
  if M.state == 'angry' then M.count = M.count + 1 return end -- arrows that came together
  M.state, M.since, M.count = 'angry', vim.uv.now(), 1
  figure.play(M.dead and 'blood' or 'arrows')
  tell(M.dead and 'arrows_dead' or 'arrows')
  if session.focused then session.animate() end
  session.draw()
end

--- The arrows are over. It lasts until Neovim starts again, and nothing is saved.
function M.kill()
  if M.dead or M.state ~= 'angry' then return end
  M.dead = true
  figure.play('blood')
  tell('arrows_dead')
  session.draw()
end

function M.calm()
  if M.state ~= 'angry' then return end
  tell('arrows_back')
  if figure.animate then
    M.state = 'calming'
    figure.play(M.dead and 'putaway_blood' or 'putaway')
  else M.state = nil; figure.play() end
  session.draw()
end

local function window(name, config, z)
  if visit[name] and api.nvim_win_is_valid(visit[name]) then return api.nvim_win_get_buf(visit[name]) end
  local buf = api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden, vim.bo[buf].filetype = 'wipe', 'yandevim-visit'
  local win = api.nvim_open_win(buf, false, vim.tbl_extend('force', config, { style = 'minimal', focusable = false, noautocmd = true, zindex = z }))
  vim.wo[win].wrap, vim.wo[win].winhighlight = false, 'NormalFloat:Normal,FloatBorder:YandeBorder'
  visit[name] = win
  return buf
end

--- Moves a window only when something changed: each time costs a redraw of everything.
local placed = {}
local function settle(win, config)
  if vim.deep_equal(placed[win], config) then return end
  placed = { [visit.her or 0] = placed[visit.her], [visit.bubble or 0] = placed[visit.bubble], [win] = config }
  api.nvim_win_set_config(win, config)
end

--- Draws her in the corner, if that is where she is.
function M.draw()
  if M.state == 'calming' and not figure.playing() then
    M.state = 'leaving'
    visit.since = figure.t
    figure.play('calm')
  end
  local H = math.min(20, math.floor(vim.o.lines * 0.48))
  local size = figure.size('whole', H)
  local away = session.visible(M) or H < 9 or vim.o.columns < size.width + 30
  if M.state == 'leaving' and (away or figure.t - visit.since >= LEAVE) then
    M.state = nil
    figure.play()
  end
  if not M.state or away then
    visit.alpha = 0
    close('her')
    return close('bubble')
  end
  visit.alpha = M.state == 'leaving' and 1 - (figure.t - visit.since) / LEAVE or figure.animate and math.min(1, visit.alpha + 0.2) or 1
  local image = figure.image()
  size.alpha, size.see_through = visit.alpha, image

  -- In the lower corner, unless the cursor is there: she wants to be seen, not to be in the way
  local bottom = vim.o.lines - vim.o.cmdheight - 1
  local line, column = api.nvim_win_get_position(0)[1] + vim.fn.winline(), api.nvim_win_get_position(0)[2] + vim.fn.wincol()
  local hidden = column > vim.o.columns - size.width - 1
  if hidden and line > bottom - H - 1 then visit.on_top = true elseif not hidden or line <= H + 1 then visit.on_top = false end
  local row = visit.on_top and H + 1 or bottom
  local place = { relative = 'editor', anchor = 'SE', row = row, col = vim.o.columns, width = size.width, height = H, border = 'none' }
  local buf = window('her', place, 44)
  screen.write(buf, figure.lines('furious', false, size))
  -- As an image, only the cells with a piece of her cover the code. As text, the window itself fades
  local blend = image and 100 or math.floor(100 - 100 * visit.alpha)
  if vim.wo[visit.her].winblend ~= blend then vim.wo[visit.her].winblend = blend end
  settle(visit.her, place)

  if figure.t > visit.upto or M.state == 'leaving' and visit.alpha < 0.6 then return close('bubble') end
  local lines, width = screen.wrap(visit.saying, math.min(34, vim.o.columns - size.width - 8)), 1
  for _, l in ipairs(lines) do width = math.max(width, vim.fn.strdisplaywidth(l)) end
  local bubble = { relative = 'editor', anchor = 'SE', row = row - math.floor(H * 0.4), col = vim.o.columns - size.width - 1, width = width + 2, height = #lines, border = 'single' }
  local at = window('bubble', bubble, 45)
  screen.write(at, vim.tbl_map(function(l) return vim.list_extend({ { ' ' } }, screen.parts(l)) end, lines))
  settle(visit.bubble, bubble)
end

function M.setup()
  if not options.arrows then return end
  local before
  vim.on_key(function(_, typed)
    if not typed or typed == '' then return end
    local key, last = vim.fn.keytrans(typed), before
    before = key
    if ARROWS[key] then
      if allowed(api.nvim_get_mode().mode) then return end
      if M.state ~= 'angry' then vim.schedule(M.angry)
      elseif not M.dead then
        M.count = M.count + 1
        if M.count >= M.PRESSES and vim.uv.now() - M.since >= M.PATIENCE then vim.schedule(M.kill) end
      end
      if M.dead then return '' end -- Neovim never gets this key
    elseif M.state == 'angry' and LETTERS[key] and not WAITS[last] and api.nvim_get_mode().mode:match('^[nvV\22]') then vim.schedule(M.calm) end
  end, api.nvim_create_namespace('yandevim.arrows'))
end

return M
