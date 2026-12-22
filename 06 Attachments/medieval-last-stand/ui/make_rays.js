// Soft light rays for the crate reveal: white with alpha, fades out to the edge (no square corners). Tint and spin in Studio.
const fs = require('fs'), zlib = require('zlib');
const N = 512, RAYS = 12, out = Buffer.alloc((N * 4 + 1) * N);
for (let y = 0; y < N; y++) {
  out[y * (N * 4 + 1)] = 0;
  for (let x = 0; x < N; x++) {
    const dx = (x + 0.5) / N * 2 - 1, dy = (y + 0.5) / N * 2 - 1, r = Math.hypot(dx, dy), a = Math.atan2(dy, dx);
    // 12 straight bars of even width (like the design), from near the middle out to the edge, soft sides and ends
    let ray = 0;
    for (let k = 0; k < RAYS; k++) {
      const ang = k * Math.PI * 2 / RAYS, along = dx * Math.cos(ang) + dy * Math.sin(ang), across = Math.abs(-dx * Math.sin(ang) + dy * Math.cos(ang));
      if (along <= 0) continue;
      const side = Math.min(1, Math.max(0, (0.042 - across) / 0.012));      // bar half-width 0.042 of the half size, 0.012 soft edge
      const ends = Math.min(1, Math.max(0, (along - 0.18) / 0.08)) * Math.min(1, Math.max(0, (0.97 - along) / 0.12));
      ray = Math.max(ray, side * ends);
    }
    const core = Math.max(0, 1 - r / 0.3) ** 2 * 0.3;          // soft glow in the middle
    const alpha = Math.min(1, ray * 0.85 + core);
    const i = y * (N * 4 + 1) + 1 + x * 4;
    out[i] = out[i + 1] = out[i + 2] = 255; out[i + 3] = Math.round(alpha * 255);
  }
}
const crc = (b) => { let c, t = []; for (let n = 0; n < 256; n++) { c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; t[n] = c >>> 0; } let x = 0xffffffff; for (const v of b) x = t[(x ^ v) & 255] ^ (x >>> 8); return (x ^ 0xffffffff) >>> 0; };
const chunk = (type, data) => { const l = Buffer.alloc(4); l.writeUInt32BE(data.length); const td = Buffer.concat([Buffer.from(type), data]); const c = Buffer.alloc(4); c.writeUInt32BE(crc(td)); return Buffer.concat([l, td, c]); };
const ihdr = Buffer.alloc(13); ihdr.writeUInt32BE(N, 0); ihdr.writeUInt32BE(N, 4); ihdr[8] = 8; ihdr[9] = 6;
fs.writeFileSync('studio/img/rays_bars.png', Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', ihdr), chunk('IDAT', zlib.deflateSync(out)), chunk('IEND', Buffer.alloc(0))]));
console.log('ok');
