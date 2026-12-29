local o = vim.o

-- Linhas
o.number = true
o.relativenumber = true
o.cursorline = true
o.signcolumn = 'yes' -- fixa, para o texto não pular quando surge um aviso
o.scrolloff = 6
o.wrap = false
o.breakindent = true -- com :set wrap, a continuação respeita o recuo

-- Recuo. Os valores por linguagem estão em config/autocmds.lua.
o.expandtab = true
o.shiftwidth = 4
o.tabstop = 4
o.softtabstop = -1 -- usa o shiftwidth
o.smartindent = true

-- Busca: ignora maiúsculas, a não ser que você digite uma
o.ignorecase = true
o.smartcase = true

-- Janelas
o.splitright = true
o.splitbelow = true
o.winborder = 'single'
o.confirm = true -- pergunta em vez de falhar ao sair sem salvar

-- Arquivos
o.undofile = true -- o desfazer sobrevive ao fechar
o.updatetime = 250

-- O y e o p usam a área de transferência do Mac.
-- Adiado porque consultá-la atrasa a abertura.
vim.schedule(function() o.clipboard = 'unnamedplus' end)
