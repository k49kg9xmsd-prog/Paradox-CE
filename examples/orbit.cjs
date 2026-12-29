// Generate 200 batches of 40 two-pixel-square samples for orbit.asm.
const fs = require('node:fs')
const { cos, sin, PI, round } = Math
const count = 8000
const points = Buffer.alloc(count * 5)
for (let i = 0; i < count; i++) {
  const t = i * 2 * PI / count
  const u = 3 * t + 0.2
  const v = 53 * t
  const r = 72 + 24 * cos(v)
  const x = round(159 + 1.36 * (r * cos(u) - 12 * sin(v) * sin(u)))
  const y = round(135 + r * sin(u) + 12 * sin(v) * cos(u))
  if (x < 0 || x > 318 || y < 32 || y > 238) throw Error('Point outside plot')
  const light = 0.72 + 0.28 * sin(v)
  const hue = (1 + cos(u - 0.4)) / 2
  const red = round((7 + 24 * hue) * light)
  const green = round((46 - 23 * hue) * light)
  const blue = round(31 * light)
  points.writeUIntLE(0xd40000 + 2 * (320 * y + x), i * 5, 3)
  points.writeUInt16LE((red << 11) | (green << 5) | blue, i * 5 + 3)
}
fs.mkdirSync('build', { recursive: true })
fs.writeFileSync('build/orbit.bin', points)
