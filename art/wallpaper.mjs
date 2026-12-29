// Generates the wallpapers in wallpapers/.
// Usage: PLAYWRIGHT=/path/to/node_modules/playwright-core node art/wallpaper.mjs [width x height, such as 5120x2160]
import { createRequire } from 'node:module'
import { mkdir, readFile } from 'node:fs/promises'
import { C, H, W, svg } from './yande.mjs'
const { chromium } = createRequire(import.meta.url)(process.env.PLAYWRIGHT ?? 'playwright-core')

const ROOT = new URL('../', import.meta.url), P = 5 // each pixel of the drawing takes 5x5 units of the vector
const SIZES = process.argv[2] ? [process.argv[2].split('x').map(Number)] : [[3840, 2160], [3840, 2400], [5120, 2160]]
// height: how many pixels of the drawing fit in the height of the screen. x: her center, from 0 to 1.
const SCENES = {
  calm: { mood: 'happy', height: 112, x: 0.7, command: ':q', error: 'E37: Ainda não.' },
  furious: { mood: 'furious', height: 84, x: 0.68, command: ':q!', error: 'E37: Não.' },
}
const TITLE = [...(await readFile(new URL('lua/yandevim/init.lua', ROOT), 'utf8')).matchAll(/^ {2}'([ █╗╔╝╚║═]+)',$/gm)].map(m => m[1])
const title = (x, y, u) => TITLE.flatMap((l, j) => [...l].map((g, i) => g === '█' ? `<rect x="${x + i * u}" y="${y + j * 2 * u}" width="${u}" height="${2 * u}"/>` : '')).join('')

const browser = await chromium.launch({ channel: 'chrome' })
const page = await browser.newPage()
/** Reduces the vector to a grid: in each pixel the color with the largest area wins, with an advantage for the details of the face. */
const grid = src => page.evaluate(async ({ src, W, H, P, C }) => {
  const img = new Image(); img.src = 'data:image/svg+xml,' + encodeURIComponent(src); await img.decode()
  const g = Object.assign(document.createElement('canvas'), { width: W, height: H }).getContext('2d')
  g.drawImage(img, 0, 0)
  const px = g.getImageData(0, 0, W, H).data, weight = { [C.light]: 1.5, [C.deep]: 1.4, [C.blood]: 1.3 }, lines = []
  for (let y = 0; y + P <= H; y += P) {
    const row = []
    for (let x = 0; x < W; x += P) {
      const votes = {}
      for (let j = 0; j < P; j++) for (let i = 0; i < P; i++) {
        const k = ((y + j) * W + x + i) * 4
        const color = px[k + 3] > 127 ? '#' + [0, 1, 2].map(n => px[k + n].toString(16).padStart(2, '0')).join('') : ''
        votes[color] = (votes[color] ?? 0) + (weight[color] ?? 1)
      }
      row.push(Object.entries(votes).sort((a, b) => b[1] - a[1])[0][0])
    }
    lines.push(row)
  }
  return lines
}, { src, W, H, P, C })

await mkdir(new URL('wallpapers/', ROOT), { recursive: true })
for (const [name, c] of Object.entries(SCENES)) {
  // In this grid, the small mouth of the calm version would turn into a "w". A wider smile is still a single curve.
  const drawing = await grid(svg(c.mood, 0, 0, 0, 0).replace('M206 314 Q225 332 244 314', 'M198 311 Q225 340 252 311'))
  for (const [L, A] of SIZES) {
    const u = Math.round(Math.min(A / c.height, L * 9 / 16 / c.height * 1.1, L / 147)), top = A - Math.min(drawing.length, Math.round(A * 0.92 / u)) * u, left = Math.round(L * c.x - W / P * u / 2)
    const her = drawing.flatMap((l, j) => l.map((color, i) => color ? `<rect x="${left + i * u}" y="${top + j * u}" width="${u}" height="${u}" fill="${color}"/>` : '')).join('')
    const t = Math.round(L / 215), font = Math.round(A / 40), row = Math.round(font * 1.6), margin = Math.round(L * 0.045), text = Math.round(L * 0.085), y = Math.round(A * 0.36)
    const tildes = Array.from({ length: Math.ceil(A / row) }, (_, i) => `<text x="${margin}" y="${(i + 1) * row}" fill="#5c2f38">~</text>`).join('')
    const y1 = y + 12 * t + 2 * row, cell = font * 0.6
    await page.setViewportSize({ width: L, height: A })
    await page.setContent(`<body style="margin:0;background:#140508"><svg style="display:block" width="${L}" height="${A}" shape-rendering="crispEdges" font-family="'FiraCode Nerd Font Mono', Menlo, monospace" font-size="${font}" xml:space="preserve">
      <rect width="${L}" height="${A}" fill="#140508"/>${tildes}
      <g fill="#ff7a85">${title(text, y, t)}</g>
      <text x="${text}" y="${y1}" fill="#ffeeee">${c.command}</text>
      <rect x="${text - cell / 2}" y="${y1 + row * 1.35 - font * 1.05}" width="${(c.error.length + 1) * cell}" height="${font * 1.4}" fill="#a3001e"/>
      <text x="${text}" y="${y1 + row * 1.35}" fill="#ffffff" font-weight="700">${c.error}</text>${her}</svg>`)
    await page.evaluate(() => document.fonts.ready)
    await page.screenshot({ path: new URL(`wallpapers/yande-${name}-${L}x${A}.png`, ROOT).pathname })
  }
}
await browser.close()
