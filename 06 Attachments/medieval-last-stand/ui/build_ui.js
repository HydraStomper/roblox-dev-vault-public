// Medieval Last Stand - every UI screen in the "Medieval Clean Modern" (dark) style.
// Style source: vault note 03 Resources/UI Styles/Medieval Clean Modern UI.md, builder mamba-ui/build_dark.js.
// node build_ui.js  ->  screens.html (one <section class="screen"> per frame, 1920x1080, ids = Studio names)
// Icons are drawn here as flat glyph silhouettes (the Vectors set has no medieval weapons).
const fs = require('fs');
const path = require('path');
const { writePNG } = require('../../mamba-ui/px');
const STYLE = path.join(__dirname, '../../mamba-ui/assets/');
const OUT = __dirname;

// ---------------------------------------------------------------- tokens
const C = {
  rim: '#2b2119', rimEdge: '#6d5530', line: '#a9844a', gold: '#e7c47b', goldHi: '#f6dc9c', goldDeep: '#a9844a',
  parchment: '#efe3c8', ink: '#2a1d10', sep: '#4f3e2a', number: '#f3c75a', crimson: '#7e1b21', fade: '15,12,10',
  royalA: '#0b3f8c', royalB: '#175aa5', health: '#c8343b',
};
const RARITY = {
  Common: ['#8f969f', '#c9ced6'], Uncommon: ['#2f8f4a', '#62cf7c'], Rare: ['#1c5fb8', '#5aa2f2'],
  Epic: ['#6a2fb0', '#a873ec'], Legendary: ['#d98a02', '#f9d43c'],
};
const GOLDBAR = 'linear-gradient(180deg,#f9af00 0%,#ffc00b 20%,#ffd828 55%,#f4bf0d 85%,#e9a514 100%)';
const REDBAR = 'linear-gradient(180deg,#e2545a 0%,#c8343b 55%,#97222a 100%)';
const SHADOW = 'text-shadow:0 2px 2px rgba(0,0,0,.6);';

// ---------------------------------------------------------------- generated backdrop (placeholder game view)
(function backdrop() {
  const w = 960, h = 540, d = Buffer.alloc(w * h * 4);
  const hill = (x, base, amp, f, ph) => base + Math.sin(x * f + ph) * amp + Math.sin(x * f * 2.3 + ph * 2) * amp * 0.35;
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const o = (y * w + x) * 4, t = y / h;
    let c = [88 + 60 * t, 170 + 40 * t, 235 - 20 * t]; // sky
    const cloud = Math.max(0, Math.sin(x * 0.012 + 1) * Math.sin(y * 0.03 + 0.5) - 0.55) * 2.2;
    if (y < 200) c = c.map(v => v + (250 - v) * Math.min(1, cloud));
    if (y > hill(x, 250, 22, 0.008, 1)) c = [96, 150, 120];        // far hills
    if (y > hill(x, 300, 18, 0.013, 4)) c = [84, 160, 74];         // mid hills
    if (y > hill(x, 360, 10, 0.02, 2)) c = [110, 182, 72];         // meadow
    if (y > 430) c = [126, 190, 80];
    const n = (Math.sin(x * 12.9898 + y * 78.233) * 43758.5453) % 1;
    d[o] = c[0] + n * 4; d[o + 1] = c[1] + n * 4; d[o + 2] = c[2] + n * 4; d[o + 3] = 255;
  }
  writePNG(path.join(OUT, 'backdrop.png'), { w, h, data: d });
})();

const uri = f => 'data:image/png;base64,' + fs.readFileSync(f).toString('base64');
const IM = {
  leather: uri(STYLE + 'tex_leather.png'), crimson: uri(STYLE + 'tex_crimson.png'), bands: uri(path.join(OUT, 'bands_half.png')),
  eyeL: uri(STYLE + 'gold_eye_l.png'), eyeR: uri(STYLE + 'gold_eye_r.png'), sparkle: uri(STYLE + 'gold_sparkle.png'),
  // owner's background for every screen (2026-11-17): ui-background.webp, converted to ui-background.jpg
  backdrop: 'data:image/jpeg;base64,' + fs.readFileSync(path.join(OUT, 'ui-background.jpg')).toString('base64'),
};

// ---------------------------------------------------------------- glyph icons (24 grid -> real pixels, no viewBox scaling)
const R = (x1, y1, x2, y2) => [[x1, y1], [x2, y1], [x2, y2], [x1, y2]];
const circ = (cx, cy, r, n = 20) => Array.from({ length: n }, (_, i) => [cx + r * Math.cos(i / n * 2 * Math.PI), cy + r * Math.sin(i / n * 2 * Math.PI)]);
const arcBand = (cx, cy, r1, r2, a1, a2, n = 16) => {
  const pts = [];
  for (let i = 0; i <= n; i++) { const a = a1 + (a2 - a1) * i / n; pts.push([cx + r2 * Math.cos(a), cy + r2 * Math.sin(a)]); }
  for (let i = n; i >= 0; i--) { const a = a1 + (a2 - a1) * i / n; pts.push([cx + r1 * Math.cos(a), cy + r1 * Math.sin(a)]); }
  return pts;
};
const star = (cx, cy, r1, r2, n) => Array.from({ length: n * 2 }, (_, i) => { const r = i % 2 ? r2 : r1, a = i / (n * 2) * 2 * Math.PI - Math.PI / 2; return [cx + r * Math.cos(a), cy + r * Math.sin(a)]; });
const rot = (shapes, deg) => { const a = deg * Math.PI / 180, c = Math.cos(a), s = Math.sin(a); return shapes.map(sh => sh.map(([x, y]) => [12 + (x - 12) * c - (y - 12) * s, 12 + (x - 12) * s + (y - 12) * c])); };
const scl = (shapes, k) => shapes.map(sh => sh.map(([x, y]) => [12 + (x - 12) * k, 12 + (y - 12) * k]));

const swordV = [[[12, 1], [13.5, 3], [13.5, 15], [10.5, 15], [10.5, 3]], R(7, 15, 17, 16.8), R(11, 16.8, 13, 20.5), circ(12, 21.8, 1.5, 12)];
const ICONS = {
  sword: rot(swordV, 45),
  dagger: rot(scl(swordV, 0.75), 45),
  axe: rot([R(11, 3, 12.9, 23), [[12.9, 3.5], [16, 2], [20.5, 4], [21.5, 9], [19.5, 13], [16, 11.2], [12.9, 10]], circ(11.9, 3.2, 1.4, 10)], 35),
  spear: rot([R(11.3, 7, 12.7, 23.5), [[12, 0.5], [14.6, 6], [12, 8.2], [9.4, 6]], R(10.6, 8.2, 13.4, 9.4)], 45),
  mace: rot([R(11, 9, 13, 23), circ(12, 6, 4.2, 18), [[12, 0], [13.3, 2.4], [10.7, 2.4]], [[17.8, 6], [15.6, 7.3], [15.6, 4.7]], [[6.2, 6], [8.4, 4.7], [8.4, 7.3]], R(10.2, 19.5, 13.8, 20.6)], 40),
  bow: [arcBand(3, 12, 13.5, 16, -1.2, 1.2), R(6.6, 11.4, 9.5, 12.6), [[5.7, 0.8], [6.3, 0.8], [6.3, 23.2], [5.7, 23.2]], [[6, 11.6], [22, 11.6], [22, 12.4], [6, 12.4]], [[22.8, 12], [19.5, 10], [19.5, 14]]],
  crossbow: [R(11, 6, 13, 23), arcBand(12, 15, 9, 11, -2.6, -0.54), [[3, 10.2], [21, 10.2], [21, 11], [3, 11]], [[12, 1], [13.4, 4], [10.6, 4]], R(11.6, 4, 12.4, 10)],
  thrown: rot([[[12, 1], [14.2, 6], [12, 15], [9.8, 6]], R(11, 15, 13, 19), arcBand(12, 21, 1.6, 3, 0, 6.29, 14)], 35),
  shield: [[[12, 1.5], [20.5, 4.5], [19.6, 13], [12, 22.5], [4.4, 13], [3.5, 4.5]]],
  shieldIn: [[[12, 4], [18, 6.2], [17.3, 12.5], [12, 19.5], [6.7, 12.5], [6, 6.2]]],
  potion: [R(10, 2, 14, 3.5), R(10.6, 3.5, 13.4, 8), circ(12, 15, 7, 24)],
  bandage: rot([[[4, 9], [20, 9], [20, 15], [4, 15]]], -35),
  backpack: [R(5, 7, 19, 22), R(7, 3, 17, 7.5), R(7, 13, 17, 18), R(3.5, 11, 5, 19), R(19, 11, 20.5, 19)],
  coin: [circ(12, 12, 10, 28)],
  gem: [[[12, 2], [20, 9], [12, 22], [4, 9]]],
  crate: [R(3, 4, 21, 21)],
  helm: [[[5, 22], [5, 10], [7, 5.2], [12, 2.6], [17, 5.2], [19, 10], [19, 22], [14.2, 22], [14.2, 17.5], [9.8, 17.5], [9.8, 22]], R(11, 0.4, 13, 3)],
  skull: [circ(12, 10, 8, 24), R(8, 15, 16, 21)],
  trophy: [[[5, 3], [19, 3], [18, 10], [12, 14], [6, 10]], R(11, 14, 13, 18), R(7.5, 18, 16.5, 21), arcBand(5, 7, 2.4, 3.8, 1.5, 4.7, 10), arcBand(19, 7, 2.4, 3.8, -1.6, 1.6, 10)],
  heart: [[[12, 21], [3, 12], [2.5, 7], [5, 3.8], [8.5, 3.6], [12, 7], [15.5, 3.6], [19, 3.8], [21.5, 7], [21, 12]]],
  person: [circ(12, 7, 4.5, 20), [[3.5, 22], [4.5, 16], [8, 13], [16, 13], [19.5, 16], [20.5, 22]]],
  people: [circ(9, 8, 4, 18), [[1.5, 21], [2.5, 15.5], [5.5, 13], [12.5, 13], [15.5, 15.5], [16.5, 21]], circ(17, 7, 3.2, 16), [[16.8, 12], [20.5, 12.5], [22.5, 16], [22.8, 20], [18, 20], [17.5, 15]]],
  clock: [circ(12, 12, 10, 28)],
  gear: [star(12, 12, 11, 8.2, 8)],
  star: [star(12, 12, 11, 4.6, 5)],
  lock: [arcBand(12, 10, 3.6, 5.6, Math.PI, 2 * Math.PI, 12), R(6.4, 9.6, 8.4, 11), R(15.6, 9.6, 17.6, 11), R(4.5, 10.5, 19.5, 22)],
  check: [[[3, 12.5], [6, 9.5], [10, 13.5], [18.5, 5], [21.5, 8], [10, 19.5]]],
  chevL: [[[15, 3], [18, 6], [12, 12], [18, 18], [15, 21], [6, 12]]],
  chevR: [[[9, 3], [18, 12], [9, 21], [6, 18], [12, 12], [6, 6]]],
  arrowUp: [[[12, 2], [21, 12], [15.5, 12], [15.5, 22], [8.5, 22], [8.5, 12], [3, 12]]],
  arrowDown: [[[12, 22], [21, 12], [15.5, 12], [15.5, 2], [8.5, 2], [8.5, 12], [3, 12]]],
  sprint: [[[3, 4], [11, 12], [3, 20], [3, 15], [6, 12], [3, 9]], [[12, 4], [20, 12], [12, 20], [12, 15], [15, 12], [12, 9]]],
  music: [R(15, 2, 17, 17), circ(13, 18, 3.6, 16), [[17, 2], [22, 5], [22, 8], [17, 5.5]]],
  speaker: [[[2, 9], [7, 9], [13, 3], [13, 21], [7, 15], [2, 15]], arcBand(13, 12, 4.5, 6.3, -0.9, 0.9, 8), arcBand(13, 12, 8.2, 10, -0.9, 0.9, 8)],
  crown: [[[2.5, 7], [7.5, 12], [12, 4], [16.5, 12], [21.5, 7], [19.5, 19], [4.5, 19]], R(4.5, 20, 19.5, 22)],
  wheel: [circ(12, 12, 10.5, 28)],
  bag: [[[4, 8], [20, 8], [21, 22], [3, 22]], arcBand(12, 8, 3.4, 5, Math.PI, 2 * Math.PI, 10)],
  flag: [R(4, 2, 6, 22.5), [[6, 3], [20, 3], [16.5, 8], [20, 13], [6, 13]]],
  eye: [[[1.5, 12], [6, 6.5], [12, 4.5], [18, 6.5], [22.5, 12], [18, 17.5], [12, 19.5], [6, 17.5]]],
  burst: [star(12, 12, 11.5, 5.5, 8)],
  zone: [circ(12, 12, 10.5, 28)],
  armor: [[[6, 3], [10, 2], [12, 4], [14, 2], [18, 3], [21, 8], [18, 10], [18, 22], [6, 22], [6, 10], [3, 8]]],
  banner: [R(4, 2, 20, 4), [[6, 4], [18, 4], [18, 21], [12, 17], [6, 21]]],
  scroll: [R(5, 4, 19, 20), circ(5, 4, 2, 10), circ(19, 20, 2, 10)],
  plus: [[[10, 3], [14, 3], [14, 10], [21, 10], [21, 14], [14, 14], [14, 21], [10, 21], [10, 14], [3, 14], [3, 10], [10, 10]]],
  shop: [[[4, 8], [20, 8], [21, 22], [3, 22]], arcBand(12, 8, 3.4, 5, Math.PI, 2 * Math.PI, 10)],
  robux: [[[12, 1.5], [21.1, 6.75], [21.1, 17.25], [12, 22.5], [2.9, 17.25], [2.9, 6.75]]],
};
// holes drawn on top in the background colour of the glyph's plate
const HOLES = {
  coin: [circ(12, 12, 6.5, 24)], clock: [circ(12, 12, 7.8, 24)], skull: [circ(8.8, 10, 2.3, 12), circ(15.2, 10, 2.3, 12), R(11, 17.5, 13, 21)],
  gear: [circ(12, 12, 3.6, 16)], wheel: [circ(12, 12, 8.4, 24)], zone: [circ(12, 12, 8.2, 24)], eye: [circ(12, 12, 5, 18)],
  lock: [circ(12, 15.5, 1.8, 10)], robux: [R(8.5, 8.5, 15.5, 15.5)], crate: [R(5.5, 6.5, 18.5, 11.5), R(5.5, 13.5, 18.5, 18.5)],
  helm: [R(7, 9.6, 17, 11.8), R(11.1, 11.8, 12.9, 15.5)], bandage: rot([R(11, 10.5, 13, 13.5)], -35),
  shield: [], potion: [], backpack: [], banner: [], scroll: [R(7.5, 7, 16.5, 8.4), R(7.5, 10.5, 16.5, 11.9), R(7.5, 14, 14, 15.4)],
};
const EXTRA = {
  clock: [R(11.2, 6, 12.8, 12.8), R(11.2, 11.2, 16.5, 12.8)], wheel: [R(11.3, 2, 12.7, 22), R(2, 11.3, 22, 12.7), circ(12, 12, 2.6, 12)],
  zone: [circ(12, 12, 5, 18)], eye: [circ(12, 12, 2.4, 12)], robux: [R(10.5, 10.5, 13.5, 13.5)], shield: ICONS.shieldIn,
  crate: [[[5.5, 10.2], [17.2, 6.5], [18.5, 7.8], [6.8, 11.5]], [[5.5, 17.2], [17.2, 13.5], [18.5, 14.8], [6.8, 18.5]]],
};
const poly = (pts, k, x0, y0) => 'M' + pts.map(([x, y]) => (x0 + x * k).toFixed(1) + ' ' + (y0 + y * k).toFixed(1)).join(' L') + ' Z';
// Full-colour item icons (icons_rich.js) replace the flat glyph wherever an item, weapon or currency is shown.
// Parchment-coloured glyphs (stat labels, menu tiles, lock overlays) stay flat on purpose.
const { richIcon } = require('./icons_rich');
const RICH = { sword: 'sword', dagger: 'dagger', axe: 'axe', spear: 'spear', mace: 'mace', bow: 'bow', crossbow: 'crossbow', thrown: 'thrown', shield: 'shield',
  potion: 'potion', bandage: 'bandage', backpack: 'backpack', coin: 'coin', gem: 'gem', crate: 'crate', trophy: 'trophy', crown: 'crown', banner: 'banner',
  helm: 'helm', wheel: 'wheel', star: 'xp', lock: 'lock' };
const USE_RICH = process.env.RICH !== '0';
// AI icons (Figma generate_image sheets, cut by cut_icons.js into ai/icons/) win over everything else.
const AI_DIR = path.join(OUT, 'ai', 'icons');
const AI_ALIAS = { star: 'xp', people: 'players', zone: 'hourglass', clock: 'hourglass', shop: 'pouch', bag: 'pouch', flag: 'banner', armor: 'helm', burst: 'crossed_swords' };
const aiCache = {};
function aiIcon(name) {
  if (name in aiCache) return aiCache[name];
  const f = path.join(AI_DIR, name + '.png');
  if (!fs.existsSync(f)) return (aiCache[name] = null);
  const b = fs.readFileSync(f);
  return (aiCache[name] = { url: 'data:image/png;base64,' + b.toString('base64'), w: b.readUInt32BE(16), h: b.readUInt32BE(20) });
}
function aiName(name, color) {
  if (name === 'crate') return color === RARITY.Legendary[1] || color === C.goldHi ? 'crate_legendary' : color === RARITY.Rare[1] ? 'crate_rare' : 'crate_common';
  return AI_ALIAS[name] || name;
}
function icon(id, name, x, y, size, color, holeColor = null, extra = '') {
  const ai = process.env.AI_ICONS !== '0' && aiIcon(aiName(name, color));
  if (ai) { // fit inside the size x size box, centred, keeping the icon's shape
    const k = size / Math.max(ai.w, ai.h), w = ai.w * k, h = ai.h * k;
    return `<img id="${id}" src="${ai.url}" style="position:absolute;left:${(x + (size - w) / 2).toFixed(1)}px;top:${(y + (size - h) / 2).toFixed(1)}px;width:${w.toFixed(1)}px;height:${h.toFixed(1)}px;${extra}">`;
  }
  if (USE_RICH && RICH[name] && color !== C.parchment) return richIcon(id, RICH[name], x, y, size, { extra, gemColor: name === 'crate' ? color : undefined });
  const k = size / 24, shapes = ICONS[name] || [];
  let p = `<path d="${shapes.map(s => poly(s, k, 0, 0)).join(' ')}" fill="${color}"/>`;
  if (holeColor && HOLES[name]) p += HOLES[name].map(s => `<path d="${poly(s, k, 0, 0)}" fill="${holeColor}"/>`).join('');
  if (EXTRA[name]) p += `<path d="${EXTRA[name].map(s => poly(s, k, 0, 0)).join(' ')}" fill="${name === 'shield' ? (holeColor || color) : color}"/>`;
  return `<svg id="${id}" style="position:absolute;left:${x}px;top:${y}px;overflow:visible;${extra}" width="${size}" height="${size}" viewBox="0 0 ${size} ${size}">${p}</svg>`;
}

// ---------------------------------------------------------------- building blocks
const TRIM = 'box-shadow:inset 0 0 0 1px rgba(169,132,74,.55),0 4px 10px rgba(0,0,0,.55);';
const box = (id, x, y, w, h, style = '', inner = '') => `<div id="${id}" style="position:absolute;left:${x}px;top:${y}px;width:${w}px;height:${h}px;${style}">${inner}</div>`;
const pic = (id, src, x, y, w, h, extra = '') => `<img id="${id}" src="${src}" style="position:absolute;left:${x}px;top:${y}px;width:${w}px;height:${h}px;${extra}">`;
// look option (THEME=forged|stone|iron); classic = first version
const THEME = process.env.THEME || 'classic';
const T = require('./themes')(THEME, OUT, uri, C) || {
  cardBg: `linear-gradient(90deg,${C.royalA} 0%,#0d4895 35%,#13529f 70%,${C.royalB} 100%)`, cardHole: C.royalA, cardRim: C.goldDeep, surfaceHole: '#2c231b',
  surfaceBg: `#2c231b url(${IM.leather}) center/cover`,
  surfaceCss: (r = 3) => `background:#2c231b url(${IM.leather}) center/cover;border-radius:${r}px;${TRIM}overflow:hidden;`,
  buttonCss: (r = 3) => `background:${C.crimson} url(${IM.crimson}) center/cover;border-radius:${r}px;box-shadow:inset 0 0 0 1px rgba(231,196,123,.75),0 4px 10px rgba(0,0,0,.55);overflow:hidden;`,
  panel: null,
};
if (!T.surfaceBg) { const s = T.surfaceCss(0); T.surfaceBg = s.slice(11, s.indexOf(';border')); }
const leatherCss = (r = 3) => T.surfaceCss(r);
const crimsonCss = (r = 3) => T.buttonCss(r);
const leather = (id, x, y, w, h, inner = '', r = 3) => box(id, x, y, w, h, leatherCss(r), inner);
const crimson = (id, x, y, w, h, inner = '', r = 3) => box(id, x, y, w, h, crimsonCss(r), inner);
// text: y = top of the line box (line-height 1.15)
function txt(id, s, x, y, size, color, o = {}) {
  const fam = o.fam || 'Montserrat', weight = o.weight || (fam === 'Cinzel' ? 900 : 800), align = o.align || 'left', w = o.w || 900;
  const left = align === 'left' ? x : align === 'right' ? x - w : x - w / 2, lh = Math.round(size * 1.15);
  return `<div id="${id}" style="position:absolute;left:${left}px;top:${y}px;width:${w}px;height:${lh}px;font-family:'${fam}';font-weight:${weight};font-size:${size}px;line-height:${lh}px;color:${color};text-align:${align};white-space:nowrap;${o.shadow === false ? '' : SHADOW}${o.extra || ''}">${s}</div>`;
}
const cin = (id, s, x, y, size, color = C.gold, o = {}) => txt(id, s, x, y, size, color, { ...o, fam: 'Cinzel' });
const diamond = (id, cx, cy, s) => box(id, cx - s / 2, cy - s / 2, s, s, `transform:rotate(45deg);background:linear-gradient(135deg,${C.goldHi},${C.goldDeep});box-shadow:0 0 0 1.5px #1a130c;`);
const bar = (id, x, y, w, h, frac, fill = GOLDBAR) => box(id, x, y, w, h, 'background:#0b0806;border-radius:1px;overflow:hidden;box-shadow:inset 0 0 0 1px #3a2d1f;', `<div id="${id}Fill" style="width:${Math.round(w * frac)}px;height:${h}px;background:${fill}"></div>`);
const sep = (id, x, y, w) => box(id, x, y, w, 2, `background:${C.sep};`);
const vdiv = (id, x, y, h) => box(id, x, y, 3, h, `background:linear-gradient(180deg,rgba(169,132,74,0) 0%,${C.goldDeep} 12%,${C.goldDeep} 88%,rgba(169,132,74,0) 100%);`) + diamond(id + 'Stud', x + 1.5, y + h / 2, 10);
const tag = (id, s, x, y, w, h, size = 13) => box(id, x, y, w, h, `background:${C.parchment};border-radius:1px;`) + txt(id + 'Text', s, x + w / 2, y + (h - size * 1.15) / 2, size, C.ink, { align: 'center', weight: 900, shadow: false });
function rarityTag(id, rarity, x, y, w = 124, h = 24) {
  const [a, b] = RARITY[rarity];
  return box(id, x, y, w, h, `border-radius:2px;background:linear-gradient(90deg,${a} 0%,${b} 40%,${b} 60%,${a} 100%);box-shadow:0 2px 3px rgba(0,0,0,.5);`) +
    txt(id + 'Text', rarity.toUpperCase(), x + w / 2, y + (h - 14.7) / 2, 12.8, rarity === 'Legendary' ? '#140c00' : '#ffffff', { align: 'center', weight: 900, shadow: rarity !== 'Legendary' });
}
// royal item card: art tile + name + amount strip
function itemCard(id, x, y, w, h, glyph, name, amount, o = {}) {
  const art = Math.min(w * 0.62, (h - 52) * 0.8), strip = o.strip === false ? 0 : 26;
  let s = box(id, x, y, w, h, `border-radius:3px;overflow:hidden;box-shadow:0 0 0 ${o.selected ? 3 : 1.5}px ${o.selected ? C.goldHi : C.goldDeep},0 4px 10px rgba(0,0,0,.55)${o.selected ? ',0 0 18px rgba(246,220,156,.55)' : ''};background:${T.cardBg};`,
    `<div style="position:absolute;left:0;top:0;width:${w}px;height:3px;background:linear-gradient(180deg,${C.goldHi},${C.goldDeep})"></div>` +
    (strip ? `<div style="position:absolute;left:0;top:${h - strip}px;width:${w}px;height:${strip}px;background:#140f0b;box-shadow:inset 0 1px 0 ${C.goldDeep}"></div>` : ''));
  s += icon(id + 'Icon', glyph, x + (w - art) / 2, y + 10 + (h - strip - 34 - art) / 2, art, o.glyphColor || C.goldHi, T.cardHole);
  if (name) s += txt(id + 'Name', name, x + w / 2, y + h - strip - (strip ? 26 : (o.nameSize || 15) * 1.15 + 14), o.nameSize || 15, '#ffffff', { align: 'center', weight: 900 });
  if (strip && amount != null) s += txt(id + 'Amount', amount, x + w / 2, y + h - strip + 5, 14, C.gold, { align: 'center', weight: 900 });
  if (o.locked) s += box(id + 'Lock', x, y, w, h, 'background:rgba(8,6,5,.72);border-radius:3px;') + icon(id + 'LockIcon', 'lock', x + w / 2 - 18, y + h / 2 - 34, 36, C.parchment, '#14100c') + txt(id + 'LockText', o.locked, x + w / 2, y + h / 2 + 8, 15, C.parchment, { align: 'center', weight: 900 });
  if (o.tag) s += tag(id + 'Cost', o.tag, x + w - 54, y + 9, 46, 19, 11);
  if (o.rarity) s += rarityTag(id + 'Rarity', o.rarity, x + (w - 104) / 2, y + 10, 104, 21);
  if (o.check) s += box(id + 'Equipped', x + w - 30, y + 8, 22, 22, `background:${C.goldHi};border-radius:2px;`) + icon(id + 'EquippedIcon', 'check', x + w - 27, y + 11, 16, '#140c00');
  return s;
}
// leather stat card: glyph left, value right
const statCard = (id, x, y, w, h, glyph, value, label = '') =>
  leather(id, x, y, w, h) + icon(id + 'Icon', glyph, x + 14, y + (h - 34) / 2, 34, C.parchment, T.surfaceHole) +
  (label ? txt(id + 'Label', label, x + 60, y + (h - 20.7) / 2, 18, C.parchment) : '') +
  txt(id + 'Value', value, x + w - 20, y + (h - 25.3) / 2, 22, C.number, { align: 'right', weight: 900 });
// round touch / icon buttons
const roundBtn = (id, cx, cy, d, glyph, label = '') =>
  box(id, cx - d / 2, cy - d / 2, d, d, `background:${T.surfaceBg};border-radius:${d}px;box-shadow:inset 0 0 0 2px rgba(169,132,74,.8),0 4px 10px rgba(0,0,0,.55);opacity:.92;`) +
  icon(id + 'Icon', glyph, cx - d * 0.24, cy - d * 0.24 - (label ? 7 : 0), d * 0.48, C.gold, T.surfaceHole) +
  (label ? cin(id + 'Label', label, cx, cy + d * 0.2, Math.max(12, d * 0.12), C.gold, { align: 'center', w: d }) : '');
// menu tile: leather square with glyph and Cinzel caps
const menuTile = (id, x, y, s, glyph, label) => leather(id, x, y, s, s) + icon(id + 'Icon', glyph, x + s * 0.27, y + s * 0.13, s * 0.46, C.parchment, T.surfaceHole) + cin(id + 'Label', label, x + s / 2, y + s * 0.68, 16, C.gold, { align: 'center', w: s });
// currency pill
const currency = (id, x, y, w, glyph, value, plus) => leather(id, x, y, w, 56) +
  icon(id + 'Icon', glyph, x + 12, y + 11, 34, glyph === 'gem' ? '#5aa2f2' : C.number, T.surfaceHole) + txt(id + 'Value', value, x + 58, y + 14, 24, C.number, { weight: 900 }) +
  (plus ? box(id + 'Add', x + w - 46, y + 10, 36, 36, `background:${C.goldDeep};border-radius:3px;box-shadow:inset 0 0 0 1px ${C.goldHi};`) + icon(id + 'AddIcon', 'plus', x + w - 39, y + 17, 22, '#140c00') : '');
const button = (id, kind, x, y, w, h, label, size = 22, glyph = null) => (kind === 'crimson' ? crimson : leather)(id, x, y, w, h) +
  (glyph ? icon(id + 'Icon', glyph, x + w / 2 - label.length * size * 0.42 - 20, y + (h - 26) / 2, 26, C.goldHi, kind === 'crimson' ? '#8f2129' : T.surfaceHole) : '') +
  cin(id + 'Label', label, x + w / 2 + (glyph ? 16 : 0), y + (h - size * 1.15) / 2, size, C.goldHi, { align: 'center', w });
const tabRow = (id, x, y, labels, active, w = 190) => labels.map((l, i) => {
  const on = i === active, tx = x + i * (w + 10);
  return box(`${id}${l.replace(/\W/g, '')}`, tx, y, w, 50, leatherCss() + (on ? `box-shadow:inset 0 0 0 2px ${C.goldHi},0 4px 10px rgba(0,0,0,.55);` : 'opacity:.78;'),
    on ? `<div style="position:absolute;left:12px;top:44px;width:${w - 24}px;height:3px;background:${C.goldHi}"></div>` : '') +
    cin(`${id}${l.replace(/\W/g, '')}Label`, l, tx + w / 2, y + 13, 19, on ? C.goldHi : C.gold, { align: 'center', w });
}).join('');

// window: scooped panel, inset line, studs, title with eye ornaments, close X
const scoop = (o, rr, W, H) => `M${o + rr} ${o} H${W - o - rr} A${rr} ${rr} 0 0 0 ${W - o} ${o + rr} V${H - o - rr} A${rr} ${rr} 0 0 0 ${W - o - rr} ${H - o} H${o + rr} A${rr} ${rr} 0 0 0 ${o} ${H - o - rr} V${o + rr} A${rr} ${rr} 0 0 0 ${o + rr} ${o} Z`;
function windowFrame(id, x, y, w, h, title, o = {}) {
  let s = '';
  // one wrapper per window, named <Something>Window: the Studio import nests everything inside it, so a window
  // opens, closes and animates as one piece (the panel parts are drawn relative to the wrapper)
  if (T.panel) s += `<div id="${id}" class="window" style="position:absolute;left:${x}px;top:${y}px;width:${w}px;height:${h}px">` + T.panel(id, 0, 0, w, h) + `</div>`;
  else {
    s += `<svg id="${id}Rim" style="position:absolute;left:${x}px;top:${y}px" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}"><path d="${scoop(0, 15, w, h)}" fill="${C.rim}" stroke="${C.rimEdge}" stroke-width="1.5"/></svg>`;
    s += box(id + 'Pattern', x + 11, y + 12, w - 22, h - 24, `background:#0e0b09 url(${IM.bands}) 0 0/1436px 786px no-repeat;`);
    s += `<svg id="${id}Line" style="position:absolute;left:${x}px;top:${y}px" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}"><path d="${scoop(9.5, 18, w, h)}" fill="none" stroke="${C.line}" stroke-width="3"/></svg>`;
    [[x + 22, y + 22], [x + w - 22, y + 22], [x + 22, y + h - 22], [x + w - 22, y + h - 22]].forEach(([cx, cy], k) => { s += diamond(`${id}Stud${k + 1}`, cx, cy, 11); });
  }
  if (title) {
    s += box(id + 'TitleRow', x + 40, y + 34, w - 160, 43, 'display:flex;align-items:center;gap:11px;',
      `<img id="${id}EyeLeft" src="${IM.eyeL}" style="width:33px;height:24px">` +
      `<div id="${id}Title" style="font-family:'Cinzel';font-weight:900;font-size:37px;line-height:43px;color:${C.gold};white-space:nowrap;${SHADOW}">${title}</div>` +
      `<img id="${id}EyeRight" src="${IM.eyeR}" style="width:33px;height:24px">`);
  }
  if (o.close !== false) s += `<svg id="${id}Close" style="position:absolute;left:${x + w - 74}px;top:${y + 38}px" width="33" height="33" viewBox="0 0 33 33"><path d="M3.5 3.5 L29.5 29.5 M29.5 3.5 L3.5 29.5" stroke="${C.gold}" stroke-width="2.8" stroke-linecap="square" fill="none"/></svg>`;
  return s;
}
// the owner's background is already soft, so menus only darken it a little (no extra blur)
const blurred = () => pic('Backdrop', IM.backdrop, 0, 0, 1920, 1080) + box('Scrim', 0, 0, 1920, 1080, 'background:rgba(6,4,3,.35);');
const sharp = () => pic('GameView', IM.backdrop, 0, 0, 1920, 1080);
const fadeList = (id, x, y, w) => box(id, x - 4, y, w + 8, 44, `background:linear-gradient(180deg,rgba(${C.fade},0) 0%,rgba(${C.fade},.85) 55%,rgb(${C.fade}) 100%)`);

const S = {}; // screens

// ================================================================ 1. LOBBY HUD
S.LobbyHUD = () => {
  let h = sharp();
  // player card
  h += leather('PlayerCard', 36, 32, 440, 104) + box('PlayerPortrait', 48, 44, 80, 80, `background:${C.parchment};box-shadow:0 0 0 1.5px ${C.goldDeep};`) + icon('PlayerPortraitIcon', 'person', 58, 50, 60, C.ink);
  h += txt('PlayerName', 'PlayerName', 146, 46, 22, C.parchment, { weight: 900 }) + cin('PlayerLevel', 'LEVEL 12', 146, 76, 17) +
    bar('PlayerXpBar', 146, 104, 236, 12, 0.5) + txt('PlayerXp', '1,500 / 3,000', 462, 100, 13, C.number, { align: 'right', weight: 900 });
  // currency
  h += currency('Coins', 1428, 36, 220, 'coin', '12,450') + currency('Gems', 1662, 36, 222, 'gem', '320', true);
  // menu tiles
  ['shop:SHOP', 'sword:LOADOUT', 'helm:LOCKER', 'flag:MASTERY', 'gear:SETTINGS'].forEach((p, i) => { const [g, l] = p.split(':'); h += menuTile('Menu' + l[0] + l.slice(1).toLowerCase(), 36, 236 + i * 128, 116, g, l); });
  // round 3 (2026-11-21): DAILY (red dot when a reward waits) and WATCH (spectate the match) on the right
  h += menuTile('MenuDaily', 1768, 236, 116, 'gift', 'DAILY') + box('MenuDailyDot', 1856, 228, 26, 26, 'background:#e23b32;border-radius:13px;box-shadow:0 0 0 3px #1a130c;');
  h += menuTile('MenuWatch', 1768, 364, 116, 'spyglass', 'WATCH');
  // match banner (the crimson block)
  h += crimson('MatchBanner', 660, 920, 600, 92) + cin('MatchTitle', 'MATCH STARTS IN', 960, 930, 22, C.goldHi, { align: 'center' }) + cin('MatchTimer', '0:12', 960, 958, 40, C.goldHi, { align: 'center' });
  // AFK
  h += leather('AfkCard', 1484, 900, 400, 136) + icon('AfkIcon', 'gem', 1500, 916, 40, '#5aa2f2', T.surfaceHole) + cin('AfkTitle', 'AFK GEMS', 1552, 920, 22) +
    txt('AfkNote', 'Stay here to earn gems', 1552, 950, 15, C.parchment) + bar('AfkBar', 1500, 984, 260, 14, 0.24) + txt('AfkCount', '12 / 50', 1774, 980, 17, C.number, { weight: 900, w: 100 });
  h += box('AfkToggle', 1786, 914, 84, 40, leatherCss() + `box-shadow:inset 0 0 0 2px ${C.goldHi};`) + cin('AfkToggleLabel', 'AFK', 1828, 922, 18, C.goldHi, { align: 'center', w: 84 });
  return h;
};

// ================================================================ 2. LOADOUT
S.Loadout = () => {
  let h = blurred();
  const X = 290, Y = 140, W = 1340, H = 800;
  h += windowFrame('LoadoutWindow', X, Y, W, H, 'LOADOUT');
  // slots
  h += cin('PrimaryTitle', 'PRIMARY', X + 40, Y + 108, 19) + itemCard('PrimarySlot', X + 40, Y + 138, 340, 210, 'sword', 'SWORD', '1 POINT', { selected: true });
  h += cin('SecondaryTitle', 'SECONDARY', X + 40, Y + 368, 19) + itemCard('SecondarySlot', X + 40, Y + 398, 340, 210, 'shield', 'SHIELD', '1 POINT');
  h += leather('PointsCard', X + 40, Y + 630, 340, 60) + icon('PointsIcon', 'star', X + 54, Y + 642, 34, C.parchment, T.surfaceHole) +
    txt('PointsLabel', 'POINTS', X + 98, Y + 640, 16, C.parchment, { weight: 900 }) + bar('PointsBar', X + 98, Y + 664, 190, 12, 0.5) + txt('PointsValue', '2 / 4', X + 362, Y + 646, 22, C.number, { align: 'right', weight: 900 });
  h += vdiv('LoadoutDivider', X + 405, Y + 108, 610);
  // weapon grid
  h += cin('WeaponsTitle', 'WEAPONS', X + 440, Y + 108, 19);
  const list = [['sword', 'SWORD', '1'], ['axe', 'AXE', '1'], ['spear', 'SPEAR', '2'], ['mace', 'MACE', '2'], ['dagger', 'DAGGER', '1'],
    ['shield', 'SHIELD', '1'], ['bow', 'BOW', '2', 'LVL 10'], ['crossbow', 'CROSSBOW', '3', 'LVL 15'], ['thrown', 'KNIVES', '1', 'LVL 5'], ['potion', 'SOON', '', 'LVL 20']];
  list.forEach(([g, n, p, lock], i) => {
    const cx = X + 440 + (i % 5) * 172, cy = Y + 140 + Math.floor(i / 5) * 228;
    h += itemCard('Weapon' + (i + 1), cx, cy, 160, 214, g, n, p ? p + (p === '1' ? ' POINT' : ' POINTS') : '', { selected: i === 0 || i === 5, locked: lock, check: i === 0 || i === 5 });
  });
  h += txt('LoadoutHint', 'Pick 2 weapons. Better weapons cost more points.', X + 440, Y + 610, 18, C.parchment);
  h += button('SaveButton', 'crimson', X + W - 340, Y + H - 110, 300, 64, 'READY', 24);
  return h;
};

// ================================================================ 3. SHOP - CRATES
const shopTop = (X, Y, W, active) => tabRow('ShopTab', X + 40, Y + 104, ['CRATES', 'COSMETICS', 'SPINS', 'PASSES'], active) +
  currency('ShopCoins', X + W - 560, Y + 30, 210, 'coin', '12,450') + currency('ShopGems', X + W - 336, Y + 30, 222, 'gem', '320', true);
S.ShopCrates = () => {
  let h = blurred();
  const X = 230, Y = 120, W = 1460, H = 840;
  h += windowFrame('ShopWindow', X, Y, W, H, 'SHOP') + shopTop(X, Y, W, 0) + sep('ShopLine', X + 40, Y + 170, W - 80);
  const crates = [['WOOD CRATE', 'Common', '100'], ['KNIGHT CRATE', 'Rare', '250'], ['ROYAL CRATE', 'Legendary', '600']];
  crates.forEach(([n, r, p], i) => {
    const cx = X + 40 + i * 300, cy = Y + 196;
    h += box('Crate' + (i + 1), cx, cy, 280, 470, `border-radius:3px;overflow:hidden;box-shadow:0 0 0 ${i === 1 ? 3 : 1.5}px ${i === 1 ? C.goldHi : C.goldDeep},0 4px 10px rgba(0,0,0,.55);background:${T.cardBg};`,
      `<div style="position:absolute;left:0;top:0;width:280px;height:3px;background:linear-gradient(180deg,${C.goldHi},${C.goldDeep})"></div><div style="position:absolute;left:0;top:410px;width:280px;height:60px;background:#140f0b;box-shadow:inset 0 1px 0 ${C.goldDeep}"></div>`);
    h += rarityTag('Crate' + (i + 1) + 'Rarity', r, cx + 78, cy + 18) + icon('Crate' + (i + 1) + 'Icon', 'crate', cx + 50, cy + 80, 180, RARITY[r][1], T.cardHole);
    h += cin('Crate' + (i + 1) + 'Name', n, cx + 140, cy + 300, 22, C.goldHi, { align: 'center', w: 280 }) + txt('Crate' + (i + 1) + 'Info', 'Cosmetics and weapon skins', cx + 140, cy + 336, 15, C.parchment, { align: 'center', w: 280 });
    h += icon('Crate' + (i + 1) + 'PriceIcon', 'gem', cx + 96, cy + 424, 30, '#5aa2f2', '#140f0b') + txt('Crate' + (i + 1) + 'Price', p, cx + 134, cy + 426, 26, C.number, { weight: 900 });
  });
  h += button('OpenButton', 'crimson', X + 340, Y + H - 140, 280, 64, 'OPEN', 24);
  h += txt('GemNote', 'Gems bought with Robux open cosmetics only.', X + 40, Y + H - 62, 15, C.parchment, { extra: 'opacity:.8;' });
  // drop rates
  h += vdiv('ShopDivider', X + 960, Y + 196, 580);
  h += cin('RatesTitle', 'DROP RATES', X + 1000, Y + 196, 22) + txt('RatesFor', 'Knight Crate', X + 1000, Y + 232, 17, C.parchment);
  [['Common', '55%'], ['Uncommon', '27%'], ['Rare', '12%'], ['Epic', '5%'], ['Legendary', '1%']].forEach(([r, p], i) => {
    const ry = Y + 276 + i * 76;
    h += leather('Rate' + r, X + 1000, ry, 420, 62) + rarityTag('Rate' + r + 'Tag', r, X + 1016, ry + 19) + txt('Rate' + r + 'Value', p, X + 1400, ry + 17, 24, C.number, { align: 'right', weight: 900 });
  });
  return h;
};

// ================================================================ 4. SHOP - PASSES + GEM PACKS
S.ShopPasses = () => {
  let h = blurred();
  const X = 230, Y = 120, W = 1460, H = 840;
  h += windowFrame('ShopWindow', X, Y, W, H, 'SHOP') + shopTop(X, Y, W, 3) + sep('ShopLine', X + 40, Y + 170, W - 80);
  const pass = (id, x, glyph, name, lines, price, kind) => {
    let s = leather(id, x, Y + 196, 680, 250) + box(id + 'Art', x + 16, Y + 212, 200, 218, `border-radius:3px;box-shadow:0 0 0 1.5px ${C.goldDeep};background:${T.cardBg};`) +
      icon(id + 'Icon', glyph, x + 46, Y + 250, 140, C.goldHi, T.cardHole) + cin(id + 'Name', name, x + 240, Y + 216, 30, C.gold);
    lines.forEach((l, i) => { s += icon(id + 'Tick' + (i + 1), 'check', x + 240, Y + 268 + i * 34, 22, C.number) + txt(id + 'Line' + (i + 1), l, x + 272, Y + 268 + i * 34, 18, C.parchment); });
    return s + button(id + 'Buy', kind, x + 440, Y + 366, 220, 60, '', 22) + icon(id + 'BuyIcon', 'robux', x + 470, Y + 381, 30, C.goldHi, kind === 'crimson' ? '#8f2129' : T.surfaceHole) + cin(id + 'BuyLabel', price, x + 570, Y + 380, 24, C.goldHi, { align: 'center', w: 160 });
  };
  h += pass('PassVip', X + 40, 'crown', 'VIP', ['Free gems every day', 'VIP banner and title', 'Gold name tag'], '299', 'crimson');
  h += pass('PassCoins', X + 740, 'coin', '2x COINS', ['Double coins every match', 'Coins only, no power'], '199', 'leather');
  h += cin('GemPacksTitle', 'GEM PACKS', X + 40, Y + 472, 22);
  [['100', '49'], ['550', '199'], ['1,200', '399'], ['3,000', '899']].forEach(([g, r], i) => {
    const cx = X + 40 + i * 345;
    h += itemCard('GemPack' + (i + 1), cx, Y + 512, 330, 230, 'gem', g + ' GEMS', '', { strip: false, glyphColor: '#7fb8ff', nameSize: 22 });
    // bigger packs show a bigger pile of gems
    [[-70, 38, 54], [62, 30, 60], [-46, 92, 46], [70, 96, 50]].slice(0, i).forEach(([dx, dy, s], k) => { h += icon(`GemPack${i + 1}Extra${k + 1}`, 'gem', cx + 165 + dx - s / 2, Y + 512 + dy, s, '#5aa2f2'); });
    h += leather('GemPack' + (i + 1) + 'Price', cx, Y + 752, 330, 48) + icon('GemPack' + (i + 1) + 'PriceIcon', 'robux', cx + 118, Y + 763, 26, C.goldHi, T.surfaceHole) + txt('GemPack' + (i + 1) + 'PriceValue', r, cx + 152, Y + 762, 22, C.number, { weight: 900 });
  });
  return h;
};

// ================================================================ 5. SHOP - LUCKY SPIN
S.ShopSpin = () => {
  let h = blurred();
  const X = 230, Y = 120, W = 1460, H = 840;
  h += windowFrame('ShopWindow', X, Y, W, H, 'SHOP') + shopTop(X, Y, W, 2) + sep('ShopLine', X + 40, Y + 170, W - 80);
  // wheel
  const cx = X + 340, cy = Y + 510, r = 280, n = 8;
  const cols = ['#2c231b', '#4a3a28', '#2c231b', '#4a3a28', '#2c231b', '#4a3a28', '#2c231b', '#4a3a28'];
  let wedges = '';
  for (let i = 0; i < n; i++) {
    const a1 = (i / n) * 2 * Math.PI - Math.PI / 2 - Math.PI / n, a2 = a1 + 2 * Math.PI / n, pts = [[r, r]];
    for (let k = 0; k <= 12; k++) { const a = a1 + (a2 - a1) * k / 12; pts.push([r + r * Math.cos(a), r + r * Math.sin(a)]); }
    wedges += `<path d="M${pts.map(p => p[0].toFixed(1) + ' ' + p[1].toFixed(1)).join(' L')} Z" fill="${cols[i]}" stroke="${C.goldDeep}" stroke-width="2"/>`;
  }
  h += box('WheelRim', cx - r - 12, cy - r - 12, 2 * r + 24, 2 * r + 24, `border-radius:${r + 12}px;background:${C.rim};box-shadow:0 0 0 2px ${C.line},0 8px 20px rgba(0,0,0,.6);`);
  h += `<svg id="Wheel" style="position:absolute;left:${cx - r}px;top:${cy - r}px" width="${2 * r}" height="${2 * r}" viewBox="0 0 ${2 * r} ${2 * r}">${wedges}</svg>`;
  const prizes = [['coin', '500'], ['gem', '20'], ['helm', 'ARMOR'], ['coin', '100'], ['banner', 'BANNER'], ['gem', '5'], ['crate', 'CRATE'], ['coin', '250']];
  prizes.forEach(([g, l], i) => {
    const a = (i / n) * 2 * Math.PI - Math.PI / 2, px = cx + Math.cos(a) * r * 0.64, py = cy + Math.sin(a) * r * 0.64;
    h += icon('Prize' + (i + 1) + 'Icon', g, px - 24, py - 34, 48, g === 'gem' ? '#5aa2f2' : g === 'coin' ? C.number : C.parchment, '#3a2d1f') + txt('Prize' + (i + 1) + 'Text', l, px, py + 16, 16, C.parchment, { align: 'center', weight: 900, w: 120 });
  });
  h += box('WheelHub', cx - 34, cy - 34, 68, 68, `border-radius:34px;background:linear-gradient(135deg,${C.goldHi},${C.goldDeep});box-shadow:0 0 0 2px #1a130c,0 4px 10px rgba(0,0,0,.6);`);
  h += `<svg id="WheelPointer" style="position:absolute;left:${cx - 22}px;top:${cy - r - 30}px" width="44" height="52" viewBox="0 0 44 52"><path d="M2 2 L42 2 L22 50 Z" fill="${C.goldHi}" stroke="#1a130c" stroke-width="2"/></svg>`;
  // options
  h += vdiv('SpinDivider', X + 700, Y + 196, 580);
  h += cin('SpinTitle', 'LUCKY SPIN', X + 740, Y + 196, 30) + txt('SpinNote', 'Spin to win coins, gems and cosmetics!', X + 740, Y + 240, 18, C.parchment);
  h += leather('FreeSpin', X + 740, Y + 290, 680, 120) + icon('FreeSpinIcon', 'wheel', X + 760, Y + 316, 68, C.parchment, T.surfaceHole) + cin('FreeSpinTitle', 'SPIN', X + 850, Y + 310, 24) +
    txt('FreeSpinText', 'Pay with gems you earned', X + 850, Y + 346, 17, C.parchment) + button('SpinButton', 'crimson', X + 1180, Y + 318, 220, 64, '', 22) +
    icon('SpinButtonIcon', 'gem', X + 1214, Y + 334, 32, '#7fb8ff', C.crimson) + cin('SpinButtonLabel', '50', X + 1300, Y + 332, 26, C.goldHi, { align: 'center', w: 120 });
  h += cin('LuckyTitle', 'LUCKY SPINS', X + 740, Y + 440, 22) + txt('LuckyText', 'Better odds for rare cosmetics', X + 740, Y + 474, 17, C.parchment);
  [['1x', '49'], ['15x', '599'], ['30x', '999']].forEach(([c, p], i) => {
    const bx = X + 740 + i * 230;
    h += leather('Lucky' + c, bx, Y + 516, 220, 150) + cin('Lucky' + c + 'Count', c, bx + 110, Y + 534, 36, C.goldHi, { align: 'center', w: 220 }) + txt('Lucky' + c + 'Label', 'LUCKY SPINS', bx + 110, Y + 584, 15, C.parchment, { align: 'center', weight: 900, w: 220 }) +
      icon('Lucky' + c + 'PriceIcon', 'robux', bx + 70, Y + 618, 26, C.goldHi, T.surfaceHole) + txt('Lucky' + c + 'Price', p, bx + 104, Y + 617, 22, C.number, { weight: 900 });
  });
  h += button('OddsButton', 'leather', X + 740, Y + 696, 260, 54, 'SEE ODDS', 19) + txt('SpinsOwned', 'You have <span style="color:#f3c75a">3</span> lucky spins', X + 1030, Y + 710, 18, C.parchment);
  return h;
};

// ================================================================ 6. CRATE OPEN / REWARD REVEAL
S.CrateReveal = () => {
  let h = blurred() + box('DarkScrim', 0, 0, 1920, 1080, 'background:rgba(6,4,3,.55);');
  let rays = '';
  for (let i = 0; i < 16; i++) { const a = i / 16 * 2 * Math.PI, b = a + 0.09; rays += `<path d="M450 450 L${(450 + 600 * Math.cos(a)).toFixed(0)} ${(450 + 600 * Math.sin(a)).toFixed(0)} L${(450 + 600 * Math.cos(b)).toFixed(0)} ${(450 + 600 * Math.sin(b)).toFixed(0)} Z" fill="#f6dc9c" fill-opacity="0.10"/>`; }
  h += `<svg id="Rays" style="position:absolute;left:510px;top:70px" width="900" height="900" viewBox="0 0 900 900">${rays}</svg>`;
  h += pic('RevealSparkLeft', IM.sparkle, 700, 132, 46, 38) + cin('RevealTitle', 'NEW ITEM!', 960, 120, 54, C.goldHi, { align: 'center' }) + pic('RevealSparkRight', IM.sparkle, 1176, 132, 46, 38, 'transform:scaleX(-1);');
  h += itemCard('RevealCard', 780, 220, 360, 480, 'axe', '', null, { selected: true, strip: false, rarity: 'Legendary' });
  h += box('RevealNamePlate', 780, 640, 360, 60, 'background:#140f0b;box-shadow:inset 0 1px 0 #a9844a;') + cin('RevealName', 'GOLDEN AXE', 960, 652, 28, C.goldHi, { align: 'center' });
  h += txt('RevealType', 'WEAPON SKIN', 960, 718, 20, C.parchment, { align: 'center', weight: 900 });
  h += button('OpenAgainButton', 'leather', 660, 790, 290, 66, 'OPEN AGAIN', 22) + button('ClaimButton', 'crimson', 970, 790, 290, 66, 'CLAIM', 24);
  return h;
};

// ================================================================ 7. COUNTDOWN
S.Countdown = () => {
  let h = sharp();
  h += crimson('ReadyBanner', 660, 300, 600, 76) + cin('ReadyText', 'GET READY', 960, 316, 38, C.goldHi, { align: 'center' });
  h += cin('CountNumber', '3', 960, 380, 220, C.goldHi, { align: 'center', extra: 'text-shadow:0 6px 0 #5a0f16,0 10px 24px rgba(0,0,0,.6);' });
  h += leather('GoalPlate', 610, 660, 700, 60) + icon('GoalIcon', 'trophy', 632, 672, 36, C.parchment, T.surfaceHole) + txt('GoalText', 'LAST ONE STANDING WINS', 990, 676, 24, C.parchment, { align: 'center', weight: 900 });
  h += txt('PlayersText', '24 PLAYERS', 960, 736, 20, C.number, { align: 'center', weight: 900 });
  return h;
};

// ================================================================ 8 + 9. MATCH HUD (PC and phone)
function matchHud(phone) {
  let h = sharp();
  // top status plate
  h += leather('StatusPlate', 660, 24, 600, 66) + icon('AliveIcon', 'people', 684, 40, 34, C.parchment, T.surfaceHole) + txt('AliveText', '18 LEFT', 728, 41, 24, C.number, { weight: 900 }) +
    box('StatusLine1', 858, 34, 2, 46, `background:${C.goldDeep};`) + icon('ZoneIcon', 'zone', 882, 40, 34, C.parchment, T.surfaceHole) + txt('ZoneText', 'ZONE 0:42', 926, 41, 24, C.number, { weight: 900 }) +
    box('StatusLine2', 1082, 34, 2, 46, `background:${C.goldDeep};`) + icon('KillsIcon', 'skull', 1106, 40, 34, C.parchment, T.surfaceHole) + txt('KillsText', '3', 1150, 41, 24, C.number, { weight: 900 });
  // event banner (the crimson block)
  h += crimson('EventBanner', 700, 108, 520, 56) + icon('EventIcon', 'crate', 724, 120, 32, C.goldHi, C.crimson) + cin('EventText', 'SUPPLY DROP IN THE MIDDLE!', 978, 122, 20, C.goldHi, { align: 'center', w: 460 });
  // kill feed
  [['Knight42', 'sword', 'Archer7'], ['Rosie', 'bow', 'Bob_99'], ['ZoneTime', 'zone', 'Lucas']].forEach(([a, g, b], i) => {
    const y = 24 + i * 46;
    h += leather('Feed' + (i + 1), 1500, y, 384, 38) + txt('Feed' + (i + 1) + 'A', a, 1514, y + 9, 16, C.parchment, { weight: 900 }) + icon('Feed' + (i + 1) + 'Icon', g, 1678, y + 7, 24, C.number, T.surfaceHole) + txt('Feed' + (i + 1) + 'B', b, 1870, y + 9, 16, C.parchment, { align: 'right', weight: 900 });
  });
  // crosshair
  h += box('Crosshair', 956, 536, 8, 8, `border-radius:4px;background:${C.goldHi};box-shadow:0 0 0 1.5px #1a130c;`);
  // pickup prompt
  h += leather('PickupPrompt', 1040, 600, 300, 54) + box('PickupKey', 1052, 610, 34, 34, `background:${C.parchment};border-radius:2px;`) +
    txt('PickupKeyText', phone ? '!' : 'E', 1069, 614, 20, C.ink, { align: 'center', weight: 900, shadow: false, w: 34 }) + txt('PickupText', 'PICK UP', 1100, 616, 18, C.parchment, { weight: 900 }) + cin('PickupItem', 'MACE', 1228, 614, 20, C.goldHi);
  // health + slots (bottom centre)
  const sy = phone ? 896 : 914, slot = phone ? 92 : 100;
  const total = 3 * slot + 2 * 12 + 28 + 3 * 72 + 2 * 10, sx = 960 - total / 2;
  h += icon('HealthIcon', 'heart', sx, sy - 54, 34, C.health) + bar('HealthBar', sx + 44, sy - 46, total - 104, 20, 0.85, REDBAR) + txt('HealthText', '85', sx + total, sy - 50, 24, C.parchment, { align: 'right', weight: 900, w: 60 });
  [['sword', 'SWORD', '1'], ['bow', 'BOW', '2'], ['potion', 'POTION', '3']].forEach(([g, n, k], i) => {
    const x = sx + i * (slot + 12);
    h += itemCard('Slot' + (i + 1), x, sy, slot, slot, g, '', null, { selected: i === 0, strip: false }) + tag('Slot' + (i + 1) + 'Key', phone ? n : k, x + (phone ? 6 : 6), sy + slot - 26, phone ? slot - 12 : 22, 20, phone ? 11 : 13);
  });
  const bx = sx + 3 * slot + 2 * 12 + 14;
  h += diamond('SlotStud', bx, sy + slot / 2, 10);
  [['bandage', 'x2'], [null, ''], ['lock', '']].forEach(([g, a], i) => {
    const x = bx + 14 + i * 82, y = sy + (slot - 72) / 2;
    h += leather('Bag' + (i + 1), x, y, 72, 72) + (g ? icon('Bag' + (i + 1) + 'Icon', g, x + 16, y + 12, 40, g === 'lock' ? C.sep : C.parchment, T.surfaceHole) : '') +
      (a ? txt('Bag' + (i + 1) + 'Count', a, x + 66, y + 48, 15, C.number, { align: 'right', weight: 900, w: 60 }) : '');
  });
  if (phone) {
    // thumbstick
    h += box('Thumbstick', 120, 700, 240, 240, `border-radius:120px;background:rgba(20,15,11,.45);box-shadow:inset 0 0 0 2px rgba(169,132,74,.7);`) +
      box('ThumbKnob', 195, 775, 90, 90, `border-radius:45px;background:${T.surfaceBg};box-shadow:inset 0 0 0 2px ${C.goldHi},0 4px 10px rgba(0,0,0,.55);`);
    h += roundBtn('AttackButton', 1680, 830, 170, 'sword', 'ATTACK') + roundBtn('HeavyButton', 1500, 900, 104, 'burst', 'HEAVY') + roundBtn('BlockButton', 1560, 740, 104, 'shield', 'BLOCK') +
      roundBtn('JumpButton', 1780, 640, 104, 'arrowUp', 'JUMP') + roundBtn('SprintButton', 1840, 980, 80, 'sprint') + roundBtn('CrouchButton', 1620, 610, 80, 'arrowDown');
    h += roundBtn('MenuButton', 60, 60, 72, 'gear');
  } else {
    h += leather('KeyHelp', 24, 980, 520, 76) + txt('KeyHelp1', 'CLICK attack · HOLD heavy · RIGHT CLICK block', 40, 992, 16, C.parchment, { weight: 900 }) +
      txt('KeyHelp2', 'SHIFT sprint · C crouch · 1 2 3 switch', 40, 1022, 16, C.parchment, { weight: 900 });
  }
  return h;
}
S.MatchHUD = () => matchHud(false);
S.MatchHUDPhone = () => matchHud(true);

// ================================================================ 10 + 11. RESULTS (eliminated / victory)
function results(victory) {
  let h = blurred();
  const X = 230, Y = 128, W = 1460, H = 824;
  h += windowFrame('ResultsWindow', X, Y, W, H, victory ? 'VICTORY' : 'ELIMINATED', { close: false });
  // place banner
  h += box('PlaceBanner', X + 39, Y + 96, 673, 133, `background:#050501;overflow:hidden;border-radius:2px;box-shadow:0 0 0 1px ${C.goldDeep},0 4px 10px rgba(0,0,0,.55);`,
    `<div style="position:absolute;left:186px;top:0;width:487px;height:133px;background:url(${IM.backdrop}) center/cover"></div><div style="position:absolute;left:186px;top:0;width:220px;height:133px;background:linear-gradient(90deg,#050501 0%,rgba(5,5,1,.55) 45%,rgba(5,5,1,0) 100%)"></div>`);
  h += cin('PlaceText', victory ? '#1' : '#7', X + 54, Y + 108, 54, victory ? C.goldHi : C.gold) + cin('PlaceOf', victory ? 'LAST ONE STANDING' : 'OF 24 PLAYERS', X + 56, Y + 176, 20, C.parchment);
  if (victory) h += icon('PlaceTrophy', 'trophy', X + 150, Y + 116, 56, C.goldHi, '#050501');
  h += tag('SurvivedTag', victory ? 'SURVIVED 9:40' : 'SURVIVED 4:12', X + 520, Y + 192, 170, 24, 13);
  h += sep('ResultsLineTop', X + 39, Y + 240, 673);
  h += leather('LevelCard', X + 39, Y + 254, 331, 55) + icon('LevelIcon', 'star', X + 50, Y + 263, 36, C.parchment, T.surfaceHole) +
    txt('LevelText', `Level 12 <span style="font-size:11px;color:${C.number};font-weight:900">+120XP</span>`, X + 96, Y + 263, 16, C.parchment) + bar('LevelBar', X + 96, Y + 286, 258, 12, 0.56);
  h += statCard('DamageCard', X + 381, Y + 254, 331, 55, 'sword', victory ? '2,840' : '1,240') + statCard('KillsCard', X + 39, Y + 321, 331, 55, 'skull', victory ? '8' : '3') + statCard('TimeCard', X + 381, Y + 321, 331, 55, 'clock', victory ? '9:40' : '4:12');
  h += sep('ResultsLineBottom', X + 39, Y + 388, 673);
  h += pic('RewardsSpark', IM.sparkle, X + 43, Y + 404, 46, 38) + cin('RewardsTitle', 'REWARDS', X + 98, Y + 410, 19);
  const rw = victory ? [['star', 'XP', '+300'], ['coin', 'COINS', '+250'], ['gem', 'GEMS', '+10'], ['sword', 'MASTERY', '+80'], ['banner', 'BANNER', 'NEW']] :
    [['star', 'XP', '+120'], ['coin', 'COINS', '+85'], ['gem', 'GEMS', '+2'], ['sword', 'MASTERY', '+40']];
  rw.forEach(([g, n, a], i) => { h += itemCard('Reward' + (i + 1), X + 39 + 137 * i, Y + 452, 124, 144, g, n, a, { glyphColor: g === 'gem' ? '#7fb8ff' : C.goldHi }); });
  if (victory) h += button('ContinueButton', 'crimson', X + 39, Y + 716, 673, 58, 'RETURN TO LOBBY', 22);
  else h += button('SpectateButton', 'crimson', X + 39, Y + 716, 260, 58, 'SPECTATE', 22, 'eye') + button('LobbyButton', 'leather', X + 311, Y + 716, 401, 58, 'RETURN TO LOBBY', 22);
  h += vdiv('ResultsDivider', X + 723, Y + 96, 678);
  // mastery list
  h += crimson('MasteryHeader', X + 736, Y + 96, 684, 56) + cin('MasteryTitle', 'WEAPON MASTERY', X + 1078, Y + 110, 22, C.goldHi, { align: 'center' });
  const rows = [['sword', 'SWORD', 4, 0.62, '620 / 1,000'], ['shield', 'SHIELD', 2, 0.3, '150 / 500'], ['bow', 'BOW', 1, 0.12, '30 / 250'], ['axe', 'AXE', 3, 0.8, '640 / 800'], ['spear', 'SPEAR', 1, 0.05, '10 / 250']];
  let list = '';
  rows.forEach(([g, n, lv, f, xp], k) => {
    const y = k * 122, id = 'Mastery' + (k + 1);
    list += leather(id, 0, y, 684, 110) + box(id + 'Portrait', 8, y + 8, 95, 95, `background:${C.parchment};box-shadow:0 0 0 1.5px ${C.goldDeep}`) + icon(id + 'Icon', g, 22, y + 14, 66, C.ink, C.parchment) +
      box(id + 'PortraitLine', 9, y + 83, 93, 1, `background:${C.goldDeep}`) + txt(id + 'Lvl', 'Lvl. ' + lv, 55.5, y + 86, 13, C.ink, { align: 'center', weight: 900, shadow: false, w: 95 }) +
      txt(id + 'Name', n, 120, y + 18, 21, C.parchment, { weight: 900 }) + box(id + 'Tag', 547, y + 13, 124, 24, `border-radius:2px;background:linear-gradient(90deg,#d98a02 0%,#f9d43c 40%,#f6d33a 70%,#d98a02 100%);box-shadow:0 2px 3px rgba(0,0,0,.5);`) +
      txt(id + 'TagText', 'MASTERY ' + lv, 609, y + 17, 12.8, '#140c00', { align: 'center', weight: 900, shadow: false, w: 124 }) +
      txt(id + 'Gain', `Mastery ${lv} <span style="font-size:11px;color:${C.number};font-weight:900">+40XP</span>`, 116, y + 56, 15, C.parchment) +
      bar(id + 'Bar', 116, y + 84, 463, 13, f) + txt(id + 'Xp', xp, 670, y + 82, 12, C.number, { align: 'right', weight: 900 });
  });
  h += box('MasteryList', X + 736, Y + 164, 684, 610, 'overflow:hidden;', list + fadeList('MasteryFade', 0, 566, 684));
  return h;
}
S.ResultsEliminated = () => results(false);
S.ResultsVictory = () => results(true);

// ================================================================ 12. SPECTATE
S.Spectate = () => {
  let h = sharp();
  h += leather('AlivePlate', 790, 24, 340, 60) + icon('AliveIcon', 'people', 812, 37, 34, C.parchment, T.surfaceHole) + txt('AliveText', '6 PLAYERS LEFT', 980, 39, 22, C.number, { align: 'center', weight: 900 });
  h += leather('SpectatePlate', 610, 890, 700, 120);
  h += box('PrevButton', 626, 912, 76, 76, leatherCss() + `box-shadow:inset 0 0 0 2px ${C.goldDeep};`) + icon('PrevIcon', 'chevL', 640, 926, 48, C.gold);
  h += box('NextButton', 1218, 912, 76, 76, leatherCss() + `box-shadow:inset 0 0 0 2px ${C.goldDeep};`) + icon('NextIcon', 'chevR', 1232, 926, 48, C.gold);
  h += icon('WatchIcon', 'eye', 728, 904, 30, C.parchment, T.surfaceHole) + cin('WatchTitle', 'SPECTATING', 768, 904, 20) + txt('WatchName', 'Knight42', 960, 936, 30, C.parchment, { align: 'center', weight: 900 });
  h += icon('WatchKillsIcon', 'skull', 740, 974, 24, C.parchment, T.surfaceHole) + txt('WatchKills', '5', 772, 974, 20, C.number, { weight: 900 }) +
    icon('WatchHealthIcon', 'heart', 830, 974, 24, C.health) + bar('WatchHealth', 864, 980, 330, 14, 0.6, REDBAR);
  h += button('LeaveButton', 'crimson', 1560, 950, 324, 64, 'RETURN TO LOBBY', 20);
  return h;
};

// ================================================================ 13. MASTERY
S.Mastery = () => {
  let h = blurred();
  const X = 230, Y = 120, W = 1460, H = 840;
  h += windowFrame('MasteryWindow', X, Y, W, H, 'MASTERY');
  h += itemCard('MasteryFocus', X + 40, Y + 100, 420, 300, 'sword', 'SWORD', null, { strip: false, selected: true, nameSize: 28 });
  h += leather('FocusLevel', X + 40, Y + 416, 420, 70) + cin('FocusLevelText', 'MASTERY 4', X + 58, Y + 428, 22) + bar('FocusBar', X + 58, Y + 462, 300, 12, 0.62) + txt('FocusXp', '620 / 1,000', X + 444, Y + 458, 14, C.number, { align: 'right', weight: 900 });
  h += cin('UnlocksTitle', 'UNLOCKS', X + 40, Y + 506, 19);
  [['Mastery 2', 'Steel Sword skin', true], ['Mastery 5', 'Golden Sword skin', false], ['Mastery 8', 'Flame trail', false], ['Mastery 10', 'Title: Blade Master', false]].forEach(([l, n, done], i) => {
    const y = Y + 540 + i * 64;
    h += leather('Unlock' + (i + 1), X + 40, y, 420, 54) + icon('Unlock' + (i + 1) + 'Icon', done ? 'check' : 'lock', X + 54, y + 13, 28, done ? C.number : C.parchment, T.surfaceHole) +
      txt('Unlock' + (i + 1) + 'Level', l, X + 94, y + 7, 13, C.number, { weight: 900 }) + txt('Unlock' + (i + 1) + 'Name', n, X + 94, y + 25, 18, C.parchment, { weight: 900 });
  });
  h += vdiv('MasteryDivider', X + 486, Y + 100, 700);
  const rows = [['sword', 'SWORD', 4, 0.62], ['axe', 'AXE', 3, 0.8], ['spear', 'SPEAR', 1, 0.05], ['mace', 'MACE', 2, 0.4], ['dagger', 'DAGGER', 1, 0.2], ['shield', 'SHIELD', 2, 0.3], ['bow', 'BOW', 1, 0.12]];
  let list = '';
  rows.forEach(([g, n, lv, f], k) => {
    const y = k * 104, id = 'Weapon' + (k + 1);
    list += box(id, 0, y, 900, 94, leatherCss() + (k === 0 ? `box-shadow:inset 0 0 0 2px ${C.goldHi},0 4px 10px rgba(0,0,0,.55);` : '')) +
      box(id + 'Portrait', 8, y + 8, 78, 78, `background:${C.parchment};box-shadow:0 0 0 1.5px ${C.goldDeep}`) + icon(id + 'Icon', g, 17, y + 15, 60, C.ink, C.parchment) +
      txt(id + 'Name', n, 104, y + 16, 21, C.parchment, { weight: 900 }) + bar(id + 'Bar', 104, y + 58, 620, 13, f) +
      box(id + 'Tag', 760, y + 32, 124, 26, `border-radius:2px;background:linear-gradient(90deg,#d98a02 0%,#f9d43c 40%,#f6d33a 70%,#d98a02 100%);`) + txt(id + 'TagText', 'MASTERY ' + lv, 822, y + 37, 12.8, '#140c00', { align: 'center', weight: 900, shadow: false, w: 124 });
  });
  h += box('WeaponList', X + 512, Y + 100, 900, 700, 'overflow:hidden;', list + fadeList('WeaponListFade', 0, 656, 900));
  return h;
};

// ================================================================ 14. LOCKER (cosmetics)
S.Locker = () => {
  let h = blurred();
  const X = 230, Y = 120, W = 1460, H = 840;
  h += windowFrame('LockerWindow', X, Y, W, H, 'LOCKER') + tabRow('LockerTab', X + 500, Y + 104, ['ARMOR', 'SKINS', 'TITLES'], 0);
  h += box('Preview', X + 40, Y + 104, 420, 620, `border-radius:3px;background:linear-gradient(180deg,#1f1913,#0e0b09);box-shadow:inset 0 0 0 1px rgba(169,132,74,.55),0 4px 10px rgba(0,0,0,.55);`) +
    icon('PreviewFigure', 'helm', X + 90, Y + 190, 320, C.goldDeep, '#14100c') + cin('PreviewName', 'KNIGHT ARMOR', X + 250, Y + 600, 26, C.goldHi, { align: 'center' }) +
    rarityTag('PreviewRarity', 'Epic', X + 188, Y + 650);
  h += button('EquipButton', 'crimson', X + 40, Y + 744, 420, 60, 'EQUIP', 24);
  const items = [['Common', 'LEATHER', true, ''], ['Uncommon', 'SCOUT', false, ''], ['Rare', 'GUARD', false, ''], ['Epic', 'KNIGHT', false, ''],
    ['Legendary', 'KING', false, 'WIN 10'], ['Rare', 'RANGER', false, 'LVL 20'], ['Epic', 'DRAGON', false, 'TOP 3 x5'], ['Uncommon', 'MONK', false, '']];
  items.forEach(([r, n, eq, lock], i) => {
    h += itemCard('Armor' + (i + 1), X + 500 + (i % 4) * 228, Y + 176 + Math.floor(i / 4) * 300, 214, 286, 'helm', n, null, { strip: false, rarity: r, check: eq, selected: i === 3, locked: lock, glyphColor: RARITY[r][1] });
  });
  h += txt('LockerNote', 'Looks only. Armor never changes your power.', X + 500, Y + 790, 17, C.parchment, { extra: 'opacity:.85;' });
  return h;
};

// ================================================================ 15. SETTINGS
S.Settings = () => {
  let h = blurred();
  const X = 510, Y = 150, W = 900, H = 780;
  h += windowFrame('SettingsWindow', X, Y, W, H, 'SETTINGS');
  const rows = [['music', 'MUSIC', 0.7], ['speaker', 'SOUNDS', 0.85], ['burst', 'SCREEN SHAKE', true], ['eye', 'CAMERA EFFECTS', true], ['gear', 'LOW GRAPHICS', false], ['gem', 'AFK MODE', false]];
  rows.forEach(([g, n, v], i) => {
    const y = Y + 104 + i * 86;
    h += leather('Setting' + (i + 1), X + 40, y, W - 80, 72) + icon('Setting' + (i + 1) + 'Icon', g, X + 58, y + 18, 36, C.parchment, T.surfaceHole) + cin('Setting' + (i + 1) + 'Name', n, X + 112, y + 22, 21);
    if (typeof v === 'number') {
      h += bar('Setting' + (i + 1) + 'Slider', X + 470, y + 30, 300, 12, v) + diamond('Setting' + (i + 1) + 'Knob', X + 470 + 300 * v, y + 36, 22) + txt('Setting' + (i + 1) + 'Value', Math.round(v * 100) + '%', X + 840, y + 24, 20, C.number, { align: 'right', weight: 900, w: 60 });
    } else {
      h += box('Setting' + (i + 1) + 'Toggle', X + 720, y + 18, 120, 36, `border-radius:2px;background:${v ? GOLDBAR : '#0b0806'};box-shadow:inset 0 0 0 1px ${v ? C.goldHi : '#3a2d1f'};`) +
        box('Setting' + (i + 1) + 'ToggleKnob', X + (v ? 786 : 724), y + 22, 50, 28, `border-radius:2px;background:${T.surfaceBg};box-shadow:inset 0 0 0 1px ${C.goldDeep};`) +
        txt('Setting' + (i + 1) + 'ToggleText', v ? 'ON' : 'OFF', X + (v ? 754 : 812), y + 26, 15, v ? '#140c00' : C.parchment, { align: 'center', weight: 900, shadow: !v, w: 60 });
    }
  });
  h += button('DoneButton', 'crimson', X + 300, Y + H - 120, 300, 64, 'DONE', 24);
  return h;
};

// ================================================================ 16. POPUPS (level up + AFK reward + toast)
S.Popups = () => {
  let h = blurred();
  // level up
  const X = 150, Y = 210, W = 760, H = 600;
  h += windowFrame('LevelUpWindow', X, Y, W, H, 'LEVEL UP!', { close: false });
  h += cin('LevelUpNumber', 'LEVEL 5', X + W / 2, Y + 110, 64, C.goldHi, { align: 'center' }) + txt('LevelUpText', 'You unlocked a new weapon!', X + W / 2, Y + 196, 22, C.parchment, { align: 'center', weight: 900 });
  h += itemCard('LevelUpUnlock', X + W / 2 - 110, Y + 240, 220, 220, 'thrown', 'THROWING KNIVES', 'NEW', {});
  h += button('LevelUpButton', 'crimson', X + W / 2 - 150, Y + H - 110, 300, 64, 'AWESOME!', 24);
  // AFK reward
  const X2 = 1010, Y2 = 210, W2 = 760, H2 = 600;
  h += windowFrame('AfkWindow', X2, Y2, W2, H2, 'AFK REWARD', { close: false });
  h += icon('AfkGemIcon', 'gem', X2 + W2 / 2 - 80, Y2 + 120, 160, '#5aa2f2', '#14100c') + cin('AfkGemAmount', '+12 GEMS', X2 + W2 / 2, Y2 + 300, 48, C.goldHi, { align: 'center' });
  h += txt('AfkGemText', 'Thanks for waiting in the lobby!', X2 + W2 / 2, Y2 + 368, 21, C.parchment, { align: 'center', weight: 900 }) + bar('AfkGemBar', X2 + 180, Y2 + 412, 400, 14, 0.24) + txt('AfkGemCap', '12 / 50 today', X2 + W2 / 2, Y2 + 434, 16, C.number, { align: 'center', weight: 900 });
  h += button('AfkClaimButton', 'crimson', X2 + W2 / 2 - 150, Y2 + H2 - 110, 300, 64, 'CLAIM', 24);
  // toasts
  h += leather('ToastCoins', 760, 40, 400, 60) + icon('ToastCoinsIcon', 'coin', 780, 51, 38, C.number, T.surfaceHole) + txt('ToastCoinsText', '+85 COINS', 990, 55, 26, C.number, { align: 'center', weight: 900 });
  h += leather('ToastUnlock', 660, 920, 600, 70) + icon('ToastUnlockIcon', 'banner', 680, 935, 40, C.goldHi, T.surfaceHole) + cin('ToastUnlockTitle', 'NEW BANNER', 740, 928, 18) + txt('ToastUnlockText', 'Win 3 matches in a row', 740, 954, 17, C.parchment);
  return h;
};

// ---------------------------------------------------------------- round 3 screens (screens_v3.js)
const V3 = require('./screens_v3')({ C, RARITY, T, box, pic, txt, cin, leather, crimson, leatherCss, icon, itemCard, rarityTag, tag, button, tabRow, windowFrame, blurred, sharp, fadeList, sep, vdiv, bar, currency, IM, SHADOW });
for (const k in V3) S[k] = k === 'ShopCrates' ? () => V3.ShopCrates(shopTop) : V3[k];

// ---------------------------------------------------------------- page
const order = ['LobbyHUD', 'Loadout', 'ShopCrates', 'ShopPasses', 'ShopSpin', 'CrateReveal', 'Countdown', 'MatchHUD', 'MatchHUDPhone', 'ResultsEliminated', 'ResultsVictory', 'Spectate', 'Mastery', 'Locker', 'Settings', 'Popups', 'DailyRewards', 'CrateOpen', 'CrateResult', 'LockerTitles', 'GameFeedback'];
const sections = order.map(n => `<section class="screen" id="${n}">${S[n]()}</section>`).join('\n');
const page = `<!doctype html><html><head><meta charset="utf-8"><title>Medieval Last Stand UI</title>
<link href="https://fonts.googleapis.com/css2?family=Montserrat:wght@800;900&family=Cinzel:wght@900&display=block" rel="stylesheet">
<style>body{margin:0;background:#111}.screen{position:relative;width:1920px;height:1080px;overflow:hidden;display:block}.screen *{box-sizing:border-box}img{display:block}</style>
<script>addEventListener('DOMContentLoaded',()=>{const n=location.hash.slice(1);if(n)document.querySelectorAll('.screen').forEach(s=>{if(s.id!==n)s.style.display='none'})})</script>
</head><body>
${sections}
</body></html>`;
fs.writeFileSync(path.join(OUT, THEME === 'classic' ? 'screens.html' : 'screens_' + THEME + '.html'), page);
fs.writeFileSync(path.join(OUT, 'screens.json'), JSON.stringify(order));
console.log('screens.html', (page.length / 1024 / 1024).toFixed(1) + ' MB,', order.length, 'screens');
