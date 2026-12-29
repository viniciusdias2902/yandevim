// Yande as a vector. draw.mjs converts her to the terminal, and wallpaper.mjs, to the desktop.
export const W = 520, H = 506
const QY = 11 // how far her head goes down when she breathes: one square of the terminal
export const C = {
  hair: '#e0405e', strand: '#a3203c', shine: '#ff9db0', skin: '#ffe6dc', shade: '#f0b3a8', blush: '#ff8f9c',
  eye: '#cc1034', deep: '#4a0818', light: '#ffffff', bow: '#fff0f3', fold: '#e8a5b5', outfit: '#5b3542', collar: '#f7dfe4',
  blade: '#dfe3ee', edge: '#a9b0c4', handle: '#7d4a2e', frame: '#0a0508', blazer: '#2f3a5f', lapel: '#46558a', blood: '#ff1f3a',
}
const line = (d, c, w) => `<path d="${d}" fill="none" stroke="${C[c]}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`
const fill = (d, c) => `<path d="${d}" fill="${C[c]}"/>`
const oval = (x, y, rx, ry, c) => `<ellipse cx="${x}" cy="${y}" rx="${rx}" ry="${ry}" fill="${C[c]}"/>`
const both = f => f(168, 1) + f(282, -1)
const heart = (x, y) => fill(`M${x} ${y + 17} L${x - 15} ${y - 3} Q${x - 14} ${y - 17} ${x} ${y - 7} Q${x + 14} ${y - 17} ${x + 15} ${y - 3} z`, 'blush')

const love = x => fill(`M${x} 304 L${x - 35} 260 Q${x - 38} 222 ${x - 17} 222 Q${x - 3} 222 ${x} 242 Q${x + 3} 222 ${x + 17} 222 Q${x + 38} 222 ${x + 35} 260 z`, 'blood') + oval(x - 17, 243, 7, 11, 'light')

const open = (x, extra) => oval(x, 262, 31, 38, 'light') + oval(x, 265, 25, 35, 'eye') + extra + line(`M${x - 32} 240 Q${x} 208 ${x + 32} 240`, 'deep', 12)
const eyes = {
  thrilled: both(love),
  happy: both(x => open(x, oval(x, 252, 18, 19, 'deep') + heart(x, 278) + oval(x - 10, 246, 9, 12, 'light') + oval(x + 13, 284, 5, 7, 'light'))),
  suspicious: both(x => open(x, oval(x, 268, 13, 20, 'deep') + oval(x - 11, 272, 6, 8, 'light')) + `<rect x="${x - 38}" y="204" width="76" height="46" fill="${C.skin}"/>` + line(`M${x - 33} 251 L${x + 33} 251`, 'deep', 12)),
  furious: both((x, s) => open(x, oval(x, 265, 14, 22, 'deep') + oval(x, 265, 5, 8, 'blood')) + line(`M${x - 28 * s} 206 L${x + 24 * s} 222`, 'deep', 9)),
}
const blink = {
  thrilled: both(x => line(`M${x - 28} 274 Q${x} 236 ${x + 28} 274`, 'deep', 11)),
  happy: both(x => line(`M${x - 28} 274 Q${x} 236 ${x + 28} 274`, 'deep', 11)),
  suspicious: both(x => line(`M${x - 30} 262 Q${x} 282 ${x + 30} 262`, 'deep', 11)),
  furious: both((x, s) => line(`M${x - 28 * s} 250 L${x + 28 * s} 268`, 'deep', 12)),
}
const shut = {
  thrilled: line('M200 312 Q225 338 250 312', 'deep', 8),
  happy: line('M206 314 Q225 332 244 314', 'deep', 8),
  suspicious: line('M212 324 Q225 312 238 324', 'deep', 8),
  furious: line('M196 312 Q225 336 254 312', 'deep', 9),
}
const talk = {
  thrilled: fill('M196 306 H254 Q250 344 225 344 Q200 344 196 306 z', 'deep') + oval(225, 334, 14, 8, 'blush'),
  happy: fill('M204 310 H246 Q244 338 225 338 Q206 338 204 310 z', 'deep') + oval(225, 330, 11, 7, 'blush'),
  suspicious: oval(225, 322, 11, 12, 'deep'),
  furious: fill('M188 306 H262 Q254 342 225 342 Q196 342 188 306 z', 'deep') + `<rect x="200" y="307" width="50" height="9" fill="${C.light}"/>`,
}
const lock = 'M100 190 C86 270 98 350 78 440 L112 424 C132 340 122 260 126 200 z'
const mirror = s => `<g transform="translate(450 0) scale(-1 1)">${s}</g>`

const knife = (mood, teacher) => `${fill('M466 376 V112 C436 140 402 200 398 286 V376 z', 'blade')}${fill('M466 376 V112 L452 126 V376 z', 'edge')}
${line('M456 132 C426 168 406 220 403 290 V370', 'light', 9)}
${mood === 'furious' ? fill('M398 376 V268 Q408 296 418 274 Q428 322 440 284 Q448 268 466 300 V376 z', 'blood') : ''}
${fill('M434 376 H466 V486 Q450 496 434 486 z', 'handle')}${oval(450, 392, 5, 7, 'collar')}${oval(450, 472, 5, 7, 'collar')}
${fill('M340 520 C346 474 380 446 414 432 L454 456 C430 478 414 496 412 520 z', teacher ? 'blazer' : 'outfit')}${line('M408 436 L444 464', 'collar', 13)}
${oval(446, 430, 30, 27, 'skin')}${line('M438 420 H470 M438 441 H470', 'shade', 7)}`
// As a teacher she holds a chalk. The knife only comes back when she loses her patience.
const chalk = fill('M340 520 C346 440 372 384 404 352 L450 378 C424 420 414 470 412 520 z', 'blazer') + line('M400 354 L442 380', 'light', 13)
  + fill('M418 232 H440 V312 H418 z', 'light') + fill('M434 232 H440 V312 H434 z', 'edge') + oval(432, 326, 31, 29, 'skin') + line('M420 314 H452 M420 334 H452', 'shade', 7)

// Glasses with no rim on top, so they do not blend with the lashes. When thrilled, she pushes them up to her hair. With the knife in hand, she takes them off.
const worn = both((x, s) => line(`M${x - 41} 258 V282 Q${x - 41} 304 ${x - 18} 304 H${x + 18} Q${x + 41} 304 ${x + 41} 282 V258`, 'frame', 8) + line(`M${x - 41 * s} 262 H${x - 56 * s}`, 'frame', 8)) + fill('M206 260 H244 V271 H206 z', 'frame')
const raised = both(x => `<rect x="${x - 38}" y="112" width="76" height="46" rx="14" fill="${C.shine}" stroke="${C.frame}" stroke-width="9"/>` + line(`M${x - 14} 146 L${x + 6} 124`, 'light', 7)) + fill('M204 128 H246 V139 H204 z', 'frame')
const glasses = mood => ['thrilled', 'furious'].includes(mood) ? '' : worn
const blazer = fill('M112 520 C112 424 160 398 202 386 L225 440 L248 386 C290 398 338 424 338 520 z', 'blazer') + fill('M196 382 L225 414 L254 382 L262 400 L225 500 L188 400 z', 'light')
  + fill('M196 382 L170 396 L172 440 L190 440 L225 516 z M254 382 L280 396 L278 440 L260 440 L225 516 z', 'lapel') + fill('M225 412 L212 426 L219 440 L210 486 L225 506 L240 486 L231 440 L238 426 z', 'blood')

export const svg = (mood, closed, talking, low, teacher) => `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" shape-rendering="crispEdges">
<g transform="translate(0 ${low ? QY : 0})">
${fill('M225 48 C104 44 62 134 66 240 C70 340 54 430 30 520 L420 520 C396 430 380 340 384 240 C388 134 346 44 225 48 z', 'hair')}
${fill('M104 260 C110 350 100 430 84 520 L366 520 C350 430 340 350 346 260 z', 'strand')}
</g>
${fill('M200 340 H250 V396 H200 z', 'shade')}
${teacher ? blazer : `${fill('M112 520 C112 424 160 398 202 386 L225 410 L248 386 C290 398 338 424 338 520 z', 'outfit')}
${fill('M196 382 L225 414 L254 382 L272 392 L238 440 L225 424 L212 440 L178 392 z', 'collar')}
${fill('M225 420 L200 446 L212 462 L225 440 L238 462 L250 446 z', 'blood')}`}
<g transform="translate(0 ${low ? QY : 0})">
${fill('M112 226 C110 300 152 352 225 360 C298 352 340 300 338 226 C336 140 114 140 112 226 z', 'skin')}
${mood === 'furious' ? fill('M112 226 C114 140 336 140 338 226 L330 232 H120 z', 'shade') : ''}
${oval(142, 308, mood === 'thrilled' ? 28 : 20, mood === 'thrilled' ? 14 : 10, 'blush')}${oval(308, 308, mood === 'thrilled' ? 28 : 20, mood === 'thrilled' ? 14 : 10, 'blush')}
${closed ? blink[mood] : eyes[mood]}
${(talking ? talk : shut)[mood]}
${teacher ? glasses(mood) : ''}
${mood === 'furious' ? line('M302 296 L302 322 M316 300 L316 312', 'blood', 9) : ''}
${fill('M94 240 C84 116 146 70 225 68 C304 70 366 116 356 240 L338 196 L322 224 L300 176 L276 208 L250 172 L226 204 L200 172 L176 208 L150 176 L128 224 L112 196 z', 'hair')}
${line('M200 84 L190 160 M250 84 L260 160 M150 104 L138 176 M300 104 L312 176', 'strand', 6)}
${line('M124 138 Q160 112 196 110 M226 108 Q290 110 326 138', 'shine', 13)}
${fill(lock, 'hair')}${mirror(fill(lock, 'hair'))}
${line('M112 230 C106 300 110 360 98 420', 'strand', 6)}${mirror(line('M112 230 C106 300 110 360 98 420', 'strand', 6))}
${line('M222 60 C204 18 250 2 272 38', 'hair', 13)}
${teacher && mood === 'thrilled' ? raised : ''}
${fill('M330 92 L378 48 L392 112 z M330 92 L276 58 L284 116 z', 'bow')}${line('M340 92 L372 76 M320 92 L292 84', 'fold', 8)}${oval(330, 92, 13, 15, 'blood')}
</g>
${teacher && mood !== 'furious' ? chalk : knife(mood, teacher)}
</svg>`
