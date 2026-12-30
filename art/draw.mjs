// Turns the Yandes of yande.js into the animations of the editor, in data/yande/.
// Usage: PLAYWRIGHT=/path/to/node_modules/playwright-core node art/draw.mjs [girl ...]
//
// A scene is a film of square pictures with Z x Z points. Each point is a color of the girl's palette, and 0 is transparent.
// The file starts with how many pictures there are, Z and the rectangle of the mouth: x, y, width, height, in 16 bits each.
// Then, for each picture: the picture, knowing the one before, and the mouth talking, knowing the picture. codec.mjs codes them.
import { createRequire } from 'node:module'
import { mkdir, readFile, writeFile } from 'node:fs/promises'
import zlib from 'node:zlib'
import { Coder, models, picture } from './codec.mjs'
const { chromium } = createRequire(import.meta.url)(process.env.PLAYWRIGHT ?? 'playwright-core')

const N = 94, FPS = 12, Z = 480, COLORS = 63, STILL = 150, ROOT = new URL('../', import.meta.url), OUT = new URL('data/yande/', ROOT)
const engine = await readFile(new URL('yande.js', import.meta.url), 'utf8')
const browser = await chromium.launch({ channel: 'chrome' })
const open = async () => { const p = await browser.newPage(); p.on('pageerror', e => { throw e }); await p.setContent(`<body><script>${engine}</script>`); return p }

// Every picture of a scene, with the mouth closed and open
async function render(page, girl, scene) {
  const packed = await page.evaluate(async ({ girl, scene, N, FPS, Z }) => {
    const pic = new Pic(1440), take = TAKES.find(t => t.who === girl && t.scene === scene), all = new Uint8Array((N = take.frames ?? N) * 2 * Z * Z * 4)
    pic.bare = 1
    const small = Object.assign(document.createElement('canvas'), { width: Z, height: Z }).getContext('2d', { willReadFrequently: true })
    small.imageSmoothingQuality = 'high'
    const near = (f, c, w) => Math.max(0, 1 - Math.abs(f - c) / w)
    for (let f = 0; f < N; f++) for (const talk of [0, 1]) {
      pic.g.setTransform(1, 0, 0, 1, 0, 0); pic.g.clearRect(0, 0, 1440, 1440); pic.warp = q => q
      take.draw(pic, { t: f / FPS, blink: take.frames ? 1 : 1 - Math.max(near(f, 16, 2.6), near(f, 70, 2.6), near(f, 75, 2.4)), talk: talk * .8 })
      small.clearRect(0, 0, Z, Z); small.drawImage(pic.g.canvas, 0, 0, Z, Z)
      all.set(small.getImageData(0, 0, Z, Z).data, (talk * N + f) * Z * Z * 4)
    }
    const zipped = new Uint8Array(await new Response(new Blob([all]).stream().pipeThrough(new CompressionStream('gzip'))).arrayBuffer())
    let s = ''; for (let k = 0; k < zipped.length; k += 32768) s += String.fromCharCode(...zipped.subarray(k, k + 32768))
    return btoa(s)
  }, { girl, scene, N, FPS, Z })
  return zlib.gunzipSync(Buffer.from(packed, 'base64'))
}

const dist = (a, b) => (a[0] - b[0]) ** 2 * .3 + (a[1] - b[1]) ** 2 * .59 + (a[2] - b[2]) ** 2 * .11
// The colors that best cover a girl. Small areas, such as the eyes, weigh more than their size.
function palette(pictures) {
  const count = new Map()
  for (const p of pictures) for (let i = 0; i < p.length; i += 4 * 61) if (p[i + 3] > 127) { const k = (p[i] >> 2) << 12 | (p[i + 1] >> 2) << 6 | p[i + 2] >> 2; count.set(k, (count.get(k) ?? 0) + 1) }
  const seen = [...count].filter(c => c[1] > 3).map(([k, n]) => [(k >> 12) * 4 + 2, (k >> 6 & 63) * 4 + 2, (k & 63) * 4 + 2, n ** .5])
  const centers = [seen.reduce((a, b) => b[3] > a[3] ? b : a)], far = seen.map(c => dist(c, centers[0]))
  while (centers.length < COLORS) { let b = 0; for (let i = 0; i < seen.length; i++) if (far[i] * seen[i][3] > far[b] * seen[b][3]) b = i; centers.push(seen[b]); seen.forEach((c, i) => far[i] = Math.min(far[i], dist(c, seen[b]))) }
  for (let round = 0; round < 14; round++) {
    const sum = centers.map(() => [0, 0, 0, 0])
    for (const c of seen) { let b = 0, d = 1e9; centers.forEach((m, i) => { const e = dist(c, m); if (e < d) d = e, b = i }); for (let k = 0; k < 3; k++) sum[b][k] += c[k] * c[3]; sum[b][3] += c[3] }
    sum.forEach((s, i) => { if (s[3]) centers[i] = [s[0] / s[3], s[1] / s[3], s[2] / s[3]] })
  }
  return centers.map(c => c.slice(0, 3).map(Math.round))
}

function encode(rgba, colors) {
  const known = new Int16Array(1 << 18).fill(-1), S = Z * Z, points = new Uint8Array(rgba.length / 4), N = points.length / S / 2
  for (let i = 0; i < points.length; i++) {
    const o = i * 4
    if (rgba[o + 3] < 128) continue
    const c = [rgba[o], rgba[o + 1], rgba[o + 2]]
    // A color that barely changed stays as it was: less noise for the eye and for the file
    const was = i >= N * S ? points[i - N * S] : i >= S ? points[i - S] : 0
    if (was && dist(c, colors[was - 1]) < STILL) { points[i] = was; continue }
    const k = (c[0] >> 2) << 12 | (c[1] >> 2) << 6 | c[2] >> 2
    if (known[k] < 0) { let d = 1e9; colors.forEach((m, j) => { const e = dist(c, m); if (e < d) d = e, known[k] = j + 1 }) }
    points[i] = known[k]
  }
  let x0 = Z, y0 = Z, x1 = 0, y1 = 0
  for (let i = 0; i < N * S; i++) if (points[i] !== points[N * S + i]) { const p = i % S, x = p % Z, y = p / Z | 0; x0 = Math.min(x0, x); x1 = Math.max(x1, x + 1); y0 = Math.min(y0, y); y1 = Math.max(y1, y + 1) }
  if (x1 <= x0) x0 = y0 = x1 = y1 = 0
  const coder = new Coder(), body = models(), mouth = models(), head = Buffer.alloc(12)
  ;[N, Z, x0, y0, x1 - x0, y1 - y0].forEach((v, i) => head.writeUInt16LE(v, i * 2))
  let before = new Uint8Array(S)
  for (let f = 0; f < N; f++) {
    const now = points.subarray(f * S, f * S + S)
    picture(coder, body, now, before, Z, 0, 0, Z, Z)
    picture(coder, mouth, points.subarray((N + f) * S, (N + f + 1) * S), now, Z, x0, y0, x1 - x0, y1 - y0)
    before = now
  }
  return Buffer.concat([head, coder.end()])
}

await mkdir(OUT, { recursive: true })
const first = await open(), takes = await first.evaluate(() => TAKES.filter(t => t.scene !== 'moon').map(t => [t.who, t.scene])); await first.close()
const girls = process.argv.length > 2 ? process.argv.slice(2) : [...new Set(takes.map(t => t[0]))]
const file = new URL('palettes.json', OUT), palettes = JSON.parse(await readFile(file, 'utf8').catch(() => '{}'))
for (const girl of girls) {
  const scenes = takes.filter(t => t[0] === girl).map(t => t[1]), left = [...scenes], pictures = {}
  await Promise.all([1, 2, 3, 4, 5].map(async () => { const page = await open(); let s; while (s = left.shift()) pictures[s] = await render(page, girl, s); await page.close() }))
  const colors = palette(Object.values(pictures))
  palettes[girl] = colors.map(c => '#' + c.map(v => v.toString(16).padStart(2, '0')).join(''))
  let total = 0
  for (const s of scenes) { const d = encode(pictures[s], colors); total += d.length; await writeFile(new URL(`${girl}-${s}.film`, OUT), d) }
  console.log(`${girl}: ${scenes.length} scenes, ${Math.round(total / 1024)} KB`)
}
await writeFile(file, JSON.stringify(palettes, null, 1) + '\n')
await browser.close()
