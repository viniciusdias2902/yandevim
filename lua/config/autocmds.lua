local group = vim.api.nvim_create_augroup('config', {})
local on = function(event, opts)
  vim.api.nvim_create_autocmd(event, vim.tbl_extend('force', { group = group }, opts))
end

on('FileType', {
  desc = 'Dois espaços nas linguagens da web',
  pattern = { 'html', 'css', 'scss', 'javascript', 'javascriptreact', 'typescript', 'typescriptreact', 'json', 'jsonc', 'yaml', 'lua' },
  callback = function()
    vim.bo.shiftwidth = 2
    vim.bo.tabstop = 2
  end,
})

on('TextYankPost', {
  desc = 'Pisca o trecho copiado',
  callback = function() vim.hl.hl_op() end,
})

on('BufReadPost', {
  desc = 'Volta à última posição do arquivo',
  callback = function(ev)
    local line = vim.api.nvim_buf_get_mark(ev.buf, '"')[1]
    if line > 0 and line <= vim.api.nvim_buf_line_count(ev.buf) and vim.bo[ev.buf].filetype ~= 'gitcommit' then
      vim.cmd('normal! g`"')
    end
  end,
})
