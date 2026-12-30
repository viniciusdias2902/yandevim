--- The tasks of the exercises with files: for each one, a function that tells whether it is done. Came from the Vim course.
--- The file names change with her language, so the table is built once for each one.
---
--- p.read(path)   what is saved on disk, or nil
--- p.text(path)   what is in the buffer, if open; otherwise the disk; otherwise ''
--- p.has, p.is_dir, p.is_open (folder open in the explorer), p.loaded (buffer open)
--- p.current()    the file in the exercise window
--- p.saved()      nothing left to save
local function has(s, piece) return s ~= nil and s:find(piece, 1, true) ~= nil end
local function on(path) return function(p) return p.current() == path end end

local lang, built = require('yandevim.lang'), {}

local function build()
  local function tr(pt, en) return lang.speech == 'pt' and pt or en end
  return {
    ['6-1-1'] = {
      function(p) return has(p.text('styles.css'), 'color: navy;') end,
      function(p) return has(p.read('styles.css'), 'color: navy;') end,
    },
    ['6-1-2'] = { on 'src/util.js', on 'src/app.js', on 'src/util.js' },
    ['6-1-3'] = {
      function(p) return not vim.startswith(p.text('README.md'), tr('# Loja', '# Shop')) end,
      function(p) return not p.loaded('README.md') end,
    },
    ['6-1-4'] = {
      function(p) return vim.trim(p.text(tr('src/frete.js', 'src/shipping.js'))) == tr('export const frete = 12;', 'export const shipping = 12;') end,
      function(p) return p.has(tr('src/frete.js', 'src/shipping.js')) and not p.loaded(tr('src/frete.js', 'src/shipping.js')) end,
    },
    ['6-1-5'] = {
      function(p) return not has(p.text('src/util.js'), tr('somar', 'sum')) end,
      function(p) return (p.read(tr('src/soma.js', 'src/sum.js')) or ''):find(tr('function somar.*reduce.*}', 'function sum.*reduce.*}')) ~= nil end,
      function(p) return not has(p.read('src/util.js'), tr('somar', 'sum')) end,
    },
    ['6-2-1'] = { function(p) return p.is_open('src') end, on(tr('src/carrinho.js', 'src/cart.js')) },
    ['6-2-2'] = {
      function(p) return p.has(tr('src/api/cliente.js', 'src/api/client.js')) end,
      function(p) return p.is_dir('docs') end,
    },
    ['6-2-3'] = {
      function(p) return p.has(tr('src/datas.js', 'src/dates.js')) and not p.has('src/utl.js') end,
      function(p) return not p.has(tr('src/velho.js', 'src/old.js')) end,
    },
    ['6-2-4'] = {
      function(p)
        for _, f in ipairs { tr('moeda.js', 'currency.js'), tr('moeda.test.js', 'currency.test.js') } do
          if not p.has('src/' .. f) or p.has(f) then return false end
        end
        return true
      end,
      on(tr('src/moeda.js', 'src/currency.js')),
    },
    ['6-2-5'] = {
      function(p) return p.has('tests/util.js') and p.has('src/util.js') end,
      function(p) return p.has(tr('escuro.css', 'dark.css')) and p.has('styles.css') end,
    },
    ['6-3-1'] = { on 'src/util.js', on(tr('tests/carrinho.test.js', 'tests/cart.test.js')) },
    ['6-3-2'] = { on 'src/util.js', on(tr('src/carrinho.js', 'src/cart.js')) },
    ['6-3-3'] = {
      on(tr('tests/carrinho.test.js', 'tests/cart.test.js')),
      function(p) return has(p.read(tr('tests/carrinho.test.js', 'tests/cart.test.js')), tr("'Borracha'", "'Eraser'")) end,
    },
    ['6-3-4'] = {
      function(p) return has('\n' .. (p.read(tr('src/carrinho.js', 'src/cart.js')) or ''), tr('\n  somaTotal()', '\n  grandTotal()')) end,
      function(p) return has(p.read('src/app.js'), tr('carrinho.somaTotal()', 'cart.grandTotal()')) end,
      function(p) return has(p.read(tr('tests/carrinho.test.js', 'tests/cart.test.js')), tr('carrinho.somaTotal()', 'cart.grandTotal()')) end,
    },
    ['6-3-5'] = {
      on(tr('src/cupons/validar.js', 'src/coupons/validate.js')), on(tr('src/comum/datas.js', 'src/common/dates.js')), on(tr('src/config/prazos.js', 'src/config/deadlines.js')),
      function(p) return has(p.read(tr('src/config/prazos.js', 'src/config/deadlines.js')), tr('TOLERANCIA = 2;', 'TOLERANCE = 2;')) end,
      on(tr('src/cupons/validar.js', 'src/coupons/validate.js')),
    },
    ['7-3-2'] = {
      function(p) return vim.trim(p.read(tr('src/frete.js', 'src/shipping.js')) or '') == tr('export const FRETE = 12;', 'export const SHIPPING = 12;') end,
      function(p) return has(p.text(tr('src/carrinho.js', 'src/cart.js')), tr("import { FRETE } from './frete.js';", "import { SHIPPING } from './shipping.js';")) end,
      function(p) return has(p.text(tr('src/carrinho.js', 'src/cart.js')), tr('item.quantidade)) + FRETE;', 'item.quantity)) + SHIPPING;')) end,
      function(p) return has(p.text(tr('tests/carrinho.test.js', 'tests/cart.test.js')), 'toBe(24)') end,
      function(p) return p.saved() and has(p.read(tr('tests/carrinho.test.js', 'tests/cart.test.js')), 'toBe(24)') and has(p.read(tr('src/carrinho.js', 'src/cart.js')), tr('+ FRETE', '+ SHIPPING')) end,
    },
    ['7-3-3'] = {
      function(p) return not p.has(tr('src/antigo.js', 'src/legacy.js')) end,
      function(p) return p.has(tr('estilos/tema.css', 'css/theme.css')) and not p.has(tr('src/tema.css', 'src/theme.css')) end,
      function(p) return p.has(tr('estilos/base.css', 'css/base.css')) and not p.has('styles.css') and not p.has(tr('estilos/styles.css', 'css/styles.css')) end,
      function(p) return has(p.read('index.html'), tr('href="estilos/base.css"', 'href="css/base.css"')) end,
      function(p) return (p.read('src/app.js') or ''):find(tr('// ?desenhar%(%);%s*$', '// ?draw%(%);%s*$')) ~= nil end,
    },
  }
end

return function(id)
  built[lang.speech] = built[lang.speech] or build()
  return built[lang.speech][id]
end
