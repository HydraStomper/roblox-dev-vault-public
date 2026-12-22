// Build steps for the Pickaxe HUD mockup.
//   node build.js assets   -> renders assets.html in headless Edge, saves the textures + copies the icons into assets/
//   node build.js inline   -> writes hud_inline.html (every image as a data URI) for html_to_figma
//   node build.js shot     -> screenshots hud.html to preview.png
const fs = require('fs'), path = require('path'), { execFileSync } = require('child_process');
const DIR = __dirname, A = path.join(DIR, 'assets');
const EDGE = 'C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe';
const V = '<icon packs folder>\\Studs Icon Pack  v4\\';
const ICONS = {
  worlds: 'Planet\\256w\\Blue Planet Outline 256px.png',
  pickaxe: 'Pickaxe\\256w\\Pickaxe Outline 256px.png',
  pickaxe_diamond: 'Pickaxe\\256w\\Pickaxe Diamond Outline 256px.png',
  rebirth: 'Rebirth\\256w\\Rebirth Outline 256px.png',
  gift_red: 'Gift\\256w\\Red GIft Outline 256px.png',
  gift_purple: 'Gift\\256w\\Purple Gift Outline 256px.png',
  backpack: 'Backpack\\256w\\Backpack Outline 256px.png',
  scroll: 'Scroll\\256w\\Scroll Outline 256px.png',
  trophy: 'Trophy\\256w\\Golden Trophy Outline 256px.png',
  robux: 'Robux\\256w\\Robux Outline 256px.png',
  settings: 'Settings\\256w\\Settings Outline 256px.png',
  plus: 'Plus\\256w\\Plus Outline 256px.png',
  strength: '_NEW (v4.0)\\Strength\\256w\\Strength Outline 256px.png',
  gem_blue: 'Gem\\256w\\Blue Gem Outline 256px.png',
};
const tmp = path.join(process.env.TEMP, 'pickaxe-hud-edge');
const cmd = process.argv[2];

if (cmd === 'assets') {
  fs.mkdirSync(A, { recursive: true });
  const dom = execFileSync(EDGE, ['--headless=old', '--disable-gpu', '--user-data-dir=' + tmp, '--virtual-time-budget=20000', '--dump-dom', 'file:///' + path.join(DIR, 'assets.html').replace(/\\/g, '/')], { maxBuffer: 200 * 1024 * 1024 }).toString();
  const m = dom.match(/<pre id="out">([\s\S]*?)<\/pre>/);
  if (!m || !m[1].trim()) { console.error('no output from assets.html'); process.exit(1); }
  const json = JSON.parse(m[1]);
  for (const k in json) fs.writeFileSync(path.join(A, k + (json[k].startsWith('data:image/jpeg') ? '.jpg' : '.png')), Buffer.from(json[k].split(',')[1], 'base64'));
  for (const k in ICONS) fs.copyFileSync(V + ICONS[k], path.join(A, k + '.png'));
  console.log('saved', Object.keys(json).length, 'textures +', Object.keys(ICONS).length, 'icons');
} else if (cmd === 'cut') {
  // ai/<name>_sheet.png (flat magenta) -> ai/<name>_NN.png (+ <name>_NN.json when the piece has a see-through window)
  // usage: node build.js cut icons ui bar fill
  const AI = path.join(DIR, 'ai'), sheets = {};
  // a sheet name may carry a join radius: "gui:1" joins only blobs ~6 px apart (tightly packed kits)
  const args = process.argv.slice(3).length ? process.argv.slice(3) : ['icons', 'ui'];
  const radius = {}, names = args.map(a => { const [n, r] = a.split(':'); if (r) radius[n] = Number(r); return n; });
  for (const n of names) sheets[n] = 'data:image/png;base64,' + fs.readFileSync(path.join(AI, n + '_sheet.png')).toString('base64');
  const page = path.join(tmp + '-cut.html');
  fs.writeFileSync(page, fs.readFileSync(path.join(DIR, 'cut.template.html'), 'utf8').replace('/*SHEETS*/{}', JSON.stringify(sheets)).replace('/*RADIUS*/{}', JSON.stringify(radius)));
  const dom = execFileSync(EDGE, ['--headless=old', '--disable-gpu', '--user-data-dir=' + tmp, '--virtual-time-budget=30000', '--dump-dom', 'file:///' + page.replace(/\\/g, '/')], { maxBuffer: 200 * 1024 * 1024 }).toString();
  const m = dom.match(/<pre id="out">([\s\S]*?)<\/pre>/);
  if (!m || !m[1].trim()) { console.error('no output from cut page'); process.exit(1); }
  const json = JSON.parse(m[1]);
  if (json.error) { console.error(json.error); process.exit(1); }
  for (const k in json) {
    fs.writeFileSync(path.join(AI, k + '.png'), Buffer.from(json[k].url.split(',')[1], 'base64'));
    if (json[k].hole) fs.writeFileSync(path.join(AI, k + '.json'), JSON.stringify({ hole: json[k].hole }));
  }
  console.log(Object.keys(json).map(k => k + (json[k].hole ? ' hole=' + JSON.stringify(json[k].hole) : '')).join('\n'));
  const lg = dom.match(/<pre id="log">([\s\S]*?)<\/pre>/); // enclosed pockets: filled (real background) or kept (art)
  if (lg && lg[1].trim()) for (const p of JSON.parse(lg[1])) console.log('pocket', p.sheet, p.x + ',' + p.y, p.n + ' px, rgb ' + p.rgb, 'spread ' + p.spread, 'local ' + p.local, 'dark ' + p.dark + '%', p.missing ? 'FORCE SEED MISSED' : p.fill ? 'FILLED' + (p.forced ? ' (by eye)' : '') : 'kept');
} else if (cmd === 'art') {
  // AI pieces -> art/<name>.png (icons + buttons by name) and the composed bar frame + fill
  const AI = path.join(DIR, 'ai'), ART = path.join(DIR, 'art');
  fs.mkdirSync(ART, { recursive: true });
  const NAMES = {
    icons_01: 'worlds', icons_02: 'pickaxe', icons_03: 'rebirth', icons_04: 'gift', icons_05: 'backpack', icons_06: 'scroll',
    icons_07: 'trophy', icons_08: 'plus', icons_09: 'settings', icons_10: 'chest', icons_11: 'coin', icons_12: 'power',
    icons_13: 'pickaxes_crossed', icons_14: 'cluster_blue', icons_15: 'cluster_purple', icons_16: 'gem',
    ui_01: 'btn_purple', ui_02: 'btn_blue', ui_03: 'btn_gold', ui_04: 'btn_gray', ui_06: 'offer_rainbow', ui_07: 'offer_gold',
  };
  Object.assign(NAMES, { fill_01: 'topbar_fill', fill_02: 'topbar_empty', icons2_01: 'shop', icons2_02: 'bag', icons2_03: 'shop_cart', icons2_04: 'xp_star', icons3_01: 'aura', icons3_02: 'trail', icons3_03: 'aura_shield', icons3_04: 'trail_shoes' });
  for (const k in NAMES) fs.copyFileSync(path.join(AI, k + '.png'), path.join(ART, NAMES[k] + '.png'));
  const inj = {}; for (const k of ['ui_02', 'ui_05', 'bar_01', 'icons_03']) inj[k] = 'data:image/png;base64,' + fs.readFileSync(path.join(AI, k + '.png')).toString('base64');
  const page = path.join(DIR, 'art.gen.html');
  fs.writeFileSync(page, fs.readFileSync(path.join(DIR, 'art.template.html'), 'utf8').replace('/*AI*/{}', JSON.stringify(inj)));
  const dom = execFileSync(EDGE, ['--headless=old', '--disable-gpu', '--user-data-dir=' + tmp, '--virtual-time-budget=30000', '--dump-dom', 'file:///' + page.replace(/\\/g, '/')], { maxBuffer: 200 * 1024 * 1024 }).toString();
  fs.unlinkSync(page);
  const m = dom.match(/<pre id="out">([\s\S]*?)<\/pre>/);
  if (!m || !m[1].trim()) { console.error('no output from art page'); process.exit(1); }
  const json = JSON.parse(m[1]);
  if (json.error) { console.error(json.error); process.exit(1); }
  for (const k in json) if (k.startsWith('A/')) fs.writeFileSync(path.join(ART, k.slice(2) + '.png'), Buffer.from(json[k].split(',')[1], 'base64'));
  console.log('art:', Object.values(NAMES).length + ' copied,', Object.keys(json).join(' '));
} else if (cmd === 'spec') {
  // hud.html -> studio/spec_PickaxeHUD.json (FigmaUIBuilder format, image fills keyed by SHA1 = Figma's image hash)
  // + studio/images.json { hash: { file, w, h } }
  const OUT = path.join(DIR, 'studio'); fs.mkdirSync(OUT, { recursive: true });
  const page = path.join(DIR, 'hud.spec.html');
  fs.writeFileSync(page, fs.readFileSync(path.join(DIR, 'hud.html'), 'utf8').replace('</body>', '<pre id="spec"></pre><script src="spec.js"></script></body>'));
  const dom = execFileSync(EDGE, ['--headless=old', '--disable-gpu', '--user-data-dir=' + tmp, '--window-size=1920,1080', '--force-device-scale-factor=1', '--virtual-time-budget=15000', '--dump-dom', 'file:///' + page.replace(/\\/g, '/')], { maxBuffer: 50 * 1024 * 1024 }).toString();
  fs.unlinkSync(page);
  const m = dom.match(/<pre id="spec">([\s\S]*?)<\/pre>/);
  if (!m || !m[1].trim()) { console.error('no spec output'); process.exit(1); }
  // one spec per screen (spec.js prints an array) -> studio/spec_<screen>.json, plus studio/names.json: the layer
  // name tree per screen, used to name the Figma layers html_to_figma makes (children keep DOM order)
  const specs = JSON.parse(m[1].replace(/&amp;/g, '&').replace(/&lt;/g, '<').replace(/&gt;/g, '>'));
  const crypto = require('crypto'), images = {}, names = {};
  for (const spec of specs) {
    let count = 0;
    (function walk(n) {
      count++;
      for (const p of n.fills || []) if (p.file) {
        const bytes = fs.readFileSync(path.join(DIR, 'art', p.file));
        p.hash = crypto.createHash('sha1').update(bytes).digest('hex');
        images[p.hash] = { file: p.file, w: bytes.readUInt32BE(16), h: bytes.readUInt32BE(20) };
        delete p.file;
      }
      (n.k || []).forEach(walk);
    })(spec);
    const tree = n => n.k ? [n.n, n.k.map(tree)] : n.n;
    names[spec.n] = spec.k.map(tree);
    fs.writeFileSync(path.join(OUT, 'spec_' + spec.n + '.json'), JSON.stringify(spec));
    console.log(spec.n + ': ' + count + ' nodes');
  }
  fs.writeFileSync(path.join(OUT, 'images.json'), JSON.stringify(images, null, 1));
  fs.writeFileSync(path.join(OUT, 'names.json'), JSON.stringify(names));
  console.log('images', Object.keys(images).length + ':', Object.values(images).map(i => i.file).join(' '));
} else if (cmd === 'inline') {
  let html = fs.readFileSync(path.join(DIR, 'hud.html'), 'utf8');
  html = html.replace(/(assets|art)\/([\w-]+)\.(png|jpg)/g, (_, dir, n, ext) => 'data:image/' + (ext === 'jpg' ? 'jpeg' : 'png') + ';base64,' + fs.readFileSync(path.join(DIR, dir, n + '.' + ext)).toString('base64'));
  fs.writeFileSync(path.join(DIR, 'hud_inline.html'), html);
  console.log('hud_inline.html', Math.round(html.length / 1024), 'KB');
} else if (cmd === 'shot') {
  // both screens are stacked in hud.html: one tall shot, then each 1920x1080 screen is cropped out by PowerShell
  execFileSync(EDGE, ['--headless=new', '--disable-gpu', '--user-data-dir=' + tmp, '--hide-scrollbars', '--force-device-scale-factor=1', '--window-size=1920,2160', '--virtual-time-budget=10000', '--screenshot=' + path.join(DIR, 'preview.png'), 'file:///' + path.join(DIR, 'hud.html').replace(/\\/g, '/')]);
  console.log('preview.png');
}
