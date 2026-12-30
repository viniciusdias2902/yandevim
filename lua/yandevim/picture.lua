--- A picture of her as characters and colors, for terminals without images. image.lua does the real image.
local ffi = require('ffi')
local bit = require('bit')
local band, bor, bxor, lshift, rshift = bit.band, bit.bor, bit.bxor, bit.lshift, bit.rshift
local film = require('yandevim.film')
local M = {}

local palettes
--- The colors of a girl: { '#rrggbb'... }.
function M.palette(girl)
  palettes = palettes or vim.json.decode(film.read('palettes.json'))
  return palettes[girl]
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
local function sample(points, Z, t, W, H, area)
  local tr, tg, tb, pr, pg, pb, on = t.r, t.g, t.b, P.r, P.g, P.b, P.on
  local ax, ay, aw, ah = area[1] * Z, area[2] * Z, area[3] * Z / W, area[4] * Z / H
  for y = 0, H - 1 do
    local y0 = math.floor(ay + y * ah + 0.5)
    local y1 = math.max(y0 + 1, math.floor(ay + (y + 1) * ah + 0.5))
    for x = 0, W - 1 do
      local x0 = math.floor(ax + x * aw + 0.5)
      local x1 = math.max(x0 + 1, math.floor(ax + (x + 1) * aw + 0.5))
      local r, g, b, n, seen = 0, 0, 0, 0, 0
      for v = y0, y1 - 1, y1 - y0 > 2 and 2 or 1 do -- every other line is enough for an average
        seen = seen + x1 - x0
        if v >= 0 and v < Z then
          for u = x0, x1 - 1 do
            if u >= 0 and u < Z then
              local c = points[v * Z + u]
              if c > 0 then r, g, b, n = r + tr[c], g + tg[c], b + tb[c], n + 1 end
            end
          end
        end
      end
      local i = y * W + x
      if n * 2 >= seen and n > 0 then on[i], pr[i], pg[i], pb[i] = 1, r / n, g / n, b / n else on[i] = 0 end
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
--- and nil is transparent. o = { talking, area = { x, y, width, height } from 0 to 1, octants }.
function M.cells(girl, scene, f, columns, rows, o)
  local s, t, count = film.seek(film.open(girl .. '-' .. scene), f), colors_of(girl), #M.palette(girl)
  local tall = o.octants and 4 or 2
  local W, H, n, glyphs = columns * 2, rows * tall, tall * 2, o.octants and OCTANTS or QUADRANTS
  local full = lshift(1, n) - 1
  sample(film.points(s, o.talking), s.size, t, W, H, o.area or { 0, 0, 1, 1 })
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
