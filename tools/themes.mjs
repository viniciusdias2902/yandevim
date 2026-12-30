// The pictures of the themes for the README: a terminal in the colors of each Yandevim.
// Usage: PLAYWRIGHT=/path/to/node_modules/playwright-core node tools/themes.mjs out.png
import { createRequire } from 'node:module'
import { readFile } from 'node:fs/promises'
const { chromium } = createRequire(import.meta.url)(process.env.PLAYWRIGHT ?? 'playwright-core')
const themes = await Promise.all(['', '-neighbor', '-goth'].map(async s => {
  const t = await readFile(new URL(`../terminals/ghostty/yandevim${s}`, import.meta.url), 'utf8')
  return { ansi: [...t.matchAll(/^palette = \d+=(.*)$/gm)].map(m => m[1]), bg: t.match(/^background = (.*)$/m)[1], fg: t.match(/^foreground = (.*)$/m)[1], cursor: t.match(/^cursor-color = (.*)$/m)[1] }
}))
const terminal = ({ ansi: a, bg, fg, cursor }) => {
  const s = (c, t, b) => `<span style="color:${c === '' ? fg : a[c]}${b ? ';font-weight:700' : ''}">${t}</span>`, prompt = `${s(1, '~/loja')} ${s(5, 'main')} ${s(1, '❯')} `
  const swatch = i => `<span style="background:${a[i]}">    </span>`
  return `<pre style="background:${bg};color:${fg}">${[prompt + 'ls', `${s(4, 'src', 1)}  ${s(4, 'testes', 1)}  README.md  ${s(2, 'rodar.sh', 1)}`, '', prompt + 'git diff', `${s(6, '@@ -8,3 +8,3 @@')}`, s(1, '-    valor * cupom'), s(2, '+    valor * (1 - cupom)'), '', prompt + 'code .', `${s(3, 'aviso:')} a Yandevim viu isso`, s(8, '# o comentário some, ela não'), '', [0, 1, 2, 3, 4, 5, 6, 7].map(swatch).join(''), [8, 9, 10, 11, 12, 13, 14, 15].map(swatch).join(''), '', `${prompt}<span style="background:${cursor}"> </span>`].join('\n')}</pre>`
}
const b = await chromium.launch({ channel: 'chrome' }), p = await b.newPage({ viewport: { width: 1200, height: 440 }, deviceScaleFactor: 2 })
await p.setContent(`<style>body{margin:0;display:flex}pre{margin:0;flex:1;padding:28px 26px;font:15px/24px "FiraCode Nerd Font Mono",Menlo,monospace}</style>${themes.map(terminal).join('')}`)
await p.evaluate(() => document.fonts.ready); await p.screenshot({ path: process.argv[2], fullPage: true }); await b.close()
