// Marks the lists and grids in the exported specs for FigmaUIBuilder, with explicit rules per screen.
// Sizes and positions stay the Figma ones; only the grouping changes, so the game can add items and scroll.
// Run after every Export Studio spec: node layout.js   It keeps spec_raw_<Name>.json and writes spec_<Name>.json.
const fs = require('fs'), path = require('path');
const dir = path.join(__dirname, '..', 'export');
const r2 = v => Math.round(v * 100) / 100;
const report = [];

function load(name) {
  const out = path.join(dir, 'spec_' + name + '.json'), raw = path.join(dir, 'spec_raw_' + name + '.json');
  if (!JSON.parse(fs.readFileSync(out)).laid) fs.copyFileSync(out, raw); // a fresh export becomes the new raw copy
  return JSON.parse(fs.readFileSync(raw));
}
function save(name, spec) {
  spec.laid = 1;
  fs.writeFileSync(path.join(dir, 'spec_' + name + '.json'), JSON.stringify(spec));
}
const child = (node, name) => {
  const c = (node.k || []).find(k => k.n === name);
  if (!c) throw new Error('No layer ' + name + ' in ' + node.n);
  return c;
};
// move items into a new wrapper frame with this layout; item boxes become relative to the wrapper
function wrap(parent, name, items, layout) {
  const pad = layout.pad || 0;
  const x = Math.min(...items.map(i => i.x)) - pad, y = Math.min(...items.map(i => i.y)) - pad;
  const r = Math.max(...items.map(i => i.x + i.w)) + pad, b = Math.max(...items.map(i => i.y + i.h)) + pad;
  const w = { n: name, t: 'FRAME', x: r2(x), y: r2(y), w: r2(r - x), h: r2(b - y), k: [], layout };
  const at = parent.k.indexOf(items[0]);
  items.forEach((it, i) => { it.lo = i + 1; it.x = r2(it.x - x); it.y = r2(it.y - y); w.k.push(it); });
  parent.k = parent.k.filter(c => !items.includes(c));
  parent.k.splice(at, 0, w);
  report.push(`${parent.n}/${name}: ${items.length} items, ${layout.kind}${layout.dir ? ' ' + layout.dir : ''}${layout.scroll ? ', scrolls' : ''}`);
  return w;
}
const numbered = (node, re) => node.k.filter(c => re.test(c.n)).sort((a, b) => Number(a.n.match(/\d+/)[0]) - Number(b.n.match(/\d+/)[0]));

{ // inventory: the game clones Card1 up to the player's slot count
  const s = load('BrainrotInventory'), w = child(s, 'Window');
  wrap(w, 'BrainrotGrid', numbered(w, /^Card\d+$/), { kind: 'grid', cols: 4, cw: 229, ch: 240, gx: 8, gy: 8, scroll: true, pad: 6 });
  save('BrainrotInventory', s);
}
{ // hotbar: slots only, the bag button stays beside them
  const s = load('BrainrotInventoryHUD'), h = child(s, 'BrainrotHotbar');
  wrap(h, 'SlotList', numbered(h, /^Slot\d+Button$/), { kind: 'list', dir: 'H', gap: 10, scroll: false, pad: 0 });
  save('BrainrotInventoryHUD', s);
}
{ // shop: one sideways list per row, so more passes or packs can be added
  const s = load('RobuxShop'), w = child(s, 'Window');
  const cards = w.k.filter(c => /^Card/.test(c.n)).sort((a, b) => a.x - b.x);
  wrap(w, 'PassList', cards.filter(c => c.y < 400), { kind: 'list', dir: 'H', gap: 8, scroll: true, pad: 6 });
  wrap(w, 'CashList', cards.filter(c => c.lo === undefined), { kind: 'list', dir: 'H', gap: 8, scroll: true, pad: 6 });
  save('RobuxShop', s);
}
{
  const s = load('PlaytimeRewards'), w = child(s, 'Window');
  wrap(w, 'RewardGrid', numbered(w, /^Reward\d+$/), { kind: 'grid', cols: 4, cw: 298, ch: 314, gx: 8, gy: 8, scroll: true, pad: 6 });
  save('PlaytimeRewards', s);
}
{ // the column itself is the list
  const s = load('GamepassIcons'), c = child(s, 'GamepassColumn');
  c.layout = { kind: 'list', dir: 'V', gap: 12, scroll: false, pad: 0 };
  c.k.forEach((it, i) => { it.lo = i + 1; });
  report.push('GamepassColumn: ' + c.k.length + ' items, list V');
  save('GamepassIcons', s);
}
for (const n of ['SpinHUD', 'Spin', 'DailyRewards', 'Rebirth', 'Revive']) save(n, load(n));
console.log(report.join('\n'));
