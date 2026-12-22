// node studio_spec.js [theme]  (default tex-grunge-scratch)
// Measures screens_<theme>.html with spec_ui.js in headless Edge and writes the Studio import files:
//   studio/spec_<Screen>.json   FigmaUIBuilder spec per screen (image fills keyed by SHA1 of the file)
//   studio/img/<sha1>.png|jpg   every picture used, once
//   studio/images.json          sha1 -> { file, w, h }
// Window borders: the drawn border is cut into one 9-slice picture shared by every window (crisp at any size,
// and Roblox's 1024 px image limit never shrinks it).
const fs = require('fs'), path = require('path'), crypto = require('crypto'), { execFileSync } = require('child_process');
const { readPNG, writePNG } = require('../../mamba-ui/px');
const DIR = __dirname, OUT = path.join(DIR, 'studio'), IMG = path.join(OUT, 'img');
const EDGE = 'C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe';
const theme = process.argv[2] || 'tex-grunge-scratch';
fs.mkdirSync(IMG, { recursive: true });

const page = path.join(DIR, '_spec.html');
fs.writeFileSync(page, fs.readFileSync(path.join(DIR, 'screens_' + theme + '.html'), 'utf8')
  .replace('</body>', '<pre id="spec"></pre><pre id="images"></pre><script>' + fs.readFileSync(path.join(DIR, 'spec_ui.js'), 'utf8') + '</script></body>'));
const tmp = path.join(process.env.TEMP, 'mls-spec-edge');
const dom = require('./edge_dump')('file:///' + page.replace(/\\/g, '/'), ['--user-data-dir=' + tmp, '--window-size=1920,1080', '--force-device-scale-factor=1', '--virtual-time-budget=90000', '--allow-file-access-from-files']);
fs.unlinkSync(page);
const grab = id => { const m = dom.match(new RegExp('<pre id="' + id + '">([\\s\\S]*?)</pre>')); return m && m[1].trim() ? JSON.parse(m[1].replace(/&quot;/g, '"').replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&amp;/g, '&')) : null; };
const specs = grab('spec'), images = grab('images');
if (!specs) { console.error('no spec output'); process.exit(1); }
if (specs.error) { console.error(specs.error); process.exit(1); }

// data URLs -> files keyed by SHA1
const keyToHash = {}, meta = {};
for (const [k, url] of Object.entries(images)) {
  const m = url.match(/^data:image\/(png|jpeg|webp);base64,(.*)$/);
  if (!m) { console.warn('skipped image', k, url.slice(0, 40)); continue; }
  const bytes = Buffer.from(m[2], 'base64'), ext = m[1] === 'jpeg' ? 'jpg' : m[1];
  const hash = crypto.createHash('sha1').update(bytes).digest('hex');
  fs.writeFileSync(path.join(IMG, hash + '.' + ext), bytes);
  let w = 0, h = 0;
  if (ext === 'png') { w = bytes.readUInt32BE(16); h = bytes.readUInt32BE(20); }
  else { for (let i = 2; i < bytes.length;) { const mk = bytes[i + 1], len = bytes.readUInt16BE(i + 2); if (mk >= 0xc0 && mk <= 0xc2) { h = bytes.readUInt16BE(i + 5); w = bytes.readUInt16BE(i + 7); break; } i += 2 + len; } }
  keyToHash[k] = hash; meta[hash] = { file: hash + '.' + ext, w, h };
}

// the 9-slice border: cut from the first window border found (drawn at 2x)
let slice = null;
const C = 2 * 118, MID = 16; // corner region (2x px) and the middle strip that stretches
function makeSlice(hash) {
  const p = readPNG(path.join(IMG, meta[hash].file)), S = 2 * C + MID, d = Buffer.alloc(S * S * 4);
  const copy = (sx, sy, dx, dy, w, h) => { for (let y = 0; y < h; y++) p.data.copy(d, ((dy + y) * S + dx) * 4, ((sy + y) * p.w + sx) * 4, ((sy + y) * p.w + sx + w) * 4); };
  const mx = Math.floor(p.w / 2 - MID / 2), my = Math.floor(p.h / 2 - MID / 2);
  copy(0, 0, 0, 0, C, C); copy(p.w - C, 0, C + MID, 0, C, C); copy(0, p.h - C, 0, C + MID, C, C); copy(p.w - C, p.h - C, C + MID, C + MID, C, C);
  copy(mx, 0, C, 0, MID, C); copy(mx, p.h - C, C, C + MID, MID, C); copy(0, my, 0, C, C, MID); copy(p.w - C, my, C + MID, C, C, MID);
  copy(mx, my, C, C, MID, MID);
  const file = path.join(IMG, '_slice.png'); writePNG(file, { w: S, h: S, data: d });
  const bytes = fs.readFileSync(file), sh = crypto.createHash('sha1').update(bytes).digest('hex');
  fs.renameSync(file, path.join(IMG, sh + '.png')); meta[sh] = { file: sh + '.png', w: S, h: S };
  return { hash: sh, sc: [C, C, C + MID, C + MID], ss: 0.5 };
}
const used = new Set();
function walk(n) {
  for (const f of n.fills || []) if (f.img) { f.hash = keyToHash[f.img]; delete f.img; }
  if (n.border) {
    if (!slice) slice = makeSlice(n.fills[0].hash);
    n.fills = [{ t: 'IMAGE', o: 1, hash: slice.hash, mode: 'SLICE', sc: slice.sc, ss: slice.ss }];
    delete n.border;
  }
  for (const f of n.fills || []) if (f.hash) used.add(f.hash);
  (n.k || []).forEach(walk);
}
let total = 0;
for (const s of specs) {
  walk(s);
  const count = (n => 1 + (n.k || []).reduce((a, c) => a + count(c), 0)); const c = count(s); total += c;
  fs.writeFileSync(path.join(OUT, 'spec_' + s.n + '.json'), JSON.stringify(s));
  console.log(s.n.padEnd(18), c, 'nodes');
}
// keep only pictures the specs use
for (const f of fs.readdirSync(IMG)) { const h = f.split('.')[0]; if (!used.has(h)) fs.unlinkSync(path.join(IMG, f)); }
const usedMeta = {}; for (const h of used) usedMeta[h] = meta[h];
fs.writeFileSync(path.join(OUT, 'images.json'), JSON.stringify(usedMeta, null, 1));
fs.writeFileSync(path.join(OUT, 'screens.json'), JSON.stringify(specs.map(s => s.n)));
console.log('total', total, 'nodes,', used.size, 'pictures,', Math.round([...used].reduce((a, h) => a + fs.statSync(path.join(IMG, meta[h].file)).size, 0) / 1024), 'KB');
