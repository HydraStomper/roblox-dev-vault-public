// Shear the Sheep store icons (game passes + dev products), 2026-11-09.
// Same route as the +1 Pickaxe Swing icons: Figma generate_image sheets on flat magenta (ai/*_sheet.png), cut with the
// pickaxe cutter (scripts/ui/pickaxe-hud/cut.template.html: background flood-filled from the sheet edge, edge pixels un-mixed),
// then each icon is laid on a 512x512 store picture with its badge.
//   node build.js cut      -> ai/<sheet>_NN.png (9 pieces per 3x3 sheet, reading order)
//   node build.js compose  -> icons/<id>.png (see-through icon) and store/<id>.png (512x512 picture for Creator Hub)
const fs = require('fs'), path = require('path'), { execFileSync } = require('child_process');
const DIR = __dirname, AI = path.join(DIR, 'ai');
const EDGE = 'C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe';
const CUTTER = path.join(DIR, '..', '..', '..', 'scripts', 'ui', 'pickaxe-hud', 'cut.template.html');
const tmp = path.join(process.env.TEMP, 'sts-store-edge');
const SHEETS = ['passes', 'products'];

// id -> [piece, background colours (centre, edge), badge text or '']
const ITEMS = {
  VIP: ['passes_01', '#FFE36B', '#FF8A00', ''],
  TwoXCoins: ['passes_02', '#FFE36B', '#FF8A00', '2X'],
  SuperReach: ['passes_03', '#8FF3FF', '#0077FF', ''],
  BigBasketForever: ['passes_04', '#D4FFAD', '#15B000', ''],
  ElectricForever: ['passes_05', '#8FF3FF', '#0077FF', ''],
  CloudBlimp: ['passes_06', '#C9F1FF', '#2F9BFF', ''],
  TwoXLuck: ['products_08', '#D4FFAD', '#15B000', '2X'],
  ExtraSlot: ['passes_08', '#FFE3AD', '#FF6A00', ''],
  CoinBoost: ['products_01', '#FFE36B', '#FF8A00', ''],
  ShearBoost: ['products_02', '#FFD27A', '#FF2A00', ''],
  LuckySpin1: ['products_03', '#B8F0FF', '#0057D9', 'x1'],
  LuckySpin5: ['products_03', '#B8F0FF', '#0057D9', 'x5'],
  LuckySpin10: ['products_03', '#B8F0FF', '#0057D9', 'x10'],
  Revive: ['products_04', '#FFC2C2', '#E0002A', ''],
};

function edge(page) {
  const dom = execFileSync(EDGE, ['--headless=old', '--disable-gpu', '--user-data-dir=' + tmp, '--virtual-time-budget=30000', '--dump-dom', 'file:///' + page.replace(/\\/g, '/')], { maxBuffer: 300 * 1024 * 1024 }).toString();
  const m = dom.match(/<pre id="out">([\s\S]*?)<\/pre>/);
  if (!m || !m[1].trim()) { console.error('no output from ' + page); process.exit(1); }
  const json = JSON.parse(m[1]);
  if (json.error) { console.error(json.error); process.exit(1); }
  return { json, dom };
}
const dataUrl = f => 'data:image/png;base64,' + fs.readFileSync(f).toString('base64');

const cmd = process.argv[2];
if (cmd === 'cut') {
  // each 3x3 sheet is split into its 9 cells first (split.ps1 -> ai/cells/<sheet>_NN.png), so one cell is one icon:
  // a wide join radius keeps sparkles and bolts with their icon without ever reaching the next icon
  const CELLS = path.join(AI, 'cells'), sheets = {}, radius = {};
  for (const f of fs.readdirSync(CELLS).filter(f => f.endsWith('.png'))) { const n = f.replace('.png', ''); sheets[n] = dataUrl(path.join(CELLS, f)); radius[n] = 12; }
  const page = tmp + '-cut.html';
  fs.writeFileSync(page, fs.readFileSync(CUTTER, 'utf8').replace('/*SHEETS*/{}', JSON.stringify(sheets)).replace('/*RADIUS*/{}', JSON.stringify(radius)));
  const { json, dom } = edge(page);
  const extra = [];
  for (const k in json) {
    if (!k.endsWith('_01')) { extra.push(k); continue; } // a cell that came out in two pieces: report it
    fs.writeFileSync(path.join(AI, k.replace(/_01$/, '') + '.png'), Buffer.from(json[k].url.split(',')[1], 'base64'));
  }
  console.log(Object.keys(json).length + ' pieces' + (extra.length ? ', extra: ' + extra.join(' ') : ''));
  const lg = dom.match(/<pre id="log">([\s\S]*?)<\/pre>/);
  if (lg && lg[1].trim()) for (const p of JSON.parse(lg[1])) console.log('pocket', p.sheet, p.x + ',' + p.y, p.n + ' px', p.fill ? 'FILLED' : 'kept');
} else if (cmd === 'compose') {
  const pieces = {};
  for (const id in ITEMS) pieces[ITEMS[id][0]] = dataUrl(path.join(AI, ITEMS[id][0] + '.png'));
  const page = tmp + '-compose.html';
  fs.writeFileSync(page, fs.readFileSync(path.join(DIR, 'compose.template.html'), 'utf8').replace('/*PIECES*/{}', JSON.stringify(pieces)).replace('/*ITEMS*/{}', JSON.stringify(ITEMS)));
  const { json } = edge(page);
  for (const dir of ['icons', 'store']) fs.mkdirSync(path.join(DIR, dir), { recursive: true });
  for (const k in json) {
    const [dir, id] = k.split('/');
    fs.writeFileSync(path.join(DIR, dir, id + '.png'), Buffer.from(json[k].split(',')[1], 'base64'));
  }
  console.log('wrote', Object.keys(json).length, 'images');
}
