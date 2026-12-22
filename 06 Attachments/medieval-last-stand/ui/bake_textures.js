// Bakes the ui-resources.com textures into the UI's own colours (no blend modes needed in Figma or Studio).
// node bake_textures.js -> textures/baked_*.png
// Step 1: headless Edge screenshots each source (png/webp) at the target size (cover crop) = plain RGB PNG.
// Step 2: Node normalises brightness and maps it between a dark and a light colour of the UI palette.
const fs = require('fs'), path = require('path'), { execFileSync } = require('child_process');
const { readPNG, writePNG } = require('../../mamba-ui/px');
const D = path.join(__dirname, 'textures');
const edge = 'C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe';

// name, source, width, height, dark rgb, light rgb, gamma, texture amount (0 = flat), top-to-bottom shade
const JOBS = [
  ['baked_bg_grunge', 'bg_grunge.png', 1440, 800, [12, 9, 7], [70, 55, 42], 1.0, 1.0, 0.25],
  ['baked_bg_stone', 'bg_stone.png', 1440, 800, [12, 9, 7], [64, 52, 41], 1.2, 0.9, 0.25],
  ['baked_btn_scratch', 'btn_scratch.webp', 700, 140, [88, 14, 21], [196, 58, 64], 1.0, 0.75, 0.3],
  ['baked_btn_brushed', 'btn_brushed.webp', 700, 140, [88, 14, 21], [196, 58, 64], 1.0, 0.75, 0.3],
  ['baked_card_metal', 'card_metal.png', 600, 600, [9, 50, 118], [38, 110, 196], 1.0, 0.55, 0.35],
  ['baked_plate_metal', 'card_metal.png', 700, 140, [24, 21, 19], [70, 62, 54], 1.0, 0.6, 0.3],
];

for (const [name, src, W, H, dark, light, gamma, amt, shade] of JOBS) {
  const raw = path.join(D, '_raw_' + name + '.png'), html = path.join(D, '_raw.html');
  fs.writeFileSync(html, `<!doctype html><html><body style="margin:0;overflow:hidden"><img src="${src}" style="width:${W}px;height:${H}px;object-fit:cover;display:block"></body></html>`);
  if (fs.existsSync(raw)) fs.unlinkSync(raw);
  try {
    execFileSync(edge, ['--headless=new', '--disable-gpu', '--hide-scrollbars', '--force-device-scale-factor=1', `--window-size=${W},${H}`, '--virtual-time-budget=4000',
      '--allow-file-access-from-files', '--screenshot=' + raw, 'file:///' + html.replace(/\\/g, '/')], { stdio: 'ignore', timeout: 60000 });
  } catch (e) { /* Edge exits non-zero after a screenshot sometimes */ }
  const p = readPNG(raw), n = p.w * p.h, L = new Float32Array(n);
  for (let i = 0; i < n; i++) L[i] = (0.299 * p.data[i * 4] + 0.587 * p.data[i * 4 + 1] + 0.114 * p.data[i * 4 + 2]) / 255;
  const sorted = Float32Array.from(L).sort(), lo = sorted[Math.floor(n * 0.02)], hi = sorted[Math.floor(n * 0.98)];
  const out = Buffer.alloc(n * 4);
  for (let y = 0; y < p.h; y++) for (let x = 0; x < p.w; x++) {
    const i = y * p.w + x;
    let t = Math.min(1, Math.max(0, (L[i] - lo) / Math.max(0.01, hi - lo)));
    t = 0.5 + (Math.pow(t, gamma) - 0.5) * amt;
    const v = 1 - shade * (y / p.h);
    for (let k = 0; k < 3; k++) out[i * 4 + k] = Math.round((dark[k] + (light[k] - dark[k]) * t) * v);
    out[i * 4 + 3] = 255;
  }
  writePNG(path.join(D, name + '.png'), { w: p.w, h: p.h, data: out });
  fs.unlinkSync(raw);
  console.log(name, p.w + 'x' + p.h, fs.statSync(path.join(D, name + '.png')).size);
}
fs.rmSync(path.join(D, '_raw.html'), { force: true });
