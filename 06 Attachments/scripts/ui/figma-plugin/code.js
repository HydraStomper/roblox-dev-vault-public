// Aura UI Builder: local dev plugin. "Build screens" draws the remaining frames in the
// reference style (same helpers as the HUD/Shop build); "View next frame" zooms to each frame in turn.
const ORDER = ['HUD', 'Shop', 'Shop_FullList', 'Rebirth', 'Ascend', 'RewardsMenu', 'PlaytimeRewards', 'DailyRewards', 'GroupRewards', 'Prestige', 'Popups', 'Icons'];
const FI = { family: 'Inter', style: 'Black' }, FM = { family: 'Montserrat', style: 'ExtraBold' };

async function build() {
  await Promise.all([figma.loadFontAsync(FI), figma.loadFontAsync(FM)]);
  const NEW = ['Rebirth', 'Ascend', 'RewardsMenu', 'PlaytimeRewards', 'DailyRewards', 'GroupRewards', 'Prestige', 'Popups'];
  for (const n of figma.currentPage.children.slice()) if (NEW.includes(n.name)) n.remove();
  const refs = await Promise.all(['1:46', '1:35', '1:8', '1:11', '1:19', '1:14', '1:37'].map(id => figma.getNodeByIdAsync(id)));
  const [rBtn, rTitle, rBody, rRow, rHold, rKnob, rClose] = refs;
  const STUD = rBtn.fills[1], STUDT = rTitle.fills[1], BODYFX = rBody.effects, HOLDFX = rHold.effects, KNOBFX = rKnob.effects, ROWF = rRow.fills, ROWS = rRow.strokes;
  const BKG = '4bd636f0b8ae3b2c80947fc94b7f37b593d4e52a';
  const H = h => ({ r: parseInt(h.slice(0, 2), 16) / 255, g: parseInt(h.slice(2, 4), 16) / 255, b: parseInt(h.slice(4, 6), 16) / 255 });
  const CA = (h, a) => { const c = H(h); c.a = a; return c; };
  const V = [[0, 1, 0], [-1, 0, 1]], HZ = [[1, 0, 0], [0, 1, 0]];
  const lin = (st, tf) => ({ type: 'GRADIENT_LINEAR', gradientTransform: tf || V, gradientStops: st.map(s => ({ position: s[0], color: CA(s[1], s[2] === undefined ? 1 : s[2]) })) });
  const solid = (h, o) => ({ type: 'SOLID', color: H(h), opacity: o === undefined ? 1 : o });
  const shd = (h, y) => ({ type: 'DROP_SHADOW', color: CA(h, 1), offset: { x: 0, y: y || 2 }, radius: 0, spread: 0, visible: true, blendMode: 'NORMAL' });
  const shade = (h, k) => [0, 2, 4].map(i => Math.round(parseInt(h.slice(i, i + 2), 16) * k).toString(16).padStart(2, '0')).join('');
  const PAL = { Red: ['FF008C', 'FF0004', 'FFA8A8', '200000', 'FFADAD', '590909'], Purple: ['9900FF', '00BBFF', 'C9B8FF', '0A0626', 'D6D4FF', '1E1060'], Green: ['FFFF00', '15FF00', 'F4FFB0', '0B2000', 'E6FFC0', '1E5208'], Blue: ['00EEFF', '0077FF', 'B0F4FF', '001428', 'C4E8FF', '0A3060'], Magenta: ['EA00FF', '6A00FF', 'EDB0FF', '150028', 'E6CCFF', '3C0A64'], Orange: ['FFEA00', 'FF6A00', 'FFF0B0', '281200', 'FFE6BE', '5E2C04'], Grey: ['A3A3A3', '616161', 'D9D9D9', '000000', 'E0E0E0', '2F2F2F'], Rainbow: ['FF008C', '9900FF', 'FFFFFF', '1A0026', 'F0E0FF', '3C0A64'] };
  const fillOf = c => c === 'Rainbow' ? lin([[0, 'FF008C'], [0.25, 'FFEA00'], [0.5, '15FF00'], [0.75, '00BBFF'], [1, '9900FF']], HZ) : lin([[0, PAL[c][0]], [1, PAL[c][1]]]);
  const IC = {};
  figma.currentPage.findAllWithCriteria({ types: ['COMPONENT'] }).forEach(c => { if (c.name.startsWith('Icon/')) IC[c.name.slice(5)] = c; });
  function AL(dir, props) { const f = figma.createFrame(); f.layoutMode = dir; f.primaryAxisSizingMode = 'AUTO'; f.counterAxisSizingMode = 'AUTO'; f.fills = []; f.name = props.name; f.itemSpacing = props.itemSpacing || 0; return f; }
  function cont(par, name, x, y, w, h) { const f = figma.createFrame(); par.appendChild(f); f.name = name; f.x = x; f.y = y; f.resize(w, h); f.fills = []; f.clipsContent = false; return f; }
  function screen(name, x, y, h) { const f = figma.createFrame(); figma.currentPage.appendChild(f); f.name = name; f.x = x; f.y = y; f.resize(1920, h || 1080); f.fills = [{ type: 'IMAGE', imageHash: BKG, scaleMode: 'FILL' }]; f.clipsContent = true; return f; }
  function ic(par, k, x, y, s, name, op) { const i = IC[k].createInstance(); par.appendChild(i); i.name = name || (k + 'Icon'); i.resize(s, s); i.x = x; i.y = y; if (op !== undefined && op !== null) i.opacity = op; return i; }
  function txt(par, o) {
    const t = figma.createText(); par.appendChild(t); t.fontName = o.font === 'M' ? FM : FI; t.characters = o.s; t.fontSize = o.fs; t.name = o.name; let f, st;
    if (o.c) { const p = PAL[o.c]; f = lin([[0, 'FFFFFF'], [1, p[4]]]); st = p[5]; } else { f = solid(o.col || 'FFFFFF'); st = o.st || '000000'; }
    t.fills = [f]; t.strokes = [solid(st)]; t.strokeWeight = o.sw || 3; t.strokeAlign = 'OUTSIDE'; t.strokeJoin = 'ROUND'; t.effects = [shd(st, 2)];
    t.textAlignHorizontal = o.al || 'CENTER'; t.textAlignVertical = 'CENTER';
    if (o.w) { t.resize(o.w, o.h || t.height); t.textAutoResize = o.h ? 'NONE' : 'HEIGHT'; } else t.textAutoResize = 'WIDTH_AND_HEIGHT';
    if (o.x !== undefined) { t.x = o.x; t.y = o.y; } if (o.rot) t.rotation = o.rot; return t;
  }
  function panel(par, o) {
    const p = PAL[o.c]; const f = figma.createFrame(); par.appendChild(f); f.name = o.name; f.resize(o.w, o.h); if (o.x !== undefined) { f.x = o.x; f.y = o.y; } f.clipsContent = false;
    f.fills = [fillOf(o.c), o.c === 'Grey' ? STUDT : STUD]; f.strokes = [solid(p[3])]; f.strokeWeight = 3; f.strokeAlign = 'OUTSIDE'; f.effects = [shd(p[3], 2)];
    const s = figma.createRectangle(); f.appendChild(s); s.name = 'Shine'; s.resize(o.w, o.h); s.fills = []; s.strokes = [lin([[0, p[2]], [1, 'FFFFFF', 0.5]])]; s.strokeWeight = 2; s.strokeAlign = 'INSIDE'; s.constraints = { horizontal: 'STRETCH', vertical: 'STRETCH' }; return f;
  }
  function btn(par, o) {
    const f = panel(par, o); if (o.icon) ic(f, o.icon, o.ix !== undefined ? o.ix : (o.w - o.is) / 2, o.iy !== undefined ? o.iy : (o.h - o.is) / 2, o.is, null, o.iop);
    if (o.s) txt(f, { name: 'Label', s: o.s, fs: o.fs || 36, font: o.font || 'M', c: o.tc || (o.c === 'Rainbow' ? 'Magenta' : o.c), x: o.tx || 6, y: o.ty || 0, w: o.tw || (o.w - 12), h: o.th || o.h }); return f;
  }
  function prow(par, o, items) {
    const r = AL('HORIZONTAL', { name: o.name, itemSpacing: o.gap || 6 }); par.appendChild(r); r.counterAxisAlignItems = 'CENTER';
    items.forEach(it => { if (it.k) ic(r, it.k, 0, 0, it.s, it.name); else txt(r, it); });
    r.x = o.cx !== undefined ? Math.round(o.cx - r.width / 2) : o.x; r.y = o.cy !== undefined ? Math.round(o.cy - r.height / 2) : o.y; return r;
  }
  function badge(par, name, x, y) {
    const b = figma.createFrame(); par.appendChild(b); b.name = name; b.resize(40, 40); b.x = x; b.y = y; b.cornerRadius = 20; b.fills = [fillOf('Red')]; b.strokes = [solid('FFFFFF')]; b.strokeWeight = 3; b.strokeAlign = 'INSIDE'; b.effects = [shd('200000', 2)];
    txt(b, { name: 'Label', s: '!', fs: 28, font: 'M', col: 'FFFFFF', st: '590909', x: 0, y: 0, w: 40, h: 40 }); return b;
  }
  function slot(par, o) { const f = figma.createFrame(); par.appendChild(f); f.name = o.name; f.resize(o.w, o.h); if (o.x !== undefined) { f.x = o.x; f.y = o.y; } f.fills = ROWF; f.strokes = ROWS; f.strokeWeight = 3; f.strokeAlign = 'INSIDE'; f.clipsContent = false; return f; }
  function bar(par, o) {
    const f = figma.createFrame(); par.appendChild(f); f.name = o.name; f.resize(o.w, o.h); f.x = o.x; f.y = o.y; f.fills = [solid('000000', 0.8)]; f.strokes = [solid('1A1A1A')]; f.strokeWeight = 3; f.strokeAlign = 'INSIDE'; f.cornerRadius = 3; f.effects = HOLDFX; f.clipsContent = true;
    const fl = figma.createRectangle(); f.appendChild(fl); fl.name = 'Fill'; fl.resize(Math.max(2, Math.round(o.w * o.pct)), o.h); fl.fills = [lin([[0, 'FFC300'], [1, 'FF9500']])]; fl.strokes = [solid('1A1A1A')]; fl.strokeWeight = 3; fl.strokeAlign = 'INSIDE'; fl.cornerRadius = 3; fl.effects = KNOBFX;
    txt(f, { name: 'BarLabel', s: o.s, fs: o.fs || 36, font: 'M', c: 'Orange', x: 0, y: 0, w: o.w, h: o.h }); return f;
  }
  function tag(par, name, s, x, y, fs, on) { return txt(par, { name, s, fs: fs || 30, font: 'M', col: on ? '5CFF2E' : 'FF2D7A', st: on ? '0B2000' : '200000', x, y, rot: 8 }); }
  function win(par, o) {
    const W = cont(par, o.name, o.x, o.y, o.w, o.h); const B = figma.createFrame(); W.appendChild(B); B.name = 'Body'; B.x = 0; B.y = 98; B.resize(o.w, o.h - 98);
    B.fills = [solid('000000', 0.3)]; B.strokes = [solid('000000')]; B.strokeWeight = 1; B.strokeAlign = 'OUTSIDE'; B.effects = BODYFX; B.clipsContent = true;
    const p = PAL[o.c]; const T = cont(W, 'TitleBar', 0, 0, o.w, 93); T.fills = [solid(o.c === 'Grey' ? '2F2F2F' : shade(p[1], 0.45))]; T.strokes = [solid('000000')]; T.strokeWeight = 5; T.strokeAlign = 'OUTSIDE';
    const F = figma.createRectangle(); T.appendChild(F); F.name = 'TitleFill'; F.resize(o.w, 87); F.fills = [fillOf(o.c), o.c === 'Grey' ? STUDT : STUD]; F.strokes = [lin([[0, p[2]], [1, 'FFFFFF', 0.5]])]; F.strokeWeight = 4; F.strokeAlign = 'INSIDE'; F.constraints = { horizontal: 'STRETCH', vertical: 'MIN' };
    let tx = 24; if (o.icon) { ic(T, o.icon, 12, 4, 80, 'TitleIcon'); tx = 104; }
    txt(T, { name: 'TitleLabel', s: o.title, fs: 48, font: 'I', x: tx, y: 0, w: o.w - tx - 100, h: 87, al: 'LEFT' });
    const C = rClose.clone(); T.appendChild(C); C.name = 'CloseButton'; C.x = o.w - 75; C.y = 14; return { W, B };
  }
  const price = (par, name, cx, cy, amt) => prow(par, { name, cx, cy }, [{ k: 'Robux', s: 38 }, { name: 'PriceLabel', s: amt, fs: 34, font: 'M', col: 'C6FF3D', st: '0B2000' }]);

  // ---------- Rebirth & Prestige (before/after windows) ----------
  function compare(name, fx, fy, o) {
    const scr = screen(name, fx, fy); const { B } = win(scr, { name: name + 'Window', x: 555, y: 208, w: 810, h: 663, c: o.c, title: o.title, icon: o.icon });
    txt(B, { name: 'WarningLabel', s: o.warn, fs: 31, font: 'I', col: 'FF4FA8', st: '200000', x: 10, y: o.wy, w: 790, h: 44 });
    txt(B, { name: 'BeforeLabel', s: 'Before', fs: 40, font: 'I', x: 55, y: o.ly, w: 300, h: 50 }); txt(B, { name: 'AfterLabel', s: 'After', fs: 40, font: 'I', x: 455, y: o.ly, w: 300, h: 50 });
    o.rows.forEach((r, i) => {
      const y = o.ry + i * o.rs;
      btn(B, { name: r[0] + 'BeforeFrame', x: 60, y, w: 290, h: 80, c: r[1], s: r[3], fs: 44, icon: r[2], is: 70, iop: 0.8 });
      ic(B, 'Arrow', 365, y, 80, r[0] + 'ArrowIcon');
      btn(B, { name: r[0] + 'AfterFrame', x: 460, y, w: 290, h: 80, c: r[1], s: r[4], fs: 44, icon: r[2], is: 70, iop: 0.8 });
    });
    return { scr, B };
  }
  const rb = compare('Rebirth', 6140, 0, {
    c: 'Red', title: 'Rebirth', icon: 'Rebirth', warn: '[WARNING]: Rebirth Resets your levels!', wy: 20, ly: 66, ry: 118, rs: 104,
    rows: [['Aura', 'Magenta', 'Aura', 'x1.4 Aura', 'x1.5 Aura'], ['MaxLevel', 'Blue', 'Star', '25 Max Lvl', '30 Max Lvl']]
  });
  bar(rb.B, { name: 'LevelBar', x: 52, y: 330, w: 706, h: 62, pct: 1, s: 'Level 25 / 25', fs: 38 });
  btn(rb.B, { name: 'RebirthButton', x: 58, y: 430, w: 310, h: 96, c: 'Green', s: 'Rebirth', fs: 52, icon: 'Rebirth', is: 86, iop: 0.85 });
  const skr = btn(rb.B, { name: 'SkipRebirthButton', x: 416, y: 430, w: 336, h: 96, c: 'Rainbow', s: 'Skip Rebirth', fs: 44, th: 70, icon: 'Rebirth', is: 86, iop: 0.85 });
  txt(skr, { name: 'SubLabel', s: 'KEEP LEVELS!', fs: 24, font: 'M', col: 'C6FF3D', st: '0B2000', x: 6, y: 62, w: 324, h: 30 });
  const pr = compare('Prestige', 2100, 2400, {
    c: 'Orange', title: 'PRESTIGE', icon: 'Crown', warn: '[WARNING]: Prestige resets ALL progress.', wy: 8, ly: 52, ry: 104, rs: 100,
    rows: [['Aura', 'Magenta', 'Aura', 'x1 Aura', 'x2 Aura'], ['Speed', 'Blue', 'Speed', '24 Speed', '26 Speed'], ['Wins', 'Orange', 'Trophy', 'x1 Wins', 'x2 Wins']]
  });
  btn(pr.B, { name: 'WinsCostButton', x: 58, y: 412, w: 310, h: 92, c: 'Orange', s: '5M Wins', fs: 50, icon: 'Trophy', is: 84, iop: 0.85 });
  btn(pr.B, { name: 'SkipButton', x: 416, y: 412, w: 336, h: 92, c: 'Magenta', s: 'SKIP', fs: 60 });
  price(pr.B, 'SkipPrice', 584, 532, '599');

  // ---------- Ascend ----------
  const asc = screen('Ascend', 8160, 0); const A = win(asc, { name: 'AscendWindow', x: 555, y: 230, w: 810, h: 620, c: 'Magenta', title: 'Ascend', icon: 'Ascend' }).B;
  txt(A, { name: 'BeforeLabel', s: 'Before', fs: 40, font: 'I', x: 59, y: 12, w: 300, h: 50 }); txt(A, { name: 'AfterLabel', s: 'After', fs: 40, font: 'I', x: 451, y: 12, w: 300, h: 50 });
  [['Before', 99, 'Rat Dance', 'x1.2 Dance'], ['After', 491, 'Take the L', 'x1.5 Dance']].forEach(d => {
    const s = slot(A, { name: d[0] + 'DanceFrame', x: d[1], y: 64, w: 220, h: 200 }); ic(s, 'Dance', 30, 12, 160, 'DanceIcon');
    txt(A, { name: d[0] + 'DanceLabel', s: d[2], fs: 42, font: 'I', x: d[1] - 60, y: 266, w: 340, h: 52 });
    txt(A, { name: d[0] + 'BoostLabel', s: d[3], fs: 36, font: 'I', col: '9DFF2E', st: '0B2000', x: d[1] - 60, y: 318, w: 340, h: 46 });
  });
  ic(A, 'Arrow', 355, 114, 100, 'ArrowIcon');
  btn(A, { name: 'WinsCostButton', x: 62, y: 384, w: 300, h: 92, c: 'Orange', s: '25 Wins', fs: 48, icon: 'Trophy', is: 84, iop: 0.85 });
  btn(A, { name: 'SkipButton', x: 418, y: 384, w: 330, h: 92, c: 'Magenta', s: 'SKIP', fs: 60 });
  price(A, 'SkipPrice', 583, 494, '29');

  // ---------- Rewards flyout ----------
  const rm = screen('RewardsMenu', 2100, 1200); const fl = slot(rm, { name: 'RewardsFlyout', x: 300, y: 527, w: 375, h: 132 });
  [['PlaytimeButton', 'Blue', 'Clock', 'Playtime', 10], ['DailyButton', 'Green', 'Calendar', 'Daily', 131], ['FreeButton', 'Orange', 'Gift', 'FREE', 252]].forEach(m =>
    btn(fl, { name: m[0], x: m[4], y: 10, w: 112, h: 112, c: m[1], icon: m[2], is: 76, ix: 18, iy: 2, s: m[3], fs: m[3].length > 6 ? 22 : 27, ty: 72, th: 38 }));
  badge(fl, 'PlaytimeBadge', 96, -12); badge(fl, 'DailyBadge', 217, -12);

  // ---------- reward grids ----------
  function rcard(par, o) {
    const f = panel(par, { name: o.name, x: o.x, y: o.y, w: o.w, h: o.h, c: o.c });
    txt(f, { name: 'TitleLabel', s: o.t, fs: o.tfs || 30, font: 'I', x: 4, y: o.ty || 6, w: o.w - 8, h: 42 });
    ic(f, o.icon, (o.w - (o.is || 110)) / 2, o.iy || 44, o.is || 110, 'RewardIcon');
    if (o.amt) txt(f, { name: 'AmountLabel', s: o.amt, fs: o.afs || 40, font: 'I', col: o.ac || 'FFD21F', st: o.as || '281200', x: 4, y: o.ay || (o.h - 110), w: o.w - 8, h: 50 });
    btn(f, { name: 'StatusButton', x: 10, y: o.h - 52, w: o.w - 20, h: 42, c: o.sc, s: o.st, fs: o.st.length > 6 ? 20 : 24 }); return f;
  }
  const skipAll = (W, w, h) => btn(W, { name: 'SkipAllButton', x: (w - 390) / 2, y: h - 10, w: 390, h: 96, c: 'Green', s: 'SKIP ALL', fs: 54, icon: 'Arrow', is: 90, iop: 0.9 });
  const MIN = ['C6FF3D', '0B2000'];
  const pt = screen('PlaytimeRewards', 4120, 1200); const P = win(pt, { name: 'PlaytimeWindow', x: 538, y: 190, w: 844, h: 620, c: 'Blue', title: 'Playtime Rewards', icon: 'Clock' });
  [['Wins', 'Orange', 'Trophy', '10', 'CLAIM', 'Green'], ['x2 Aura', 'Magenta', 'Aura', '3min', '0:31', 'Red', 1], ['Wins', 'Orange', 'Trophy', '50', '2:31', 'Red'], ['x1.5 Speed', 'Blue', 'Speed', '1min', '5:31', 'Red', 1],
  ['Wins', 'Orange', 'Trophy', '250', '10:31', 'Red'], ['Wins Boost', 'Orange', 'WinsPotion', '1.5min', '20:31', 'Red', 1], ['+1M Aura', 'Magenta', 'Aura', '+1M', '30:31', 'Red', 1], ['All in One', 'Rainbow', 'AllInOne', '2.5min', '45:31', 'Red', 1]].forEach((r, i) =>
    rcard(P.B, { name: 'Reward_' + (i + 1), x: 28 + (i % 4) * 204, y: i < 4 ? 12 : 270, w: 175, h: 233, c: r[1], t: r[0], tfs: r[0].length > 8 ? 24 : 30, icon: r[2], amt: r[3], ac: r[6] ? MIN[0] : undefined, as: r[6] ? MIN[1] : undefined, st: r[4], sc: r[5] }));
  skipAll(P.W, 844, 620);
  const dr = screen('DailyRewards', 6140, 1200); const D = win(dr, { name: 'DailyWindow', x: 538, y: 190, w: 844, h: 620, c: 'Green', title: 'Daily Rewards', icon: 'Calendar' });
  const days = [['x2 Aura', 'Magenta', 'Aura', '5min', 'Claimed!', 'Grey'], ['500 Wins', 'Orange', 'Trophy', '', 'CLAIM', 'Green'], ['Tiki Tiki', 'Green', 'Dance', '', 'LOCKED', 'Grey'], ['50K Aura', 'Blue', 'Aura', '', 'LOCKED', 'Grey'], ['25K Wins', 'Orange', 'Trophy', '', 'LOCKED', 'Grey'], ['+1M Aura', 'Blue', 'Aura', '', 'LOCKED', 'Grey']];
  days.forEach((r, i) => {
    const x = [22, 227, 432][i % 3], y = i < 3 ? 36 : 296;
    rcard(D.B, { name: 'Day' + (i + 1) + 'Card', x, y, w: 172, h: 214, c: r[1], t: r[0], tfs: 28, ty: 20, icon: r[2], is: 96, iy: 58, amt: r[3] || null, ac: MIN[0], as: MIN[1], ay: 118, afs: 32, st: r[4], sc: r[5] });
    txt(D.B, { name: 'Day' + (i + 1) + 'Label', s: 'Day ' + (i + 1), fs: 30, font: 'I', x, y: y - 24, w: 172, h: 40 });
  });
  rcard(D.B, { name: 'Day7Card', x: 623, y: 36, w: 200, h: 474, c: 'Rainbow', t: 'Yuji Edit', tfs: 36, ty: 40, icon: 'Dance', is: 180, iy: 150, st: 'LOCKED', sc: 'Grey' });
  txt(D.B, { name: 'Day7Label', s: 'Day 7', fs: 40, font: 'I', x: 623, y: 10, w: 200, h: 50 });
  skipAll(D.W, 844, 620);

  // ---------- Group rewards ----------
  const gr = screen('GroupRewards', 8160, 1200); const G = win(gr, { name: 'GroupRewardsWindow', x: 560, y: 233, w: 800, h: 613, c: 'Orange', title: 'Group Rewards', icon: 'Gift' }).B;
  txt(G, { name: 'Step1Label', s: '1. Join The Group!', fs: 54, font: 'I', col: 'C6FF3D', st: '0B2000', x: 20, y: 30, w: 760, h: 70 });
  txt(G, { name: 'Step2Label', s: '2. Like The Game!', fs: 54, font: 'I', col: 'FFB020', st: '281200', x: 20, y: 108, w: 760, h: 70 });
  btn(G, { name: 'RewardFrame', x: 152, y: 196, w: 495, h: 150, c: 'Magenta', s: '+1K Aura', fs: 84, icon: 'Aura', is: 140, iop: 0.85 });
  btn(G, { name: 'ClaimButton', x: 205, y: 378, w: 390, h: 106, c: 'Green', s: 'Claimed!', fs: 56 });

  // ---------- Popups ----------
  const pp = screen('Popups', 4120, 2400);
  txt(pp, { name: 'AutoClickerOnNotice', s: 'Auto Clicker ON!', fs: 60, font: 'M', col: '5CFF2E', st: '0B2000', x: 560, y: 150, w: 800, h: 84 });
  txt(pp, { name: 'AutoClickerOffNotice', s: 'Auto Clicker OFF!', fs: 60, font: 'M', col: 'FF2D7A', st: '200000', x: 560, y: 260, w: 800, h: 84 });
  prow(pp, { name: 'AuraGainPopup', cx: 960, cy: 430 }, [{ k: 'Aura', s: 80 }, { name: 'AmountLabel', s: '+11.2', fs: 64, font: 'I' }]);
  const ac = cont(pp, 'AutoClickFrame', 1330, 890, 240, 190);
  tag(ac, 'FreeAutoClickerState', 'ON', 8, 8, 24, true);
  btn(ac, { name: 'FreeAutoClickerButton', x: 26, y: 37, w: 190, h: 56, c: 'Blue', s: 'Free Auto Clicker', fs: 19, icon: 'Cursor', is: 46, ix: 140, iy: 5, tw: 136, tx: 4 });
  tag(ac, 'OPAutoClickerState', 'OFF', 8, 86, 24);
  btn(ac, { name: 'OPAutoClickerButton', x: 26, y: 115, w: 190, h: 56, c: 'Magenta', s: 'OP Auto Clicker', fs: 19, icon: 'Cursor', is: 46, ix: 140, iy: 5, tw: 136, tx: 4 });

  const made = [rb.scr, pr.scr, asc, rm, pt, dr, gr, pp];
  figma.viewport.scrollAndZoomIntoView(made);
  return 'Built ' + made.length + ' frames: ' + made.map(n => n.name).join(', ');
}

async function viewNext() {
  let i = (await figma.clientStorage.getAsync('viewIndex')) || 0;
  const name = ORDER[i % ORDER.length];
  await figma.clientStorage.setAsync('viewIndex', i + 1);
  const n = figma.currentPage.findChild(x => x.name === name);
  if (!n) return 'Not found: ' + name;
  figma.currentPage.selection = [];
  figma.viewport.scrollAndZoomIntoView([n]);
  return (i % ORDER.length + 1) + '/' + ORDER.length + ' ' + name;
}

// Review fixes: square button labels shrink to one line, crate slots clear the Buy tags, Daily amounts clear the status button.
async function fix() {
  await Promise.all([figma.loadFontAsync(FI), figma.loadFontAsync(FM)]);
  const page = figma.currentPage, out = [];
  const square = ['ShopButton', 'RebirthButton', 'AscendButton', 'RewardsButton', 'PrestigeButton', 'PlaytimeButton', 'DailyButton', 'FreeButton'];
  for (const fr of page.children.filter(n => n.name === 'HUD' || n.name === 'RewardsMenu')) {
    for (const b of fr.findAll(n => n.type === 'FRAME' && square.includes(n.name))) {
      const t = b.findChild(n => n.type === 'TEXT' && n.name === 'Label'); if (!t) continue;
      t.textAutoResize = 'WIDTH_AND_HEIGHT'; let fs = t.fontSize;
      while (t.width > 94 && fs > 12) { fs--; t.fontSize = fs; }
      t.textAutoResize = 'NONE'; t.resize(100, 38); t.x = 6; t.y = 72; out.push(b.name + ' ' + fs);
    }
  }
  let slots = 0;
  for (const fr of page.children.filter(n => n.name === 'Shop' || n.name === 'Shop_FullList')) {
    for (const s of fr.findAll(n => n.type === 'FRAME' && /^Item_\d$/.test(n.name))) { s.resize(124, 118); const c = s.findChild(n => n.name === 'ChanceLabel'); if (c) c.y = 86; slots++; }
  }
  const d = page.findChild(n => n.name === 'DailyRewards'); let amts = 0;
  if (d) for (const a of d.findAll(n => n.type === 'TEXT' && n.name === 'AmountLabel')) { a.resize(a.width, 44); a.y = 110; amts++; }
  return 'Fixed labels: ' + out.join(', ') + ' | slots ' + slots + ' | daily ' + amts;
}

// Bridge to the local server (server.js): POST saves a file next to the exports.
const BRIDGE = 'http://localhost:8765/';
async function post(name, body) { await fetch(BRIDGE + name, { method: 'POST', body }); }
function dump(n, d) {
  const o = { n: n.name, t: n.type, x: Math.round(n.x), y: Math.round(n.y), w: Math.round(n.width), h: Math.round(n.height) };
  if (n.visible === false) o.hidden = true;
  if ('opacity' in n && n.opacity !== 1) o.op = Math.round(n.opacity * 100) / 100;
  if ('clipsContent' in n && n.clipsContent) o.clip = true;
  if ('layoutMode' in n && n.layoutMode !== 'NONE') o.al = n.layoutMode + ' gap' + n.itemSpacing + ' pad' + [n.paddingTop, n.paddingRight, n.paddingBottom, n.paddingLeft].join(',');
  if ('strokes' in n && n.strokes.length) o.st = [n.strokeWeight === figma.mixed ? 'mixed' : n.strokeWeight, n.strokeAlign, n.strokes.map(p => p.type + (p.visible === false ? '(off)' : '')).join('+')].join(' ');
  if ('effects' in n && n.effects.length) o.fx = n.effects.map(e => e.type + (e.visible ? '' : '(off)')).join('+');
  if ('fills' in n && Array.isArray(n.fills) && n.fills.length) o.fi = n.fills.map(p => p.type + (p.visible === false ? '(off)' : '')).join('+');
  if (n.type === 'TEXT') o.s = n.characters.slice(0, 40);
  if ('children' in n && n.type !== 'INSTANCE' && d < 12) o.k = n.children.map(c => dump(c, d + 1));
  return o;
}
async function inspect() {
  const page = figma.currentPage, sent = [];
  await post('top.json', JSON.stringify(page.children.map(n => ({ n: n.name, t: n.type, id: n.id, x: n.x, y: n.y, w: n.width, h: n.height }))));
  for (const name of ['HUD', 'Shop', 'Shop_FullList']) {
    const f = page.findChild(n => n.name === name); if (!f) continue;
    await post(name + '.json', JSON.stringify(dump(f, 0)));
    await post(name + '.png', await f.exportAsync({ format: 'PNG', constraint: { type: 'SCALE', value: 1 } }));
    sent.push(name);
  }
  return 'Exported ' + sent.join(', ');
}

// Stroke fixes (auto-layout rows no longer clip their children's outside strokes, row cards share one height)
// plus the owner's burst/sunray images as Effect components inside the HUD boost buttons and the Shop button.
async function effects() {
  const page = figma.currentPage, log = [];
  let unclipped = 0; const resized = [];
  for (const scr of page.children) {
    if (scr.type !== 'FRAME' || ['BKG', 'reference style', 'Icons', 'Effects'].includes(scr.name)) continue;
    for (const f of scr.findAll(n => n.type === 'FRAME' && n.layoutMode !== 'NONE' && n.clipsContent)) { f.clipsContent = false; unclipped++; }
    for (const row of scr.findAll(n => n.type === 'FRAME' && (n.name === 'TreadmillRow' || n.name === 'AuraPackRow'))) {
      const hMax = Math.max(...row.children.map(c => c.height));
      for (const c of row.children) if (c.height !== hMax) { resized.push(scr.name + '/' + c.name + ' ' + Math.round(c.height) + '->' + hMax); c.resize(c.width, hMax); }
    }
  }
  const hud = page.findChild(n => n.name === 'HUD');
  for (const n of page.children.slice()) if (n.name === 'Effects') n.remove();
  for (const n of hud.findAll(n => n.name === 'FxFrame')) n.remove();
  const lib = figma.createFrame(); page.appendChild(lib); lib.name = 'Effects';
  lib.layoutMode = 'HORIZONTAL'; lib.primaryAxisSizingMode = 'AUTO'; lib.counterAxisSizingMode = 'AUTO'; lib.counterAxisAlignItems = 'CENTER';
  lib.itemSpacing = 40; lib.paddingTop = 40; lib.paddingBottom = 40; lib.paddingLeft = 40; lib.paddingRight = 40;
  lib.fills = [{ type: 'SOLID', color: { r: 0.16, g: 0.24, b: 0.43 } }]; lib.x = 3960; lib.y = -1000;
  const FX = {};
  for (const [k, w, h] of [['Burst1', 256, 256], ['Burst2', 256, 256], ['Burst3', 256, 256], ['SunRays', 275, 155]]) {
    const res = await fetch(BRIDGE + k + '.png');
    const img = figma.createImage(new Uint8Array(await res.arrayBuffer()));
    const c = figma.createComponent(); lib.appendChild(c); c.name = 'Effect/' + k; c.resize(w, h);
    c.fills = [{ type: 'IMAGE', imageHash: img.hash, scaleMode: 'FIT' }]; FX[k] = c;
  }
  // FxFrame sits under everything else in the button and clips, so the effects never spill onto neighbours.
  const place = (btn, burst, size, op, rayW, rayOp) => {
    const icon = btn.findChild(n => n.type === 'INSTANCE' && /Icon$/.test(n.name));
    const cx = icon ? icon.x + icon.width / 2 : btn.width / 2, cy = icon ? icon.y + icon.height / 2 : btn.height / 2;
    const fx = figma.createFrame(); btn.insertChild(0, fx); fx.name = 'FxFrame'; fx.resize(btn.width, btn.height); fx.x = 0; fx.y = 0;
    fx.fills = []; fx.clipsContent = true; fx.constraints = { horizontal: 'STRETCH', vertical: 'STRETCH' };
    const b = FX[burst].createInstance(); fx.appendChild(b); b.name = 'BurstImage'; b.resize(size, size); b.x = Math.round(cx - size / 2); b.y = Math.round(cy - size / 2); b.opacity = op;
    const r = FX.SunRays.createInstance(); fx.appendChild(r); r.name = 'SunRaysImage'; r.resize(rayW, Math.round(rayW * 309 / 550)); r.x = 0; r.y = 0; r.opacity = rayOp;
    log.push(btn.name + ' ' + burst);
  };
  const boosts = hud.findChild(n => n.name === 'BoostsFrame'), menu = hud.findChild(n => n.name === 'MenuFrame');
  for (const nm of ['X2WinsButton', 'X15AuraButton', 'SpeedButton']) { const b = boosts.findChild(n => n.name === nm); if (b) place(b, 'Burst3', 240, 0.6, b.width, 0.45); }
  const shop = menu.findChild(n => n.name === 'ShopButton'); if (shop) place(shop, 'Burst1', 190, 0.6, 160, 0.5);
  for (const [name, node] of [['HUD_after.png', hud], ['Shop_FullList_after.png', page.findChild(n => n.name === 'Shop_FullList')], ['Effects_lib.png', lib]]) {
    if (node) await post(name, await node.exportAsync({ format: 'PNG', constraint: { type: 'SCALE', value: 1 } }));
  }
  await post('effects_log.json', JSON.stringify({ unclipped, resized, placed: log }));
  return 'Unclipped ' + unclipped + ' rows, resized ' + resized.length + ' cards, effects on ' + log.length + ' buttons';
}

// Owner asked for the bursts behind the buttons so they stick out: each burst leaves the button's
// clipped FxFrame and becomes the bottom layer of the button's container, centred on the button.
// The sunrays stay inside the buttons.
async function burstsBehind() {
  const page = figma.currentPage, hud = page.findChild(n => n.name === 'HUD');
  const FX = {};
  page.findAllWithCriteria({ types: ['COMPONENT'] }).forEach(c => { if (c.name.startsWith('Effect/')) FX[c.name.slice(7)] = c; });
  for (const n of hud.findAll(n => /BurstImage$/.test(n.name))) n.remove();
  const boosts = hud.findChild(n => n.name === 'BoostsFrame'), menu = hud.findChild(n => n.name === 'MenuFrame'), log = [];
  const behind = (par, btn, burst, size, op) => {
    const b = FX[burst].createInstance(); par.insertChild(0, b);
    b.name = btn.name.replace('Button', '') + 'BurstImage'; b.resize(size, size);
    b.x = Math.round(btn.x + btn.width / 2 - size / 2); b.y = Math.round(btn.y + btn.height / 2 - size / 2); b.opacity = op;
    log.push(b.name);
  };
  for (const nm of ['SpeedButton', 'X15AuraButton', 'X2WinsButton']) { const btn = boosts.findChild(n => n.name === nm); if (btn) behind(boosts, btn, 'Burst3', 300, 0.75); }
  const shop = menu.findChild(n => n.name === 'ShopButton'); if (shop) behind(menu, shop, 'Burst1', 220, 0.8);
  await post('HUD_bursts.png', await hud.exportAsync({ format: 'PNG', constraint: { type: 'SCALE', value: 1 } }));
  return 'Bursts behind: ' + log.join(', ');
}

// ---------- Studio import spec ----------
// Every 1920x1080 screen frame becomes a JSON spec: boxes relative to the parent (unrotated, plus rotation),
// fills/strokes/effects with gradients already converted to Roblox UIGradient terms, text with its line count,
// and image hashes. Image bytes and a PNG render of each frame are posted to the bridge too.
const r2 = v => Math.round(v * 100) / 100;
const hex = c => [c.r, c.g, c.b].map(x => Math.round(x * 255).toString(16).padStart(2, '0')).join('');
function gradSpec(p) {
  const [[a, b, c], [d, e, f]] = p.gradientTransform;
  const rot = Math.round(Math.atan2(b, a) * 180 / Math.PI);
  const gs = [c, a + c, b + c, a + b + c];
  const g0 = Math.min(...gs), g1 = Math.max(...gs), span = (g1 - g0) || 1;
  let stops = p.gradientStops.map(s => ({ t: (s.position - g0) / span, c: s.color }));
  const at = t => { // colour at roblox time t, interpolated between figma stops
    if (t <= stops[0].t) return stops[0].c; if (t >= stops[stops.length - 1].t) return stops[stops.length - 1].c;
    for (let i = 0; i < stops.length - 1; i++) { const A = stops[i], B = stops[i + 1]; if (t >= A.t && t <= B.t) { const k = (t - A.t) / ((B.t - A.t) || 1); return { r: A.c.r + (B.c.r - A.c.r) * k, g: A.c.g + (B.c.g - A.c.g) * k, b: A.c.b + (B.c.b - A.c.b) * k, a: A.c.a + (B.c.a - A.c.a) * k }; } }
    return stops[0].c;
  };
  const inner = stops.filter(s => s.t > 0.001 && s.t < 0.999);
  const out = [{ t: 0, c: at(0) }, ...inner, { t: 1, c: at(1) }];
  return { rot, stops: out.map(s => [r2(s.t * 1000) / 1000, hex(s.c), r2(s.c.a)]) };
}
function paintSpec(p) {
  if (p.visible === false) return null;
  const o = { t: p.type, o: r2(p.opacity === undefined ? 1 : p.opacity) };
  if (p.type === 'SOLID') o.c = hex(p.color);
  else if (p.type.startsWith('GRADIENT')) Object.assign(o, gradSpec(p));
  else if (p.type === 'IMAGE') { o.hash = p.imageHash; o.mode = p.scaleMode; o.sf = p.scalingFactor || 1; }
  else return null;
  return o;
}
async function nodeSpec(n, px, py, ctx) {
  const T = n.absoluteTransform, w = n.width, h = n.height;
  const cx = T[0][0] * w / 2 + T[0][1] * h / 2 + T[0][2] - px, cy = T[1][0] * w / 2 + T[1][1] * h / 2 + T[1][2] - py;
  const o = { n: n.name, t: n.type, x: r2(cx - w / 2), y: r2(cy - h / 2), w: r2(w), h: r2(h) };
  const rot = Math.atan2(-T[1][0], T[0][0]) * 180 / Math.PI; if (Math.abs(rot) > 0.05) o.rot = r2(rot);
  if (n.visible === false) o.hid = 1;
  if ('opacity' in n && n.opacity !== 1) o.op = r2(n.opacity);
  if ('clipsContent' in n && n.clipsContent) o.clip = 1;
  if ('fills' in n && Array.isArray(n.fills)) { const f = n.fills.map(paintSpec).filter(Boolean); if (f.length) o.fills = f; f.forEach(p => { if (p.hash) ctx.hashes.add(p.hash); }); }
  if ('strokes' in n && n.strokes.length) {
    const s = n.strokes.map(paintSpec).filter(Boolean);
    if (s.length && n.strokeWeight !== figma.mixed && n.strokeWeight > 0) { o.strokes = s; o.sw = n.strokeWeight; o.sa = n.strokeAlign; if (n.strokeJoin === 'ROUND') o.sj = 'R'; }
    else if (s.length && n.strokeWeight === figma.mixed) { o.strokes = s; o.sw = n.strokeTopWeight; o.sa = n.strokeAlign; }
  }
  if ('cornerRadius' in n) { if (n.cornerRadius === figma.mixed) o.cr = n.topLeftRadius; else if (n.cornerRadius) o.cr = n.cornerRadius; }
  if ('effects' in n && n.effects.length) {
    const fx = n.effects.filter(e => e.visible && (e.type === 'DROP_SHADOW' || e.type === 'INNER_SHADOW'))
      .map(e => ({ t: e.type === 'DROP_SHADOW' ? 'D' : 'I', c: hex(e.color), a: r2(e.color.a), x: e.offset.x, y: e.offset.y, r: e.radius, s: e.spread || 0 }));
    if (fx.length) o.fx = fx;
  }
  if (n.type === 'INSTANCE') { const mc = await n.getMainComponentAsync(); if (mc) o.comp = mc.name; }
  if (n.type === 'TEXT') {
    const fn = n.fontName === figma.mixed ? n.getRangeFontName(0, 1) : n.fontName;
    o.s = n.characters; o.ff = fn.family; o.fw = fn.style; o.fs = n.fontSize === figma.mixed ? n.getRangeFontSize(0, 1) : n.fontSize;
    o.ah = n.textAlignHorizontal; o.av = n.textAlignVertical; o.ar = n.textAutoResize;
    if (n.textCase && n.textCase !== 'ORIGINAL' && n.textCase !== figma.mixed) o.tc = n.textCase;
    if (n.lineHeight !== figma.mixed && n.lineHeight.unit === 'PIXELS') o.lh = n.lineHeight.value;
    if (n.lineHeight !== figma.mixed && n.lineHeight.unit === 'PERCENT') o.lhp = n.lineHeight.value;
    // line count: same width, height-autosize, compared with a one-line clone
    await figma.loadFontAsync(fn);
    const c1 = n.clone(); figma.currentPage.appendChild(c1); c1.textAutoResize = 'WIDTH_AND_HEIGHT'; const h1 = c1.height, w1 = c1.width;
    let lines = 1;
    if (n.textAutoResize !== 'WIDTH_AND_HEIGHT') { c1.textAutoResize = 'NONE'; c1.resize(n.width, h1); c1.textAutoResize = 'HEIGHT'; lines = Math.max(1, Math.round(c1.height / h1)); }
    o.oneW = r2(w1); o.lines = lines; o.lineH = r2(h1);
    c1.remove();
  }
  if ('children' in n && n.type !== 'INSTANCE' && n.children.length) {
    const ax = T[0][2], ay = T[1][2]; o.k = [];
    for (const c of n.children) o.k.push(await nodeSpec(c, ax, ay, ctx));
  }
  return o;
}
async function exportSpec() {
  const page = figma.currentPage, skip = ['BKG'];
  const screens = page.children.filter(n => n.type === 'FRAME' && Math.round(n.width) === 1920 && Math.round(n.height) === 1080 && !skip.includes(n.name));
  const ctx = { hashes: new Set() }, names = [];
  for (const f of screens) {
    const T = f.absoluteTransform;
    const s = await nodeSpec(f, T[0][2], T[1][2], ctx);
    delete s.fills; // the frame fill is the Figma preview backdrop, not UI
    await post('spec_' + f.name + '.json', JSON.stringify(s));
    await post('render_' + f.name + '.png', await f.exportAsync({ format: 'PNG', constraint: { type: 'SCALE', value: 1 } }));
    names.push(f.name);
  }
  const sizes = {};
  for (const h of ctx.hashes) {
    const img = figma.getImageByHash(h); if (!img) continue;
    const bytes = await img.getBytesAsync(); const sz = await img.getSizeAsync(); sizes[h] = [sz.width, sz.height];
    const isJpg = bytes[0] === 0xFF && bytes[1] === 0xD8;
    await post('img_' + h + (isJpg ? '.jpg' : '.png'), bytes);
    sizes[h].push(isJpg ? 'jpg' : 'png');
  }
  await post('spec_index.json', JSON.stringify({ screens: names, images: sizes }));
  return 'Spec exported: ' + names.join(', ') + ' | images ' + Object.keys(sizes).length;
}

// "build" is no longer on the menu: it recreates frames and would wipe the owner's hand edits.
const COMMANDS = { view: viewNext, fix, inspect, effects, bursts: burstsBehind, spec: exportSpec };
(COMMANDS[figma.command] || (async () => 'Unknown command: ' + figma.command))()
  .then(msg => figma.closePlugin(msg))
  .catch(e => figma.closePlugin('ERROR: ' + (e && e.message ? e.message : String(e))));
