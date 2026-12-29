--- As tarefas dos exercícios com arquivos: para cada uma, uma função que diz se já foi feita. Veio do curso de Vim.
---
--- p.read(caminho)  o que está salvo no disco, ou nil
--- p.text(caminho)  o que está no buffer, se aberto; senão o disco; senão ''
--- p.has, p.is_dir, p.is_open (pasta aberta no explorador), p.loaded (buffer aberto)
--- p.current()      o arquivo na janela do exercício
--- p.saved()        nada por salvar
local function has(s, piece) return s ~= nil and s:find(piece, 1, true) ~= nil end
local function on(path) return function(p) return p.current() == path end end

return {
  ['6-1-1'] = {
    function(p) return has(p.text('styles.css'), 'color: navy;') end,
    function(p) return has(p.read('styles.css'), 'color: navy;') end,
  },
  ['6-1-2'] = { on 'src/util.js', on 'src/app.js', on 'src/util.js' },
  ['6-1-3'] = {
    function(p) return not vim.startswith(p.text('README.md'), '# Loja') end,
    function(p) return not p.loaded('README.md') end,
  },
  ['6-1-4'] = {
    function(p) return vim.trim(p.text('src/frete.js')) == 'export const frete = 12;' end,
    function(p) return p.has('src/frete.js') and not p.loaded('src/frete.js') end,
  },
  ['6-1-5'] = {
    function(p) return not has(p.text('src/util.js'), 'somar') end,
    function(p) return (p.read('src/soma.js') or ''):find('function somar.*reduce.*}') ~= nil end,
    function(p) return not has(p.read('src/util.js'), 'somar') end,
  },
  ['6-2-1'] = { function(p) return p.is_open('src') end, on('src/carrinho.js') },
  ['6-2-2'] = {
    function(p) return p.has('src/api/cliente.js') end,
    function(p) return p.is_dir('docs') end,
  },
  ['6-2-3'] = {
    function(p) return p.has('src/datas.js') and not p.has('src/utl.js') end,
    function(p) return not p.has('src/velho.js') end,
  },
  ['6-2-4'] = {
    function(p)
      for _, f in ipairs { 'moeda.js', 'moeda.test.js' } do
        if not p.has('src/' .. f) or p.has(f) then return false end
      end
      return true
    end,
    on('src/moeda.js'),
  },
  ['6-2-5'] = {
    function(p) return p.has('tests/util.js') and p.has('src/util.js') end,
    function(p) return p.has('escuro.css') and p.has('styles.css') end,
  },
  ['6-3-1'] = { on 'src/util.js', on('tests/carrinho.test.js') },
  ['6-3-2'] = { on 'src/util.js', on('src/carrinho.js') },
  ['6-3-3'] = {
    on('tests/carrinho.test.js'),
    function(p) return has(p.read('tests/carrinho.test.js'), "'Borracha'") end,
  },
  ['6-3-4'] = {
    function(p) return has('\n' .. (p.read('src/carrinho.js') or ''), '\n  somaTotal()') end,
    function(p) return has(p.read('src/app.js'), 'carrinho.somaTotal()') end,
    function(p) return has(p.read('tests/carrinho.test.js'), 'carrinho.somaTotal()') end,
  },
  ['6-3-5'] = {
    on('src/cupons/validar.js'), on('src/comum/datas.js'), on('src/config/prazos.js'),
    function(p) return has(p.read('src/config/prazos.js'), 'TOLERANCIA = 2;') end,
    on('src/cupons/validar.js'),
  },
  ['7-3-2'] = {
    function(p) return vim.trim(p.read('src/frete.js') or '') == 'export const FRETE = 12;' end,
    function(p) return has(p.text('src/carrinho.js'), "import { FRETE } from './frete.js';") end,
    function(p) return has(p.text('src/carrinho.js'), 'item.quantidade)) + FRETE;') end,
    function(p) return has(p.text('tests/carrinho.test.js'), 'toBe(24)') end,
    function(p) return p.saved() and has(p.read('tests/carrinho.test.js'), 'toBe(24)') and has(p.read('src/carrinho.js'), '+ FRETE') end,
  },
  ['7-3-3'] = {
    function(p) return not p.has('src/antigo.js') end,
    function(p) return p.has('estilos/tema.css') and not p.has('src/tema.css') end,
    function(p) return p.has('estilos/base.css') and not p.has('styles.css') and not p.has('estilos/styles.css') end,
    function(p) return has(p.read('index.html'), 'href="estilos/base.css"') end,
    function(p) return (p.read('src/app.js') or ''):find('// ?desenhar%(%);%s*$') ~= nil end,
  },
}
