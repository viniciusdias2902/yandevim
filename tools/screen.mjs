// Paints the screens saved by tools/screen.lua, as the terminal shows them.
// Usage: PLAYWRIGHT=/path/to/node_modules/playwright-core node tools/screen.mjs screens.json folder [scale]
import { createRequire } from 'node:module'
import { readFile } from 'node:fs/promises'
const { chromium } = createRequire(import.meta.url)(process.env.PLAYWRIGHT ?? 'playwright-core')
const [file, folder, scale = '1'] = process.argv.slice(2), shots = JSON.parse(await readFile(file, 'utf8'))
const browser = await chromium.launch({ channel: 'chrome' }), W = 10, H = 24
const old = { ' ': 0, '█': 255, '▂': 192, '▆': 252, '▘': 5, '▝': 10, '▖': 80, '▗': 160, '▀': 15, '▄': 240, '▌': 85, '▐': 170, '▚': 165, '▞': 90, '▛': 95, '▜': 175, '▙': 245, '▟': 250 }
for (const [c, m] of [[0x1CEA8, 1], [0x1CEAB, 2], [0x1CEA3, 64], [0x1CEA0, 128], [0x1FB82, 3], [0x1FB85, 63], [0x1FBE6, 20], [0x1FBE7, 40]]) old[String.fromCodePoint(c)] = m
const taken = new Set(Object.values(old)); let next = 0x1CD00
for (let i = 0; i < 256; i++) if (!taken.has(i)) old[String.fromCodePoint(next++)] = i
for (const s of shots) {
  const page = await browser.newPage({ viewport: { width: s.columns * W, height: s.lines * H }, deviceScaleFactor: +scale })
  await page.setContent('<body style="margin:0"><canvas style="display:block"></canvas>')
  await page.evaluate(async ({ s, W, H, old, scale }) => {
    await document.fonts.load('16px "FiraCode Nerd Font Mono"'); await document.fonts.load('700 16px "FiraCode Nerd Font Mono"')
    const c = document.querySelector('canvas'), g = c.getContext('2d'), hex = n => '#' + n.toString(16).padStart(6, '0')
    c.width = s.columns * W * scale; c.height = s.lines * H * scale; c.style.width = s.columns * W + 'px'; g.scale(scale, scale)
    g.fillStyle = hex(s.cells.bg ?? 0); g.fillRect(0, 0, 1e5, 1e5); g.textBaseline = 'middle'
    s.cells.rows.forEach((row, y) => row.forEach(([t, fg, bg], x) => { if (bg >= 0) { g.fillStyle = hex(bg); g.fillRect(x * W, y * H, W, H) } }))
    // A piece of an image: the color says which image, and the marks say the row and the column
    const images = {}, marks = new Map(s.marks.map((m, i) => [m, i]))
    for (const [id, i] of Object.entries(s.images)) { const im = new Image(); im.src = 'data:image/png;base64,' + i.data; await im.decode(); images[id] = { ...i, im } }
    s.cells.rows.forEach((row, y) => row.forEach(([t, fg, bg, bold], x) => {
      if (!t || t === ' ') return
      if (t.codePointAt(0) === 0x10EEEE) {
        const i = images[fg], [, r, c] = [...t]
        if (!i) throw Error('there is no image ' + fg)
        const w = i.im.width / i.c, h = i.im.height / i.r
        g.drawImage(i.im, marks.get(c) * w, marks.get(r) * h, w, h, x * W, y * H, W, H)
        return
      }
      g.fillStyle = hex(fg >= 0 ? fg : s.cells.fg)
      const m = old[t]
      if (m !== undefined) { for (let i = 0; i < 8; i++) if (m >> i & 1) g.fillRect(x * W + (i & 1) * W / 2, y * H + (i >> 1) * H / 4, W / 2, H / 4); return }
      g.font = `${bold ? 700 : 400} 16px "FiraCode Nerd Font Mono", Menlo, monospace`; g.fillText(t, x * W, y * H + H / 2 + 1)
    }))
  }, { s, W, H, old, scale: +scale })
  await page.screenshot({ path: `${folder}/${s.name}.png` }); await page.close()
}
await browser.close()
