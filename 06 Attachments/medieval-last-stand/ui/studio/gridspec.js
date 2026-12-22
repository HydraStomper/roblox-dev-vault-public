// Exact card size and gaps of each scroll list, from the design spec (design px).
const fs = require('fs');
const lists = [['Loadout', /^Weapon(\d+)Button$/], ['Locker', /^Armor(\d+)Button$/], ['Settings', /^Setting(\d+)$/], ['Mastery', /^Weapon(\d+)Button$/], ['ResultsEliminated', /^Mastery(\d+)$/], ['ResultsVictory', /^Mastery(\d+)$/]];
const out = [];
for (const [s, re] of lists) {
  const spec = JSON.parse(fs.readFileSync('spec_' + s + '.json', 'utf8'));
  const items = [];
  const walk = (n, ox, oy) => { const ax = ox + (n.x || 0), ay = oy + (n.y || 0); const m = n.n.match(re); if (m) items.push({ i: +m[1], x: ax, y: ay, w: n.w, h: n.h }); (n.k || []).forEach(c => walk(c, ax, ay)); };
  walk(spec, 0, 0);
  if (!items.length) { console.error('no items', s); continue; }
  items.sort((a, b) => a.i - b.i);
  const a = items[0];
  const row = items.find(b => Math.abs(b.y - a.y) < 1 && b.x > a.x + 1);
  const col = items.find(b => Math.abs(b.x - a.x) < 1 && b.y > a.y + 1);
  const gx = row ? row.x - a.x - a.w : 0, gy = col ? col.y - a.y - a.h : gx;
  out.push(`${s} = {${a.x.toFixed(2)}, ${a.y.toFixed(2)}, ${a.w}, ${a.h}, ${gx.toFixed(2)}, ${gy.toFixed(2)}}`);
}
console.log(out.join(',\n'));
