// Brainrot UI Builder. Builds 10 frames on the page "Brainrot UI" of the "Game ui" Figma file.
// Pieces are clones of a Kit frame, which holds clones of the owner's "reference style" frame, so every stroke, gradient
// and shadow is the owner's. This is a separate game from Shear the Sheep: only the style pieces and generic Studs pack icons
// are copied across, the background is the owner's plain BKG frame, and no other page is edited. Sample numbers are stand-ins.
// Runs three ways: pasted into use_figma, as a local dev plugin, and in ../preview/preview.js for a free layout check.
const PAGE_NAME = 'Brainrot UI', SRC_PAGE = '22:2', KIT_SRC = '22:3', ICONS_SRC = '22:22', BKG_NODE = '1:2', BRIDGE = 'http://localhost:8801/';
const KEEP_ICONS = ['Robux', 'Backpack', 'Cash', 'Crown', 'Bolt', 'Gift', 'Calendar', 'Clock', 'Checkmark', 'Rebirth', 'Clover', 'Star'];
const NEW_ICONS = ['Tung', 'SixSeven', 'Toilet', 'Mewing', 'Exploding', 'Nerd', 'Zany', 'Wheel', 'ArrowDown'];
let page, K = {}, IC = {};
const made = [];
const copy = v => JSON.parse(JSON.stringify(v));
const hx = (h, a) => { const n = parseInt(h.slice(1), 16); return { r: (n >> 16 & 255) / 255, g: (n >> 8 & 255) / 255, b: (n & 255) / 255, a: a === undefined ? 1 : a }; };
const solid = (h, o) => { const c = hx(h); return { type: 'SOLID', color: { r: c.r, g: c.g, b: c.b }, opacity: o === undefined ? 1 : o }; };
const grad = (a, b, oa, ob) => ({ type: 'GRADIENT_LINEAR', gradientTransform: [[0, 1, 0], [-1, 0, 1]], gradientStops: [{ position: 0, color: hx(a, oa) }, { position: 1, color: hx(b, ob) }] });
const radial = (a, b) => ({ type: 'GRADIENT_RADIAL', gradientTransform: [[1, 0, 0], [0, 1, 0]], gradientStops: [{ position: 0, color: hx(a) }, { position: 1, color: hx(b) }] });
const GREEN = '#7CFF00', GOLD = '#FFE94D', RED = '#FF4D4D';
const PAL = {
  green: { a: '#FFFF00', b: '#15FF00', inner: '#E6FFA8', dark: '#062000', tx: '#0F4D00', tint: '#D4FFAD' },
  red: { a: '#FF008C', b: '#FF0004', inner: '#FFA8A8', dark: '#200000', tx: '#590909', tint: '#FFADAD' },
  orange: { a: '#FFEA00', b: '#FF6A00', inner: '#FFE6A8', dark: '#201000', tx: '#5C2A00', tint: '#FFE3AD' },
  cyan: { a: '#00EEFF', b: '#0077FF', inner: '#A8F0FF', dark: '#001620', tx: '#00305C', tint: '#ADE6FF' },
  purple: { a: '#9900FF', b: '#00BBFF', inner: '#D8B8FF', dark: '#0C0620', tx: '#2A0E66', tint: '#D6CCFF' },
  magenta: { a: '#EA00FF', b: '#6A00FF', inner: '#F2B8FF', dark: '#180620', tx: '#3E0A66', tint: '#EFC4FF' },
  gray: { a: '#A3A3A3', b: '#616161', inner: '#D9D9D9', dark: '#101010', tx: '#202020', tint: '#DDDDDD' },
};

// ---- pieces
function G(p, name, x, y, w, h) { const f = figma.createFrame(); f.name = name; f.fills = []; f.clipsContent = false; f.resize(w, h); p.appendChild(f); f.x = x; f.y = y; return f; }
function C(key, p, name, x, y, w, h) { const n = K[key].clone(); p.appendChild(n); n.name = name; if (w) n.resize(w, h); n.x = x; n.y = y; return n; }
function T(p, name, x, y, w, h, s, size, o) {
  o = o || {};
  const n = K.RowText.clone(); p.appendChild(n); n.name = name; n.textAutoResize = 'NONE';
  n.fontSize = size || 40; n.characters = String(s); n.resize(w, h); n.x = x; n.y = y;
  n.textAlignHorizontal = o.al || 'LEFT'; n.textAlignVertical = 'CENTER';
  if (size && size < 36) n.strokeWeight = 2.5;
  if (o.color) n.fills = [solid(o.color)];
  return n;
}
function Tp(p, name, x, y, w, h, s, size, pal, al) {
  const c = PAL[pal];
  const n = K.BtnText.clone(); p.appendChild(n); n.name = name; n.textAutoResize = 'NONE';
  n.fontSize = size; n.characters = String(s); n.resize(w, h); n.x = x; n.y = y;
  n.textAlignHorizontal = al || 'CENTER'; n.textAlignVertical = 'CENTER';
  n.fills = [grad('#FFFFFF', c.tint)]; n.strokes = [solid(c.tx)];
  n.strokeWeight = size < 34 ? 2.5 : size > 60 ? 5 : 3;
  const e = copy(n.effects); e[0].color = hx(c.tx); if (size > 60) e[0].offset = { x: 0, y: 4 }; n.effects = e;
  return n;
}
function I(p, name, key, x, y, s) { const r = figma.createRectangle(); p.appendChild(r); r.name = name; r.resize(s, s); r.x = x; r.y = y; r.fills = copy(IC[key]); return r; }
const studPaint = () => copy(K.BtnBg.fills.filter(f => f.type === 'IMAGE' || f.type === 'STUDS'));
function Face(g, w, h, pal) {
  const c = PAL[pal];
  const bg = C('BtnBg', g, 'Background', 0, 0, w, h);
  const fl = copy(bg.fills); fl[fl.findIndex(f => f.type !== 'IMAGE' && f.type !== 'STUDS')] = grad(c.a, c.b); bg.fills = fl; bg.strokes = [grad(c.inner, '#FFFFFF', 1, 0.5)];
  const st = C('BtnStroke', g, 'Stroke', 0, 0, w, h);
  st.strokes = [solid(c.dark)]; const e = copy(st.effects); e[0].color = hx(c.dark); st.effects = e;
}
function B(p, name, cx, cy, w, h, label, pal, o) {
  o = o || {}; pal = pal || 'green';
  const g = G(p, name, cx - w / 2, cy - h / 2, w, h); Face(g, w, h, pal);
  const size = o.size || 39;
  if (o.icon) {
    const s = o.iconSize || Math.min(h - 12, 84);
    const tw = Math.max(size * 0.68 * String(label).length, 10);
    const x0 = label ? Math.max(8, (w - s - tw - 8) / 2) : (w - s) / 2;
    I(g, 'Icon', o.icon, x0, (h - s) / 2, s);
    if (label) Tp(g, 'Label', x0 + s + 8, 0, w - x0 - s - 16, h, label, size, pal, 'LEFT');
  } else if (label) Tp(g, 'Label', 4, 0, w - 8, h, label, size, pal);
  return g;
}
function SB(p, name, cx, cy, s, key, word, pal, wordSize) {
  const g = G(p, name, cx - s / 2, cy - s / 2, s, s); Face(g, s, s, pal);
  const ic = Math.round(s * (word ? 0.68 : 0.8));
  I(g, 'Icon', key, (s - ic) / 2, word ? 6 : (s - ic) / 2, ic);
  if (word) Tp(g, 'Label', -6, s - 50, s + 12, 44, word, wordSize || 28, pal);
  return g;
}
function Card(p, name, x, y, w, h) { const g = G(p, name, x, y, w, h); C('Row', g, 'Background', 0, 0, w, h); return g; }
function Cur(p, name, x, y, w, h, key, val) {
  const g = Card(p, name, x, y, w, h); const s = h + 14;
  I(g, 'Icon', key, -8, -7, s); T(g, 'ValueLabel', s - 2, 0, w - s - 8, h, val, Math.round(h * 0.52));
  return g;
}
function Win(f, w, h, title, o) {
  o = o || {};
  const g = G(f, 'Window', o.x === undefined ? Math.round((1920 - w) / 2) : o.x, o.y === undefined ? Math.round((1080 - h) / 2) : o.y, w, h);
  C('Body', g, 'Body', 0, 98, w, h - 98);
  const top = G(g, 'TitleBar', 0, 0, w, 93);
  C('BarStroke', top, 'Stroke', 0, 0, w, 93); C('BarBase', top, 'Shadow', 0, 0, w, 93); C('BarFace', top, 'Background', 0, 0, w, 87);
  if (o.icon) I(top, 'TitleIcon', o.icon, 12, 6, 78);
  const t = K.TitleText.clone(); top.appendChild(t); t.name = 'TitleLabel'; t.textAutoResize = 'NONE'; t.characters = title; t.resize(w - 200, 58); t.x = o.icon ? 98 : 24; t.y = 15;
  if (!o.noClose) { const c = G(top, 'CloseButton', w - 70, 14, 56, 57); C('CloseBg', c, 'Background', 0, 0); C('CloseStroke', c, 'Stroke', 0, 0); C('CloseX', c, 'XLabel', 16, 0); }
  if (o.money) Cur(top, o.money[0], w - 350, 14, 260, 64, o.money[1], o.money[2]);
  return g;
}
function Bar(p, name, x, y, w, h, pct, pal, label) {
  const g = G(p, name, x, y, w, h); C('ToggleTrack', g, 'Track', 0, 0, w, h);
  const q = C('SliderTrack', g, 'Fill', 0, 0, Math.max(8, Math.round(w * pct)), h); q.fills = [grad(PAL[pal].a, PAL[pal].b)];
  if (label) T(g, 'ValueLabel', 0, 0, w, h, label, Math.round(h * 0.62), { al: 'CENTER' });
  return g;
}
function Yellow(c, name, w, h, on) {
  const f = C('SliderKnob', c, name, 0, 0, w, h);
  f.fills = []; f.strokes = [solid('#FFEA00')]; f.strokeWeight = 5; f.effects = []; f.cornerRadius = 0; f.visible = on;
  return f;
}
// a round piece: only the spin wheel needs one
function E(p, name, x, y, d, fills, strokeHex, weight) {
  const e = figma.createEllipse(); p.appendChild(e); e.name = name; e.resize(d, d); e.x = x; e.y = y; e.fills = fills;
  if (strokeHex) { e.strokes = [solid(strokeHex)]; e.strokeWeight = weight; }
  return e;
}
// turn a node clockwise about its centre and put that centre at cx, cy
function Rot(n, cx, cy, deg) {
  const a = deg * Math.PI / 180, c = Math.cos(a), s = Math.sin(a), w = n.width, h = n.height;
  n.relativeTransform = [[c, -s, cx - (c * w / 2 - s * h / 2)], [s, c, cy - (s * w / 2 + c * h / 2)]];
}
function Arrow(p, name, x, y, w, h, pal) {
  const v = figma.createVector(); p.appendChild(v); v.name = name;
  const a = Math.round(w * 0.52), t = Math.round(h * 0.26), b = h - t;
  v.vectorPaths = [{ windingRule: 'NONZERO', data: `M 0 ${t} L ${a} ${t} L ${a} 0 L ${w} ${h / 2} L ${a} ${h} L ${a} ${b} L 0 ${b} Z` }];
  v.x = x; v.y = y;
  v.fills = [grad(PAL[pal].a, PAL[pal].b)].concat(studPaint());
  v.strokes = [solid(PAL[pal].dark)]; v.strokeWeight = 6; v.strokeJoin = 'MITER';
  const e = copy(K.BtnStroke.effects); e[0].color = hx(PAL[pal].dark); v.effects = e;
  return v;
}
function F(name, col, row) {
  page.children.filter(n => n.name === name).forEach(n => n.remove());
  const f = figma.createFrame(); page.appendChild(f); f.name = name; f.resize(1920, 1080); f.x = col * 2020; f.y = row * 1180; f.clipsContent = true; f.fills = copy(IC.Bg);
  made.push(f); return f;
}
const pascal = s => s.replace(/[^A-Za-z0-9]/g, '');
function grid(p, list, x0, y0, w, h, cols, gap, fn) { list.forEach((d, i) => fn(p, x0 + (i % cols) * (w + gap), y0 + Math.floor(i / cols) * (h + gap), w, h, d, i)); }

// ---- stand-in brainrots: the Vectors pack has only these, the game's own art replaces them
const BRAINROTS = [
  { name: 'Tung Tung', key: 'Tung', rar: 'LEGENDARY', pal: 'orange', eq: true },
  { name: 'Six Seven', key: 'SixSeven', rar: 'EPIC', pal: 'magenta', eq: true },
  { name: 'Toilet Head', key: 'Toilet', rar: 'EPIC', pal: 'magenta', eq: true },
  { name: 'Mewing Face', key: 'Mewing', rar: 'RARE', pal: 'cyan' },
  { name: 'Mind Blown', key: 'Exploding', rar: 'RARE', pal: 'cyan' },
  { name: 'Nerd Face', key: 'Nerd', rar: 'COMMON', pal: 'gray' },
  { name: 'Silly Face', key: 'Zany', rar: 'COMMON', pal: 'gray' },
  { name: 'Tung Tung', key: 'Tung', rar: 'COMMON', pal: 'gray' },
  {}, {}, {}, {},
];

// ---- frames
function frameInventoryHUD() {
  const s = F('BrainrotInventoryHUD', 0, 0);
  const S = 136, gap = 10;
  const g = G(s, 'BrainrotHotbar', 524, 914, 872, S);
  ['Tung', 'SixSeven', 'Toilet', '', ''].forEach((k, i) => {
    const c = Card(g, 'Slot' + (i + 1) + 'Button', i * (S + gap), 0, S, S);
    if (k) I(c, 'BrainrotIcon', k, 14, 16, 108);
    T(c, 'KeyLabel', 8, 2, 36, 40, i + 1, 30);
    Yellow(c, 'SelectedFrame', S, S, i === 0);
  });
  SB(g, 'InventoryButton', 736 + S / 2, S / 2, S, 'Backpack', '8/50', 'magenta', 30);
}
function brCard(p, x, y, w, h, d, i) {
  const c = Card(p, 'Card' + (i + 1), x, y, w, h);
  if (!d.key) return;
  T(c, 'NameLabel', 4, 6, w - 8, 44, d.name, 30, { al: 'CENTER' });
  I(c, 'BrainrotIcon', d.key, (w - 132) / 2, 50, 132);
  B(c, 'RarityPill', w / 2, h - 30, w - 24, 42, d.rar, d.pal, { size: 24 });
  if (d.eq) I(c, 'EquippedIcon', 'Checkmark', w - 66, 44, 60);
  Yellow(c, 'SelectedFrame', w, h, i === 0);
}
function frameInventory() {
  const s = F('BrainrotInventory', 1, 0);
  const w = Win(s, 1400, 860, 'Brainrot Inventory', { icon: 'Tung', money: ['CountBox', 'Backpack', '8/50'] });
  grid(w, BRAINROTS, 10, 106, 229, 240, 4, 8, brCard);
  const d = Card(w, 'DetailPanel', 960, 106, 430, 736);
  T(d, 'NameLabel', 0, 10, 430, 64, 'Tung Tung', 52, { al: 'CENTER' });
  I(d, 'BrainrotIcon', 'Tung', 70, 80, 290);
  B(d, 'RarityPill', 215, 412, 300, 62, 'LEGENDARY', 'orange', { size: 36 });
  const r = Card(d, 'StatRow', 20, 462, 390, 96);
  I(r, 'Icon', 'Cash', 10, 8, 80);
  T(r, 'StatLabel', 100, 0, 280, 96, 'x1.5 Money', 44, { color: GREEN });
  B(d, 'EquipButton', 215, 656, 390, 124, 'EQUIP', 'green', { size: 60 });
}
function frameSpinHUD() {
  const s = F('SpinHUD', 2, 0);
  const g = G(s, 'SpinGroup', 30, 400, 210, 260);
  const b = SB(g, 'SpinButton', 105, 88, 176, 'Wheel', 'Spin', 'cyan', 34);
  const n = G(b, 'CountBadge', 130, -16, 62, 62); Face(n, 62, 62, 'red');
  Tp(n, 'CountLabel', 0, 0, 62, 62, '3', 40, 'red');
  const t = Card(g, 'TimerBox', 0, 192, 210, 66);
  I(t, 'ClockIcon', 'Clock', -6, -6, 78);
  T(t, 'TimerLabel', 74, 0, 130, 66, '12:34', 38);
}
function frameSpin() {
  const s = F('Spin', 3, 0);
  const w = Win(s, 1180, 840, 'Spin', { icon: 'Wheel' });
  const D = 640, cx = 350, cy = 478;
  const wh = G(w, 'Wheel', cx - D / 2, cy - D / 2, D, D);
  E(wh, 'Rim', 0, 0, D, [grad('#A3A3A3', '#616161')], '#000000', 6);
  const SD = D - 40, R = SD / 2;
  const prizes = [
    ['orange', 'Tung', 'Brainrot'], ['green', 'Cash', '$100'], ['magenta', 'Gift', 'Gift'], ['cyan', 'Cash', '$250'],
    ['orange', 'Bolt', 'Speed'], ['green', 'Cash', '$500'], ['magenta', 'Clover', 'Lucky'], ['cyan', 'Cash', '$1K'],
  ];
  const step = Math.PI / 4;
  prizes.forEach((d, i) => {
    const e = E(wh, 'Segment' + (i + 1), 20, 20, SD, [radial(PAL[d[0]].b, PAL[d[0]].a)].concat(studPaint()), '#000000', 4);
    let a0 = -Math.PI / 2 - step / 2 + i * step; if (a0 < 0) a0 += Math.PI * 2;
    e.arcData = { startingAngle: a0, endingAngle: a0 + step, innerRadius: 0 };
  });
  prizes.forEach((d, i) => {
    const deg = i * 45, a = deg * Math.PI / 180, r = R * 0.64;
    const g = G(wh, 'Prize' + (i + 1), 0, 0, 150, 150);
    T(g, 'PrizeLabel', 0, 0, 150, 48, d[2], 32, { al: 'CENTER' });
    I(g, 'PrizeIcon', d[1], 29, 48, 92);
    Rot(g, D / 2 + r * Math.sin(a), D / 2 - r * Math.cos(a), deg);
  });
  E(wh, 'Hub', D / 2 - 56, D / 2 - 56, 112, [grad('#A3A3A3', '#616161')], '#000000', 5);
  I(wh, 'HubIcon', 'Star', D / 2 - 38, D / 2 - 38, 76);
  I(w, 'Pointer', 'ArrowDown', cx - 54, 98, 108);
  Cur(w, 'SpinsBox', 716, 236, 440, 104, 'Wheel', '3 Spins');
  B(w, 'SpinButton', 936, 456, 440, 170, 'SPIN', 'green', { size: 84 });
  const t = Card(w, 'TimerBox', 716, 572, 440, 104);
  I(t, 'ClockIcon', 'Clock', -8, -7, 118);
  T(t, 'TimerLabel', 112, 0, 322, 104, 'Free in 12:34', 42);
}
function shopCard(p, x, y, w, h, d) {
  const c = Card(p, 'Card_' + pascal(d.name), x, y, w, h);
  T(c, 'NameLabel', 6, 6, w - 12, 50, d.name, 36, { al: 'CENTER' });
  I(c, 'ItemIcon', d.key, (w - 136) / 2, 56, 136);
  T(c, 'EffectLabel', 6, 194, w - 12, 46, d.effect, d.gold ? 38 : 28, { al: 'CENTER', color: d.gold ? GREEN : undefined });
  B(c, 'BuyButton', w / 2, h - 50, w - 28, 80, d.price, 'magenta', { icon: 'Robux', iconSize: 66 });
}
function frameRobuxShop() {
  const s = F('RobuxShop', 0, 1);
  const w = Win(s, 1320, 900, 'Robux Shop', { icon: 'Robux' });
  T(w, 'PassesLabel', 18, 100, 500, 50, 'Passes', 40);
  grid(w, [
    { name: '2x Cash', key: 'Cash', effect: 'Earn double money', price: '199' },
    { name: 'Fast Run', key: 'Bolt', effect: 'Run faster', price: '149' },
    { name: 'More Slots', key: 'Backpack', effect: '+20 brainrot slots', price: '99' },
    { name: 'VIP', key: 'Crown', effect: 'Gold name and tag', price: '249' },
  ], 10, 150, 319, 336, 4, 8, shopCard);
  T(w, 'CashLabel', 18, 490, 500, 50, 'Cash', 40);
  grid(w, [
    { name: 'Small Cash', key: 'Cash', effect: '+$1,000', price: '25', gold: true },
    { name: 'Medium Cash', key: 'Cash', effect: '+$5,000', price: '99', gold: true },
    { name: 'Big Cash', key: 'Cash', effect: '+$25,000', price: '299', gold: true },
    { name: 'Huge Cash', key: 'Cash', effect: '+$100,000', price: '799', gold: true },
  ], 10, 540, 319, 336, 4, 8, shopCard);
}
function frameGamepassIcons() {
  const s = F('GamepassIcons', 1, 1);
  const g = G(s, 'GamepassColumn', 1740, 120, 150, 636);
  [['DoubleCashButton', 'Cash', '2x Cash', 'green'], ['FastRunButton', 'Bolt', 'Fast Run', 'cyan'], ['MoreSlotsButton', 'Backpack', 'Slots', 'orange'], ['VIPButton', 'Crown', 'VIP', 'magenta']].forEach((d, i) => {
    const b = SB(g, d[0], 75, 75 + i * 162, 150, d[1], d[2], d[3], 28);
    I(b, 'OwnedIcon', 'Checkmark', 98, -14, 64).visible = false;
  });
}
function frameDaily() {
  const s = F('DailyRewards', 2, 1);
  const w = Win(s, 1180, 700, 'Daily Rewards', { icon: 'Calendar', money: ['CashBox', 'Cash', '$1,250'] });
  [['Day 1', '+$100'], ['Day 2', '+$250'], ['Day 3', '+$500'], ['Day 4', '+$750'], ['Day 5', '+$1K'], ['Day 6', '+$2K'], ['Day 7', '+$5K']].forEach((d, i) => {
    const big = i === 6, cw = big ? 292 : 282, ch = big ? 422 : 208;
    const x = big ? 876 : 12 + (i % 3) * 288, y = big ? 108 : 108 + Math.floor(i / 3) * 214;
    const c = Card(w, 'Day' + (i + 1), x, y, cw, ch);
    T(c, 'DayLabel', 0, 6, cw, 50, d[0], 36, { al: 'CENTER' });
    const ix = big ? 56 : 12, iy = big ? 76 : 66, is = big ? 180 : 108;
    I(c, 'RewardIcon', big ? 'Gift' : 'Cash', ix, iy, is);
    T(c, 'AmountLabel', big ? 0 : 124, big ? 268 : 88, big ? 292 : 152, 64, d[1], 40, { al: big ? 'CENTER' : 'LEFT' });
    const o = C('Row', c, 'ClaimedOverlay', 0, 0, cw, ch); o.fills = [solid('#000000', 0.55)]; o.visible = i < 2;
    const ck = I(c, 'CheckIcon', 'Checkmark', ix, iy, is); ck.visible = i < 2;
    Yellow(c, 'TodayFrame', cw, ch, i === 2);
  });
  B(w, 'ClaimButton', 442, 620, 860, 112, 'CLAIM', 'green', { icon: 'Cash', iconSize: 92, size: 52 });
  T(w, 'NextLabel', 884, 556, 284, 120, 'Come back tomorrow!', 34, { al: 'CENTER' });
}
function playCard(p, x, y, w, h, d, i) {
  const c = Card(p, 'Reward' + (i + 1), x, y, w, h);
  T(c, 'TimeLabel', 0, 6, w, 52, d[0], 38, { al: 'CENTER' });
  I(c, 'RewardIcon', d[1], (w - 124) / 2, 58, 124);
  T(c, 'AmountLabel', 0, 180, w, 50, d[2], 38, { al: 'CENTER' });
  if (d[3] === 'ready') B(c, 'ClaimButton', w / 2, h - 44, w - 28, 72, 'CLAIM', 'green');
  else if (d[3] !== 'claimed') B(c, 'ClaimButton', w / 2, h - 44, w - 28, 72, d[3], 'gray', { icon: 'Clock', iconSize: 58 });
  const o = C('Row', c, 'ClaimedOverlay', 0, 0, w, h); o.fills = [solid('#000000', 0.55)]; o.visible = d[3] === 'claimed';
  const ck = I(c, 'CheckIcon', 'Checkmark', (w - 124) / 2, 58, 124); ck.visible = d[3] === 'claimed';
  Yellow(c, 'ReadyFrame', w, h, d[3] === 'ready');
}
function framePlaytime() {
  const s = F('PlaytimeRewards', 3, 1);
  const w = Win(s, 1240, 760, 'Playtime Rewards', { icon: 'Clock', money: ['CashBox', 'Cash', '$1,250'] });
  grid(w, [
    ['5 min', 'Cash', '+$100', 'claimed'], ['10 min', 'Cash', '+$250', 'claimed'], ['15 min', 'Wheel', '1 Spin', 'ready'], ['20 min', 'Cash', '+$500', '07:26'],
    ['30 min', 'Cash', '+$1K', '17:26'], ['45 min', 'Wheel', '2 Spins', '32:26'], ['60 min', 'Cash', '+$2K', '47:26'], ['90 min', 'Gift', '+$5K', '77:26'],
  ], 12, 108, 298, 314, 4, 8, playCard);
}
function frameRebirth() {
  // Owner's layout: before and after with an arrow, warning line, cash bar, big button.
  const s = F('Rebirth', 0, 2);
  const w = Win(s, 960, 760, 'Rebirth', { icon: 'Rebirth' });
  [['Before', 'Rebirth 0', '1x Money', 90], ['After', 'Rebirth 1', '1.5x Money', 570]].forEach(d => {
    T(w, d[0] + 'LevelLabel', d[3], 108, 300, 52, d[1], 40, { al: 'CENTER' });
    const c = Card(w, d[0] + 'Panel', d[3], 164, 300, 292);
    T(c, 'TitleLabel', 0, 6, 300, 54, d[0], 42, { al: 'CENTER' });
    I(c, 'CashIcon', 'Cash', 70, 62, 160);
    T(c, 'MoneyLabel', 0, 226, 300, 56, d[2], 40, { al: 'CENTER', color: GREEN });
  });
  Arrow(w, 'ArrowIcon', 408, 250, 144, 120, 'green');
  T(w, 'WarningLabel', 30, 462, 900, 76, 'Resets your speed + breath training.\nTreadmills unlock with rebirths!', 28, { al: 'CENTER', color: RED });
  Bar(w, 'CashBar', 30, 544, 900, 62, 0.4, 'green', '$40/$100 Cash');
  B(w, 'RebirthButton', 480, 682, 460, 112, 'REBIRTH', 'green', { size: 60 });
}
function frameRevive() {
  // Owner's layout: no title bar, one line, the 10 second countdown, one button, plus the owner's "No thanks" close button.
  const s = F('Revive', 1, 2);
  const w = G(s, 'Window', 590, 270, 740, 540);
  // the reference Body has no top stroke because its title bar sits there; this panel has no title bar
  C('Body', w, 'Body', 0, 0, 740, 540).strokeTopWeight = 5;
  const t = T(w, 'TitleLabel', 0, 22, 740, 96, 'YOU PASSED OUT!', 70, { al: 'CENTER' }); t.fills = [grad('#FF6A6A', '#FF0004')];
  T(w, 'InfoLabel', 0, 126, 740, 56, 'Revive and keep your survivors', 38, { al: 'CENTER' });
  T(w, 'TimerLabel', 0, 190, 740, 84, '10', 64, { al: 'CENTER', color: GOLD });
  const b = G(w, 'ReviveButton', 130, 292, 480, 124); Face(b, 480, 124, 'green');
  Tp(b, 'Label', 34, 0, 250, 124, 'REVIVE', 56, 'green', 'LEFT');
  I(b, 'RobuxIcon', 'Robux', 284, 20, 84);
  Tp(b, 'PriceLabel', 372, 0, 100, 124, '29', 56, 'green', 'LEFT');
  B(w, 'NoThanksButton', 370, 472, 300, 76, 'No thanks', 'gray', { size: 36 });
}

const ALL = [frameInventoryHUD, frameInventory, frameSpinHUD, frameSpin, frameRobuxShop, frameGamepassIcons, frameDaily, framePlaytime, frameRebirth, frameRevive];
async function setup() {
  let p = figma.root.children.find(n => n.name === PAGE_NAME);
  if (!p) {
    // fetch every icon first, so a failure leaves no half-made page behind
    const hashes = {};
    for (const name of NEW_ICONS) {
      const res = await fetch(BRIDGE + 'icon/' + name);
      if (!res.ok) throw new Error('Icon not served: ' + name);
      hashes[name] = figma.createImage(new Uint8Array(await res.arrayBuffer())).hash;
    }
    const src = await figma.getNodeByIdAsync(SRC_PAGE);
    await figma.setCurrentPageAsync(src);
    p = figma.createPage(); p.name = PAGE_NAME;
    const kit = (await figma.getNodeByIdAsync(KIT_SRC)).clone(); p.appendChild(kit); kit.x = 0; kit.y = -1000;
    const ic = (await figma.getNodeByIdAsync(ICONS_SRC)).clone(); p.appendChild(ic); ic.x = 2000; ic.y = -1000;
    ic.children.filter(n => !KEEP_ICONS.includes(n.name)).forEach(n => n.remove());
    NEW_ICONS.forEach((name, i) => { const r = figma.createRectangle(); ic.appendChild(r); r.name = name; r.resize(100, 100); r.fills = [{ type: 'IMAGE', imageHash: hashes[name], scaleMode: 'FIT' }]; r.x = 110 * i; r.y = 400; });
  }
  await figma.setCurrentPageAsync(p);
  page = p;
  const kit = p.children.find(n => n.name === 'Kit'), ic = p.children.find(n => n.name === 'Icons');
  kit.children.forEach(n => { K[n.name] = n; });
  ic.children.forEach(n => { IC[n.name] = n.fills; });
  // the reference frame shows the stud tile on the title bar and close button, so this page's Kit must too
  ['BarFace', 'CloseBg'].forEach(k => { K[k].fills = K[k].fills.map(p => (p.type === 'IMAGE' ? Object.assign({}, p, { visible: true }) : p)); });
  const bkg = await figma.getNodeByIdAsync(BKG_NODE);
  IC.Bg = bkg.fills;
  for (const k of ['TitleText', 'RowText', 'CloseX', 'BtnText']) await figma.loadFontAsync(K[k].fontName);
}
async function build(only) {
  await setup();
  for (const fn of ALL) if (!only || only.includes(fn.name)) fn();
  return made;
}
// read only: writes the reference frame's real structure to export/reference.json
async function inspectReference() {
  const pg = await figma.getNodeByIdAsync('0:1');
  await pg.loadAsync();
  const paint = p => ({ t: p.type, op: p.opacity, vis: p.visible, mode: p.scaleMode, sf: p.scalingFactor, hash: p.imageHash });
  const list = v => (Array.isArray(v) ? v.map(paint) : 'mixed');
  const dump = n => {
    const o = { n: n.name, t: n.type, x: n.x, y: n.y, w: n.width, h: n.height };
    if ('fills' in n) o.f = list(n.fills);
    if ('strokes' in n) { o.s = list(n.strokes); o.sw = n.strokeWeight; o.sa = n.strokeAlign; }
    if ('strokeTopWeight' in n) o.sides = [n.strokeTopWeight, n.strokeRightWeight, n.strokeBottomWeight, n.strokeLeftWeight];
    if ('effects' in n) o.fx = n.effects.map(e => ({ t: e.type, r: e.radius, sp: e.spread, off: e.offset }));
    if ('children' in n) o.c = n.children.map(dump);
    return o;
  };
  const ref = await figma.getNodeByIdAsync('1:6');
  const kit = await figma.getNodeByIdAsync('22:3');
  await fetch(BRIDGE + 'save/reference.json', { method: 'POST', body: JSON.stringify({ ref: dump(ref), kit: dump(kit) }, null, 1) });
  return 'reference saved';
}
// ---- Studio spec in the FigmaUIBuilder format, cut down from the phone plugin's exportStudio. This style is plain
// gradients, strokes, hard shadows and tiles, which the builder draws natively, so only vectors and wheel wedges become
// pictures. spec_*.json, render_*.png (backdrop swapped for a flat colour), img_*.png and spec_index.json land in export/.
const post = (name, body) => fetch(BRIDGE + 'save/' + name, { method: 'POST', body });
const r2s = v => Math.round(v * 100) / 100;
const hexs = c => [c.r, c.g, c.b].map(x => Math.round(x * 255).toString(16).padStart(2, '0')).join('');
function gradSpecS(p) {
  const [[a, b, c]] = p.gradientTransform;
  const rot = Math.round(Math.atan2(b, a) * 180 / Math.PI);
  const gs = [c, a + c, b + c, a + b + c];
  const g0 = Math.min(...gs), g1 = Math.max(...gs), span = (g1 - g0) || 1;
  const stops = p.gradientStops.map(s => ({ t: (s.position - g0) / span, c: s.color }));
  return { rot, stops: stops.map(s => [r2s(s.t * 1000) / 1000, hexs(s.c), r2s(s.c.a)]) };
}
function paintSpecS(p) {
  if (p.visible === false) return null;
  const o = { t: p.type, o: r2s(p.opacity === undefined ? 1 : p.opacity) };
  if (p.type === 'SOLID') o.c = hexs(p.color);
  else if (p.type.startsWith('GRADIENT')) Object.assign(o, gradSpecS(p));
  else if (p.type === 'IMAGE') { o.hash = p.imageHash; o.mode = p.scaleMode; o.sf = p.scalingFactor || 1; }
  else return null;
  return o;
}
const djb = bytes => { let h1 = 5381, h2 = 52711; for (let i = 0; i < bytes.length; i++) { h1 = (h1 * 33) ^ bytes[i]; h2 = (h2 * 33) ^ bytes[i]; } return 'v' + (h1 >>> 0).toString(16) + (h2 >>> 0).toString(16) + bytes.length.toString(16); };
async function postImg(ctx, bytes, w, h) {
  const key = djb(bytes);
  if (!ctx.flat.has(key)) { ctx.flat.set(key, [w, h, 'png']); await post('img_' + key + '.png', bytes); }
  return key;
}
function radiiOf(n) {
  if (n.type === 'ELLIPSE') { const r = Math.min(n.width, n.height) / 2; return [r, r, r, r]; }
  if (!('cornerRadius' in n)) return [0, 0, 0, 0];
  if (n.cornerRadius === figma.mixed) return [n.topLeftRadius, n.topRightRadius, n.bottomRightRadius, n.bottomLeftRadius];
  const r = n.cornerRadius || 0; return [r, r, r, r];
}
const absRot = M => Math.atan2(-M[1][0], M[0][0]) * 180 / Math.PI;
async function nodeSpecS(n, PT, ctx) {
  const T = n.absoluteTransform, w = n.width, h = n.height;
  const px = PT[0][2], py = PT[1][2];
  const ax = T[0][0] * w / 2 + T[0][1] * h / 2 + T[0][2] - px, ay = T[1][0] * w / 2 + T[1][1] * h / 2 + T[1][2] - py;
  const cx = PT[0][0] * ax + PT[1][0] * ay, cy = PT[0][1] * ax + PT[1][1] * ay;
  const o = { n: pascal(n.name.trim()) || n.type, t: n.type, x: r2s(cx - w / 2), y: r2s(cy - h / 2), w: r2s(w), h: r2s(h) };
  if (n.visible === false) o.hid = 1;
  if ('opacity' in n && n.opacity !== 1) o.op = r2s(n.opacity);
  const flat = n.type === 'VECTOR' || (n.type === 'ELLIPSE' && n.arcData && n.arcData.endingAngle - n.arcData.startingAngle < 2 * Math.PI - 0.01);
  if (flat && n.visible !== false) {
    const rb = n.absoluteRenderBounds;
    const sc = Math.min(2, 1024 / Math.max(rb.width, rb.height));
    const bytes = await n.exportAsync({ format: 'PNG', constraint: { type: 'SCALE', value: sc } });
    const key = await postImg(ctx, bytes, Math.round(rb.width * sc), Math.round(rb.height * sc));
    o.t = 'FRAME'; o.x = r2s(rb.x - px); o.y = r2s(rb.y - py); o.w = r2s(rb.width); o.h = r2s(rb.height);
    o.fills = [{ t: 'IMAGE', o: 1, hash: key, mode: 'FIT', sf: 1 }];
    return o;
  }
  let rot = absRot(T) - absRot(PT); if (rot > 180) rot -= 360; if (rot < -180) rot += 360;
  if (Math.abs(rot) > 0.05) o.rot = r2s(rot);
  if ('clipsContent' in n && n.clipsContent) o.clip = 1;
  if ('fills' in n && Array.isArray(n.fills)) { const f = n.fills.map(paintSpecS).filter(Boolean); if (f.length) o.fills = f; f.forEach(p => { if (p.hash) ctx.hashes.add(p.hash); }); }
  if ('strokes' in n && n.strokes.length) {
    const s = n.strokes.map(paintSpecS).filter(Boolean);
    // the reference Body has no top stroke: Studio draws all sides, and the title bar's own stroke covers that edge
    const sw = n.strokeWeight === figma.mixed ? Math.max(n.strokeTopWeight, n.strokeRightWeight, n.strokeBottomWeight, n.strokeLeftWeight) : n.strokeWeight;
    if (s.length && sw > 0) { o.strokes = s; o.sw = sw; o.sa = n.strokeAlign; if (n.strokeJoin === 'ROUND') o.sj = 'R'; }
  }
  const rr = radiiOf(n);
  if (rr[0] === rr[1] && rr[1] === rr[2] && rr[2] === rr[3]) { if (rr[0] > 0) o.cr = r2s(rr[0]); } else o.crs = rr.map(r2s);
  if ('effects' in n && n.effects.length) {
    const fx = n.effects.filter(e => e.visible && (e.type === 'DROP_SHADOW' || e.type === 'INNER_SHADOW'))
      .map(e => ({ t: e.type === 'DROP_SHADOW' ? 'D' : 'I', c: hexs(e.color), a: r2s(e.color.a), x: e.offset.x, y: e.offset.y, r: e.radius, s: e.spread || 0 }));
    if (fx.length) o.fx = fx;
  }
  if (n.type === 'TEXT') {
    const fn = n.fontName;
    o.s = n.characters; o.ff = fn.family; o.fw = fn.style; o.fs = n.fontSize;
    o.ah = n.textAlignHorizontal; o.av = n.textAlignVertical; o.ar = n.textAutoResize;
    await figma.loadFontAsync(fn);
    const full = n.characters, nl = full.split('\n').length;
    const c1 = n.clone(); page.appendChild(c1); c1.textAutoResize = 'WIDTH_AND_HEIGHT';
    const h1 = c1.height / nl, w1 = c1.width;
    let lines = nl;
    const breaks = new Set();
    if (nl === 1 && n.textAutoResize !== 'WIDTH_AND_HEIGHT') {
      c1.textAutoResize = 'NONE'; c1.resize(Math.max(1, n.width), h1); c1.textAutoResize = 'HEIGHT'; lines = Math.max(1, Math.round(c1.height / h1));
      if (lines > 1) {
        // the word Figma wraps at: Roblox gets the same line breaks
        const ends = []; for (let i = 0; i < full.length; i++) if (full[i] === ' ') ends.push(i); ends.push(full.length);
        let prevL = 1, prevSpace = -1;
        for (const i of ends) {
          c1.characters = full.slice(0, i);
          const L = Math.round(c1.height / h1);
          if (L > prevL) { if (prevSpace >= 0) breaks.add(prevSpace); prevL = L; }
          prevSpace = i;
        }
      }
    }
    o.oneW = r2s(w1); o.lines = lines; o.lineH = r2s(h1);
    c1.remove();
    if (breaks.size) o.s = full.split('').map((ch, j) => (ch === ' ' && breaks.has(j)) ? '\n' : ch).join('');
  }
  if ('children' in n && n.children.length) { o.k = []; for (const c of n.children) o.k.push(await nodeSpecS(c, T, ctx)); }
  return o;
}
async function exportStudio() {
  await setup();
  const ctx = { hashes: new Set(), flat: new Map() }, list = [];
  const frames = page.children.filter(f => f.type === 'FRAME' && f.name !== 'Kit' && f.name !== 'Icons');
  for (const f of frames) {
    const s = await nodeSpecS(f, f.absoluteTransform, ctx);
    delete s.fills; delete s.clip; // the frame fill is the Figma backdrop, not UI
    await post('spec_' + s.n + '.json', JSON.stringify(s));
    const keep = f.fills; f.fills = [solid('#8AA0B8')];
    await post('render_' + s.n + '.png', await f.exportAsync({ format: 'PNG', constraint: { type: 'SCALE', value: 1 } }));
    f.fills = keep;
    list.push({ name: s.n, figma: f.name, w: Math.round(f.width), h: Math.round(f.height) });
  }
  ctx.hashes.delete(IC.Bg[0].imageHash);
  const sizes = {};
  for (const h of ctx.hashes) {
    const img = figma.getImageByHash(h); if (!img) continue;
    const bytes = await img.getBytesAsync(); const sz = await img.getSizeAsync();
    sizes[h] = [sz.width, sz.height, (bytes[0] === 0xFF && bytes[1] === 0xD8) ? 'jpg' : 'png'];
    await post('img_' + h + '.' + sizes[h][2], bytes);
  }
  for (const [k, v] of ctx.flat) sizes[k] = v;
  await post('spec_index.json', JSON.stringify({ screens: list, images: sizes }));
  return 'Studio spec: ' + list.length + ' frames, ' + Object.keys(sizes).length + ' images';
}
async function exportFrames() {
  await setup();
  let n = 0;
  for (const f of page.children) {
    if (f.name === 'Kit' || f.name === 'Icons') continue;
    const bytes = await f.exportAsync({ format: 'PNG', constraint: { type: 'SCALE', value: 1 } });
    await fetch(BRIDGE + 'save/' + f.name + '.png', { method: 'POST', body: bytes });
    n++;
  }
  return n + ' frames exported';
}
// the toast disappears, so the result also goes to the bridge (export/result.txt)
async function say(msg) {
  try { if (typeof fetch === 'function' && figma.command) await fetch(BRIDGE + 'save/result.txt', { method: 'POST', body: msg }); } catch (_) {}
  figma.closePlugin(msg);
}
(async () => {
  try {
    if (figma.command === 'export') { await say(await exportFrames()); return; }
    if (figma.command === 'inspect') { await say(await inspectReference()); return; }
    if (figma.command === 'studio') { await say(await exportStudio()); return; }
    if (figma.command === 'revive') { const one = await build(['frameRevive']); await say(one.length + ' frame rebuilt'); return; }
    const list = await build();
    await say(list.length + ' frames built');
  } catch (e) {
    made.forEach(f => { try { f.remove(); } catch (_) {} });
    await say('Failed: ' + (e && e.stack ? e.stack : e));
  }
})();
