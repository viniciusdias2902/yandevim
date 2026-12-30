// The compression of the animations. lua/yandevim/film.lua does the opposite.
//
// A binary range coder, as in LZMA: each yes-or-no question has a probability that adapts to the answers it has seen.
// A picture is split into 8x8 blocks. A block may be the same as in the picture before. If it is not, each point is guessed
// from the ones around it and from the picture before, and only a wrong guess costs a color.
export class Coder {
  constructor() { this.low = 0; this.range = 0xffffffff; this.cache = 0; this.size = 1; this.out = [] }
  shift() {
    if (this.low < 0xff000000 || this.low >= 0x100000000) {
      const carry = this.low >= 0x100000000 ? 1 : 0
      let c = this.cache
      do { this.out.push((c + carry) & 255); c = 255 } while (--this.size)
      this.cache = Math.floor(this.low / 0x1000000) & 255
    }
    this.size++
    this.low = (this.low % 0x1000000) * 256
  }
  bit(probs, i, v) {
    const p = probs[i], bound = Math.floor(this.range / 4096) * p
    if (v) { this.low += bound; this.range -= bound; probs[i] = p - (p >> 5) } else { this.range = bound; probs[i] = p + ((4096 - p) >> 5) }
    while (this.range < 0x1000000) { this.range *= 256; this.shift() }
  }
  end() { for (let i = 0; i < 5; i++) this.shift(); return Buffer.from(this.out) }
}

// What is known about a point before it: which neighbors agree with each other. 0 to 63 is a color.
export const models = () => ({ same: new Uint16Array(8).fill(2048), guess: new Uint16Array(4 * 512).fill(2048), color: new Uint16Array(64 * 64).fill(2048) })

/** Codes the rectangle x0, y0, w, h of `now`, which is Z points wide, knowing `before`. */
export function picture(c, m, now, before, Z, x0, y0, w, h) {
  const at = (p, x, y) => x < x0 || y < y0 || x >= x0 + w ? 0 : p[y * Z + x]
  const changed = new Uint8Array(Math.ceil(w / 8) + 1)
  for (let by = 0; by < h; by += 8) {
    let left = 0
    for (let bx = 0, b = 0; bx < w; bx += 8, b++) {
      const ex = Math.min(bx + 8, w), ey = Math.min(by + 8, h)
      let diff = 0
      for (let y = by; y < ey && !diff; y++) for (let x = bx; x < ex; x++) if (now[(y0 + y) * Z + x0 + x] !== before[(y0 + y) * Z + x0 + x]) { diff = 1; break }
      c.bit(m.same, left + changed[b] * 2 + changed[b + 1] * 4, diff); left = changed[b] = diff
      if (!diff) continue
      for (let y = y0 + by; y < y0 + ey; y++) for (let x = x0 + bx; x < x0 + ex; x++) {
        const v = now[y * Z + x], P = before[y * Z + x], W = at(now, x - 1, y), N = at(now, x, y - 1), NW = at(now, x - 1, y - 1), NE = at(now, x + 1, y - 1)
        // The block to the right is not known yet, except for the lines of the blocks above
        const E = y === y0 + by || x + 1 < x0 + ex ? NE : N
        const PW = at(before, x - 1, y), PN = at(before, x, y - 1), PE = x + 1 < x0 + w ? before[y * Z + x + 1] : 0, PS = y + 1 < y0 + h ? before[(y + 1) * Z + x] : 0
        const k = (P === W) | (P === N) << 1 | (W === N) << 2 | (W === NW) << 3 | (N === NW) << 4 | (N === E) << 5 | (PW === W) << 6 | (PN === N) << 7 | (P === PE && P === PS) << 8
        // Guesses, best first, without repeating one
        let tried = 0, hit = 0
        const list = PW === W && PN === N ? [P, W, N, PE, PS, E] : [W, N, P, PW, PN, E], seen = []
        for (const g of list) {
          if (seen.includes(g)) continue
          seen.push(g)
          c.bit(m.guess, tried * 512 + k, v === g ? 0 : 1)
          if (v === g) { hit = 1; break }
          if (++tried === 4) break
        }
        if (!hit) { let n = 1; for (let i = 5; i >= 0; i--) { const b = v >> i & 1; c.bit(m.color, W * 64 + n, b); n = n * 2 + b } }
      }
    }
  }
}
