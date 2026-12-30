--- What the terminal can draw. Inside tmux, Zellij or another Neovim there is no way to know, so the answer is no.
local M = {}

local function is(names)
  local env = vim.env
  if env.TMUX or env.ZELLIJ or env.NVIM then return false end
  local term = (env.TERM or '') .. ' ' .. (env.TERM_PROGRAM or '')
  return env.KITTY_WINDOW_ID ~= nil or vim.iter(names):any(function(name) return term:find(name) ~= nil end)
end

--- Images inside the text, with the kitty graphics protocol.
function M.images() return vim.api.nvim_ui_send ~= nil and is { 'ghostty', 'kitty' } end
--- Octants, which few fonts have, so the terminal has to draw them by itself.
function M.octants() return is { 'ghostty', 'kitty', '^foot' } end

return M
