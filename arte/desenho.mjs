// Converte a Yande de yande.mjs para blocos de terminal, com duas cores por célula. Gera lua/yandevim/arte.lua.
// Uso: PLAYWRIGHT=/caminho/node_modules/playwright-core node arte/desenho.mjs [previa.png]
import { createRequire } from 'node:module'
import { writeFile } from 'node:fs/promises'
import { C, H, W, svg } from './yande.mjs'
const { chromium } = createRequire(import.meta.url)(process.env.PLAYWRIGHT ?? 'playwright-core')

const COLS = 52, ROWS = 23, QX = 5, QY = 11 // cada célula tem 2x2 quadros, e cada quadro ocupa 5x11 unidades

const names = Object.keys(C), rgb = names.map(n => [1, 3, 5].map(i => parseInt(C[n].slice(i, i + 2), 16)))
const dist = (a, b) => a.reduce((s, v, i) => s + (v - b[i]) ** 2, 0)
// Detalhes pequenos que dão a expressão pesam mais que as áreas grandes.
const weight = { luz: 1.7, fundo: 1.6, armacao: 1.35, sangue: 1.5, olho: 1.2, brilho: 1.2, sombra: 0.8 }
const GLYPH = [' ', '▘', '▝', '▀', '▖', '▌', '▞', '▛', '▗', '▚', '▐', '▜', '▄', '▙', '▟', '█']

const browser = await chromium.launch({ channel: 'chrome' })
const page = await browser.newPage({ viewport: { width: W, height: H } })
async function convert(src) {
  const px = await page.evaluate(async ({ src, W, H }) => {
    const img = new Image(); img.src = 'data:image/svg+xml,' + encodeURIComponent(src); await img.decode()
    const g = Object.assign(document.createElement('canvas'), { width: W, height: H }).getContext('2d')
    g.drawImage(img, 0, 0); return [...g.getImageData(0, 0, W, H).data]
  }, { src, W, H })
  const quad = (qx, qy) => {
    const votes = {}
    for (let j = 0; j < QY; j++) for (let i = 0; i < QX; i++) {
      const p = ((qy * QY + j) * W + qx * QX + i) * 4
      let n = 'nada'
      if (px[p + 3] > 127) { const c = [px[p], px[p + 1], px[p + 2]]; n = names[rgb.reduce((b, v, k) => (dist(v, c) < dist(rgb[b], c) ? k : b), 0)] }
      votes[n] = (votes[n] ?? 0) + (weight[n] ?? 1)
    }
    return Object.entries(votes).sort((a, b) => b[1] - a[1])[0][0]
  }
  const rows = []
  for (let r = 0; r < ROWS; r++) {
    const chunks = []
    for (let c = 0; c < COLS; c++) {
      const q = [quad(c * 2, r * 2), quad(c * 2 + 1, r * 2), quad(c * 2, r * 2 + 1), quad(c * 2 + 1, r * 2 + 1)]
      const count = {}
      for (const n of q) count[n] = (count[n] ?? 0) + (weight[n] ?? 1)
      let [a, b] = Object.entries(count).sort((x, y) => y[1] - x[1]).map(e => e[0])
      if (a === 'nada' && b) [a, b] = [b, a] // o vazio é sempre o fundo
      const near = n => n === a || n === b ? n : n === 'nada' || !b || b === 'nada' ? a : dist(rgb[names.indexOf(n)], rgb[names.indexOf(a)]) <= dist(rgb[names.indexOf(n)], rgb[names.indexOf(b)]) ? a : b
      const bits = a === 'nada' ? 0 : q.reduce((s, n, i) => s + (near(n) === a ? 1 << i : 0), 0)
      const key = a === 'nada' ? '' : `${a}${b && b !== 'nada' ? ' ' + b : ''}`, last = chunks.at(-1)
      if (last && last[1] === key) last[0] += GLYPH[bits]; else chunks.push([GLYPH[bits], key])
    }
    rows.push(chunks)
  }
  return rows
}
const out = {}
for (const teacher of [0, 1]) for (const mood of ['amando', 'feliz', 'desconfiada', 'furiosa']) for (const closed of [0, 1]) for (const talking of [0, 1]) for (const low of [0, 1]) out[`${teacher ? 'prof_' : ''}${mood}${closed}${talking}${low}`] = await convert(svg(mood, closed, talking, low, teacher))

const lua = r => `{ ${r.map(([t, p]) => `{ '${t}'${p ? `, '${p}'` : ''} }`).join(', ')} }`
// Muitas linhas se repetem entre os quadros: cada uma é escrita uma vez só.
const pool = [...new Set(Object.values(out).flat().map(lua))]
await writeFile(new URL('../lua/yandevim/arte.lua', import.meta.url), `-- Gerado por arte/desenho.mjs. Um quadro é humor .. olhos fechados .. boca aberta .. cabeça baixa, como 'feliz010'. Com 'prof_' na frente, ela está de professora.
-- Cada linha é uma lista de { texto, 'cor do texto' ou 'cor do texto cor do fundo' }.
local l = {
${pool.map(l => `  ${l},`).join('\n')}
}
local function q(...) return vim.tbl_map(function(i) return l[i] end, { ... }) end
return {
  colunas = ${COLS}, linhas = ${ROWS},
  cores = { ${names.map(n => `${n} = '${C[n]}'`).join(', ')} },
${Object.entries(out).map(([m, rows]) => `  ${m} = q(${rows.map(r => pool.indexOf(lua(r)) + 1).join(', ')}),`).join('\n')}
}
`)
if (process.argv[2]) {
  const cw = 9.6, ch = 23.6
  await page.setViewportSize({ width: 1540, height: 1120 })
  await page.setContent(`<body style="background:#140508;margin:8px;display:flex;flex-wrap:wrap;gap:8px">${['prof_feliz000', 'prof_amando010', 'prof_feliz110', 'prof_desconfiada000', 'prof_furiosa010', 'furiosa000'].map(k => `<svg width="${COLS * cw}" height="${ROWS * ch}" shape-rendering="crispEdges">${out[k].map((row, r) => { let c = -1; return row.map(([t, p]) => [...t].map(g => { c++; const [a, b] = p.split(' '), bits = GLYPH.indexOf(g); return [0, 1, 2, 3].map(i => { const col = bits >> i & 1 ? a : b; return col ? `<rect x="${(c + (i % 2) / 2) * cw}" y="${(r + (i >> 1) / 2) * ch}" width="${cw / 2 + .3}" height="${ch / 2 + .3}" fill="${C[col]}"/>` : '' }).join('') }).join('')).join('') }).join('')}</svg>`).join('')}`)
  await page.screenshot({ path: process.argv[2] })
}
await browser.close()
