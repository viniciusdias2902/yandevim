--- What the files of the practice share: the tab, its windows and what is being played.
local api = vim.api
local S = {
  tab = nil, -- while it is open
  win = {}, -- by name: main (the list or the exercise), panel, lesson and her
  buf = {}, -- by name: menu, panel, her, lesson and cheat
  mode = nil, -- how the windows are arranged: 'list', 'training' or 'lesson'
  arranging = false, -- windows are being opened and closed on purpose
  course = false, -- in the course she is the teacher
  game = nil, -- what is being played: see stage.lua
  streak = 0, -- right answers in a row
  mistakes = 0, -- in the course, mistakes in a row
  actions = {}, -- what Enter does in each line of the list
  menu_line = nil, -- where the cursor was in the list of the practice
}

--- Is this window open?
function S.has(name) return S.win[name] ~= nil and api.nvim_win_is_valid(S.win[name]) end
function S.main() return S.win.main end
function S.visible() return S.has('main') and S.tab == api.nvim_get_current_tabpage() end
function S.round() return S.game and S.game.round end
--- The project of the exercise, in the ones with files.
function S.project() return S.game and S.game.round and S.game.round.project end

return S
