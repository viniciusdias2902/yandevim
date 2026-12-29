--- Compares your solution with the reference, command by command. Came from the Vim course.
local M = {}

local ESC = { ['<Esc>'] = true, ['<C-[>'] = true, ['<C-c>'] = true }
local END = vim.tbl_extend('force', { ['<CR>'] = true }, ESC)
local function has(set, k) return k ~= nil and #k == 1 and set:find(k, 1, true) ~= nil end

--- "4jciwa<Esc>" → { '4', 'j', 'c', 'i', 'w', 'a', '<Esc>' }
function M.tokens(keys)
  return vim.tbl_filter(function(k) return k ~= '' end, vim.fn.split(keys, [[\(<C-.>\|<\a[a-zA-Z0-9-]*>\|.\)\zs]]))
end

--- The keys as the course writes them. Neovim reports <C-A>, <lt> and other names.
local names = { [' '] = '<Space>', ['<lt>'] = '<', ['<Bar>'] = '|', ['<Bslash>'] = '\\', ['<C-^>'] = '<C-6>', ['<NL>'] = '<C-j>' }
function M.plain(k)
  k = k:gsub('^<C%-(%u)>$', function(c) return '<C-' .. c:lower() .. '>' end)
  return names[k] or k
end

function M.commands(t)
  local out, i, visual, recording = {}, 1, nil, false
  local function take() i = i + 1; return t[i - 1] end
  local function until_(stop) while i <= #t and not stop[t[i]] do i = i + 1 end; i = i + 1 end
  local function count() if (t[i] or ''):match('^[1-9]$') then while (t[i] or ''):match('^%d$') do i = i + 1 end end end
  local function motion(k)
    if has("fFtT`'gz[]", k) then take() elseif has('/?', k) then until_(END) end
  end
  --- After an operator: the operator again (dd), an object (iw) or a motion. False if it was cancelled.
  local function object(op)
    if t[i] == op then take(); return true end
    count()
    local k = take()
    if not k or ESC[k] then return false end
    if has('ia', k) then take() else motion(k) end
    return true
  end
  while i <= #t do
    local from = i
    while t[i] == '"' and i + 2 <= #t do i = i + 2 end
    count()
    local k = take()
    if k == '<Space>' then
      local menu = take()
      if menu == '<Space>' or menu == '/' then until_(END) end
    elseif k == '<C-w>' then take()
    elseif has(':/?', k) then until_(END); if k == ':' then visual = nil end
    elseif k == '<C-v>' or has('vV', k) then visual = visual ~= k and k or nil
    elseif visual then
      if ESC[k] or has('dxXDyY><=~uUJpP', k) then visual = nil
      elseif k == 'r' then take(); visual = nil
      elseif has('cCsSRIA', k) then until_(ESC); visual = nil
      elseif has('ia', k) then take()
      elseif k == 'g' then if has('cuU~J?', take()) then visual = nil end
      else motion(k) end
    elseif has('iaIAoOsSCR', k) then until_(ESC)
    elseif has('dcy><=', k) then if object(k) and k == 'c' then until_(ESC) end
    elseif k == 'g' then
      local g = take()
      if has('cuU~', g) then object(g) end
    elseif k == 'q' then if not recording then take() end; recording = not recording
    elseif has('mr@', k) then take()
    else motion(k) end
    out[#out + 1] = vim.list_slice(t, from, math.min(i - 1, #t))
  end
  return out
end

local function join(c) return table.concat(c, '\0') end
local function pieces(list, only)
  local out = {}
  for i, keys in ipairs(list) do
    local last, diff = out[#out], only(i)
    if last and last.only == diff and join(last.keys) == join(keys) then last.times = last.times + 1
    else out[#out + 1] = { keys = keys, times = 1, only = diff } end
  end
  return out
end

--- Longest common subsequence: for each item, whether it exists on the other side.
local function match(a, b)
  local L = {}
  for i = #a + 1, 1, -1 do
    L[i] = {}
    for j = #b + 1, 1, -1 do
      if i > #a or j > #b then L[i][j] = 0
      elseif a[i] == b[j] then L[i][j] = L[i + 1][j + 1] + 1
      else L[i][j] = math.max(L[i + 1][j], L[i][j + 1]) end
    end
  end
  local in_a, in_b, i, j = {}, {}, 1, 1
  while i <= #a and j <= #b do
    if a[i] == b[j] then in_a[i], in_b[j] = true, true; i, j = i + 1, j + 1
    elseif L[i + 1][j] >= L[i][j + 1] then i = i + 1 else j = j + 1 end
  end
  return in_a, in_b
end

function M.compare(mine, ref)
  mine, ref = vim.tbl_map(M.plain, mine), vim.tbl_map(M.plain, ref)
  local same = join(mine) == join(ref)
  -- In the explorer the keys mean something else: show them one by one, without pointing out differences.
  for _, t in ipairs { mine, ref } do
    for i, k in ipairs(t) do
      if k == '<Space>' and t[i + 1] == 'e' then
        local function each(l) return pieces(vim.tbl_map(function(x) return { x } end, l), function() return false end) end
        return { mine = each(mine), ref = each(ref), changes = {}, same = same }
      end
    end
  end
  local a, b = M.commands(mine), M.commands(ref)
  local in_a, in_b = match(vim.tbl_map(join, a), vim.tbl_map(join, b))
  local function size(l) local n = 0; for _, c in ipairs(l) do n = n + #c end; return n end
  local changes, i, j = {}, 1, 1
  while i <= #a or j <= #b do
    local i0, j0 = i, j
    while i <= #a and not in_a[i] do i = i + 1 end
    while j <= #b and not in_b[j] do j = j + 1 end
    if i > i0 or j > j0 then
      local x, y = vim.list_slice(a, i0, i - 1), vim.list_slice(b, j0, j - 1)
      local yes = function() return true end
      changes[#changes + 1] = { mine = pieces(x, yes), ref = pieces(y, yes), saved = size(x) - size(y) }
    else i, j = i + 1, j + 1 end
  end
  return { mine = pieces(a, function(n) return not in_a[n] end), ref = pieces(b, function(n) return not in_b[n] end), changes = changes, same = same }
end

return M
