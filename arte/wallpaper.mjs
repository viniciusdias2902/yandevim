// Gera os papéis de parede em wallpapers/.
// Uso: PLAYWRIGHT=/caminho/node_modules/playwright-core node arte/wallpaper.mjs [largura x altura, como 5120x2160]
import { createRequire } from 'node:module'
import { mkdir, readFile } from 'node:fs/promises'
import { C, H, W, svg } from './yande.mjs'
const { chromium } = createRequire(import.meta.url)(process.env.PLAYWRIGHT ?? 'playwright-core')

const RAIZ = new URL('../', import.meta.url), P = 5 // cada pixel do desenho ocupa 5x5 unidades do vetor
const TAMANHOS = process.argv[2] ? [process.argv[2].split('x').map(Number)] : [[3840, 2160], [3840, 2400], [5120, 2160]]
// altura: quantos pixels do desenho cabem na altura da tela. x: centro dela, de 0 a 1.
const CENAS = {
  calma: { humor: 'feliz', altura: 112, x: 0.7, comando: ':q', erro: 'E37: Ainda não.' },
  furiosa: { humor: 'furiosa', altura: 84, x: 0.68, comando: ':q!', erro: 'E37: Não.' },
}
const TITULO = [...(await readFile(new URL('lua/yandevim/init.lua', RAIZ), 'utf8')).matchAll(/^ {2}'([ █╗╔╝╚║═]+)',$/gm)].map(m => m[1])
const titulo = (x, y, u) => TITULO.flatMap((l, j) => [...l].map((g, i) => g === '█' ? `<rect x="${x + i * u}" y="${y + j * 2 * u}" width="${u}" height="${2 * u}"/>` : '')).join('')

const browser = await chromium.launch({ channel: 'chrome' })
const page = await browser.newPage()
/** Reduz o vetor a uma grade: em cada pixel vence a cor que ocupa mais área, com vantagem para os detalhes do rosto. */
const grade = src => page.evaluate(async ({ src, W, H, P, C }) => {
  const img = new Image(); img.src = 'data:image/svg+xml,' + encodeURIComponent(src); await img.decode()
  const g = Object.assign(document.createElement('canvas'), { width: W, height: H }).getContext('2d')
  g.drawImage(img, 0, 0)
  const px = g.getImageData(0, 0, W, H).data, peso = { [C.luz]: 1.5, [C.fundo]: 1.4, [C.sangue]: 1.3 }, linhas = []
  for (let y = 0; y + P <= H; y += P) {
    const linha = []
    for (let x = 0; x < W; x += P) {
      const votos = {}
      for (let j = 0; j < P; j++) for (let i = 0; i < P; i++) {
        const k = ((y + j) * W + x + i) * 4
        const cor = px[k + 3] > 127 ? '#' + [0, 1, 2].map(n => px[k + n].toString(16).padStart(2, '0')).join('') : ''
        votos[cor] = (votos[cor] ?? 0) + (peso[cor] ?? 1)
      }
      linha.push(Object.entries(votos).sort((a, b) => b[1] - a[1])[0][0])
    }
    linhas.push(linha)
  }
  return linhas
}, { src, W, H, P, C })

await mkdir(new URL('wallpapers/', RAIZ), { recursive: true })
for (const [nome, c] of Object.entries(CENAS)) {
  // Nesta grade, a boca pequena da versão calma viraria um "w". Um sorriso mais aberto continua sendo uma curva só.
  const desenho = await grade(svg(c.humor, 0, 0, 0, 0).replace('M206 314 Q225 332 244 314', 'M198 311 Q225 340 252 311'))
  for (const [L, A] of TAMANHOS) {
    const u = Math.round(Math.min(A / c.altura, L * 9 / 16 / c.altura * 1.1, L / 147)), topo = A - Math.min(desenho.length, Math.round(A * 0.92 / u)) * u, esquerda = Math.round(L * c.x - W / P * u / 2)
    const ela = desenho.flatMap((l, j) => l.map((cor, i) => cor ? `<rect x="${esquerda + i * u}" y="${topo + j * u}" width="${u}" height="${u}" fill="${cor}"/>` : '')).join('')
    const t = Math.round(L / 215), letra = Math.round(A / 40), linha = Math.round(letra * 1.6), margem = Math.round(L * 0.045), texto = Math.round(L * 0.085), y = Math.round(A * 0.36)
    const tils = Array.from({ length: Math.ceil(A / linha) }, (_, i) => `<text x="${margem}" y="${(i + 1) * linha}" fill="#5c2f38">~</text>`).join('')
    const y1 = y + 12 * t + 2 * linha, larg = letra * 0.6
    await page.setViewportSize({ width: L, height: A })
    await page.setContent(`<body style="margin:0;background:#140508"><svg style="display:block" width="${L}" height="${A}" shape-rendering="crispEdges" font-family="'FiraCode Nerd Font Mono', Menlo, monospace" font-size="${letra}" xml:space="preserve">
      <rect width="${L}" height="${A}" fill="#140508"/>${tils}
      <g fill="#ff7a85">${titulo(texto, y, t)}</g>
      <text x="${texto}" y="${y1}" fill="#ffeeee">${c.comando}</text>
      <rect x="${texto - larg / 2}" y="${y1 + linha * 1.35 - letra * 1.05}" width="${(c.erro.length + 1) * larg}" height="${letra * 1.4}" fill="#a3001e"/>
      <text x="${texto}" y="${y1 + linha * 1.35}" fill="#ffffff" font-weight="700">${c.erro}</text>${ela}</svg>`)
    await page.evaluate(() => document.fonts.ready)
    await page.screenshot({ path: new URL(`wallpapers/yande-${nome}-${L}x${A}.png`, RAIZ).pathname })
  }
}
await browser.close()
