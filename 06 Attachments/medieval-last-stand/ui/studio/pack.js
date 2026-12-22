// Studio's assistant can't fetch localhost, so specs go in as text through execute_luau.
// Same idea as brainrot-ui/figma/studio/pack.js: picture hashes become short keys, numbers lose extra digits,
// then a shared dictionary of repeated pieces shrinks the text. Writes pack/dict.txt, pack/<Screen>.txt,
// pack/sums.json (length + (h*31+byte) % 2147483647 of the expanded JSON) and pack/assets.txt (key=id).
const fs = require('fs'), path = require('path');
const dir = __dirname, out = path.join(dir, 'pack');
fs.mkdirSync(out, { recursive: true });
const names = JSON.parse(fs.readFileSync(path.join(dir, 'screens.json'), 'utf8')).filter(n => n !== 'GameFeedback'); // GameFeedback is a Figma reference sheet only
const assets = JSON.parse(fs.readFileSync(path.join(dir, 'assets.json'), 'utf8'));
const short = {}; Object.keys(assets).forEach((h, i) => { short[h] = 'h' + (i + 1); });
const docs = names.map(n => {
  let s = fs.readFileSync(path.join(dir, 'spec_' + n + '.json'), 'utf8');
  for (const h in short) s = s.split(h).join(short[h]);
  return JSON.stringify(JSON.parse(s.replace(/(\d+\.\d{2})\d+/g, '$1')));
});
const sum = s => { let h = 0; const b = Buffer.from(s, 'utf8'); for (const c of b) h = (h * 31 + c) % 2147483647; return h; };
const sums = {}; names.forEach((n, i) => { sums[n] = [Buffer.byteLength(docs[i]), sum(docs[i])]; });

const all = docs.join('\n');
for (const c of '~`') if (all.includes(c)) throw new Error('token character used in the specs: ' + c);
const ALPHA = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
const tokens = []; for (const p of '~`') for (const c of ALPHA) tokens.push(p + c);
const LENGTHS = [8, 11, 15, 20, 27, 36, 48, 64, 85, 115, 150, 200];
let texts = docs.slice(); const dict = [];
for (let round = 0; round < tokens.length; round++) {
  const joined = texts.join('\n'), count = new Map();
  for (const L of LENGTHS) for (let i = 0; i + L <= joined.length; i += 1) { const s = joined.slice(i, i + L); if (s.includes('\n')) continue; count.set(s, (count.get(s) || 0) + 1); }
  let best = null, gain = 40;
  for (const [s, c] of count) { const g = (c - 1) * (s.length - 2) - 6; if (c > 1 && g > gain) { gain = g; best = s; } }
  count.clear();
  if (!best) break;
  const tok = tokens[dict.length];
  dict.push([tok, best]);
  texts = texts.map(t => t.split(best).join(tok));
  dict.forEach(d => { if (d[1].includes(best)) d[1] = d[1].split(best).join(tok); });
  dict[dict.length - 1][1] = best;
}
const expand = s => { for (let g = 0; g < 40 && /[~`]/.test(s); g++) for (const [t, v] of dict) s = s.split(t).join(v); return s; };
names.forEach((n, i) => { if (expand(texts[i]) !== docs[i]) throw new Error('round trip failed: ' + n); });
fs.writeFileSync(path.join(out, 'dict.txt'), dict.map(d => d[0] + '\t' + d[1]).join('\n'));
names.forEach((n, i) => fs.writeFileSync(path.join(out, n + '.txt'), texts[i]));
fs.writeFileSync(path.join(out, 'sums.json'), JSON.stringify(sums));
fs.writeFileSync(path.join(out, 'assets.txt'), Object.keys(assets).map(h => short[h] + '=' + assets[h].id.replace('rbxassetid://', '') + ',' + assets[h].w + ',' + assets[h].h).join(';'));
const size = texts.reduce((a, t) => a + t.length, 0), ds = dict.reduce((a, d) => a + d[1].length + 3, 0);
console.log('specs', all.length, '->', size, '+ dict', ds, '(' + dict.length + ' entries)');
names.forEach((n, i) => console.log(n.padEnd(18), docs[i].length, '->', texts[i].length));
