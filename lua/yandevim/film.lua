--- The animations of data/yande/, one picture at a time. art/codec.mjs has the other side and explains the compression.
--- Only the next picture is made ahead, a little at a time, so the editor never stops to wait for her.
local ffi, bit = require('ffi'), require('bit')
local floor = math.floor
local M = { path = vim.fs.joinpath(vim.fs.dirname(vim.fs.dirname(vim.fs.dirname(vim.fs.abspath(debug.getinfo(1, 'S').source:sub(2))))), 'data', 'yande') }

function M.read(name)
  local f = assert(io.open(vim.fs.joinpath(M.path, name), 'rb'))
  local text = f:read('*a')
  f:close()
  return text
end

local function fresh(n)
  local p = ffi.new('int32_t[?]', n)
  for i = 0, n - 1 do p[i] = 2048 end
  return p
end
local function models() return { same = fresh(8), guess = fresh(4 * 512), color = fresh(64 * 64) } end

--- Answers the next yes-or-no question. The state is in the film: where it is, the range and the code.
local function ask(s, probs, i)
  local p = probs[i]
  local bound, v = floor(s.range / 4096) * p, 0
  if s.code < bound then
    s.range = bound
    probs[i] = p + bit.rshift(4096 - p, 5)
  else
    s.code, s.range, v = s.code - bound, s.range - bound, 1
    probs[i] = p - bit.rshift(p, 5)
  end
  while s.range < 0x1000000 do
    if s.pos > s.length + 8 then error('the film ends too early') end
    s.range, s.code = s.range * 256, s.code * 256 + (s.pos < s.length and s.src[s.pos] or 0)
    s.pos = s.pos + 1
  end
  return v
end

local list = ffi.new('int32_t[6]')
--- Fills the rectangle of `now`, knowing `before`. It stops at each row of blocks.
local function picture(s, m, now, before, x0, y0, w, h)
  local Z = s.size
  local x1, y1 = x0 + w, y0 + h
  local changed = ffi.new('uint8_t[257]') -- a picture has up to 2048 points in a line
  for by = 0, h - 1, 8 do
    local left = 0
    for b = 0, floor((w - 1) / 8) do
      local bx = b * 8
      local ex, ey = math.min(bx + 8, w), math.min(by + 8, h)
      local diff = ask(s, m.same, left + changed[b] * 2 + changed[b + 1] * 4)
      left, changed[b] = diff, diff
      for y = y0 + by, y0 + ey - 1 do
        local row = y * Z
        if diff == 0 then
          if now ~= before then ffi.copy(now + row + x0 + bx, before + row + x0 + bx, ex - bx) end
        else
          for x = x0 + bx, x0 + ex - 1 do
            local i = row + x
            local P = before[i]
            local W, N = x > x0 and now[i - 1] or 0, y > y0 and now[i - Z] or 0
            local NW = x > x0 and y > y0 and now[i - Z - 1] or 0
            local E = N
            if y == y0 + by or x + 1 < x0 + ex then E = y > y0 and x + 1 < x1 and now[i - Z + 1] or 0 end
            local PW, PN = x > x0 and before[i - 1] or 0, y > y0 and before[i - Z] or 0
            local PE, PS = x + 1 < x1 and before[i + 1] or 0, y + 1 < y1 and before[i + Z] or 0
            local k = (P == W and 1 or 0) + (P == N and 2 or 0) + (W == N and 4 or 0) + (W == NW and 8 or 0) + (N == NW and 16 or 0)
              + (N == E and 32 or 0) + (PW == W and 64 or 0) + (PN == N and 128 or 0) + (P == PE and P == PS and 256 or 0)
            if PW == W and PN == N then list[0], list[1], list[2], list[3], list[4], list[5] = P, W, N, PE, PS, E
            else list[0], list[1], list[2], list[3], list[4], list[5] = W, N, P, PW, PN, E end
            local v, tried = -1, 0
            for g = 0, 5 do
              local repeated = false
              for q = 0, g - 1 do if list[q] == list[g] then repeated = true end end
              if not repeated then
                if ask(s, m.guess, tried * 512 + k) == 0 then v = list[g]; break end
                tried = tried + 1
                if tried == 4 then break end
              end
            end
            if v < 0 then
              local n = 1
              for _ = 1, 6 do n = n * 2 + ask(s, m.color, W * 64 + n) end
              v = n - 64
            end
            now[i] = v
          end
        end
      end
    end
    coroutine.yield()
  end
end

local function rewind(s)
  s.pos, s.range, s.code = 13, 0xffffffff, 0
  for _ = 1, 4 do s.code = s.code * 256 + s.src[s.pos]; s.pos = s.pos + 1 end
  s.body, s.lips = models(), models()
end

local open = {} -- the last films in use, the most recent first
--- Opens a film: { n = pictures, size, x, y, w, h of the mouth, points, talking }.
function M.open(name)
  for i, s in ipairs(open) do
    if s.name == name then
      if i > 1 then table.insert(open, 1, table.remove(open, i)) end
      return s
    end
  end
  local text = M.read(name .. '.film')
  local src = ffi.cast('const uint8_t *', text)
  local function number(i) return src[i * 2] + src[i * 2 + 1] * 256 end
  local s = { name = name, text = text, src = src, length = #text, n = number(0), size = number(1), x = number(2), y = number(3), w = number(4), h = number(5) }
  assert(s.size <= 2048 and s.size % 8 == 0 and s.x + s.w <= s.size and s.y + s.h <= s.size and #text > 20, 'the film is damaged')
  local S = s.size * s.size
  for _, field in ipairs { 'points', 'back', 'talking', 'back_talking', 'nothing' } do s[field] = ffi.new('uint8_t[?]', S) end
  s.f, s.kept, s.where = -1, {}, ffi.new('uint16_t[?]', S / 64)
  rewind(s)
  table.insert(open, 1, s)
  open[4] = nil
  return s
end

-- After the first time, a picture is kept as the blocks that changed since the one before: from then on it is only copied.
local function keep(s)
  if s.kept[s.f] then return end
  local Z, now, before = s.size, s.points, s.back
  local k = { talking = s.w > 0 and ffi.new('uint8_t[?]', s.w * s.h) or nil }
  for y = 0, s.w > 0 and s.h - 1 or -1 do ffi.copy(k.talking + y * s.w, s.talking + (s.y + y) * Z + s.x, s.w) end
  if s.f == 0 then
    k.whole = ffi.new('uint8_t[?]', Z * Z)
    ffi.copy(k.whole, now, Z * Z)
  else
    local a, b, W, n = ffi.cast('const uint64_t *', now), ffi.cast('const uint64_t *', before), Z / 8, 0
    for y = 0, Z - 1, 8 do
      for x = 0, W - 1 do
        for i = y * W + x, (y + 7) * W + x, W do
          if a[i] ~= b[i] then s.where[n] = y * W + x; n = n + 1; break end
        end
      end
    end
    k.n, k.where, k.blocks = n, ffi.new('uint16_t[?]', n), ffi.new('uint64_t[?]', n * 8)
    ffi.copy(k.where, s.where, n * 2)
    for q = 0, n - 1 do for i = 0, 7 do k.blocks[q * 8 + i] = a[k.where[q] + i * W] end end
  end
  s.kept[s.f] = k
end
local function copy(s, k)
  local Z, W = s.size, s.size / 8
  if k.whole then ffi.copy(s.back, k.whole, Z * Z)
  else
    ffi.copy(s.back, s.points, Z * Z)
    local to = ffi.cast('uint64_t *', s.back)
    for q = 0, k.n - 1 do for i = 0, 7 do to[k.where[q] + i * W] = k.blocks[q * 8 + i] end end
  end
  for y = 0, s.w > 0 and s.h - 1 or -1 do ffi.copy(s.back_talking + (s.y + y) * Z + s.x, k.talking + y * s.w, s.w) end
end

-- The next picture is made in a coroutine that stops at each row of blocks, so the work can be spread between two pictures.
local function start(s, f)
  s.job_f = f
  s.job = coroutine.create(function()
    if s.kept[f] then return copy(s, s.kept[f]) end
    picture(s, s.body, s.back, f == 0 and s.nothing or s.points, 0, 0, s.size, s.size)
    if s.w > 0 then picture(s, s.lips, s.back_talking, s.back, s.x, s.y, s.w, s.h) end
  end)
end
local function advance(s, rows)
  while rows > 0 and coroutine.status(s.job) ~= 'dead' do
    local ok, problem = coroutine.resume(s.job)
    if not ok then s.problem = problem end
    rows = rows - 1
  end
  return coroutine.status(s.job) == 'dead'
end

-- The picture that was being made becomes the current one.
local function turn(s)
  s.job = nil
  if s.problem then error(s.problem) end
  s.points, s.back = s.back, s.points
  s.talking, s.back_talking = s.back_talking, s.talking
  s.f, s.mixed = s.job_f, nil
  keep(s)
end
--- The one that has to be made on the way to picture f.
local function next_to(s, f) return s.f >= 0 and s.f < f and s.f + 1 or 0 end

--- Works a little on the picture that comes after the current one or, with `first`, on the first one. True when it is ready.
function M.ahead(name, first, rows)
  local s = M.open(name)
  local f = first and 0 or (s.f + 1) % s.n
  if s.f == f then return true end
  if not s.job then start(s, next_to(s, f)) end
  if not advance(s, rows) then return false end
  if s.job_f == f then return true end
  -- One left halfway is finished first, because the ones after it depend on it
  turn(s)
  return false
end

--- Goes to a picture. `points` is the picture, and `talking` the same one with the mouth open.
function M.seek(s, f)
  assert(f >= 0 and f < s.n, 'there is no such picture')
  while s.f ~= f do
    if not s.job then start(s, next_to(s, f)) end
    advance(s, math.huge)
    turn(s)
  end
  return s
end

--- The points of the picture, with the mouth open or not.
function M.points(s, talking)
  if not talking or s.w == 0 then return s.points end
  if not s.mixed then
    -- Only the mouth was decoded: the rest is the same
    local whole = s.whole or ffi.new('uint8_t[?]', s.size * s.size)
    ffi.copy(whole, s.points, s.size * s.size)
    for y = s.y, s.y + s.h - 1 do ffi.copy(whole + y * s.size + s.x, s.talking + y * s.size + s.x, s.w) end
    s.whole, s.mixed = whole, true
  end
  return s.whole
end

return M
