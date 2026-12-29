--- The rules of snake, with no screen and no clock. Came from the Vim course.
local dirs = { h = { -1, 0 }, j = { 0, 1 }, k = { 0, -1 }, l = { 1, 0 } }
local W, H = 16, 12
local Snake = {}
Snake.__index = Snake
local M = { dirs = dirs }

local function same(a, b) return a ~= nil and b ~= nil and a[1] == b[1] and a[2] == b[2] end
local function inside(list, cell)
  for _, c in ipairs(list) do if same(c, cell) then return true end end
  return false
end

function M.new()
  local y = math.floor(H / 2)
  local s = setmetatable({ body = { { 4, y }, { 3, y }, { 2, y } }, dir = dirs.l, turns = {}, alive = true, eaten = 0 }, Snake)
  s:feed()
  return s
end

function Snake:turn(k)
  local to, last = dirs[k], self.turns[#self.turns] or self.dir
  -- You can only turn from one axis to the other: that way it never goes back over itself.
  if to and #self.turns < 2 and (to[1] == 0) ~= (last[1] == 0) then self.turns[#self.turns + 1] = to end
end

function Snake:step()
  if not self.alive then return end
  self.dir = table.remove(self.turns, 1) or self.dir
  local head = { self.body[1][1] + self.dir[1], self.body[1][2] + self.dir[2] }
  local eats = same(head, self.food)
  -- The tip of the tail moves away in this step, unless the snake grows.
  local rest = vim.list_slice(self.body, 1, #self.body - (eats and 0 or 1))
  if head[1] < 0 or head[2] < 0 or head[1] >= W or head[2] >= H or inside(rest, head) then self.alive = false; return end
  table.insert(rest, 1, head)
  self.body = rest
  if eats then self.eaten = self.eaten + 1; self:feed() end
end

function Snake:feed()
  local free = {}
  for y = 0, H - 1 do for x = 0, W - 1 do
    if not inside(self.body, { x, y }) then free[#free + 1] = { x, y } end
  end end
  self.food = #free > 0 and free[math.random(#free)] or nil
  if not self.food then self.alive = false end
end

--- Each cell is two columns wide, so it looks almost square.
function Snake:draw()
  local edge, out = '+' .. ('--'):rep(W) .. '+', {}
  out[1] = edge
  for y = 0, H - 1 do
    local row = '|'
    for x = 0, W - 1 do row = row .. (same(self.food, { x, y }) and '()' or inside(self.body, { x, y }) and '[]' or '  ') end
    out[#out + 1] = row .. '|'
  end
  out[#out + 1] = edge
  return out
end

--- Line and column of a cell in the drawing, starting from zero.
function M.place(cell) return cell[2] + 1, 1 + 2 * cell[1] end

return M
