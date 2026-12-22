// Studio's Assistant HTTP allowlist blocks localhost, so the specs go in as text through execute_luau.
// This shrinks them with a shared dictionary of repeated pieces and prints a checksum for each screen.
// Run: node pack.js   Writes pack/dict.txt, pack/<Name>.txt, pack/sums.json and pack/builder.luau.
const fs = require('fs'), path = require('path');
const dir = path.join(__dirname, '..', 'export'), out = path.join(__dirname, 'pack');
fs.mkdirSync(out, { recursive: true });
const names = ['BrainrotInventoryHUD', 'BrainrotInventory', 'SpinHUD', 'Spin', 'RobuxShop', 'GamepassIcons', 'DailyRewards', 'PlaytimeRewards', 'Rebirth', 'Revive'];

// what the builder never reads goes first
function prune(n) {
  if (n.t !== 'TEXT') delete n.t;
  delete n.oneW; delete n.laid;
  for (const p of (n.fills || []).concat(n.strokes || [])) if (p.sf) p.sf = Math.round(p.sf * 1e4) / 1e4;
  (n.k || []).forEach(prune);
  return n;
}
const docs = names.map(n => JSON.stringify(prune(JSON.parse(fs.readFileSync(path.join(dir, 'spec_' + n + '.json'), 'utf8')))));
const sum = s => { let h = 0; for (let i = 0; i < s.length; i++) h = (h * 31 + s.charCodeAt(i)) % 2147483647; return h; };
const sums = {}; names.forEach((n, i) => { sums[n] = [docs[i].length, sum(docs[i])]; });

const all = docs.join('\n');
for (const c of '~`') if (all.includes(c)) throw new Error('token character used in the specs: ' + c);
const ALPHA = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
const tokens = []; for (const p of '~`') for (const c of ALPHA) tokens.push(p + c);

const LENGTHS = [8, 11, 15, 20, 27, 36, 48, 64, 85, 115, 150, 200, 280];
let texts = docs.slice(); const dict = [];
for (let round = 0; round < tokens.length; round++) {
  const joined = texts.join('\n');
  const count = new Map();
  for (const L of LENGTHS) {
    for (let i = 0; i + L <= joined.length; i++) {
      const s = joined.slice(i, i + L);
      if (s.includes('\n') || s.includes(' ]') ) continue;
      count.set(s, (count.get(s) || 0) + 1);
    }
  }
  let best = null, gain = 40;
  for (const [s, c] of count) { const g = (c - 1) * (s.length - 2) - 6; if (c > 1 && g > gain) { gain = g; best = s; } }
  count.clear();
  if (!best) break;
  // the real count: occurrences that do not overlap
  const tok = tokens[dict.length];
  dict.push([tok, best]);
  texts = texts.map(t => t.split(best).join(tok));
  dict.forEach(d => { if (d[1].includes(best)) d[1] = d[1].split(best).join(tok); });
  dict[dict.length - 1][1] = best;
}
// a later entry may sit inside an earlier one, so decoding must loop until no token is left
const expand = s => { for (let guard = 0; guard < 40 && /[~`]/.test(s); guard++) { for (const [t, v] of dict) s = s.split(t).join(v); } return s; };
names.forEach((n, i) => { if (expand(texts[i]) !== docs[i]) throw new Error('round trip failed: ' + n); });

fs.writeFileSync(path.join(out, 'dict.txt'), dict.map(d => d[0] + '\t' + d[1]).join('\n'));
names.forEach((n, i) => fs.writeFileSync(path.join(out, n + '.txt'), texts[i]));
fs.writeFileSync(path.join(out, 'sums.json'), JSON.stringify(sums));

// the shared modules without comment lines or blank lines
const strip = f => fs.readFileSync(f, 'utf8').split(/\r?\n/).filter(l => !/^\s*--/.test(l) && l.trim() !== '').join('\n');
const scripts = path.join(__dirname, '..', '..', '..', 'scripts', 'ui');
fs.writeFileSync(path.join(out, 'builder.luau'), '--!strict\n' + strip(path.join(scripts, 'FigmaUIBuilder.luau')));
fs.writeFileSync(path.join(out, 'bigtext.luau'), '--!strict\n' + strip(path.join(scripts, 'FigmaBigText.luau')));

const size = texts.reduce((a, t) => a + t.length, 0), ds = dict.reduce((a, d) => a + d[1].length + 3, 0);
console.log('specs', all.length, '->', size, '+ dict', ds, '(' + dict.length + ' entries)');
names.forEach((n, i) => console.log(n, docs[i].length, '->', texts[i].length));
console.log('builder', fs.statSync(path.join(out, 'builder.luau')).size, 'bigtext', fs.statSync(path.join(out, 'bigtext.luau')).size);
