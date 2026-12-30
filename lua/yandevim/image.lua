--- Her drawing as a real image, for Ghostty and kitty. It still lives in the text: the buffer has a special character in each cell,
--- and the terminal paints there the piece of the image that the character asks for. So it moves, scrolls and closes with the window.
--- https://sw.kovidgoyal.net/kitty/graphics-protocol/#unicode-placeholders
local film, picture = require('yandevim.film'), require('yandevim.picture')
local ffi, bit = require('ffi'), require('bit')
local band, bor, bxor, lshift, rshift = bit.band, bit.bor, bit.bxor, bit.lshift, bit.rshift
local M = {}

-- The marks that number the rows and the columns, in the order of the protocol.
local MARKS = {}
for hex in ([[
0305 030D 030E 0310 0312 033D 033E 033F 0346 034A 034B 034C 0350 0351 0352 0357 035B 0363 0364 0365 0366 0367 0368 0369 036A 036B 036C 036D 036E 036F 0483 0484 0485
0486 0487 0592 0593 0594 0595 0597 0598 0599 059C 059D 059E 059F 05A0 05A1 05A8 05A9 05AB 05AC 05AF 05C4 0610 0611 0612 0613 0614 0615 0616 0617 0657 0658 0659 065A
065B 065D 065E 06D6 06D7 06D8 06D9 06DA 06DB 06DC 06DF 06E0 06E1 06E2 06E4 06E7 06E8 06EB 06EC 0730 0732 0733 0735 0736 073A 073D 073F 0740 0741 0743 0745 0747 0749
074A 07EB 07EC 07ED 07EE 07EF 07F0 07F1 07F3 0816 0817 0818 0819 081B 081C 081D 081E 081F 0820 0821 0822 0823 0825 0826 0827 0829 082A 082B 082C 082D 0951 0953 0954
0F82 0F83 0F86 0F87 135D 135E 135F 17DD 193A 1A17 1A75 1A76 1A77 1A78 1A79 1A7A 1A7B 1A7C 1B6B 1B6D 1B6E 1B6F 1B70 1B71 1B72 1B73 1CD0 1CD1 1CD2 1CDA 1CDB 1CE0 1DC0
1DC1 1DC3 1DC4 1DC5 1DC6 1DC7 1DC8 1DC9 1DCB 1DCC 1DD1 1DD2 1DD3 1DD4 1DD5 1DD6 1DD7 1DD8 1DD9 1DDA 1DDB 1DDC 1DDD 1DDE 1DDF 1DE0 1DE1 1DE2 1DE3 1DE4 1DE5 1DE6 1DFE
20D0 20D1 20D4 20D5 20D6 20D7 20DB 20DC 20E1 20E7 20E9 20F0 2CEF 2CF0 2CF1 2DE0 2DE1 2DE2 2DE3 2DE4 2DE5 2DE6 2DE7 2DE8 2DE9 2DEA 2DEB 2DEC 2DED 2DEE 2DEF 2DF0 2DF1
2DF2 2DF3 2DF4 2DF5 2DF6 2DF7 2DF8 2DF9 2DFA 2DFB 2DFC 2DFD 2DFE 2DFF A66F A67C A67D A6F0 A6F1 A8E0 A8E1 A8E2 A8E3 A8E4 A8E5 A8E6 A8E7 A8E8 A8E9 A8EA A8EB A8EC A8ED
A8EE A8EF A8F0 A8F1 AAB0 AAB2 AAB3 AAB7 AAB8 AABE AABF AAC1 FE20 FE21 FE22 FE23 FE24 FE25 FE26 10A0F 10A38 1D185 1D186 1D187 1D188 1D189 1D1AA 1D1AB 1D1AC 1D1AD 1D242 1D243 1D244
]]):gmatch('%x+') do MARKS[#MARKS + 1] = vim.fn.nr2char(tonumber(hex, 16), true) end
local PLACE = vim.fn.nr2char(0x10EEEE, true)

--- Whether the terminal can do it. The option `drawing` of lua/config/yande.lua decides if it is fixed.
function M.works()
  local choice = require('config.yande').drawing
  if choice == 'text' or not vim.api.nvim_ui_send then return false end
  if choice == 'image' then return true end
  local env = vim.env
  if env.TMUX or env.ZELLIJ or env.NVIM then return false end
  local term = (env.TERM or '') .. ' ' .. (env.TERM_PROGRAM or '')
  return env.KITTY_WINDOW_ID ~= nil or term:find('ghostty') ~= nil or term:find('kitty') ~= nil
end

-- ── PNG ─────────────────────────────────────────────────────────────────────

local CRC = ffi.new('int32_t[256]')
for i = 0, 255 do
  local c = i
  for _ = 1, 8 do c = band(c, 1) == 1 and bxor(rshift(c, 1), 0xEDB88320) or rshift(c, 1) end
  CRC[i] = c
end
local function big(n) return string.char(band(rshift(n, 24), 255), band(rshift(n, 16), 255), band(rshift(n, 8), 255), band(n, 255)) end
local function chunk(kind, data)
  local text = kind .. data
  local p, c = ffi.cast('const uint8_t *', text), -1
  for i = 0, #text - 1 do c = bxor(CRC[band(bxor(c, p[i]), 255)], rshift(c, 8)) end
  return big(#data) .. text .. big(bxor(c, -1))
end

local function reversed(code, n)
  local r = 0
  for _ = 1, n do r = bor(lshift(r, 1), band(code, 1)); code = rshift(code, 1) end
  return r
end
-- The fixed codes of deflate. The colors go up to 63, so each one takes 8 bits.
local LITERAL, LENGTH, LENGTH_BITS = ffi.new('int32_t[64]'), ffi.new('int32_t[259]'), ffi.new('int32_t[259]')
for i = 0, 63 do LITERAL[i] = reversed(0x30 + i, 8) end
do
  local base, symbol = 3, 257
  for extra = 0, 5 do
    for _ = 1, extra == 0 and 8 or 4 do
      for k = 0, lshift(1, extra) - 1 do
        if base + k < 258 then
          local n = symbol < 280 and 7 or 8
          LENGTH[base + k] = bor(reversed(symbol < 280 and symbol - 256 or symbol - 280 + 0xC0, n), lshift(k, n))
          LENGTH_BITS[base + k] = n + extra
        end
      end
      base, symbol = base + lshift(1, extra), symbol + 1
    end
  end
  LENGTH[258], LENGTH_BITS[258] = reversed(0xC5, 8), 8
end
local function distance(d)
  if d <= 4 then return reversed(d - 1, 5), 5 end
  local extra = math.floor(math.log(d - 1) / math.log(2)) - 1
  local half = math.floor((d - 1) / 2 ^ extra) - 2
  local first = (2 + half) * 2 ^ extra + 1
  return bor(reversed(2 * (extra + 1) + half, 5), lshift(d - first, 5)), 5 + extra
end

local raw, packed, room = nil, nil, 0
--- Only two kinds of repetition are looked for, the same color and the line above. A flat drawing needs no more.
local function deflate(points, Z)
  local W, n = Z + 1, (Z + 1) * Z
  if room < n then raw, packed, room = ffi.new('uint8_t[?]', n), ffi.new('uint8_t[?]', n * 2 + 64), n end
  local a, b = 1, 0
  for y = 0, Z - 1 do
    raw[y * W] = 0
    ffi.copy(raw + y * W + 1, points + y * Z, Z)
    for i = y * W, y * W + Z do a = a + raw[i]; b = b + a end
    a, b = a % 65521, b % 65521
  end
  local above, above_bits = distance(W)
  local hold, have, at = 3, 3, 2 -- the last block, with fixed codes
  packed[0], packed[1] = 0x78, 0x01
  local i = 0
  while i < n do
    local most = math.min(258, n - i)
    local up, same = 0, 0
    if i >= W then while up < most and raw[i + up] == raw[i + up - W] do up = up + 1 end end
    if i > 0 and up < most then while same < most and raw[i + same] == raw[i - 1] do same = same + 1 end end
    local long = math.max(up, same)
    if long < 3 then
      hold, have, i = bor(hold, lshift(LITERAL[raw[i]], have)), have + 8, i + 1
    else
      hold, have = bor(hold, lshift(LENGTH[long], have)), have + LENGTH_BITS[long]
      while have >= 8 do packed[at] = band(hold, 255); at, hold, have = at + 1, rshift(hold, 8), have - 8 end
      if up >= same then hold, have = bor(hold, lshift(above, have)), have + above_bits else have = have + 5 end
      i = i + long
    end
    while have >= 8 do packed[at] = band(hold, 255); at, hold, have = at + 1, rshift(hold, 8), have - 8 end
  end
  have = have + 7 -- the end of the block is seven zeros
  while have > 0 do packed[at] = band(hold, 255); at, hold, have = at + 1, rshift(hold, 8), have - 8 end
  return ffi.string(packed, at) .. big(b * 65536 + a)
end

local tables = {}
--- A picture as PNG. `alpha` goes from 0 to 255.
function M.png(points, Z, girl, alpha)
  if not tables[girl] then
    local t = { '\0\0\0' }
    for _, c in ipairs(picture.palette(girl)) do t[#t + 1] = string.char(tonumber(c:sub(2, 3), 16), tonumber(c:sub(4, 5), 16), tonumber(c:sub(6, 7), 16)) end
    tables[girl] = chunk('PLTE', table.concat(t))
  end
  return '\137PNG\r\n\26\n' .. chunk('IHDR', big(Z) .. big(Z) .. '\8\3\0\0\0') .. tables[girl]
    .. chunk('tRNS', '\0' .. string.char(alpha):rep(63)) .. chunk('IDAT', deflate(points, Z)) .. chunk('IEND', '')
end

-- ── Terminal ────────────────────────────────────────────────────────────────

local FIRST = 0x59A000 -- far from the numbers snacks.nvim uses for the images of the notes
local slots, count, clock = {}, 0, 0

local function send(slot, C, R, png)
  local data, out = vim.base64.encode(png), {}
  for i = 1, #data, 4096 do
    local more = i + 4096 <= #data and 1 or 0
    local head = i == 1 and ('a=T,U=1,q=2,f=100,i=%d,p=1,c=%d,r=%d,m=%d'):format(slot.id, C, R, more) or ('q=2,m=%d'):format(more)
    out[#out + 1] = '\27_G' .. head .. ';' .. data:sub(i, i + 4095) .. '\27\\'
  end
  vim.api.nvim_ui_send(table.concat(out))
end

--- Forgets what the terminal has, because it was cleared or because the theme changed.
function M.reset() for _, s in pairs(slots) do s.shown, s.ready = nil, nil end end

--- Frees the images that nobody has drawn for a while. With `all`, every one.
function M.clean(all)
  clock = clock + 1
  for key, s in pairs(slots) do
    if s.shown and (all or clock - s.used > 24) then
      vim.api.nvim_ui_send(('\27_Ga=d,d=I,q=2,i=%d\27\\'):format(s.id))
      slots[key] = nil
    end
  end
end

--- Sends a picture and gives back the lines to write: { { text, style, cells = the text cell by cell, empty = nothing is painted there }... }.
--- o = { talking, area = { x, y, width, height } from 0 to 1, alpha from 0 to 1, see_through = leave the empty cells as spaces }.
function M.cells(girl, scene, f, columns, rows, o)
  local s = film.seek(film.open(girl .. '-' .. scene), f)
  local points, area, Z = film.points(s, o.talking), o.area or { 0, 0, 1, 1 }, s.size
  -- The image covers the whole picture, even when only a part of it shows
  local C, R = math.min(#MARKS, math.floor(columns / area[3] + 0.5)), math.min(#MARKS, math.floor(rows / area[4] + 0.5))
  local x0, y0 = math.floor(area[1] * C + 0.5), math.floor(area[2] * R + 0.5)
  local key = C .. 'x' .. R
  local slot = slots[key]
  if not slot then
    count = count % 200 + 1
    slot = { id = FIRST + count }
    slot.group = 'YandeImage' .. count
    slots[key] = slot
  end
  if not slot.ready then
    vim.api.nvim_set_hl(0, slot.group, { fg = slot.id, blend = 0 })
    slot.ready = true
  end
  local alpha = math.floor(255 * (o.alpha or 1) + 0.5)
  local shown = table.concat({ girl, scene, f, tostring(o.talking and s.w > 0), alpha }, ' ')
  slot.used = clock
  if slot.shown ~= shown then
    slot.shown = shown
    send(slot, C, R, M.png(points, Z, girl, alpha))
  end
  local lines = {}
  for y = 0, rows - 1 do
    local line, piece = {}, nil
    for x = 0, columns - 1 do
      local empty = true
      -- A cell is empty if none of the points in it is painted
      local px0, px1 = math.floor((x0 + x) * Z / C), math.min(Z - 1, math.ceil((x0 + x + 1) * Z / C) - 1)
      for v = math.floor((y0 + y) * Z / R), math.min(Z - 1, math.ceil((y0 + y + 1) * Z / R) - 1) do
        for u = px0, px1 do if points[v * Z + u] > 0 then empty = false break end end
        if not empty then break end
      end
      if not piece or piece.empty ~= empty then piece = { {}, slot.group, empty = empty }; line[#line + 1] = piece end
      piece[1][#piece[1] + 1] = PLACE .. (MARKS[y0 + y + 1] or '') .. (MARKS[x0 + x + 1] or '')
    end
    for i, p in ipairs(line) do
      local n = #p[1]
      line[i] = p.empty and o.see_through and { (' '):rep(n) } or { table.concat(p[1]), p[2], cells = p[1], empty = p.empty }
    end
    lines[#lines + 1] = line
  end
  return lines
end

M.MARKS = MARKS
return M
