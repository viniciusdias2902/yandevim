// A Yande em vetor. desenho.mjs a converte para o terminal, e wallpaper.mjs, para a área de trabalho.
export const W = 520, H = 506
const QY = 11 // quanto a cabeça desce quando ela respira: um quadro do terminal
export const C = {
  cabelo: '#e0405e', mecha: '#a3203c', brilho: '#ff9db0', pele: '#ffe6dc', sombra: '#f0b3a8', corado: '#ff8f9c',
  olho: '#cc1034', fundo: '#4a0818', luz: '#ffffff', laco: '#fff0f3', dobra: '#e8a5b5', roupa: '#5b3542', gola: '#f7dfe4',
  lamina: '#dfe3ee', fio: '#a9b0c4', cabo: '#7d4a2e', armacao: '#0a0508', blazer: '#2f3a5f', lapela: '#46558a', sangue: '#ff1f3a',
}
const line = (d, c, w) => `<path d="${d}" fill="none" stroke="${C[c]}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`
const fill = (d, c) => `<path d="${d}" fill="${C[c]}"/>`
const oval = (x, y, rx, ry, c) => `<ellipse cx="${x}" cy="${y}" rx="${rx}" ry="${ry}" fill="${C[c]}"/>`
const both = f => f(168, 1) + f(282, -1)
const heart = (x, y) => fill(`M${x} ${y + 17} L${x - 15} ${y - 3} Q${x - 14} ${y - 17} ${x} ${y - 7} Q${x + 14} ${y - 17} ${x + 15} ${y - 3} z`, 'corado')

const love = x => fill(`M${x} 304 L${x - 35} 260 Q${x - 38} 222 ${x - 17} 222 Q${x - 3} 222 ${x} 242 Q${x + 3} 222 ${x + 17} 222 Q${x + 38} 222 ${x + 35} 260 z`, 'sangue') + oval(x - 17, 243, 7, 11, 'luz')

const open = (x, extra) => oval(x, 262, 31, 38, 'luz') + oval(x, 265, 25, 35, 'olho') + extra + line(`M${x - 32} 240 Q${x} 208 ${x + 32} 240`, 'fundo', 12)
const eyes = {
  amando: both(love),
  feliz: both(x => open(x, oval(x, 252, 18, 19, 'fundo') + heart(x, 278) + oval(x - 10, 246, 9, 12, 'luz') + oval(x + 13, 284, 5, 7, 'luz'))),
  desconfiada: both(x => open(x, oval(x, 268, 13, 20, 'fundo') + oval(x - 11, 272, 6, 8, 'luz')) + `<rect x="${x - 38}" y="204" width="76" height="46" fill="${C.pele}"/>` + line(`M${x - 33} 251 L${x + 33} 251`, 'fundo', 12)),
  furiosa: both((x, s) => open(x, oval(x, 265, 14, 22, 'fundo') + oval(x, 265, 5, 8, 'sangue')) + line(`M${x - 28 * s} 206 L${x + 24 * s} 222`, 'fundo', 9)),
}
const blink = {
  amando: both(x => line(`M${x - 28} 274 Q${x} 236 ${x + 28} 274`, 'fundo', 11)),
  feliz: both(x => line(`M${x - 28} 274 Q${x} 236 ${x + 28} 274`, 'fundo', 11)),
  desconfiada: both(x => line(`M${x - 30} 262 Q${x} 282 ${x + 30} 262`, 'fundo', 11)),
  furiosa: both((x, s) => line(`M${x - 28 * s} 250 L${x + 28 * s} 268`, 'fundo', 12)),
}
const shut = {
  amando: line('M200 312 Q225 338 250 312', 'fundo', 8),
  feliz: line('M206 314 Q225 332 244 314', 'fundo', 8),
  desconfiada: line('M212 324 Q225 312 238 324', 'fundo', 8),
  furiosa: line('M196 312 Q225 336 254 312', 'fundo', 9),
}
const talk = {
  amando: fill('M196 306 H254 Q250 344 225 344 Q200 344 196 306 z', 'fundo') + oval(225, 334, 14, 8, 'corado'),
  feliz: fill('M204 310 H246 Q244 338 225 338 Q206 338 204 310 z', 'fundo') + oval(225, 330, 11, 7, 'corado'),
  desconfiada: oval(225, 322, 11, 12, 'fundo'),
  furiosa: fill('M188 306 H262 Q254 342 225 342 Q196 342 188 306 z', 'fundo') + `<rect x="200" y="307" width="50" height="9" fill="${C.luz}"/>`,
}
const lock = 'M100 190 C86 270 98 350 78 440 L112 424 C132 340 122 260 126 200 z'
const mirror = s => `<g transform="translate(450 0) scale(-1 1)">${s}</g>`

const knife = (mood, teacher) => `${fill('M466 376 V112 C436 140 402 200 398 286 V376 z', 'lamina')}${fill('M466 376 V112 L452 126 V376 z', 'fio')}
${line('M456 132 C426 168 406 220 403 290 V370', 'luz', 9)}
${mood === 'furiosa' ? fill('M398 376 V268 Q408 296 418 274 Q428 322 440 284 Q448 268 466 300 V376 z', 'sangue') : ''}
${fill('M434 376 H466 V486 Q450 496 434 486 z', 'cabo')}${oval(450, 392, 5, 7, 'gola')}${oval(450, 472, 5, 7, 'gola')}
${fill('M340 520 C346 474 380 446 414 432 L454 456 C430 478 414 496 412 520 z', teacher ? 'blazer' : 'roupa')}${line('M408 436 L444 464', 'gola', 13)}
${oval(446, 430, 30, 27, 'pele')}${line('M438 420 H470 M438 441 H470', 'sombra', 7)}`
// De professora ela segura um giz. A faca só volta quando ela se irrita.
const chalk = fill('M340 520 C346 440 372 384 404 352 L450 378 C424 420 414 470 412 520 z', 'blazer') + line('M400 354 L442 380', 'luz', 13)
  + fill('M418 232 H440 V312 H418 z', 'luz') + fill('M434 232 H440 V312 H434 z', 'fio') + oval(432, 326, 31, 29, 'pele') + line('M420 314 H452 M420 334 H452', 'sombra', 7)

// Óculos sem aro em cima, para não se misturar com os cílios. Apaixonada, ela os empurra para o cabelo. Com a faca na mão, ela os tira.
const worn = both((x, s) => line(`M${x - 41} 258 V282 Q${x - 41} 304 ${x - 18} 304 H${x + 18} Q${x + 41} 304 ${x + 41} 282 V258`, 'armacao', 8) + line(`M${x - 41 * s} 262 H${x - 56 * s}`, 'armacao', 8)) + fill('M206 260 H244 V271 H206 z', 'armacao')
const raised = both(x => `<rect x="${x - 38}" y="112" width="76" height="46" rx="14" fill="${C.brilho}" stroke="${C.armacao}" stroke-width="9"/>` + line(`M${x - 14} 146 L${x + 6} 124`, 'luz', 7)) + fill('M204 128 H246 V139 H204 z', 'armacao')
const glasses = mood => ['amando', 'furiosa'].includes(mood) ? '' : worn
const blazer = fill('M112 520 C112 424 160 398 202 386 L225 440 L248 386 C290 398 338 424 338 520 z', 'blazer') + fill('M196 382 L225 414 L254 382 L262 400 L225 500 L188 400 z', 'luz')
  + fill('M196 382 L170 396 L172 440 L190 440 L225 516 z M254 382 L280 396 L278 440 L260 440 L225 516 z', 'lapela') + fill('M225 412 L212 426 L219 440 L210 486 L225 506 L240 486 L231 440 L238 426 z', 'sangue')

export const svg = (mood, closed, talking, low, teacher) => `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" shape-rendering="crispEdges">
<g transform="translate(0 ${low ? QY : 0})">
${fill('M225 48 C104 44 62 134 66 240 C70 340 54 430 30 520 L420 520 C396 430 380 340 384 240 C388 134 346 44 225 48 z', 'cabelo')}
${fill('M104 260 C110 350 100 430 84 520 L366 520 C350 430 340 350 346 260 z', 'mecha')}
</g>
${fill('M200 340 H250 V396 H200 z', 'sombra')}
${teacher ? blazer : `${fill('M112 520 C112 424 160 398 202 386 L225 410 L248 386 C290 398 338 424 338 520 z', 'roupa')}
${fill('M196 382 L225 414 L254 382 L272 392 L238 440 L225 424 L212 440 L178 392 z', 'gola')}
${fill('M225 420 L200 446 L212 462 L225 440 L238 462 L250 446 z', 'sangue')}`}
<g transform="translate(0 ${low ? QY : 0})">
${fill('M112 226 C110 300 152 352 225 360 C298 352 340 300 338 226 C336 140 114 140 112 226 z', 'pele')}
${mood === 'furiosa' ? fill('M112 226 C114 140 336 140 338 226 L330 232 H120 z', 'sombra') : ''}
${oval(142, 308, mood === 'amando' ? 28 : 20, mood === 'amando' ? 14 : 10, 'corado')}${oval(308, 308, mood === 'amando' ? 28 : 20, mood === 'amando' ? 14 : 10, 'corado')}
${closed ? blink[mood] : eyes[mood]}
${(talking ? talk : shut)[mood]}
${teacher ? glasses(mood) : ''}
${mood === 'furiosa' ? line('M302 296 L302 322 M316 300 L316 312', 'sangue', 9) : ''}
${fill('M94 240 C84 116 146 70 225 68 C304 70 366 116 356 240 L338 196 L322 224 L300 176 L276 208 L250 172 L226 204 L200 172 L176 208 L150 176 L128 224 L112 196 z', 'cabelo')}
${line('M200 84 L190 160 M250 84 L260 160 M150 104 L138 176 M300 104 L312 176', 'mecha', 6)}
${line('M124 138 Q160 112 196 110 M226 108 Q290 110 326 138', 'brilho', 13)}
${fill(lock, 'cabelo')}${mirror(fill(lock, 'cabelo'))}
${line('M112 230 C106 300 110 360 98 420', 'mecha', 6)}${mirror(line('M112 230 C106 300 110 360 98 420', 'mecha', 6))}
${line('M222 60 C204 18 250 2 272 38', 'cabelo', 13)}
${teacher && mood === 'amando' ? raised : ''}
${fill('M330 92 L378 48 L392 112 z M330 92 L276 58 L284 116 z', 'laco')}${line('M340 92 L372 76 M320 92 L292 84', 'dobra', 8)}${oval(330, 92, 13, 15, 'sangue')}
</g>
${teacher && mood !== 'furiosa' ? chalk : knife(mood, teacher)}
</svg>`
