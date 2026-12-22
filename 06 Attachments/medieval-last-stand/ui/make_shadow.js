// Soft shadow picture for Roblox 9-slice: a big rectangle blurred like CSS box-shadow (sigma = blur / 2).
// 257 px: the element edge sits 64 px in from each side (alpha 0.5 there), the blur runs 64 px out and 64 px in,
// the middle pixel (128) is solid. In Studio: SliceCenter 128,128,129,129, SliceScale = blur / 64, and the picture
// covers the element grown by `blur` on every side. Tint with ImageColor3, strength with ImageTransparency.
const fs = require('fs'), zlib = require('zlib');
const N = 257, E = 64, SIG = 32; // E = blur in texture px, sigma = blur / 2
const erf = x => { const t = 1 / (1 + 0.3275911 * Math.abs(x)); const y = 1 - (((((1.061405429 * t - 1.453152027) * t) + 1.421413741) * t - 0.284496736) * t + 0.254829592) * t * Math.exp(-x * x); return x >= 0 ? y : -y; };
const phi = d => 0.5 * (1 + erf(d / (SIG * Math.SQRT2))); // d = distance inside the element edge
const a1 = x => phi(Math.min(x, N - 1 - x) - E);
const out = Buffer.alloc((N * 4 + 1) * N);
for (let y = 0; y < N; y++) { out[y * (N * 4 + 1)] = 0; for (let x = 0; x < N; x++) { const i = y * (N * 4 + 1) + 1 + x * 4; out[i] = out[i + 1] = out[i + 2] = 255; out[i + 3] = Math.round(Math.min(1, a1(x) * a1(y) / (phi(N / 2 - E) ** 2)) * 255); } }
const crc = b => { let c, t = []; for (let n = 0; n < 256; n++) { c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; t[n] = c >>> 0; } let x = 0xffffffff; for (const v of b) x = t[(x ^ v) & 255] ^ (x >>> 8); return (x ^ 0xffffffff) >>> 0; };
const chunk = (type, data) => { const l = Buffer.alloc(4); l.writeUInt32BE(data.length); const td = Buffer.concat([Buffer.from(type), data]); const c = Buffer.alloc(4); c.writeUInt32BE(crc(td)); return Buffer.concat([l, td, c]); };
const ihdr = Buffer.alloc(13); ihdr.writeUInt32BE(N, 0); ihdr.writeUInt32BE(N, 4); ihdr[8] = 8; ihdr[9] = 6;
fs.writeFileSync('studio/img/soft_shadow.png', Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', ihdr), chunk('IDAT', zlib.deflateSync(out)), chunk('IEND', Buffer.alloc(0))]));
console.log('ok', 'edge alpha', (a1(E) * a1(128) / phi(N / 2 - E) ** 2).toFixed(2));
