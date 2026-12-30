local group = vim.api.nvim_create_augroup('config', {})
local on = function(event, opts)
  vim.api.nvim_create_autocmd(event, vim.tbl_extend('force', { group = group }, opts))
end

on('FileType', {
  desc = 'Two spaces in web languages',
  pattern = { 'html', 'css', 'scss', 'javascript', 'javascriptreact', 'typescript', 'typescriptreact', 'json', 'jsonc', 'yaml', 'lua' },
  callback = function()
    vim.bo.shiftwidth = 2
    vim.bo.tabstop = 2
  end,
})

on({ 'FileType', 'BufWinEnter' }, {
  desc = 'Rulers at columns 80 and 120, only in code',
  callback = function(ev)
    local kind = vim.bo[ev.buf].filetype
    if vim.bo[ev.buf].buftype ~= '' or vim.tbl_contains({ '', 'markdown', 'text', 'gitcommit' }, kind) then return end
    for _, win in ipairs(vim.fn.win_findbuf(ev.buf)) do vim.wo[win][0].colorcolumn = '80,120' end
  end,
})

on('TextYankPost', {
  desc = 'Flash the yanked text',
  callback = function() vim.hl.hl_op() end,
})

-- Esc Esc leaves the terminal, so a single Esc waits for the second one before going to the program: a short wait.
local wait = vim.o.timeoutlen
on('TermEnter', { desc = 'Short wait for Esc Esc', callback = function() wait, vim.o.timeoutlen = vim.o.timeoutlen, 200 end })
on('TermLeave', { desc = 'The usual wait again', callback = function() vim.o.timeoutlen = wait end })

on('BufReadPost', {
  desc = 'Go back to the last position in the file',
  callback = function(ev)
    local line = vim.api.nvim_buf_get_mark(ev.buf, '"')[1]
    if line > 0 and line <= vim.api.nvim_buf_line_count(ev.buf) and vim.bo[ev.buf].filetype ~= 'gitcommit' then
      vim.cmd('normal! g`"')
    end
  end,
})
