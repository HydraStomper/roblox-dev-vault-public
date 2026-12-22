// STS Frame Builder: local dev plugin for the "Game ui" Figma file. Builds every Shear the Sheep UI frame on page 22:2.
// All pieces are clones from the Kit frame, which holds clones of the owner's reference style frame, so every stroke,
// gradient and shadow is the owner's. Icons come from the Icons frame. The owner's Page 1 is never touched.
// Numbers are from the GDD. ui/figma/preview runs this same file against a stand-in figma object to draw review images.
const PAGE_ID = '22:2', KIT_ID = '22:3', ICONS_ID = '22:22', BRIDGE = 'http://localhost:8799/';
let page, K = {}, IC = {};
const made = [];
const copy = v => JSON.parse(JSON.stringify(v));
const hx = (h, a) => { const n = parseInt(h.slice(1), 16); return { r: (n >> 16 & 255) / 255, g: (n >> 8 & 255) / 255, b: (n & 255) / 255, a: a === undefined ? 1 : a }; };
const solid = (h, o) => { const c = hx(h); return { type: 'SOLID', color: { r: c.r, g: c.g, b: c.b }, opacity: o === undefined ? 1 : o }; };
const grad = (a, b, oa, ob) => ({ type: 'GRADIENT_LINEAR', gradientTransform: [[0, 1, 0], [-1, 0, 1]], gradientStops: [{ position: 0, color: hx(a, oa) }, { position: 1, color: hx(b, ob) }] });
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
const missing = new Set();
function I(p, name, key, x, y, s) {
  const r = figma.createRectangle(); p.appendChild(r); r.name = name; r.resize(s, s); r.x = x; r.y = y;
  // an icon the Icons frame does not have yet gets a grey square and is named in the result message
  if (IC[key]) r.fills = copy(IC[key]); else { missing.add(key); r.fills = [solid('#808080', 0.6)]; }
  return r;
}
function Face(g, w, h, pal) {
  const c = PAL[pal];
  const bg = C('BtnBg', g, 'Background', 0, 0, w, h);
  const fl = copy(bg.fills); fl[0] = grad(c.a, c.b); bg.fills = fl; bg.strokes = [grad(c.inner, '#FFFFFF', 1, 0.5)];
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
function SB(p, name, cx, cy, s, key, word, pal) {
  const g = G(p, name, cx - s / 2, cy - s / 2, s, s); Face(g, s, s, pal);
  const ic = Math.round(s * (word ? 0.68 : 0.8));
  I(g, 'Icon', key, (s - ic) / 2, word ? 6 : (s - ic) / 2, ic);
  if (word) Tp(g, 'Label', 2, s - 50, s - 4, 44, word, 28, pal);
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
  const t = K.TitleText.clone(); top.appendChild(t); t.name = 'TitleLabel'; t.textAutoResize = 'NONE'; t.characters = title; t.resize(w - 120, 58); t.x = 24; t.y = 15;
  if (!o.noClose) { const c = G(top, 'CloseButton', w - 70, 14, 56, 57); C('CloseBg', c, 'Background', 0, 0); C('CloseStroke', c, 'Stroke', 0, 0); C('CloseX', c, 'XLabel', 16, 0); }
  if (o.money) Cur(top, o.money[0], w - 390, 14, 300, 64, o.money[1], o.money[2]);
  return g;
}
function Slider(p, name, x, y, w, pct) { const g = G(p, name, x, y, w, 34); C('SliderTrack', g, 'Track', 0, 5, w, 24); C('SliderKnob', g, 'KnobButton', Math.round(w * pct) - 17, 0); return g; }
function Toggle(p, name, x, y, on) { const g = G(p, name, x, y, 72, 38); C('ToggleTrack', g, 'Track', 6, 6, 60, 26); C(on ? 'ToggleOn' : 'ToggleOff', g, 'KnobButton', on ? 34 : 0, 0); return g; }
function Bar(p, name, x, y, w, h, pct, pal, label) {
  const g = G(p, name, x, y, w, h); C('ToggleTrack', g, 'Track', 0, 0, w, h);
  const q = C('SliderTrack', g, 'Fill', 0, 0, Math.max(8, Math.round(w * pct)), h); q.fills = [grad(PAL[pal].a, PAL[pal].b)];
  if (label) T(g, 'ValueLabel', 0, 0, w, h, label, Math.round(h * 0.62), { al: 'CENTER' });
  return g;
}
function Pips(p, name, x, y, n, on, s, gap, pal) {
  s = s || 28; gap = gap === undefined ? 6 : gap;
  const g = G(p, name, x, y, n * (s + gap) - gap, s);
  for (let i = 0; i < n; i++) { const q = C(i < on ? 'SliderKnob' : 'ToggleTrack', g, 'Pip' + (i + 1), i * (s + gap), 0, s, s); if (i < on) q.fills = [grad(PAL[pal || 'orange'].a, PAL[pal || 'orange'].b)]; }
  return g;
}
function F(name, bg, col, row) {
  page.children.filter(n => n.name === name && n.id !== KIT_ID && n.id !== ICONS_ID).forEach(n => n.remove());
  const f = figma.createFrame(); page.appendChild(f); f.name = name; f.resize(1920, 1080); f.x = col * 2020; f.y = row * 1180; f.clipsContent = true; f.fills = copy(IC[bg]);
  made.push(f); return f;
}
const pascal = s => s.replace(/[^A-Za-z0-9]/g, '');

// ---- shared cards
function buyButton(c, cx, cy, w, h, d) {
  // one button per card: the game changes its colour, icon and word as the state changes
  const size = String(d.price).length > 6 ? 36 : 39;
  if (d.state === 'buy' || d.state === 'lock') {
    const cur = d.cur || 'coin';
    const pal = cur === 'gem' ? 'purple' : cur === 'robux' ? 'magenta' : 'green';
    const key = cur === 'gem' ? 'Gem' : cur === 'robux' ? 'Robux' : 'Coin';
    const b = B(c, 'BuyButton', cx, cy, w, h, d.price || '0', pal, { icon: key, iconSize: h - 14, size });
    if (d.state === 'lock') b.visible = false;
  } else if (d.state === 'owned') B(c, 'BuyButton', cx, cy, w, h, 'OWNED', 'gray', { size: 36 });
  else if (d.state === 'equipped') B(c, 'BuyButton', cx, cy, w, h, 'EQUIPPED', 'gray', { size: 36 });
  else if (d.state === 'equip') B(c, 'BuyButton', cx, cy, w, h, 'EQUIP', 'green', { size: 39 });
  else if (d.state === 'spawn') B(c, 'BuyButton', cx, cy, w, h, 'SPAWN', 'green', { size: 39 });
}
function lockOver(c, w, h, label) {
  const o = C('Row', c, 'LockOverlay', 0, 0, w, h); o.fills = [solid('#000000', 0.62)];
  I(c, 'LockIcon', 'Lock', w - 124, h - 124, 112);
  T(c, 'UnlockLabel', 14, h - 100, w - 136, 88, label, 34);
}
function itemCard(p, x, y, w, h, d) {
  const c = Card(p, 'Card_' + pascal(d.name), x, y, w, h);
  T(c, 'NameLabel', 14, 6, w - 28, 88, d.name, 34);
  I(c, 'ItemIcon', d.key, 12, 96, 132);
  const st = G(c, 'Stats', 0, 0, w, h);
  (d.stats || []).forEach((s, i) => { I(st, 'StatIcon' + (i + 1), s[0], 150, 100 + i * 62, 56); T(st, 'StatLabel' + (i + 1), 210, 102 + i * 62, w - 220, 52, s[1], 36); });
  buyButton(c, w / 2, h - 50, w - 28, 80, d);
  const lg = G(c, 'LockGroup', 0, 0, w, h);
  lockOver(lg, w, h, d.pasture || 'Locked');
  lg.visible = d.state === 'lock';
  if (d.state === 'lock') st.visible = false;
  return c;
}
function grid(p, list, x0, y0, w, h, cols, gap, fn) { list.forEach((d, i) => fn(p, x0 + (i % cols) * (w + gap), y0 + Math.floor(i / cols) * (h + gap), w, h, d)); }
function levelRow(wn, i, d, w) {
  const c = Card(wn, pascal(d.name) + 'Row', 9, 107 + i * 103, w - 18, 98);
  I(c, 'Icon', d.icon, 10, 9, 80);
  T(c, 'NameLabel', 100, 24, 320, 50, d.name, 38);
  T(c, 'EffectLabel', 420, 24, 290, 50, d.effect, 34, { color: '#FFE94D' });
  const pw = d.max > 6 ? 24 : 30;
  Pips(c, 'LevelPips', 712, 49 - pw / 2, d.max, d.level, pw, 5, d.cur === 'gem' ? 'purple' : 'orange');
  buyButton(c, w - 18 - 118, 49, 216, 78, { state: 'buy', cur: d.cur, price: d.price });
}

// ---- frames
function frameSettings() {
  const s = F('Settings', 'BgFarm', 0, 0);
  const w = Win(s, 646, 464, 'Settings');
  [['Music', 'Music', 'slider', 0.7], ['Sounds', 'Sound', 'slider', 0.9], ['Shake', 'Bolt', 'toggle', true], ['Low Graphics', 'Settings', 'toggle', false]].forEach((r, i) => {
    const c = Card(w, pascal(r[0]) + 'Row', 9, 107 + i * 87, 628, 82);
    I(c, 'Icon', r[1], 12, 11, 60);
    T(c, 'TitleLabel', 84, 17, 330, 48, r[0], 40);
    if (r[2] === 'slider') Slider(c, 'SliderBar', 266, 24, 342, r[3]); else Toggle(c, 'ToggleBar', 530, 22, r[3]);
  });
}
function frameLobby() {
  const l = F('LobbyHUD', 'BgLobby', 1, 0);
  Cur(l, 'GemBox', 30, 70, 300, 80, 'Gem', '340');
  SB(l, 'DailyRewardButton', 118, 290, 176, 'Gift', 'Daily', 'purple');
  SB(l, 'GroupRewardButton', 118, 476, 176, 'Friends', 'Group', 'cyan');
  SB(l, 'ShopButton', 1802, 300, 176, 'Cart', 'Shop', 'orange');
  SB(l, 'PerksButton', 1802, 486, 176, 'Gem', 'Gem Perks', 'purple');
  SB(l, 'SettingsButton', 1852, 112, 100, 'Settings', '', 'gray');
  T(l, 'PlayHintLabel', 460, 776, 1000, 70, 'Step on a glowing pad!', 48, { al: 'CENTER' });
  B(l, 'PlayButton', 960, 926, 480, 136, 'PLAY', 'green', { icon: 'Play', iconSize: 112, size: 72 });
}
function frameParty() {
  // Owner, Update 2: step on a pad, choose how many players, pick a past run if you want one, press Start.
  const p = F('PartyPanel', 'BgLobby', 2, 0);
  const w = Win(p, 980, 760, 'Create Party');
  T(w, 'PlayersLabel', 24, 108, 932, 56, 'How many players?', 40);
  [1, 2, 3, 4].forEach((n, i) => B(w, 'Size' + n + 'Button', 132 + i * 239, 226, 224, 100, String(n), i === 0 ? 'green' : 'gray', { size: 56 }));
  const fr = Card(w, 'FriendsRow', 9, 288, 962, 84);
  I(fr, 'Icon', 'Friends', 12, 7, 70);
  T(fr, 'FriendsLabel', 94, 18, 500, 48, 'Friends only', 40);
  B(fr, 'FriendsButton', 846, 42, 200, 68, 'OFF', 'gray', { size: 36 });
  B(w, 'PastRunsButton', 256, 440, 456, 104, 'Past Runs', 'cyan', { icon: 'Clock', size: 44 });
  B(w, 'InviteButton', 724, 440, 456, 104, 'Invite', 'orange', { icon: 'Friends', size: 44 });
  const rr = Card(w, 'RunRow', 9, 504, 962, 76);
  T(rr, 'RunLabel', 20, 14, 820, 48, 'New run', 36);
  B(rr, 'ClearButton', 904, 38, 96, 60, '', 'red', { icon: 'X', iconSize: 48 });
  B(w, 'StartButton', 490, 676, 640, 124, 'START', 'green', { icon: 'Play', iconSize: 100, size: 60 });
}
function framePastRuns() {
  const p = F('PastRuns', 'BgLobby', 2, 4);
  const w = Win(p, 1100, 800, 'Past Runs');
  [['River Field 3/8', 'Nov 5', 0.31], ['Clover Field 2/8', 'Nov 4', 0.2], ['Snowy Field 7/8', 'Nov 2', 0.82], ['Meadow Field 1/8', 'Nov 1', 0.08], ['Pine Field 4/8', 'Oct 30', 0.45]].forEach((d, i) => {
    const g = G(w, 'Run' + (i + 1) + 'Button', 9, 107 + i * 112, 1082, 106);
    C('Row', g, 'Background', 0, 0, 1082, 106);
    T(g, 'FieldLabel', 18, 8, 660, 48, d[0], 38);
    Bar(g, 'ProgressBar', 18, 56, 660, 42, d[2], 'green', Math.round(d[2] * 100) + '%');
    T(g, 'DateLabel', 720, 28, 340, 50, d[1], 40, { al: 'RIGHT', color: '#FFE94D' });
    const sf = C('SliderKnob', g, 'SelectedFrame', 0, 0, 1082, 106); sf.fills = []; sf.strokes = [solid('#FFEA00')]; sf.strokeWeight = 6; sf.effects = []; sf.cornerRadius = 0; sf.visible = i === 0;
  });
  T(w, 'EmptyLabel', 0, 300, 1100, 80, 'No past runs yet!', 48, { al: 'CENTER' }).visible = false;
  B(w, 'BackButton', 550, 730, 420, 100, 'Back', 'red', { size: 44 });
}
function framePartyExit() {
  const p = F('PartyExit', 'BgLobby', 3, 3);
  T(p, 'PartyStatusLabel', 360, 800, 1200, 80, '2/4 players  18s', 56, { al: 'CENTER' });
  B(p, 'ExitButton', 960, 950, 360, 124, 'EXIT', 'red', { icon: 'X', iconSize: 100, size: 56 });
}
function plainBtn(p, name, cx, cy, s, key, word, hot) {
  // an icon with a word under it and its key on a little cap, no plate behind it
  const g = G(p, name, cx - s / 2, cy - s / 2, s, s);
  I(g, 'Icon', key, 0, 0, s);
  Tp(g, 'Label', -30, s - 30, s + 60, 46, word, 32, 'gray');
  if (hot) { const k = Card(g, 'KeyCap', s - 44, -12, 62, 44); T(k, 'KeyLabel', 0, 0, 62, 44, hot, 26, { al: 'CENTER' }); }
  return g;
}
function frameRunHUD() {
  // Layout from the owner's reference: goal and progress top middle, objectives top left, shop buttons on the right,
  // money and bag bottom left, hotbar bottom middle, gems and timer bottom right.
  const r = F('RunHUD', 'BgFarm', 3, 0);
  const gp = G(r, 'GoalPill', 560, 6, 800, 62);
  I(gp, 'Icon', 'Exclamation', 0, 3, 56);
  T(gp, 'GoalLabel', 60, 6, 680, 50, '120/250 coins for River Field', 40, { al: 'CENTER' });
  const pb = G(r, 'FieldButton', 610, 70, 700, 70);
  Bar(pb, 'ProgressBar', 0, 14, 540, 42, 0.42, 'orange', '12/30 sheep');
  const pl = Card(pb, 'Plaque', 550, 2, 150, 66);
  T(pl, 'FieldLabel', 0, 6, 150, 54, 'FIELD 3/8', 30, { al: 'CENTER' });
  T(r, 'ObjectivesLabel', 30, 188, 400, 60, 'Objectives', 48);
  [0, 1].forEach(i => {
    const row = G(r, 'Obj' + (i + 1) + 'Row', 30, 254 + i * 66, 520, 58);
    const box = Card(row, 'Box', 0, 6, 46, 46);
    I(box, 'Check', 'Checkmark', 2, 2, 42);
    T(row, 'Label', 58, 4, 462, 50, i ? 'Sell 50 wool 12/50' : 'Shear 5 sheep 2/5', 34);
  });
  B(r, 'SkipButton', 150, 420, 240, 72, 'Skip', 'gray', { size: 36 });
  plainBtn(r, 'ShopButton', 1826, 400, 130, 'Cart', 'SHOP', 'R');
  plainBtn(r, 'IndexButton', 1826, 590, 130, 'Book', 'INDEX', 'TAB');
  SB(r, 'SettingsButton', 1852, 112, 100, 'Settings', '', 'gray');
  const cb = G(r, 'CoinBox', 34, 846, 520, 130);
  Tp(cb, 'MultLabel', 96, -4, 180, 44, 'x1.00', 34, 'orange', 'LEFT');
  I(cb, 'Icon', 'Coin', 0, 26, 96);
  T(cb, 'ValueLabel', 106, 30, 410, 92, '12,480', 84);
  const ca = G(r, 'CarryBox', 34, 972, 420, 92);
  I(ca, 'Icon', 'WoolBall', 0, 2, 88);
  T(ca, 'ValueLabel', 100, 12, 310, 70, '24/75', 60);
  const hb = G(r, 'Hotbar', 756, 906, 408, 150);
  [['SteelShears', 1, '1'], ['FluffBomb', 0, '2'], ['ArrowUp', 0, '3']].forEach((t, i) => {
    const sl = G(hb, 'Slot' + (i + 1) + 'Button', i * 142, 18, 124, 124);
    const bg = C('Row', sl, 'Background', 12, 12, 100, 100); bg.fills = [solid('#FFFFFF', t[1] ? 0.55 : 0.22)];
    I(sl, 'ItemIcon', t[0], 14, 14, 96);
    T(sl, 'KeyLabel', 40, -24, 44, 44, t[2], 34, { al: 'CENTER' });
  });
  const gb = G(r, 'GemBox', 1560, 880, 340, 96);
  I(gb, 'Icon', 'Gem', 60, 2, 92);
  T(gb, 'ValueLabel', 164, 12, 170, 76, '340', 66);
  T(r, 'TimerLabel', 1540, 976, 360, 70, '00:04:45', 58, { al: 'RIGHT' });
  const cr = C('SliderKnob', r, 'Crosshair', 953, 533, 14, 14); cr.cornerRadius = 0; cr.fills = [solid('#FFFFFF', 0.85)];
  T(r, 'CursorHint', 560, 760, 800, 50, 'Cursor free. Press Alt to lock it.', 34, { al: 'CENTER' });
}
function framePopups() {
  // Notifications take the strip under the goal pill, y 256 to 496, so nothing here sits there.
  const q = F('RunPopups', 'BgFarm', 4, 0);
  Tp(q, 'ShearedLabel', 460, 500, 1000, 130, 'SHEARED!', 110, 'green');
  const cb = G(q, 'ComboCounter', 200, 400, 340, 150);
  Tp(cb, 'ComboValueLabel', 0, 0, 340, 96, 'x12', 84, 'orange'); Tp(cb, 'ComboWordLabel', 0, 92, 340, 56, 'COMBO', 44, 'orange');
  const co = G(q, 'CoinsPop', 760, 510, 440, 120);
  I(co, 'CoinIcon', 'Coin', 0, 0, 120); Tp(co, 'AmountLabel', 124, 0, 316, 120, '+1,240', 76, 'orange', 'LEFT');
  const bs = G(q, 'BigSale', 460, 500, 1000, 240);
  Tp(bs, 'BigSaleLabel', 0, 0, 1000, 130, 'BIG SALE!', 110, 'orange');
  I(bs, 'CoinIcon', 'Coin', 250, 130, 110); Tp(bs, 'AmountLabel', 370, 130, 500, 110, '+12,480', 84, 'orange', 'LEFT');
  B(q, 'MutationTag', 1560, 570, 420, 96, 'GOLDEN x3', 'orange', { icon: 'SheepGolden', iconSize: 92, size: 39 });
  B(q, 'FullHint', 960, 850, 1040, 92, 'Your basket is full! Sell it at the Wool Press', 'red', { icon: 'X', iconSize: 76, size: 40 });
  B(q, 'HighHint', 960, 850, 1040, 92, 'Too high! Use your lift with key 3', 'orange', { icon: 'ArrowUp', iconSize: 76, size: 40 });
  Tp(q, 'PlusOne', 900, 480, 120, 70, '+1', 58, 'green');
  const cf = Cur(q, 'CarryBoxFull', 780, 806, 360, 84, 'WoolBall', '75/75');
  cf.children[0].fills = [grad('#FFEA00', '#FF6A00')];
}
function frameNotifications() {
  // One row, cloned by the game for each message. The row sits at the top of the stack.
  const s = F('Notifications', 'BgFarm', 0, 4);
  const g = G(s, 'Template', 580, 260, 760, 72); Face(g, 760, 72, 'cyan');
  I(g, 'Icon', 'Exclamation', 10, 6, 60);
  Tp(g, 'Label', 76, 0, 676, 72, 'Thanks for joining! +100 Gems!', 36, 'cyan');
}
function framePromptCard() {
  const s = F('PromptCard', 'BgFarm', 4, 4);
  const g = G(s, 'Card', 740, 490, 440, 96); Face(g, 440, 96, 'orange');
  Tp(g, 'Label', 90, 0, 340, 96, 'View: Tools', 40, 'orange');
  const k = Card(g, 'KeyCap', 10, 16, 64, 64); T(k, 'KeyLabel', 0, 6, 64, 52, 'E', 40, { al: 'CENTER' });
}
function frameCutscene() {
  const s = F('Cutscene', 'BgFarm', 0, 5);
  const t = C('Row', s, 'TopBar', 0, 0, 1920, 130); t.fills = [solid('#000000')]; t.strokes = [];
  const b = C('Row', s, 'BottomBar', 0, 950, 1920, 130); b.fills = [solid('#000000')]; b.strokes = [];
  const d = Card(s, 'Dialog', 360, 780, 1200, 150);
  T(d, 'NameLabel', 24, 8, 600, 50, 'Farmer', 38, { color: '#FFE94D' });
  T(d, 'LineLabel', 24, 60, 1152, 80, 'Oh no! All my wool is gone!', 44);
  T(s, 'TitleLabel', 260, 120, 1400, 110, 'THE GOLDEN VAULT', 92, { al: 'CENTER', color: '#FFE94D' });
  B(s, 'SkipButton', 1760, 66, 240, 84, 'Skip', 'gray', { size: 40 });
}
function frameBillboardTag() {
  const s = F('BillboardTag', 'BgFarm', 1, 4);
  B(s, 'Tag', 960, 540, 360, 110, 'SELL', 'green', { size: 62 });
}
function frameBarnCard() {
  // The buy card beside the zoomed-in item. The camera keeps the item on the left of the screen.
  const s = F('BarnCard', 'BgFarm', 3, 4);
  const w = Win(s, 700, 800, 'Steel Shears', { x: 1190, y: 150, noClose: true });
  Cur(w, 'CoinBox', 200, 112, 300, 76, 'Coin', '12,480');
  ['Power 2', '6 snips a second', 'Wide cut'].forEach((t, i) => {
    const c = Card(w, 'Stat' + (i + 1), 9, 200 + i * 100, 682, 92);
    I(c, 'Icon', ['Strength', 'Bolt', 'Move'][i], 12, 10, 72);
    T(c, 'Label', 100, 20, 570, 52, t, 38);
  });
  Pips(w, 'LevelPips', 75, 508, 8, 3, 60, 10);
  B(w, 'BuyButton', 350, 626, 640, 110, '150', 'green', { icon: 'Coin', iconSize: 92, size: 56 });
  B(w, 'PrevButton', 100, 736, 140, 84, '<', 'cyan', { size: 56 });
  B(w, 'BackButton', 350, 736, 300, 84, 'Back', 'red', { size: 44 });
  B(w, 'NextButton', 600, 736, 140, 84, '>', 'cyan', { size: 56 });
  T(w, 'CountLabel', 520, 118, 170, 60, '2/7', 40, { al: 'RIGHT' });
}
function wagonCard(p, x, y, w, h, d) {
  const c = Card(p, 'Card_' + pascal(d.name), x, y, w, h);
  T(c, 'NameLabel', 14, 6, w - 28, 56, d.name, d.name.length > 19 ? 32 : 36);
  I(c, 'ItemIcon', d.key, 12, 64, 210);
  I(c, 'SpeedIcon', 'Wind', 232, 76, 72); T(c, 'SpeedLabel', 310, 84, 110, 56, d.speed, 40);
  I(c, 'CarryIcon', 'WoolBall', 232, 170, 72); T(c, 'CarryLabel', 310, 178, 112, 56, d.carry, 36);
  buyButton(c, w / 2, h - 50, w - 28, 80, d);
}
function classCard(p, x, y, w, h, d) {
  const c = Card(p, 'Card_' + pascal(d.name), x, y, w, h);
  I(c, 'HatIcon', d.key, 8, 8, 96);
  T(c, 'NameLabel', 110, 8, w - 118, 48, d.name, 30);
  B(c, 'RarityPill', 180, 82, 140, 40, d.rar, d.pal, { size: 24 });
  T(c, 'OddsLabel', 256, 62, 74, 40, d.odds, 28, { al: 'RIGHT', color: '#FFE94D' });
  T(c, 'PerkLabel', 12, 110, w - 24, 126, d.text, 28);
  const you = I(c, 'YouIcon', 'Checkmark', 64, 64, 44); you.visible = d.you === true;
}
function frameClasses() {
  // Left: your class and the spin, as in Make a Burger. Right: every class, its rarity, its look, its odds and its perks in plain words.
  const s = F('Classes', 'BgLobby', 4, 1);
  const w = Win(s, 1560, 880, 'Classes', { money: ['GemBox', 'Gem', '340'] });
  const y = Card(w, 'YourCard', 12, 108, 500, 760);
  T(y, 'YourLabel', 0, 8, 500, 46, 'Your Class', 36, { al: 'CENTER' });
  I(y, 'HatIcon', 'HatShepherd', 150, 54, 200);
  T(y, 'NameLabel', 10, 256, 480, 62, 'Shepherd', 46, { al: 'CENTER' });
  B(y, 'RarityPill', 250, 348, 240, 52, 'COMMON', 'gray', { size: 30 });
  T(y, 'PerkLabel', 24, 382, 452, 112, 'Cut twice as hard, walk 25% faster, wool sells for 40% more, gold trail', 30, { al: 'CENTER' });
  T(y, 'PityLabel', 10, 498, 480, 40, 'RARE or better in 10 spins!', 28, { al: 'CENTER', color: '#FFE94D' });
  B(y, 'SpinButton', 250, 592, 470, 100, 'SPIN 100', 'purple', { icon: 'Gem', iconSize: 84, size: 44 });
  const st = Card(y, 'StoreRow', 12, 650, 476, 98);
  I(st, 'StoredIcon', 'Lock', 8, 9, 80);
  T(st, 'StoredLabel', 96, 24, 210, 50, 'Empty slot', 32);
  B(st, 'StoreButton', 388, 49, 160, 74, 'STORE', 'cyan', { size: 32 });
  const fl = C('Row', y, 'FlashFrame', 0, 0, 500, 760); fl.fills = [solid('#FFFFFF')]; fl.strokes = []; fl.visible = false;
  grid(w, [
    { name: 'Farmhand', key: 'HatFarmhand', rar: 'COMMON', pal: 'gray', odds: '21%', text: 'Cut 5% harder' },
    { name: 'Shepherd', key: 'HatShepherd', rar: 'COMMON', pal: 'gray', odds: '21%', text: 'Cut 10% harder, carry 10 more', you: true },
    { name: 'Wool Trader', key: 'HatWoolTrader', rar: 'UNCOMMON', pal: 'green', odds: '14.5%', text: 'Wool sells for 25% more' },
    { name: 'Speedy Shearer', key: 'HatSpeedyShearer', rar: 'UNCOMMON', pal: 'green', odds: '14.5%', text: 'Snip 20% faster, walk 10% faster' },
    { name: 'Fluff Hunter', key: 'HatFluffHunter', rar: 'RARE', pal: 'cyan', odds: '18%', text: '30% luckier wool, cut 15% harder' },
    { name: 'Master Shearer', key: 'HatMasterShearer', rar: 'EPIC', pal: 'magenta', odds: '10%', text: 'Cut 50% harder, carry 20 more, wool sells for 15% more' },
    { name: 'Golden Fleece', key: 'HatGoldenFleece', rar: 'LEGENDARY', pal: 'orange', odds: '1%', text: 'Cut twice as hard, walk 25% faster, wool sells for 40% more, gold trail' },
  ], 524, 108, 336, 244, 3, 6, classCard);
  const h = Card(w, 'HintCard', 866, 608, 678, 244);
  T(h, 'HintLabel', 24, 20, 630, 204, 'A spin gives you a new class and replaces the one you have. Store your favourite first to keep it safe!', 36, { al: 'CENTER' });
}
function perkCard(p, x, y, w, h, d) {
  const c = Card(p, pascal(d.name) + 'Row', x, y, w, h);
  I(c, 'Icon', d.icon, 14, 14, 110);
  T(c, 'NameLabel', 134, 14, w - 146, 56, d.name, 38);
  T(c, 'EffectLabel', 134, 72, w - 146, 50, d.effect, 32, { color: '#FFE94D' });
  T(c, 'LevelLabel', 18, 126, w - 36, 40, 'Level 0/' + d.max, 28);
  Pips(c, 'LevelPips', 18, 172, d.max, 0, 30, 8, 'purple');
  buyButton(c, w / 2, h - 58, w - 32, 84, { state: 'buy', cur: 'gem', price: d.price });
}
function frameGemPerks() {
  // Owner, Update 3: a clear panel with cards, opened from a big lobby button.
  const s = F('GemPerks', 'BgLobby', 0, 2);
  const w = Win(s, 1320, 800, 'Gem Perks', { money: ['GemBox', 'Gem', '340'] });
  [
    { name: 'Sell Value', icon: 'Cash', effect: '+10% coins', max: 10, price: '25' },
    { name: 'Bigger Basket', icon: 'Backpack', effect: '+10 carry', max: 10, price: '30' },
    { name: 'Mutation Luck', icon: 'Clover', effect: '+10% luck', max: 5, price: '40' },
    { name: 'Gem Finder', icon: 'Binoculars', effect: '+15% gems', max: 5, price: '50' },
    { name: 'Head Start', icon: 'Rocket', effect: '+250 coins', max: 5, price: '60' },
  ].forEach((d, i) => perkCard(w, 12 + (i % 3) * 434, 108 + Math.floor(i / 3) * 342, 428, 336, d));
}
function indexTile(p, x, y, w, h, d) {
  // One tile for sheep and for wool: the game fills it from whichever tab is open.
  const c = Card(p, 'Tile' + d.n, x, y, w, h);
  T(c, 'NameLabel', 8, 4, w - 16, 48, d.name, 32, { al: 'CENTER' });
  I(c, 'Icon', d.key, 6, 54, 136);
  T(c, 'MainLabel', 146, 58, w - 154, 46, d.main, 32, { color: '#FFE94D' });
  T(c, 'InfoLabel', 146, 106, w - 154, 74, d.info, 28);
  I(c, 'GemIcon', 'Gem', 146, 182, 42); T(c, 'GemLabel', 192, 184, w - 200, 40, d.gems, 30);
}
function frameIndex() {
  const s = F('Index', 'BgFarm', 1, 2);
  const w = Win(s, 1320, 900, 'Index');
  B(w, 'SheepTabButton', 176, 148, 320, 76, 'Sheep', 'gray', { size: 36 });
  B(w, 'WoolTabButton', 506, 148, 320, 76, 'Wool', 'cyan', { size: 36 });
  Bar(w, 'FoundBar', 680, 118, 628, 60, 0.25, 'magenta', '3/12 found');
  const list = [['Pink', 'SheepPink', 'x2 coins', 'Soft puffs', '1'], ['Chocolate', 'SheepChocolate', 'x2.5 coins', 'Yummy crumbs', '1-2'], ['Golden', 'SheepGolden', 'x3 coins', 'Gold sparkles', '2-3'], ['Bubblegum', 'SheepBubblegum', 'x3.5 coins', 'Pop bubbles', '2-3'], ['Candy', 'SheepCandy', 'x4 coins', 'Sweet sprinkles', '3-4'], ['Ocean', 'SheepOcean', 'x4.5 coins', 'Water drops', '4-5'], ['Frost', 'SheepFrost', 'x5 coins', 'Snowflakes', '6'], ['Lava', 'SheepLava', 'x6 coins', 'Hot embers', '7-8'], ['Neon', 'SheepNeon', 'x7 coins', 'Bright glow', '8-9'], ['Rainbow', 'SheepRainbow', 'x8 coins', 'Rainbow stars', '10'], ['Cotton Candy', 'SheepCottonCandy', 'x10 coins', 'Fluffy clouds', '14'], ['Galaxy', 'SheepGalaxy', 'x15 coins', 'Tiny stars', '25']];
  grid(w, list.map((d, i) => ({ n: i + 1, name: d[0], key: d[1], main: d[2], info: d[3], gems: d[4] })), 12, 190, 318, 232, 4, 8, indexTile);
}
function passCard(p, x, y, w, h, d) {
  const c = Card(p, 'Card_' + pascal(d.name), x, y, w, h);
  T(c, 'NameLabel', 14, 6, w - 28, 56, d.name, d.name.length > 19 ? 32 : 36);
  I(c, 'ItemIcon', d.key, 12, 66, 164);
  T(c, 'EffectLabel', 184, 70, w - 196, 156, d.effect, 32);
  buyButton(c, w / 2, h - 50, w - 28, 80, { state: 'buy', cur: 'robux', price: d.price });
}
function frameRobux() {
  // Owner, Update 2: the Shop only sells things for Robux.
  const s = F('RobuxStore', 'BgFarm', 2, 2);
  const w = Win(s, 1320, 900, 'Shop');
  B(w, 'PassesTabButton', 124, 148, 224, 72, 'Passes', 'magenta', { size: 34 });
  B(w, 'MoreTabButton', 356, 148, 224, 72, 'More', 'gray', { size: 34 });
  grid(w, [
    { name: '2X Coins', key: 'Coin', effect: 'Wool sells for double', price: '199' },
    { name: 'Super Reach', key: 'Magnet', effect: 'Shear from far away', price: '129' },
    { name: 'Big Basket Forever', key: 'WoolSack', effect: 'Start with the Wool Sack', price: '149' },
    { name: 'Electric Clipper Forever', key: 'ElectricClipper', effect: 'Start with the Clipper', price: '249' },
    { name: 'Cloud Tractor', key: 'FarmTractor', effect: 'Faster tractor, 2,000 carry', price: '449' },
    { name: 'VIP', key: 'Crown', effect: 'Gold name, VIP corner, hat', price: '99' },
  ], 10, 196, 428, 344, 3, 8, passCard);
}
function frameRobuxMore() {
  const s = F('RobuxStore_More', 'BgFarm', 3, 2);
  const w = Win(s, 1320, 900, 'Shop');
  B(w, 'PassesTabButton', 124, 148, 224, 72, 'Passes', 'gray', { size: 34 });
  B(w, 'MoreTabButton', 356, 148, 224, 72, 'More', 'magenta', { size: 34 });
  T(w, 'BoostsLabel', 18, 190, 400, 50, 'Boosts', 40);
  [['Coin Boost', 'Coin', 'x2 coins, 15 min'], ['Shear Boost', 'Strength', '+100% Power, 15 min']].forEach((d, i) => {
    const c = Card(w, pascal(d[0]) + 'Card', 10 + i * 654, 244, 646, 170);
    I(c, 'ItemIcon', d[1], 12, 15, 140);
    T(c, 'NameLabel', 162, 16, 280, 56, d[0], 38);
    T(c, 'EffectLabel', 162, 76, 262, 80, d[2], 32);
    buyButton(c, 534, 85, 216, 84, { state: 'buy', cur: 'robux', price: '25' });
  });
  // owner, 2026-11-09: cosmetics moved to the Cosmetic Shop (gems); 2X Luck is a pass here
  T(w, 'LuckLabel', 18, 426, 400, 50, 'Classes', 40);
  passCard(w, 10, 480, 646, 404, { name: '2X Luck', key: 'Clover', effect: 'Rare classes come twice as often', price: '149' });
  // owner, 2026-11-09: the second class slot is a pass
  passCard(w, 664, 480, 646, 404, { name: 'Extra Class Slot', key: 'Unlock', effect: 'Keep a second class in its own slot', price: '99' });
}
function frameLooks() {
  // One window for all five cosmetics: the game fills the title, pictures, names and which cards are locked.
  const s = F('LooksPicker', 'BgFarm', 3, 3);
  const w = Win(s, 1320, 900, 'Farmer Hats');
  const opts = [['HatFarmhand', 'Class Hat'], ['HatCowboy', 'Cowboy'], ['HatDaisy', 'Sun Hat'], ['HatBeanie', 'Beanie'], ['HatCap', 'Farm Cap'], ['HatSheep', 'Sheep Hat'], ['HatVIP', 'VIP Helm'], ['HatVIP', '']];
  opts.forEach((d, i) => {
    const cw = 318, ch = 276, x = 12 + (i % 4) * (cw + 8), y = 108 + Math.floor(i / 4) * (ch + 8);
    const c = G(w, 'Option' + (i + 1) + 'Button', x, y, cw, ch);
    C('Row', c, 'Background', 0, 0, cw, ch);
    I(c, 'ItemIcon', d[0], (cw - 190) / 2, 10, 190);
    T(c, 'NameLabel', 8, 204, cw - 16, 60, d[1], 38, { al: 'CENTER' });
    const o = C('Row', c, 'LockOverlay', 0, 0, cw, ch); o.fills = [solid('#000000', 0.3)]; o.visible = i > 0;
    const lk = I(c, 'LockIcon', 'Lock', cw - 104, 8, 96); lk.visible = i > 0;
    const ck = I(c, 'CheckIcon', 'Checkmark', cw - 104, 8, 96); ck.visible = i === 0;
    const sf = C('SliderKnob', c, 'SelectedFrame', 0, 0, cw, ch); sf.fills = []; sf.strokes = [solid('#FFEA00')]; sf.strokeWeight = 6; sf.effects = []; sf.cornerRadius = 0; sf.visible = i === 0;
    if (i === 7) c.visible = false;
  });
  T(w, 'HintLabel', 0, 676, 1320, 56, 'One price unlocks all of these', 38, { al: 'CENTER' });
  B(w, 'UnlockButton', 660, 806, 560, 124, '59', 'magenta', { icon: 'Robux', iconSize: 104, size: 60 });
}
function frameGate() {
  const s = F('GateUnlocked', 'BgFarm', 4, 2);
  const g = G(s, 'Banner', 340, 250, 1240, 190);
  Face(g, 1240, 190, 'orange');
  I(g, 'UnlockIcon', 'Unlock', 14, -6, 200);
  Tp(g, 'BannerLabel', 220, 0, 1000, 190, 'BLOSSOM FIELD UNLOCKED!', 62, 'orange');
  Cur(s, 'GemReward', 770, 470, 380, 116, 'Gem', '+5');
}
function frameFarmSheared() {
  const s = F('FarmSheared', 'BgFarm', 0, 3);
  const w = Win(s, 1240, 738, 'GAME COMPLETE!', { noClose: true });
  [['Sheep sheared', 'SheepNormal', '800'], ['Wool sold', 'WoolBall', '14,920'], ['Coins earned', 'Coin', '612,400'], ['Upgrades bought', 'Upgrade', '31'], ['Gems earned', 'Gem', '428'], ['Time', 'Clock', '1:12:08']].forEach((r, i) => {
    const c = Card(w, pascal(r[0]) + 'Row', 9, 107 + i * 103, 760, 98);
    I(c, 'Icon', r[1], 10, 9, 80);
    T(c, 'NameLabel', 100, 24, 400, 50, r[0], 38);
    T(c, 'ValueLabel', 500, 24, 244, 50, r[2], 40, { al: 'RIGHT', color: '#FFE94D' });
  });
  const b = Card(w, 'BadgesPanel', 778, 107, 453, 470);
  T(b, 'BadgesLabel', 18, 10, 400, 56, 'Badges', 44);
  [['Mega Ram Down', 'GoldBadge'], ['Farm Sheared', 'SilverBadge'], ['Speed Shearer', 'Badge']].forEach((d, i) => {
    const r = G(b, 'Badge' + (i + 1), 14, 76 + i * 128, 425, 120);
    I(r, 'BadgeIcon', d[1], 0, 4, 112); T(r, 'BadgeLabel', 122, 20, 300, 80, d[0], 36);
  });
  B(w, 'PlayAgainButton', 900, 652, 240, 140, 'Play Again', 'green', { size: 36 });
  B(w, 'LeaveButton', 1120, 652, 180, 140, 'Leave', 'red', { size: 36 });
}
function frameDaily() {
  const s = F('DailyReward', 'BgLobby', 2, 3);
  const w = Win(s, 1180, 700, 'Daily Reward', { money: ['GemBox', 'Gem', '340'] });
  const days = [['Day 1', '10'], ['Day 2', '15'], ['Day 3', '20'], ['Day 4', '25'], ['Day 5', '30'], ['Day 6', '40'], ['Day 7', '75']];
  days.forEach((d, i) => {
    const big = i === 6;
    const x = big ? 876 : 12 + (i % 3) * 288, y = big ? 108 : 108 + Math.floor(i / 3) * 214;
    const c = Card(w, 'Day' + (i + 1), x, y, big ? 292 : 282, big ? 422 : 208);
    T(c, 'DayLabel', 0, 6, big ? 292 : 282, 50, d[0], 36, { al: 'CENTER' });
    I(c, 'GemIcon', big ? 'Gift' : 'Gem', big ? 56 : 28, big ? 76 : 62, big ? 180 : 110);
    T(c, 'AmountLabel', big ? 0 : 140, big ? 268 : 88, big ? 292 : 130, 64, '+' + d[1], 48, { al: big ? 'CENTER' : 'LEFT' });
    const cw = big ? 292 : 282, ch = big ? 422 : 208;
    const o = C('Row', c, 'ClaimedOverlay', 0, 0, cw, ch); o.fills = [solid('#000000', 0.55)]; o.visible = i < 2;
    const ck = I(c, 'CheckIcon', 'Checkmark', (cw - 110) / 2, (ch - 110) / 2, 110); ck.visible = i < 2;
    const tf = C('SliderKnob', c, 'TodayFrame', 0, 0, cw, ch); tf.fills = []; tf.strokes = [solid('#FFEA00')]; tf.strokeWeight = 5; tf.effects = []; tf.cornerRadius = 0; tf.visible = i === 2;
  });
  B(w, 'ClaimButton', 876 / 2 + 4, 620, 860, 112, 'CLAIM', 'green', { icon: 'Gem', iconSize: 92, size: 52 });
  T(w, 'NextLabel', 884, 556, 284, 120, 'Come back tomorrow!', 34, { al: 'CENTER' });
}
function frameLeaderboard() {
  const s = F('Leaderboard', 'BgLobby', 1, 3);
  const w = Win(s, 640, 826, 'Fastest Clears', { noClose: true });
  ['1:02:44', '1:05:10', '1:09:31', '1:12:08', '1:15:52', '1:19:03', '1:24:40', '1:31:17', '1:38:26', '1:44:59'].forEach((v, i) => {
    const c = Card(w, 'Row' + String(i + 1).padStart(2, '0'), 9, 107 + i * 71, 622, 66);
    T(c, 'RankLabel', 8, 9, 60, 48, i + 1, 36, { al: 'CENTER' });
    T(c, 'NameLabel', 78, 9, 300, 48, 'Player' + (i + 1), 36);
    T(c, 'ValueLabel', 376, 9, 232, 48, v, 36, { al: 'RIGHT', color: '#FFE94D' });
  });
}

// ---- 2026-11-09 lobby redesign (owner's reference layouts, the game's own style). Built only by the "Build new frames" command.
const RAR = { Common: 'gray', Uncommon: 'green', Rare: 'cyan', Epic: 'magenta', Legendary: 'orange' };
function gemBar(p, cx, y, val) {
  // the gem counter with a green + that opens the Shop, as in past games
  const g = G(p, 'GemBar', cx - 190, y, 380, 84);
  const c = Cur(g, 'GemBox', 0, 0, 300, 84, 'Gem', val);
  B(g, 'AddButton', 340, 42, 76, 76, '+', 'green', { size: 56 });
  return g;
}
// a square menu button whose word always fits on one line (it may run a little past the button's sides)
function SB2(p, name, cx, cy, s, key, word, pal) {
  const g = G(p, name, cx - s / 2, cy - s / 2, s, s); Face(g, s, s, pal);
  const ic = Math.round(s * 0.66);
  I(g, 'Icon', key, (s - ic) / 2, 4, ic);
  Tp(g, 'Label', -22, s - 44, s + 44, 40, word, word.length > 6 ? 24 : 28, pal);
  return g;
}
function frameLobby2() {
  const l = F('LobbyHUD (new)', 'BgLobby', 0, 7);
  gemBar(l, 960, 22, '340');
  // left: four small equal buttons in two columns (owner, 2026-11-09: Gem Perks and Index are stalls only, Shop moves left)
  [['DailyRewardButton', 'Gift', 'Daily', 'purple'], ['GroupRewardButton', 'Friends', 'Free Gems', 'cyan'], ['InventoryButton', 'Backpack', 'Inventory', 'green'], ['ShopButton', 'Cart', 'Shop', 'orange']]
    .forEach((d, i) => SB2(l, d[0], 92 + (i % 2) * 144, 420 + Math.floor(i / 2) * 144, 120, d[1], d[2], d[3]));
  // settings and the owner's admin button sit below Roblox's own top bar
  SB(l, 'SettingsButton', 1852, 128, 84, 'Settings', '', 'gray');
  const ad = SB(l, 'AdminButton', 1756, 128, 84, 'Crown', '', 'orange'); ad.visible = false;
  T(l, 'PlayHintLabel', 560, 846, 800, 56, 'Step on a glowing pad!', 42, { al: 'CENTER' });
  B(l, 'PlayButton', 960, 958, 400, 112, 'PLAY', 'green', { icon: 'Play', iconSize: 92, size: 62 });
}
function classRow(p, i, d) {
  // one row per class, coloured by rarity, with its chance
  const g = G(p, 'Row_' + pascal(d.name), 14, 108 + i * 120, 532, 110); Face(g, 532, 110, RAR[d.rar]);
  I(g, 'HatIcon', d.key, 6, 5, 100);
  Tp(g, 'NameLabel', 116, 8, 400, 52, d.name, 38, RAR[d.rar], 'LEFT');
  const pill = Card(g, 'ChancePill', 116, 62, 150, 40); T(pill, 'ChanceLabel', 0, 0, 150, 40, d.odds, 28, { al: 'CENTER' });
  const ck = I(g, 'YouIcon', 'Checkmark', 452, 26, 60); ck.visible = d.you === true;
  if (i === 1) { const sf = C('SliderKnob', g, 'SelectedFrame', 0, 0, 532, 110); sf.fills = []; sf.strokes = [solid('#FFFFFF')]; sf.strokeWeight = 6; sf.effects = []; sf.cornerRadius = 0; }
}
function frameClasses2() {
  // Owner's reference 08 (layout only): the list of classes with chances on the left, the spin bar at the bottom,
  // your class, the safe slot and the class you tapped on the right, Back at the bottom right. No ads, no fast roll.
  const s = F('Classes (new)', 'BgLobby', 1, 7);
  gemBar(s, 960, 22, '340');
  const lp = G(s, 'ListPanel', 40, 60, 560, 960);
  C('Body', lp, 'Body', 0, 98, 560, 862);
  const top = G(lp, 'TitleBar', 0, 0, 560, 93);
  C('BarStroke', top, 'Stroke', 0, 0, 560, 93); C('BarBase', top, 'Shadow', 0, 0, 560, 93); C('BarFace', top, 'Background', 0, 0, 560, 87);
  const tt = K.TitleText.clone(); top.appendChild(tt); tt.name = 'TitleLabel'; tt.textAutoResize = 'NONE'; tt.characters = 'Classes'; tt.resize(520, 58); tt.x = 24; tt.y = 15;
  [
    { name: 'Farmhand', key: 'HatFarmhand', rar: 'Common', odds: '21%' },
    { name: 'Shepherd', key: 'HatShepherd', rar: 'Common', odds: '21%', you: true },
    { name: 'Wool Trader', key: 'HatWoolTrader', rar: 'Uncommon', odds: '14.5%' },
    { name: 'Speedy Shearer', key: 'HatSpeedyShearer', rar: 'Uncommon', odds: '14.5%' },
    { name: 'Fluff Hunter', key: 'HatFluffHunter', rar: 'Rare', odds: '18%' },
    { name: 'Master Shearer', key: 'HatMasterShearer', rar: 'Epic', odds: '10%' },
    { name: 'Golden Fleece', key: 'HatGoldenFleece', rar: 'Legendary', odds: '1%' },
  ].forEach((d, i) => classRow(lp, i, d));
  // right: your class and the one safe slot
  [['YourSlot', 'YOUR CLASS', 'HatShepherd', 'Shepherd', 'green'], ['SafeSlot', 'SAFE SLOT', 'Lock', 'Empty', 'gray']].forEach((d, i) => {
    const c = Card(s, d[0], 1300 + i * 300, 130, 280, 250);
    T(c, 'TitleLabel', 0, 6, 280, 44, d[1], 30, { al: 'CENTER', color: '#FFE94D' });
    I(c, 'Icon', d[2], 80, 52, 120);
    T(c, 'NameLabel', 0, 172, 280, 40, d[3], 32, { al: 'CENTER' });
  });
  B(s, 'SwapButton', 1740, 412, 260, 72, 'KEEP SAFE', 'cyan', { size: 32 });
  // right: the class you tapped, its chance and what it does, in plain words
  const dc = Card(s, 'DetailCard', 1300, 460, 580, 380);
  I(dc, 'HatIcon', 'HatShepherd', 16, 16, 140);
  Tp(dc, 'NameLabel', 170, 20, 400, 60, 'Shepherd', 48, 'gray', 'LEFT');
  T(dc, 'ChanceLabel', 170, 84, 400, 48, '21% chance', 36, { color: '#FFE94D' });
  ['Cut 10% harder', 'Carry 10 more wool'].forEach((t, i) => {
    const r = Card(dc, 'Perk' + (i + 1), 16, 172 + i * 92, 548, 80);
    I(r, 'Dot', 'Checkmark', 10, 12, 56); T(r, 'Label', 80, 14, 460, 52, t, 36);
  });
  // bottom: lucky spins for Robux, then 2X Luck, the big SPIN for gems, and the free auto spin
  const sp = G(s, 'SpinBar', 640, 760, 640, 300);
  T(sp, 'PityLabel', 0, -50, 640, 44, 'RARE or better in 10 spins!', 32, { al: 'CENTER', color: '#FFE94D' });
  [['LuckySpin1Button', 'x1', '49'], ['LuckySpin5Button', 'x5', '199'], ['LuckySpin10Button', 'x10', '349']].forEach((d, i) => {
    const b = G(sp, d[0], i * 216, 0, 208, 120); Face(b, 208, 120, 'magenta');
    I(b, 'Icon', 'Clover', 8, 8, 60); Tp(b, 'CountLabel', 70, 6, 130, 60, d[1], 46, 'magenta', 'LEFT');
    Tp(b, 'LuckLabel', 0, 62, 208, 24, 'LUCKY SPIN', 24, 'magenta');
    Tp(b, 'PriceLabel', 0, 84, 208, 34, 'R$' + d[2], 30, 'magenta'); // owner: no Robux (stud) icon on the new screens
  });
  const lk = G(sp, 'LuckButton', 0, 150, 200, 120); Face(lk, 200, 120, 'magenta');
  Tp(lk, 'Label', 0, 8, 200, 56, '2X LUCK', 40, 'magenta');
  Tp(lk, 'PriceLabel', 0, 72, 200, 40, 'R$149', 34, 'magenta');
  const sb = G(sp, 'SpinButton', 210, 140, 220, 140); Face(sb, 220, 140, 'green');
  Tp(sb, 'Label', 0, 6, 220, 70, 'SPIN', 62, 'green');
  I(sb, 'GemIcon', 'Gem', 50, 80, 50); Tp(sb, 'PriceLabel', 104, 78, 110, 54, '100', 44, 'green', 'LEFT');
  const au = G(sp, 'AutoButton', 440, 150, 200, 120); Face(au, 200, 120, 'gray');
  Tp(au, 'AutoLabel', 0, 6, 200, 52, 'AUTO', 42, 'gray'); B(au, 'StateLabel', 100, 86, 120, 46, 'OFF', 'red', { size: 30 });
  B(s, 'BackButton', 1700, 970, 300, 100, 'BACK', 'red', { size: 52 });
}
function invTab(p, i, d) {
  const g = G(p, d[0] + 'Tab', 12, 108 + i * 152, 200, 144); Face(g, 200, 144, i === 0 ? 'orange' : 'gray');
  I(g, 'Icon', d[1], 52, 4, 96); Tp(g, 'Label', 0, 100, 200, 40, d[2], 28, i === 0 ? 'orange' : 'gray');
}
function invCard(p, x, y, w, h, d) {
  const c = G(p, 'Item_' + pascal(d.name), x, y, w, h);
  C('Row', c, 'Background', 0, 0, w, h);
  I(c, 'ItemIcon', d.key, (w - 150) / 2, 10, 150);
  B(c, 'RarityPill', w / 2, 184, 170, 40, d.def ? 'DEFAULT' : d.rar.toUpperCase(), d.def ? 'gray' : RAR[d.rar], { size: 22 });
  T(c, 'NameLabel', 6, 210, w - 12, 60, d.name, 30, { al: 'CENTER' });
  if (d.state === 'lock') { const o = C('Row', c, 'LockOverlay', 0, 0, w, h); o.fills = [solid('#000000', 0.55)]; I(c, 'LockIcon', 'Lock', w - 76, 8, 66); }
  if (d.state === 'on') { const sf = C('SliderKnob', c, 'SelectedFrame', 0, 0, w, h); sf.fills = []; sf.strokes = [solid('#15FF00')]; sf.strokeWeight = 6; sf.effects = []; sf.cornerRadius = 0; I(c, 'CheckIcon', 'Checkmark', w - 76, 8, 66); }
}
function frameInventory() {
  // Owner's reference 09 (layout only): categories down the left, your looks in a grid. Tap one you own to wear it.
  const s = F('Inventory', 'BgLobby', 2, 7);
  const w = Win(s, 1320, 900, 'Inventory');
  [['Shears', 'SteelShearsGrey', 'Shears'], ['Pops', 'WoolBall', 'Wool Pops'], ['Trails', 'StarGrey', 'Trails'], ['Hats', 'HatCowboy', 'Hats'], ['Tractor', 'FarmTractor', 'Tractor']].forEach((d, i) => invTab(w, i, d));
  T(w, 'CategoryLabel', 232, 104, 700, 60, 'Shears', 44);
  grid(w, [
    { name: 'Classic', key: 'SteelShears', rar: 'Common', state: 'on', def: true },
    { name: 'Bubblegum', key: 'SteelShearsGrey', rar: 'Common', state: 'own' },
    { name: 'Sky', key: 'SteelShearsGrey', rar: 'Common', state: 'lock' },
    { name: 'Mint', key: 'SteelShearsGrey', rar: 'Uncommon', state: 'own' },
    { name: 'Grape', key: 'SteelShearsGrey', rar: 'Uncommon', state: 'lock' },
    { name: 'Ember', key: 'SteelShearsGrey', rar: 'Rare', state: 'lock' },
    { name: 'Frost', key: 'SteelShearsGrey', rar: 'Rare', state: 'lock' },
    { name: 'Galaxy', key: 'SteelShearsGrey', rar: 'Legendary', state: 'lock' },
  ], 232, 170, 260, 280, 4, 10, invCard);
  T(w, 'HintLabel', 232, 770, 1076, 50, 'Get new looks at the Cosmetic Shop!', 34, { al: 'CENTER', color: '#FFE94D' });
}
function frameCosmeticShop() {
  // Owner's reference 10 (layout only): the camera looks at the item on the stall's table; info on the left, chances on the right,
  // arrows to look at the next item, price at the bottom. Stock is for the whole server and the shop restocks every 30 minutes.
  const s = F('CosmeticShop', 'BgLobby', 3, 7);
  const tb = Card(s, 'RestockBox', 660, 18, 600, 84);
  I(tb, 'Icon', 'Clock', 10, 6, 72); T(tb, 'RestockLabel', 92, 12, 500, 60, 'New items in 24:37', 42, { al: 'CENTER' });
  Cur(s, 'GemBox', 1580, 30, 300, 80, 'Gem', '340');
  const ip = Card(s, 'InfoPanel', 40, 180, 520, 620);
  T(ip, 'NameLabel', 16, 14, 488, 70, 'Frost Shears', 50, { al: 'CENTER' });
  B(ip, 'RarityPill', 260, 120, 240, 52, 'RARE', 'cyan', { size: 32 });
  T(ip, 'KindLabel', 16, 160, 488, 50, 'Shears skin', 34, { al: 'CENTER', color: '#FFE94D' });
  T(ip, 'LookLabel', 24, 220, 472, 170, 'Icy blue shears that leave snowflakes when you snip!', 36, { al: 'CENTER' });
  T(ip, 'StockLabel', 16, 420, 488, 60, '2 OF 3 LEFT', 44, { al: 'CENTER', color: '#FFE94D' });
  T(ip, 'CountLabel', 16, 520, 488, 60, '3 / 6', 40, { al: 'CENTER' });
  const cp = Card(s, 'ChancesPanel', 1400, 180, 480, 520);
  T(cp, 'TitleLabel', 0, 12, 480, 60, 'Shop chances', 42, { al: 'CENTER' });
  [['Common', '40%'], ['Uncommon', '30%'], ['Rare', '18%'], ['Epic', '9%'], ['Legendary', '3%']].forEach((d, i) => {
    Tp(cp, d[0] + 'Label', 30, 90 + i * 84, 280, 64, d[0], 38, RAR[d[0]], 'LEFT');
    T(cp, d[0] + 'Chance', 300, 90 + i * 84, 150, 64, d[1], 40, { al: 'RIGHT' });
  });
  B(s, 'PrevButton', 700, 560, 130, 130, '<', 'orange', { size: 80 });
  B(s, 'NextButton', 1220, 560, 130, 130, '>', 'orange', { size: 80 });
  B(s, 'BuyButton', 960, 960, 460, 120, '200', 'purple', { icon: 'Gem', iconSize: 96, size: 60 });
  B(s, 'CloseButton', 200, 980, 280, 100, 'Close', 'red', { size: 52 });
}
const NEW = [frameLobby2, frameClasses2, frameInventory, frameCosmeticShop, frameRobuxMore];

async function setup() {
  await figma.loadFontAsync({ family: 'Inter', style: 'Black' });
  await figma.loadFontAsync({ family: 'Montserrat', style: 'ExtraBold' });
  page = await figma.getNodeByIdAsync(PAGE_ID);
  if (!page) throw new Error('Open the Game ui file: page ' + PAGE_ID + ' not found');
  await figma.setCurrentPageAsync(page);
  const kit = await figma.getNodeByIdAsync(KIT_ID), ic = await figma.getNodeByIdAsync(ICONS_ID);
  kit.children.forEach(n => { K[n.name] = n; });
  ic.children.forEach(n => { IC[n.name] = n.fills; });
}
const ALL = [frameSettings, frameLobby, frameParty, framePastRuns, framePartyExit, frameRunHUD, framePopups, frameNotifications, frameBillboardTag, framePromptCard, frameCutscene, frameBarnCard, frameClasses, frameGemPerks, frameIndex, frameRobux, frameRobuxMore, frameLooks, frameGate, frameFarmSheared, frameLeaderboard, frameDaily];
async function build() {
  await setup();
  for (const fn of ALL) fn();
  return made.length + ' frames built';
}
// copies every icon the Figma Icons frame lacks from the owner's icon files (through the bridge), so no frame shows a grey square
async function addIcons() {
  const ic = await figma.getNodeByIdAsync(ICONS_ID);
  const names = await (await fetch(BRIDGE + 'icons')).json();
  let n = 0, x = 0;
  for (const nm of names) {
    if (IC[nm]) continue;
    const r = await fetch(BRIDGE + 'icon/' + encodeURIComponent(nm));
    if (!r.ok) continue;
    const img = figma.createImage(new Uint8Array(await r.arrayBuffer()));
    const rect = figma.createRectangle(); ic.appendChild(rect); rect.name = nm; rect.resize(100, 100);
    rect.x = 20 + (x % 12) * 110; rect.y = 900 + Math.floor(x / 12) * 110; x++;
    rect.fills = [{ type: 'IMAGE', imageHash: img.hash, scaleMode: 'FIT' }];
    IC[nm] = rect.fills; n++;
  }
  return n;
}
// only the 2026-11-09 frames, next to the old ones, so nothing the owner made by hand is touched
async function buildNew() {
  await setup();
  const added = await addIcons();
  if (added) figma.notify(added + ' icons added to the Icons frame');
  for (const fn of NEW) fn();
  return made.length + ' new frames built' + (missing.size ? '. Missing icons: ' + [...missing].join(', ') : '');
}
async function exportFrames(onlyNew) {
  await setup();
  const names = onlyNew ? ['LobbyHUD (new)', 'Classes (new)', 'Inventory', 'CosmeticShop', 'RobuxStore_More'] : ['Settings', 'LobbyHUD', 'PartyPanel', 'PastRuns', 'PartyExit', 'RunHUD', 'RunPopups', 'Notifications', 'BillboardTag', 'BarnCard', 'PromptCard', 'Cutscene', 'Classes', 'GemPerks', 'Index', 'RobuxStore', 'RobuxStore_More', 'LooksPicker', 'GateUnlocked', 'FarmSheared', 'Leaderboard', 'DailyReward'];
  let n = 0;
  for (const nm of names) {
    const f = page.children.find(c => c.name === nm);
    if (!f) continue;
    const bytes = await f.exportAsync({ format: 'PNG', constraint: { type: 'SCALE', value: 1 } });
    await fetch(BRIDGE + 'save/' + nm + '.png', { method: 'POST', body: bytes });
    n++;
  }
  return n + ' frames exported';
}
(async () => {
  try {
    const msg = figma.command === 'export' ? await exportFrames(false) : figma.command === 'exportNew' ? await exportFrames(true)
      : figma.command === 'buildNew' ? await buildNew() : await build();
    figma.closePlugin(msg);
  } catch (e) {
    made.forEach(f => { try { f.remove(); } catch (_) {} });
    figma.closePlugin('Failed: ' + (e && e.message ? e.message : e));
  }
})();
