--- The animations of data/yande/, from the compressed file to characters. art/draw.mjs makes them and explains the format.
local ffi = require('ffi')
local bit = require('bit')
local band, bor, bxor, lshift, rshift = bit.band, bit.bor, bit.bxor, bit.lshift, bit.rshift
local M = { path = vim.fs.joinpath(vim.fs.dirname(vim.fs.dirname(vim.fs.dirname(vim.fs.abspath(debug.getinfo(1, 'S').source:sub(2))))), 'data', 'yande') }

-- ── zlib ────────────────────────────────────────────────────────────────────
-- Neovim has no way to decompress a file, and a library of the system may not be there.

local BASE_LENGTH = { 3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83, 99, 115, 131, 163, 195, 227, 258 }
local EXTRA_LENGTH = { 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0 }
local BASE_DISTANCE = { 1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193, 257, 385, 513, 769, 1025, 1537, 2049, 3073, 4097, 6145, 8193, 12289, 16385, 24577 }
local EXTRA_DISTANCE = { 0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12, 13, 13 }
local ORDER = { 16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15 }

--- A table with every 15-bit window: symbol * 16 + how many bits it takes.
local function huffman(lengths, n)
  local count, next_code, out = {}, {}, ffi.new('uint16_t[32768]')
  for l = 0, 15 do count[l] = 0 end
  for i = 0, n - 1 do count[lengths[i]] = count[lengths[i]] + 1 end
  count[0] = 0
  local code = 0
  for l = 1, 15 do code = (code + count[l - 1]) * 2; next_code[l] = code end
  for i = 0, n - 1 do
    local l = lengths[i]
    if l > 0 then
      local c, r = next_code[l], 0
      next_code[l] = c + 1
      for _ = 1, l do r = bor(lshift(r, 1), band(c, 1)); c = rshift(c, 1) end
      for k = r, 32767, lshift(1, l) do out[k] = i * 16 + l end
    end
  end
  return out
end

--- Decompresses a zlib string. `size` is the most it can give. Returns the bytes and how many they are.
function M.inflate(text, size)
  local src, n, out = ffi.cast('const uint8_t *', text), #text, ffi.new('uint8_t[?]', size)
  local pos, hold, have, at = 2, 0, 0, 0
  local function bits(k)
    while have < k do
      if pos >= n then error('the file ends too early') end
      hold = bor(hold, lshift(src[pos], have)); pos, have = pos + 1, have + 8
    end
    local v = band(hold, lshift(1, k) - 1)
    hold, have = rshift(hold, k), have - k
    return v
  end
  local function symbol(codes)
    while have < 15 do
      hold = bor(hold, lshift(pos < n and src[pos] or 0, have)); pos, have = pos + 1, have + 8
    end
    local v = codes[band(hold, 32767)]
    local l = band(v, 15)
    if l == 0 or pos > n + 4 then error('the file is damaged') end
    hold, have = rshift(hold, l), have - l
    return rshift(v, 4)
  end
  local last
  repeat
    last = bits(1)
    local kind = bits(2)
    if kind == 0 then
      bits(have % 8)
      local length = bits(16); bits(16)
      if at + length > size then error('the file is too big') end
      for _ = 1, length do out[at] = bits(8); at = at + 1 end
    elseif kind == 3 then error('the file is damaged')
    else
      local literals, distances
      if kind == 1 then
        local l = ffi.new('uint8_t[288]')
        for i = 0, 287 do l[i] = i < 144 and 8 or i < 256 and 9 or i < 280 and 7 or 8 end
        literals = huffman(l, 288)
        for i = 0, 29 do l[i] = 5 end
        distances = huffman(l, 30)
      else
        local a, b, c = bits(5) + 257, bits(5) + 1, bits(4) + 4
        local l = ffi.new('uint8_t[320]')
        for i = 1, c do l[ORDER[i]] = bits(3) end
        local codes, i = huffman(l, 19), 0
        ffi.fill(l, 320)
        while i < a + b do
          local s = symbol(codes)
          if s < 16 then l[i] = s; i = i + 1
          else
            local value = s == 16 and l[i - 1] or 0
            for _ = 1, s == 16 and 3 + bits(2) or s == 17 and 3 + bits(3) or 11 + bits(7) do l[i] = value; i = i + 1 end
          end
        end
        literals, distances = huffman(l, a), huffman(l + a, b)
      end
      while true do
        local s = symbol(literals)
        if s < 256 then
          if at >= size then error('the file is too big') end
          out[at] = s; at = at + 1
        elseif s == 256 then break
        else
          local length = BASE_LENGTH[s - 256] + bits(EXTRA_LENGTH[s - 256])
          local d = symbol(distances)
          local back = BASE_DISTANCE[d + 1] + bits(EXTRA_DISTANCE[d + 1])
          if back > at or at + length > size then error('the file is damaged') end
          for _ = 1, length do out[at] = out[at - back]; at = at + 1 end
        end
      end
    end
  until last == 1
  return out, at
end

-- ── Scenes ──────────────────────────────────────────────────────────────────

local function read(name)
  local f = assert(io.open(vim.fs.joinpath(M.path, name), 'rb'))
  local text = f:read('*a')
  f:close()
  return text
end

local palettes
--- The colors of a girl: { '#rrggbb'... }.
function M.palette(girl)
  palettes = palettes or vim.json.decode(read('palettes.json'))
  return palettes[girl]
end

local recent = {} -- the last scenes, because each one takes a few MB
--- A loop: { n = pictures, size = points on each side, points, mouth, x, y, w, h }.
function M.scene(name)
  for i, s in ipairs(recent) do
    if s.name == name then
      if i > 1 then table.insert(recent, 1, table.remove(recent, i)) end
      return s
    end
  end
  local d = M.inflate(read(name .. '.z'), 6 + 2 * 128 * 160 * 160)
  local s = { name = name, n = d[0], size = d[1], x = d[2], y = d[3], w = d[4], h = d[5], data = d, points = d + 6 }
  local S = s.size * s.size
  s.mouth = s.points + s.n * S
  for i = S, s.n * S - 1 do s.points[i] = bxor(s.points[i], s.points[i - S]) end
  table.insert(recent, 1, s)
  recent[5] = nil
  return s
end

-- ── Characters ──────────────────────────────────────────────────────────────

local function utf8(c) return vim.fn.nr2char(c, true) end
local QUADRANTS = { [0] = ' ', '▘', '▝', '▀', '▖', '▌', '▞', '▛', '▗', '▚', '▐', '▜', '▄', '▙', '▟', '█' }
-- Octants have 2x4 points in each cell. Unicode 16 numbers them in binary order and skips the shapes that already existed.
local OCTANTS = { [0] = ' ', [255] = '█', [1] = 0x1CEA8, [2] = 0x1CEAB, [64] = 0x1CEA3, [128] = 0x1CEA0, [3] = 0x1FB82, [63] = 0x1FB85, [192] = 0x2582, [252] = 0x2586, [20] = 0x1FBE6, [40] = 0x1FBE7,
  [5] = '▘', [10] = '▝', [80] = '▖', [160] = '▗', [15] = '▀', [240] = '▄', [85] = '▌', [170] = '▐', [165] = '▚', [90] = '▞', [95] = '▛', [175] = '▜', [245] = '▙', [250] = '▟' }
do
  local next_one = 0x1CD00
  for i = 0, 255 do
    local v = OCTANTS[i]
    if not v then v = next_one; next_one = next_one + 1 end
    OCTANTS[i] = type(v) == 'number' and utf8(v) or v
  end
  assert(next_one == 0x1CDE6)
end
M.OCTANTS, M.QUADRANTS = OCTANTS, QUADRANTS

local tables = {}
--- The RGB of each color of a girl, and the closest of them to any color.
local function colors_of(girl)
  if tables[girl] then return tables[girl] end
  local list = M.palette(girl)
  local t = { r = ffi.new('int32_t[64]'), g = ffi.new('int32_t[64]'), b = ffi.new('int32_t[64]'), near = ffi.new('uint8_t[32768]') }
  for i, c in ipairs(list) do t.r[i], t.g[i], t.b[i] = tonumber(c:sub(2, 3), 16), tonumber(c:sub(4, 5), 16), tonumber(c:sub(6, 7), 16) end
  tables[girl] = t
  return t
end
local function nearest(t, n, r, g, b)
  local k = bor(lshift(rshift(r, 3), 10), lshift(rshift(g, 3), 5), rshift(b, 3))
  local v = t.near[k]
  if v > 0 then return v end
  local best = 1e9
  for i = 1, n do
    local x, y, z = t.r[i] - r, t.g[i] - g, t.b[i] - b
    local d = x * x * 0.3 + y * y * 0.59 + z * z * 0.11
    if d < best then best, v = d, i end
  end
  t.near[k] = v
  return v
end

local MAX = 400 * 400
local P = { r = ffi.new('int32_t[?]', MAX), g = ffi.new('int32_t[?]', MAX), b = ffi.new('int32_t[?]', MAX), on = ffi.new('uint8_t[?]', MAX) }

--- Averages the area of the picture that each point covers.
local function sample(s, f, talking, t, W, H, area, drop)
  local Z, points, S = s.size, s.points, s.size * s.size
  local base, mouth = f * S, s.mouth + f * s.w * s.h
  local mx, my, mw, mh = s.x, s.y, s.w, s.h
  local tr, tg, tb, pr, pg, pb, on = t.r, t.g, t.b, P.r, P.g, P.b, P.on
  local ax, ay, aw, ah = area[1] * Z, (area[2] - drop) * Z, area[3] * Z / W, area[4] * Z / H
  for y = 0, H - 1 do
    local y0 = math.floor(ay + y * ah + 0.5)
    local y1 = math.max(y0 + 1, math.floor(ay + (y + 1) * ah + 0.5))
    for x = 0, W - 1 do
      local x0 = math.floor(ax + x * aw + 0.5)
      local x1 = math.max(x0 + 1, math.floor(ax + (x + 1) * aw + 0.5))
      local r, g, b, n = 0, 0, 0, 0
      for v = y0, y1 - 1 do
        if v >= 0 and v < Z then
          for u = x0, x1 - 1 do
            if u >= 0 and u < Z then
              local c = points[base + v * Z + u]
              if talking and u >= mx and u < mx + mw and v >= my and v < my + mh then c = bxor(c, mouth[(v - my) * mw + u - mx]) end
              if c > 0 then r, g, b, n = r + tr[c], g + tg[c], b + tb[c], n + 1 end
            end
          end
        end
      end
      local i = y * W + x
      if n * 2 >= (y1 - y0) * (x1 - x0) and n > 0 then on[i], pr[i], pg[i], pb[i] = 1, r / n, g / n, b / n else on[i] = 0 end
    end
  end
end

local at = ffi.new('int32_t[8]')
local function far(i, j)
  local x, y, z = P.r[i] - P.r[j], P.g[i] - P.g[j], P.b[i] - P.b[j]
  return x * x * 0.3 + y * y * 0.59 + z * z * 0.11
end
--- The average color of the points of a cell that are in the mask.
local function average(mask, n)
  local r, g, b, k = 0, 0, 0, 0
  for i = 0, n - 1 do
    if band(mask, lshift(1, i)) ~= 0 then r, g, b, k = r + P.r[at[i]], g + P.g[at[i]], b + P.b[at[i]], k + 1 end
  end
  return r / k, g / k, b / k
end

--- One picture as characters: a list of lines, each one with { text, color, color behind }. The colors are numbers of the palette
--- and nil is transparent. o = { talking, area = { x, y, width, height } from 0 to 1, drop = how far down, octants }.
function M.cells(girl, scene, f, columns, rows, o)
  local s, t, count = M.scene(girl .. '-' .. scene), colors_of(girl), #M.palette(girl)
  local tall = o.octants and 4 or 2
  local W, H, n, glyphs = columns * 2, rows * tall, tall * 2, o.octants and OCTANTS or QUADRANTS
  local full = lshift(1, n) - 1
  sample(s, f % s.n, o.talking, t, W, H, o.area or { 0, 0, 1, 1 }, o.drop or 0)
  local out = {}
  for Y = 0, rows - 1 do
    local line, text, last_a, last_b = {}, {}, nil, nil
    for X = 0, columns - 1 do
      local shown = 0
      for i = 0, n - 1 do
        at[i] = (Y * tall + rshift(i, 1)) * W + X * 2 + band(i, 1)
        if P.on[at[i]] == 1 then shown = bor(shown, lshift(1, i)) end
      end
      local a, b, char = 0, 0, ' '
      if shown == full then
        -- The two colors furthest apart split the cell
        local top, p, q = -1, 0, 0
        for i = 1, n - 1 do for j = 0, i - 1 do
          local d = far(at[i], at[j])
          if d > top then top, p, q = d, i, j end
        end end
        local mask = 0
        if top > 160 then for i = 0, n - 1 do if far(at[i], at[p]) < far(at[i], at[q]) then mask = bor(mask, lshift(1, i)) end end end
        b = nearest(t, count, average(bxor(full, mask), n))
        if mask > 0 then
          a = nearest(t, count, average(mask, n))
          if a == b then a = 0
          else
            -- Always the same way around, so there are half as many pairs
            if a > b then a, b, mask = b, a, bxor(full, mask) end
            char = glyphs[mask]
          end
        end
      elseif shown > 0 then
        a, char = nearest(t, count, average(shown, n)), glyphs[shown]
      end
      if a ~= last_a or b ~= last_b then
        if last_a then line[#line + 1] = { table.concat(text), last_a > 0 and last_a or nil, last_b > 0 and last_b or nil } end
        text, last_a, last_b = {}, a, b
      end
      text[#text + 1] = char
    end
    line[#line + 1] = { table.concat(text), last_a > 0 and last_a or nil, last_b > 0 and last_b or nil }
    out[#out + 1] = line
  end
  return out
end

return M
