// Cuts the AI icon sheets (flat magenta background) into single icons with the vault's cutter page
// (cut.template.html, same as Pickaxe/Gun HUD: flood fill from the sheet edge, solid icons, no per-pixel keying).
// node cut_icons.js  -> ai/<sheet>_NN.png, then renamed to ai/icons/<name>.png in sheet order (rows left to right)
const fs = require('fs'), path = require('path'), { execFileSync } = require('child_process');
const DIR = __dirname, AI = path.join(DIR, 'ai'), OUT = path.join(AI, 'icons');
const EDGE = 'C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe';
const tmp = path.join(process.env.TEMP, 'mls-icons-edge2');
const NAMES = {
  items: ['gem', 'coin', 'gem_pile', 'xp', 'crate_common', 'crate_rare', 'crate_legendary', 'crown', 'trophy', 'banner', 'helm', 'backpack', 'potion', 'bandage', 'lock', 'wheel'],
  extras: ['gift', 'spyglass', 'scroll', 'sort'],
  weapons: ['sword', 'axe', 'spear', 'mace', 'dagger', 'bow', 'crossbow', 'thrown', 'shield', 'arrows', 'skull', 'heart', 'hourglass', 'players', 'crossed_swords', 'pouch'],
};
const sheets = {};
for (const n of Object.keys(NAMES)) sheets[n] = 'data:image/png;base64,' + fs.readFileSync(path.join(AI, n + '_sheet.png')).toString('base64');
const page = tmp + '-cut.html';
fs.writeFileSync(page, fs.readFileSync(path.join(DIR, 'cut.template.html'), 'utf8').replace('/*SHEETS*/{}', JSON.stringify(sheets)).replace('/*RADIUS*/{}', JSON.stringify({ extras: 9 })));
const dom = require('./edge_dump')('file:///' + page.replace(/\\/g, '/'), ['--user-data-dir=' + tmp, '--virtual-time-budget=30000']);
const m = dom.match(/<pre id="out">([\s\S]*?)<\/pre>/);
if (!m || !m[1].trim()) { console.error('no output from cut page'); process.exit(1); }
const json = JSON.parse(m[1]);
if (json.error) { console.error(json.error); process.exit(1); }
fs.mkdirSync(OUT, { recursive: true });
const bySheet = {};
for (const k in json) { const [sheet] = k.split('_'); (bySheet[sheet] = bySheet[sheet] || []).push(k); }
for (const sheet in bySheet) {
  const keys = bySheet[sheet].sort();
  console.log(sheet + ': ' + keys.length + ' pieces');
  keys.forEach((k, i) => {
    const name = (NAMES[sheet] || [])[i] || k;
    fs.writeFileSync(path.join(OUT, name + '.png'), Buffer.from(json[k].url.split(',')[1], 'base64'));
  });
}
const lg = dom.match(/<pre id="log">([\s\S]*?)<\/pre>/);
if (lg && lg[1].trim()) for (const p of JSON.parse(lg[1])) console.log('pocket', p.sheet, p.x + ',' + p.y, p.n + ' px', p.fill ? 'FILLED' : 'kept');
