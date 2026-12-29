// Desenha a Yande em vetor e converte para blocos de terminal, com duas cores por célula. Gera lua/yandevim/arte.lua.
// Uso: PLAYWRIGHT=/caminho/node_modules/playwright-core node arte/desenho.mjs [previa.png]
import { createRequire } from 'node:module'
import { writeFile } from 'node:fs/promises'
const { chromium } = createRequire(import.meta.url)(process.env.PLAYWRIGHT ?? 'playwright-core')

const COLS = 52, ROWS = 23, QX = 5, QY = 11 // cada célula tem 2x2 quadros, e cada quadro ocupa 5x11 unidades
const W = COLS * 2 * QX, H = ROWS * 2 * QY
const C = {
  cabelo: '#e0405e', mecha: '#a3203c', brilho: '#ff9db0', pele: '#ffe6dc', sombra: '#f0b3a8', corado: '#ff8f9c',
  olho: '#cc1034', fundo: '#4a0818', luz: '#ffffff', laco: '#fff0f3', dobra: '#e8a5b5', roupa: '#5b3542', gola: '#f7dfe4',
  lamina: '#dfe3ee', fio: '#a9b0c4', cabo: '#7d4a2e', sangue: '#ff1f3a',
}
const line = (d, c, w) => `<path d="${d}" fill="none" stroke="${C[c]}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`
const fill = (d, c) => `<path d="${d}" fill="${C[c]}"/>`
const oval = (x, y, rx, ry, c) => `<ellipse cx="${x}" cy="${y}" rx="${rx}" ry="${ry}" fill="${C[c]}"/>`
const both = f => f(168, 1) + f(282, -1)
const heart = (x, y) => fill(`M${x} ${y + 17} L${x - 15} ${y - 3} Q${x - 14} ${y - 17} ${x} ${y - 7} Q${x + 14} ${y - 17} ${x + 15} ${y - 3} z`, 'corado')

const open = (x, extra) => oval(x, 262, 31, 38, 'luz') + oval(x, 265, 25, 35, 'olho') + extra + line(`M${x - 32} 240 Q${x} 208 ${x + 32} 240`, 'fundo', 12)
const eyes = {
  feliz: both(x => open(x, oval(x, 252, 18, 19, 'fundo') + heart(x, 278) + oval(x - 10, 246, 9, 12, 'luz') + oval(x + 13, 284, 5, 7, 'luz'))),
  desconfiada: both(x => open(x, oval(x, 268, 13, 20, 'fundo') + oval(x - 11, 272, 6, 8, 'luz')) + `<rect x="${x - 38}" y="204" width="76" height="46" fill="${C.pele}"/>` + line(`M${x - 33} 251 L${x + 33} 251`, 'fundo', 12)),
  furiosa: both((x, s) => open(x, oval(x, 265, 14, 22, 'fundo') + oval(x, 265, 5, 8, 'sangue')) + line(`M${x - 28 * s} 206 L${x + 24 * s} 222`, 'fundo', 9)),
}
const blink = {
  feliz: both(x => line(`M${x - 28} 274 Q${x} 236 ${x + 28} 274`, 'fundo', 11)),
  desconfiada: both(x => line(`M${x - 30} 262 Q${x} 282 ${x + 30} 262`, 'fundo', 11)),
  furiosa: both((x, s) => line(`M${x - 28 * s} 250 L${x + 28 * s} 268`, 'fundo', 12)),
}
const shut = {
  feliz: line('M206 314 Q225 332 244 314', 'fundo', 8),
  desconfiada: line('M212 324 Q225 312 238 324', 'fundo', 8),
  furiosa: line('M196 312 Q225 336 254 312', 'fundo', 9),
}
const talk = {
  feliz: fill('M204 310 H246 Q244 338 225 338 Q206 338 204 310 z', 'fundo') + oval(225, 330, 11, 7, 'corado'),
  desconfiada: oval(225, 322, 11, 12, 'fundo'),
  furiosa: fill('M188 306 H262 Q254 342 225 342 Q196 342 188 306 z', 'fundo') + `<rect x="200" y="307" width="50" height="9" fill="${C.luz}"/>`,
}
const lock = 'M100 190 C86 270 98 350 78 440 L112 424 C132 340 122 260 126 200 z'
const mirror = s => `<g transform="translate(450 0) scale(-1 1)">${s}</g>`

const svg = (mood, closed, talking, low) => `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" shape-rendering="crispEdges">
<g transform="translate(0 ${low ? QY : 0})">
${fill('M225 48 C104 44 62 134 66 240 C70 340 54 430 30 520 L420 520 C396 430 380 340 384 240 C388 134 346 44 225 48 z', 'cabelo')}
${fill('M104 260 C110 350 100 430 84 520 L366 520 C350 430 340 350 346 260 z', 'mecha')}
</g>
${fill('M200 340 H250 V396 H200 z', 'sombra')}
${fill('M112 520 C112 424 160 398 202 386 L225 410 L248 386 C290 398 338 424 338 520 z', 'roupa')}
${fill('M196 382 L225 414 L254 382 L272 392 L238 440 L225 424 L212 440 L178 392 z', 'gola')}
${fill('M225 420 L200 446 L212 462 L225 440 L238 462 L250 446 z', 'sangue')}
<g transform="translate(0 ${low ? QY : 0})">
${fill('M112 226 C110 300 152 352 225 360 C298 352 340 300 338 226 C336 140 114 140 112 226 z', 'pele')}
${mood === 'furiosa' ? fill('M112 226 C114 140 336 140 338 226 L330 232 H120 z', 'sombra') : ''}
${oval(142, 308, 20, 10, 'corado')}${oval(308, 308, 20, 10, 'corado')}
${closed ? blink[mood] : eyes[mood]}
${(talking ? talk : shut)[mood]}
${mood === 'furiosa' ? line('M302 296 L302 322 M316 300 L316 312', 'sangue', 9) : ''}
${fill('M94 240 C84 116 146 70 225 68 C304 70 366 116 356 240 L338 196 L322 224 L300 176 L276 208 L250 172 L226 204 L200 172 L176 208 L150 176 L128 224 L112 196 z', 'cabelo')}
${line('M200 84 L190 160 M250 84 L260 160 M150 104 L138 176 M300 104 L312 176', 'mecha', 6)}
${line('M124 138 Q160 112 196 110 M226 108 Q290 110 326 138', 'brilho', 13)}
${fill(lock, 'cabelo')}${mirror(fill(lock, 'cabelo'))}
${line('M112 230 C106 300 110 360 98 420', 'mecha', 6)}${mirror(line('M112 230 C106 300 110 360 98 420', 'mecha', 6))}
${line('M222 60 C204 18 250 2 272 38', 'cabelo', 13)}
${fill('M330 92 L378 48 L392 112 z M330 92 L276 58 L284 116 z', 'laco')}${line('M340 92 L372 76 M320 92 L292 84', 'dobra', 8)}${oval(330, 92, 13, 15, 'sangue')}
</g>
${fill('M466 376 V112 C436 140 402 200 398 286 V376 z', 'lamina')}${fill('M466 376 V112 L452 126 V376 z', 'fio')}
${line('M456 132 C426 168 406 220 403 290 V370', 'luz', 9)}
${mood === 'furiosa' ? fill('M398 376 V268 Q408 296 418 274 Q428 322 440 284 Q448 268 466 300 V376 z', 'sangue') : ''}
${fill('M434 376 H466 V486 Q450 496 434 486 z', 'cabo')}${oval(450, 392, 5, 7, 'gola')}${oval(450, 472, 5, 7, 'gola')}
${fill('M340 520 C346 474 380 446 414 432 L454 456 C430 478 414 496 412 520 z', 'roupa')}${line('M408 436 L444 464', 'gola', 13)}
${oval(446, 430, 30, 27, 'pele')}${line('M438 420 H470 M438 441 H470', 'sombra', 7)}
</svg>`

const names = Object.keys(C), rgb = names.map(n => [1, 3, 5].map(i => parseInt(C[n].slice(i, i + 2), 16)))
const dist = (a, b) => a.reduce((s, v, i) => s + (v - b[i]) ** 2, 0)
// Detalhes pequenos que dão a expressão pesam mais que as áreas grandes.
const weight = { luz: 1.7, fundo: 1.6, sangue: 1.5, olho: 1.2, brilho: 1.2, sombra: 0.8 }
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
for (const mood of Object.keys(eyes)) for (const closed of [0, 1]) for (const talking of [0, 1]) for (const low of [0, 1]) out[`${mood}${closed}${talking}${low}`] = await convert(svg(mood, closed, talking, low))

const lua = r => `{ ${r.map(([t, p]) => `{ '${t}'${p ? `, '${p}'` : ''} }`).join(', ')} }`
// Muitas linhas se repetem entre os quadros: cada uma é escrita uma vez só.
const pool = [...new Set(Object.values(out).flat().map(lua))]
await writeFile(new URL('../lua/yandevim/arte.lua', import.meta.url), `-- Gerado por arte/desenho.mjs. Um quadro é humor .. olhos fechados .. boca aberta .. cabeça baixa, como 'feliz010'.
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
  await page.setContent(`<body style="background:#140508;margin:8px;display:flex;flex-wrap:wrap;gap:8px">${['feliz000', 'desconfiada000', 'furiosa000', 'feliz110', 'desconfiada110', 'furiosa010'].map(k => `<svg width="${COLS * cw}" height="${ROWS * ch}" shape-rendering="crispEdges">${out[k].map((row, r) => { let c = -1; return row.map(([t, p]) => [...t].map(g => { c++; const [a, b] = p.split(' '), bits = GLYPH.indexOf(g); return [0, 1, 2, 3].map(i => { const col = bits >> i & 1 ? a : b; return col ? `<rect x="${(c + (i % 2) / 2) * cw}" y="${(r + (i >> 1) / 2) * ch}" width="${cw / 2 + .3}" height="${ch / 2 + .3}" fill="${C[col]}"/>` : '' }).join('') }).join('')).join('') }).join('')}</svg>`).join('')}`)
  await page.screenshot({ path: process.argv[2] })
}
await browser.close()
