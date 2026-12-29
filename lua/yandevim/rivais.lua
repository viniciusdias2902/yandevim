--- Procura outros editores nesta máquina. Só olha se existem: não abre, não lê e não muda nada.
local M = {}

M.lista = {
  { nome = 'VS Code', comando = 'code', app = 'Visual Studio Code' },
  { nome = 'VSCodium', comando = 'codium', app = 'VSCodium' },
  { nome = 'Cursor', comando = 'cursor', app = 'Cursor' },
  { nome = 'Windsurf', comando = 'windsurf', app = 'Windsurf' },
  { nome = 'Zed', comando = { 'zed', 'zeditor' }, app = 'Zed' },
  { nome = 'Sublime Text', comando = 'subl', app = 'Sublime Text' },
  { nome = 'IntelliJ', comando = 'idea', app = { 'IntelliJ IDEA', 'IntelliJ IDEA CE' } },
  { nome = 'PyCharm', comando = 'pycharm', app = { 'PyCharm', 'PyCharm CE' } },
  { nome = 'WebStorm', comando = 'webstorm', app = 'WebStorm' },
  { nome = 'Emacs', comando = 'emacs', app = 'Emacs' },
}

local function lista(x) return type(x) == 'table' and x or { x } end

--- { { nome, caminho } } dos que existem.
function M.procurar()
  local out = {}
  for _, e in ipairs(M.lista) do
    local caminho
    for _, app in ipairs(lista(e.app)) do
      for _, pasta in ipairs { '/Applications/', vim.fn.expand('~/Applications/') } do
        local p = pasta .. app .. '.app'
        if not caminho and vim.fn.isdirectory(p) == 1 then caminho = p end
      end
    end
    for _, c in ipairs(lista(e.comando)) do
      if not caminho and vim.fn.exepath(c) ~= '' then caminho = vim.fn.exepath(c) end
    end
    if caminho then out[#out + 1] = { nome = e.nome, caminho = caminho } end
  end
  return out
end

return M
