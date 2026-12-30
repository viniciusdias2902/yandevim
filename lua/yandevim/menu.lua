--- The menu of the homepage: { key, name, action }. The names are translated when they are drawn.
local choose, practice, talk = require('yandevim.choose'), require('yandevim.practice'), require('yandevim.talk')
local ui = require('yandevim.lang').ui

local function open_folder()
  local here = vim.fn.fnamemodify(vim.fn.getcwd(), ':~'):gsub('/?$', '/')
  vim.ui.input({ prompt = ui('Open folder (Tab completes)'), default = here, completion = 'dir' }, function(path)
    if not path or path == '' then return end
    path = vim.fs.normalize(path)
    if vim.fn.isdirectory(path) == 0 then return vim.notify(ui('This folder does not exist: ') .. path, vim.log.levels.WARN) end
    vim.fn.chdir(path)
    Snacks.explorer({ cwd = path })
  end)
end

return {
  { 'a', 'open file', function() Snacks.picker.files() end },
  { 'o', 'open folder', open_folder },
  { 'r', 'recent files', function() Snacks.picker.recent() end },
  { 'p', 'projects', function() Snacks.picker.projects() end },
  { 'b', 'search text', function() Snacks.picker.grep() end },
  { 'n', 'new file', function() vim.cmd.enew() end },
  { 'c', 'talk to her', talk.open },
  { 't', 'practice with her', practice.open },
  { 'v', 'Vim course with her', function() practice.open_course() end },
  { 'i', 'choose the AI', function() choose.ai() end },
  { 'y', 'yandevim and theme', function() choose.girl() end },
  { 'l', 'language', choose.language },
  { 's', 'configuration', function() Snacks.picker.files({ cwd = vim.fn.stdpath('config') }) end },
  { 'q', 'quit', function() vim.cmd.quit() end },
}
