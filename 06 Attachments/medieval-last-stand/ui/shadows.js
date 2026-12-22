// node shadows.js [theme]  -> studio/shadows.json
// The Studio spec keeps only hard outlines. This reads the soft effects the design draws with CSS and matches them
// to spec elements by position, so Studio can add them:
//   box-shadow with blur (drop shadows under plates, cards, windows, the gold glow on picked cards)
//   text-shadow (the countdown digit's dark red shadow, small shadows under labels)
// Output: { Screen: [ { name, parent, x, y, w, h, kind: "box"|"text", shadows: [{x, y, blur, spread, c, a}] } ] }
const fs = require('fs'), path = require('path'), { execFileSync } = require('child_process');
const DIR = __dirname, EDGE = 'C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe';
const theme = process.argv[2] || 'tex-grunge-scratch';

const probe = `
(() => {
  const col = s => { const v = s.match(/[\\d.]+/g).map(Number); return { c: v.slice(0, 3).map(x => Math.round(x).toString(16).padStart(2, '0')).join(''), a: v.length > 3 ? v[3] : 1 }; };
  const split = s => { const out = []; let d = 0, cur = ''; for (const ch of s) { if (ch === '(') d++; if (ch === ')') d--; if (ch === ',' && !d) { out.push(cur.trim()); cur = ''; } else cur += ch; } if (cur.trim()) out.push(cur.trim()); return out; };
  const parse = s => (!s || s === 'none') ? [] : split(s).map(p => { const c = col((p.match(/rgba?\\([^)]*\\)/) || ['rgb(0,0,0)'])[0]); const n = (p.replace(/rgba?\\([^)]*\\)/, '').match(/-?[\\d.]+px/g) || []).map(parseFloat).concat([0, 0, 0, 0]); return { x: n[0], y: n[1], blur: n[2], spread: n[3], c: c.c, a: c.a, inset: /inset/.test(p) }; });
  const out = {};
  for (const screen of document.querySelectorAll('.screen')) {
    const sr = screen.getBoundingClientRect(), list = [];
    for (const el of screen.querySelectorAll('*')) {
      const cs = getComputedStyle(el); if (cs.display === 'none') continue;
      const r = el.getBoundingClientRect();
      const box = parse(cs.boxShadow).filter(s => !s.inset && (s.blur > 0 || s.x || s.y));
      const text = parse(cs.textShadow).filter(s => s.blur > 0 || s.x || s.y);
      if (box.length) list.push({ kind: 'box', x: r.left - sr.left, y: r.top - sr.top, w: r.width, h: r.height, shadows: box, radius: parseFloat(cs.borderTopLeftRadius) || 0 });
      if (text.length) { const rg = document.createRange(); rg.selectNodeContents(el); const tr = rg.getBoundingClientRect(); list.push({ kind: 'text', x: tr.left - sr.left, y: tr.top - sr.top, w: tr.width, h: tr.height, text: el.textContent.trim(), shadows: text }); }
    }
    out[screen.id] = list;
  }
  document.getElementById('shadowsOut').textContent = JSON.stringify(out);
})();`;

const page = path.join(DIR, '_shadows.html');
fs.writeFileSync(page, fs.readFileSync(path.join(DIR, 'screens_' + theme + '.html'), 'utf8')
  .replace('</body>', '<pre id="shadowsOut"></pre><script>' + probe + '</script></body>'));
const dom = require('./edge_dump')('file:///' + page.replace(/\\/g, '/'), ['--user-data-dir=' + path.join(process.env.TEMP, 'mls-shadow-edge'), '--window-size=1920,1080', '--force-device-scale-factor=1', '--virtual-time-budget=20000', '--allow-file-access-from-files']);
fs.unlinkSync(page);
const m = dom.match(/<pre id="shadowsOut">([\s\S]*?)<\/pre>/);
const found = JSON.parse(m[1].replace(/&quot;/g, '"').replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&amp;/g, '&'));

// match to spec elements by box (text shadows match the text node, whose spec box is 10% wider than the text)
const result = {};
let matched = 0, missed = 0;
for (const [screen, list] of Object.entries(found)) {
  const specFile = path.join(DIR, 'studio', 'spec_' + screen + '.json');
  if (!fs.existsSync(specFile)) continue;
  const nodes = [];
  const walk = (n, ox, oy, parent) => { const ax = ox + (n.x || 0), ay = oy + (n.y || 0); nodes.push({ name: n.n, parent, x: ax, y: ay, w: n.w, h: n.h, text: n.t === 'TEXT' ? n.s : null }); for (const c of n.k || []) walk(c, ax, ay, n.n); };
  walk(JSON.parse(fs.readFileSync(specFile, 'utf8')), 0, 0, '');
  result[screen] = [];
  for (const e of list) {
    let best = null, bestD = 1e9;
    for (const n of nodes) {
      if (e.kind === 'text' && n.text !== e.text) continue;
      const d = e.kind === 'text' ? Math.abs((n.x + n.w / 2) - (e.x + e.w / 2)) + Math.abs(n.y - e.y) * 0.2
        : Math.abs(n.x - e.x) + Math.abs(n.y - e.y) + Math.abs(n.w - e.w) + Math.abs(n.h - e.h);
      if (d < bestD) { bestD = d; best = n; }
    }
    if (best && bestD < (e.kind === 'text' ? 40 : 6)) { matched++; result[screen].push({ name: best.name, parent: best.parent, kind: e.kind, radius: e.radius || 0, shadows: e.shadows }); }
    else { missed++; console.log('no match', screen, e.kind, JSON.stringify(e).slice(0, 140)); }
  }
}
fs.writeFileSync(path.join(DIR, 'studio', 'shadows.json'), JSON.stringify(result, null, 1));
console.log('matched', matched, 'missed', missed);
for (const [s, l] of Object.entries(result)) console.log(s, l.length, [...new Set(l.map(e => e.shadows.map(x => `${x.x},${x.y},${x.blur},${x.spread} #${x.c}/${x.a}`).join(' + ')))].join(' | '));
