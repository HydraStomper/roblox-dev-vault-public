// layoutify.js: finds lists and grids in the Studio specs that exportStudio writes, and marks them for FigmaUIBuilder.
// Usage: node layoutify.js <studioDir>   (reads spec_raw_<Name>.json, first copying spec_<Name>.json there if missing,
// and writes spec_<Name>.json plus layout_report.txt)
//
// A group is repeated layers in one parent, evenly spaced:
//   grid             same size, at least 2 columns and 2 rows, filled row by row
//   vertical list    same x and width, equal gaps (3+ items, or 2 with a shared name start such as "CartItem")
//   horizontal list  same y and height, equal gaps (same rule)
// Each group is moved into a new wrapper frame ("<Name>List" / "<Name>Grid") with node.layout set. Content lists
// (rows, cards) become ScrollingFrames that grow into the free space below or to the right of them inside their panel.
const fs = require('fs'), path = require('path');
const dir = process.argv[2];
const T = 1.5, PAD = 6;
const near = (a, b, t = T) => Math.abs(a - b) <= t;
const r2 = v => Math.round(v * 100) / 100;
const report = [];

function prefixOf(names) {
  let p = names[0];
  for (const n of names) { let i = 0; while (i < p.length && i < n.length && p[i] === n[i]) i++; p = p.slice(0, i); }
  // cut back to a whole word (PascalCase boundary) when it ends mid-word, and drop trailing digits
  const next = names[0][p.length];
  if (next !== undefined && !/[A-Z0-9]/.test(next)) { const m = p.match(/^(.*?)[A-Z][a-z]*$/); p = m ? m[1] : ''; }
  p = p.replace(/\d+$/, '');
  return p.length >= 3 ? p : '';
}
function suffixOf(names) {
  const rev = names.map(n => n.split('').reverse().join(''));
  let s = rev[0]; for (const n of rev) { let i = 0; while (i < s.length && i < n.length && s[i] === n[i]) i++; s = s.slice(0, i); }
  s = s.split('').reverse().join('');
  const m = s.match(/[A-Z][a-z]+$/); // a whole trailing word such as "Tab" or "Button"
  return m && m[0].length >= 3 ? m[0] : '';
}
// a real list: same-size items, or items named alike; spaced close together; not tiny icons
function isList(items, gap, along) {
  const sameSize = items.every(i => near(i.w, items[0].w) && near(i.h, items[0].h));
  const named = prefixOf(items.map(i => i.n)) || suffixOf(items.map(i => i.n));
  if (!sameSize && !named) return false;
  if (items.length < 3 && !(sameSize && named)) return false;
  if (items.every(i => i.w < 48 && i.h < 48)) return false;
  const size = Math.max(...items.map(i => i[along]));
  return gap <= Math.max(size, 40);
}

// maximal runs of items (sorted along the axis) with one constant gap
function runs(items, pos, size) {
  const out = []; let cur = [], gap = null;
  const close = () => { if (cur.length >= 2) out.push({ items: cur, gap }); };
  for (const it of items) {
    if (!cur.length) { cur = [it]; continue; }
    const prev = cur[cur.length - 1], g = it[pos] - (prev[pos] + prev[size]);
    if (g < -0.5) { close(); cur = [it]; gap = null; continue; }
    if (cur.length === 1) { gap = g; cur.push(it); }
    else if (near(g, gap)) cur.push(it);
    else { close(); cur = [prev, it]; gap = g; }
  }
  close();
  return out;
}

function cluster(vals) { const s = [...vals].sort((a, b) => a - b), out = []; for (const v of s) if (!out.length || !near(v, out[out.length - 1])) out.push(v); return out; }

function findGrid(items) {
  const xs = cluster(items.map(i => i.x)), ys = cluster(items.map(i => i.y));
  if (xs.length < 2 || ys.length < 2) return null;
  const w = items[0].w, h = items[0].h;
  const gx = xs[1] - xs[0] - w, gy = ys[1] - ys[0] - h;
  if (gx < -0.5 || gy < -0.5) return null;
  for (let i = 1; i < xs.length; i++) if (!near(xs[i] - xs[i - 1] - w, gx)) return null;
  for (let i = 1; i < ys.length; i++) if (!near(ys[i] - ys[i - 1] - h, gy)) return null;
  const cell = new Map();
  for (const it of items) {
    const c = xs.findIndex(v => near(v, it.x)), r = ys.findIndex(v => near(v, it.y));
    const k = r * xs.length + c; if (cell.has(k)) return null; cell.set(k, it);
  }
  // filled row by row, holes only at the end
  const n = items.length; for (let k = 0; k < n; k++) if (!cell.has(k)) return null;
  return { kind: 'grid', items: [...cell.keys()].sort((a, b) => a - b).map(k => cell.get(k)), cols: xs.length, gx, gy, cw: w, ch: h };
}

const box = items => {
  const x = Math.min(...items.map(i => i.x)), y = Math.min(...items.map(i => i.y));
  return { x, y, r: Math.max(...items.map(i => i.x + i.w)), b: Math.max(...items.map(i => i.y + i.h)) };
};
const overlaps = (a, b) => a.x < b.r - 0.5 && a.x + a.w > b.x + 0.5 && a.y < b.b - 0.5 && a.y + a.h > b.y + 0.5;

function groupsOf(node) {
  // component masters and variants are a design sheet, not a list
  const kids = (node.k || []).filter(c => c.t !== 'TEXT' && c.t !== 'COMPONENT' && !c.hid && c.w >= 8 && c.h >= 8 && !c.rot);
  const used = new Set(), found = [];
  const take = g => { g.items.forEach(i => used.add(i)); found.push(g); };
  const free = arr => arr.filter(i => !used.has(i));
  // grids: same size
  const bySize = new Map();
  for (const c of kids) { const k = Math.round(c.w / 3) + 'x' + Math.round(c.h / 3); (bySize.get(k) || bySize.set(k, []).get(k)).push(c); }
  for (const arr of bySize.values()) if (arr.length >= 4) { const g = findGrid(arr); if (g && !(g.cw < 48 && g.ch < 48) && g.gx <= Math.max(g.cw, 40) && g.gy <= Math.max(g.ch, 40)) take(g); }
  // vertical lists: same x and width
  const byCol = new Map();
  for (const c of free(kids)) { const k = Math.round(c.x / 3) + ':' + Math.round(c.w / 3); (byCol.get(k) || byCol.set(k, []).get(k)).push(c); }
  for (const arr of byCol.values()) for (const r of runs(free(arr).sort((a, b) => a.y - b.y), 'y', 'h'))
    if (isList(r.items, r.gap, 'h')) take({ kind: 'list', dir: 'V', items: r.items, gap: r.gap });
  // horizontal lists: same y and height
  const byRow = new Map();
  for (const c of free(kids)) { const k = Math.round(c.y / 3) + ':' + Math.round(c.h / 3); (byRow.get(k) || byRow.set(k, []).get(k)).push(c); }
  for (const arr of byRow.values()) for (const r of runs(free(arr).sort((a, b) => a.x - b.x), 'x', 'w'))
    if (isList(r.items, r.gap, 'w')) take({ kind: 'list', dir: 'H', items: r.items, gap: r.gap });
  // a group must not share its area with any other layer of the parent (it would change what sits on top)
  return found.filter(g => { const b = box(g.items); return !(node.k || []).some(c => !g.items.includes(c) && overlaps(c, b)); });
}

function wantsScroll(g) {
  const it = g.items[0];
  if (/Toast/.test(it.n)) return false; // a toast stack, newest on top, never scrolls
  if (g.kind === 'grid') return g.ch >= 60;
  if (g.dir === 'V') return it.w >= 150 && it.h >= 30;
  return it.h >= 120 && it.w >= 120 && !/^App/.test(it.n);
}

function apply(node, depth, screen, trail) {
  for (const c of node.k || []) apply(c, depth + 1, screen, trail + '/' + node.n);
  if (!node.k || node.t === 'TEXT') return;
  for (const g of groupsOf(node)) {
    const b = box(g.items), scroll = wantsScroll(g);
    let x = b.x, y = b.y, r = b.r, bot = b.b;
    if (scroll && depth > 0) { // grow into the free space of the panel
      const others = node.k.filter(c => !g.items.includes(c) && !c.hid);
      if (g.kind === 'grid' || g.dir === 'V') {
        const below = others.filter(c => c.y >= b.b - 1 && c.x < b.r && c.x + c.w > b.x).map(c => c.y - Math.max(PAD * 2, g.gap || g.gy || 0));
        bot = Math.max(b.b, below.length ? Math.min(...below) : node.h - Math.max(b.x, PAD));
      } else {
        const right = others.filter(c => c.x >= b.r - 1 && c.y < b.b && c.y + c.h > b.y).map(c => c.x - Math.max(PAD * 2, g.gap || 0));
        r = Math.max(b.r, right.length ? Math.min(...right) : node.w - Math.max(b.y, PAD));
      }
    }
    const pad = scroll ? PAD : 0;
    x -= pad; y -= pad; r += pad; bot += pad;
    const base = prefixOf(g.items.map(i => i.n)) || suffixOf(g.items.map(i => i.n)) || 'Item';
    let name = base + (g.kind === 'grid' ? 'Grid' : 'List'); while (node.k.some(c => c.n === name)) name += 'X';
    const wrap = { n: name, t: 'FRAME', x: r2(x), y: r2(y), w: r2(r - x), h: r2(bot - y), k: [] };
    wrap.layout = g.kind === 'grid'
      ? { kind: 'grid', cols: g.cols, cw: g.cw, ch: g.ch, gx: r2(g.gx), gy: r2(g.gy), scroll, pad }
      : { kind: 'list', dir: g.dir, gap: r2(g.gap), scroll, pad };
    const ordered = g.kind === 'grid' ? g.items : g.items.slice().sort((p, q) => g.dir === 'V' ? p.y - q.y : p.x - q.x);
    ordered.forEach((it, i) => { it.lo = i + 1; it.x = r2(it.x - x); it.y = r2(it.y - y); wrap.k.push(it); });
    const at = node.k.indexOf(g.items.reduce((m, it) => node.k.indexOf(it) < node.k.indexOf(m) ? it : m));
    node.k = node.k.filter(c => !g.items.includes(c));
    node.k.splice(Math.min(at, node.k.length), 0, wrap);
    report.push(`${screen}${trail}/${node.n} -> ${name}: ${g.kind}${g.dir ? ' ' + g.dir : ''} x${g.items.length}${scroll ? ' SCROLL' : ''} [${ordered.map(i => i.n).slice(0, 3).join(', ')}${ordered.length > 3 ? ', ...' : ''}]`);
  }
}

const idx = JSON.parse(fs.readFileSync(path.join(dir, 'spec_index.json')));
for (const s of idx.screens) {
  const raw = path.join(dir, 'spec_raw_' + s.name + '.json'), out = path.join(dir, 'spec_' + s.name + '.json');
  // a fresh export (no "laid" mark) becomes the new raw copy; running again re-reads the raw copy
  if (!JSON.parse(fs.readFileSync(out)).laid) fs.copyFileSync(out, raw);
  const spec = JSON.parse(fs.readFileSync(raw));
  apply(spec, 0, s.name, '');
  spec.laid = 1;
  fs.writeFileSync(out, JSON.stringify(spec));
}
fs.writeFileSync(path.join(dir, 'layout_report.txt'), report.join('\n'));
console.log(report.length + ' groups\n' + report.join('\n'));
