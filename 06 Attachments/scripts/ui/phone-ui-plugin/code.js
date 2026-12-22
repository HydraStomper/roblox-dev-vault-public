// Phone UI Simplifier: local dev plugin for the "Repair the Phone" draft.
// One menu command ("Run step") runs whatever step is current in this file; results go to the
// localhost bridge (bridge-server.js in this folder, port 8790).
const BRIDGE = 'http://localhost:8790/';
async function post(name, body) { await fetch(BRIDGE + name, { method: 'POST', body }); }

async function inspect() {
  const pages = figma.root.children.map(p => ({ id: p.id, name: p.name }));
  const page = figma.currentPage;
  const top = [];
  const frames = [];
  for (const n of page.children) {
    const o = { id: n.id, n: n.name, t: n.type, x: Math.round(n.x), y: Math.round(n.y), w: Math.round(n.width), h: Math.round(n.height) };
    if ('children' in n && (n.type === 'SECTION' || n.type === 'FRAME')) {
      o.k = n.children.map(c => ({ id: c.id, n: c.name, t: c.type, x: Math.round(c.x), y: Math.round(c.y), w: Math.round(c.width), h: Math.round(c.height) }));
      if (n.type === 'SECTION') frames.push(...n.children.filter(c => c.type === 'FRAME' || c.type === 'COMPONENT' || c.type === 'COMPONENT_SET'));
      else frames.push(n);
    }
    top.push(o);
  }
  await post('top.json', JSON.stringify({ fileKey: figma.fileKey, pages, page: page.name, top }, null, 1));
  let i = 0;
  for (const f of frames) {
    i++;
    const scale = Math.min(1, 1600 / Math.max(f.width, f.height));
    await post('f' + String(i).padStart(2, '0') + '_' + f.id.replace(':', '-') + '.png', await f.exportAsync({ format: 'PNG', constraint: { type: 'SCALE', value: scale } }));
  }
  return 'Inspected ' + top.length + ' top nodes, exported ' + frames.length + ' frames';
}

// Layer tree of every screen frame, one JSON per frame (ids are needed to target edits on the copies).
function tree(n, d) {
  const o = { id: n.id, n: n.name, t: n.type, x: Math.round(n.x), y: Math.round(n.y), w: Math.round(n.width), h: Math.round(n.height) };
  if (n.visible === false) o.hid = 1;
  if (n.type === 'TEXT') { o.s = n.characters; o.fs = n.fontSize === figma.mixed ? 'mixed' : n.fontSize; o.f = n.fontName === figma.mixed ? 'mixed' : n.fontName.style; o.ar = n.textAutoResize; o.ah = n.textAlignHorizontal; }
  if ('layoutMode' in n && n.layoutMode !== 'NONE') o.al = n.layoutMode[0] + n.itemSpacing;
  if ('children' in n && n.type !== 'INSTANCE' && d < 14) o.k = n.children.map(c => tree(c, d + 1));
  return o;
}
async function dumpTrees() {
  const page = figma.currentPage, names = [];
  for (const s of page.children.filter(n => n.type === 'SECTION')) {
    for (const f of s.children.filter(c => c.type === 'FRAME')) {
      await post('tree_' + f.id.replace(':', '-') + '.json', JSON.stringify(tree(f, 0)));
      names.push(f.name);
    }
  }
  return 'Dumped ' + names.length + ' trees';
}

// ---------- Simplify: copies every section to the "Simple for kids" page and edits only the copies ----------
const SIMPLE_PAGE = 'Simple for kids';
let MAP = new Map(), LOG = [];
const M = id => { const n = MAP.get(id); if (!n || n.removed) LOG.push('missing ' + id); return n && !n.removed ? n : null; };
function mapPair(o, c) { MAP.set(o.id, c); if ('children' in o && o.type !== 'INSTANCE') o.children.forEach((k, i) => mapPair(k, c.children[i])); }
function del(...ids) { for (const id of ids) { const n = M(id); if (n) n.remove(); } }
function txt(id, s, fs) { const n = M(id); if (!n) return; n.characters = s; if (fs) n.fontSize = fs; }
function pos(id, x, y) { const n = M(id); if (!n) return; if (x !== null) n.x = x; if (y !== null) n.y = y; }
function size(id, w, h) { const n = M(id); if (n) n.resizeWithoutConstraints(w, h); }
function tw(id, w) { const n = M(id); if (!n) return; const ar = n.textAutoResize; n.resize(w, n.height); if (ar === 'HEIGHT') n.textAutoResize = 'HEIGHT'; }
function fsz(id, fs) { const n = M(id); if (n) n.fontSize = fs; }
// Icon + label button: centre the pair inside the button.
function center(btnId, iconId, labelId, gap) { const b = M(btnId), i = M(iconId), l = M(labelId); if (!b || !i || !l) return; const g = gap === undefined ? 10 : gap; const sx = (b.width - (i.width + g + l.width)) / 2; i.x = Math.round(sx); l.x = Math.round(sx + i.width + g); }
// Glow-edged panel: resize the outer frame, its four glow strips, the Body and the Header.
function panel(id, w, h) {
  const p = M(id); if (!p) return; p.resizeWithoutConstraints(w, h);
  for (const c of p.children) {
    if (c.name === 'Edge Glow') for (const g of c.children) {
      if (g.name === 'Glow Top') { g.resizeWithoutConstraints(w, g.height); g.x = 0; g.y = 0; }
      if (g.name === 'Glow Bottom') { g.resizeWithoutConstraints(w, g.height); g.x = 0; g.y = h - g.height; }
      if (g.name === 'Glow Left') { g.resizeWithoutConstraints(g.width, h); g.x = 0; g.y = 0; }
      if (g.name === 'Glow Right') { g.resizeWithoutConstraints(g.width, h); g.x = w - g.width; g.y = 0; }
    }
    if (c.name === 'Body') {
      c.resizeWithoutConstraints(w - 10, h - 10);
      const hd = c.children.find(k => k.name === 'Header');
      if (hd) { hd.resizeWithoutConstraints(w - 10, hd.height); for (const k of hd.children) { if (k.name === 'Close Button') k.x = w - 10 - k.width; if (k.type === 'TEXT' && k.name === 'Title' && k.textAlignHorizontal === 'CENTER') { k.resize(w - 10, k.height); k.textAutoResize = 'HEIGHT'; } } }
    }
  }
}
function label(cloneOfId, parent, s, cx, y, fs) { const src = M(cloneOfId); if (!src) return; const t = src.clone(); parent.appendChild(t); t.characters = s; if (fs) t.fontSize = fs; t.textAutoResize = 'WIDTH_AND_HEIGHT'; t.x = Math.round(cx - t.width / 2); t.y = y; t.name = s + ' Label'; return t; }
// PC taskbar: only cash and Leave PC stay.
function simpleTaskbar(frame) {
  const tb = frame.findOne(n => n.type === 'FRAME' && n.name.startsWith('Taskbar')); if (!tb) return;
  for (const k of tb.children.slice()) if (k.name === 'Start' || k.name.startsWith('Pinned/') || k.name === 'Clock' || k.name === 'Notifications') k.remove();
  const cash = tb.findChild(k => k.type === 'TEXT' && k.name === 'Cash');
  if (cash) { cash.fontSize = 26; cash.textAlignHorizontal = 'LEFT'; cash.textAutoResize = 'WIDTH_AND_HEIGHT'; cash.x = 24; cash.y = Math.round((tb.height - cash.height) / 2); }
}

function edits() {
  // 04 Shop HUD
  del('39:28', '39:30', '39:33', '39:51', '39:52', '39:55', '39:56', '39:110', '39:119', '39:90', '39:98', '39:78', '39:80');
  txt('39:15', '12,480');
  txt('39:27', 'Level 4', 22); pos('39:27', null, 16);
  panel('39:38', 460, 74); pos('39:38', 730, null);
  txt('39:49', 'Fix 3 screens', 26); pos('39:49', null, 16); fsz('39:50', 26); tw('39:50', 430); pos('39:50', null, 16);
  panel('39:69', 420, 160); pos('39:69', null, 76); txt('39:77', 'Fixing now'); txt('39:87', 'Pixel 7 · battery', 21); pos('39:87', null, 11); txt('39:88', 'For Noah', 16); pos('39:88', null, 38);
  pos('39:109', null, 18);
  const hud = M('39:2');
  [['39:111', 24, 'Shop'], ['39:115', 124, 'Gifts'], ['39:123', 224, 'Settings']].forEach(([id, x, s]) => {
    const b = M(id); if (!b) return; b.rescale(1.25); b.x = x; b.y = 920; label('39:109', hud, s, x + b.width / 2, 1008, 20);
  });
  // 05 Counter – Intake & Handback
  del('39:146', '39:147', '39:149', '39:160', '39:162', '39:166', '39:169', '39:174');
  txt('39:145', 'Maya', 32); pos('39:145', null, 28);
  txt('39:151', '"My phone won\'t turn on!"', 26); pos('39:151', null, 16);
  txt('39:159', "WON'T TURN ON");
  size('39:163', 780, 80); txt('39:164', 'You get', 30); pos('39:164', null, 22); txt('39:165', '$140', 40); pos('39:165', null, 15);
  size('39:172', 370, 80); pos('39:172', 20, 560); txt('39:173', 'No thanks'); tw('39:173', 370);
  size('39:176', 370, 80); pos('39:176', 430, 560); txt('39:177', 'Fix it!'); center('39:176', '39:178', '39:177');
  panel('39:131', 830, 680);
  del('39:204', '39:207', '39:210');
  txt('39:203', '"It works again! Thank you!"', 26); pos('39:203', null, 32);
  pos('39:213', null, 330); txt('39:215', '$160'); pos('39:216', null, 440);
  panel('39:182', 830, 560);
  // 06 Repair Minigame HUD
  panel('40:12', 560, 74); pos('40:12', 680, null);
  txt('40:19', 'Unscrew 4 screws', 30); pos('40:19', null, 13); pos('40:20', 442, null);
  del('40:26', '40:30', '40:34', '40:38', '40:42', '40:46');
  ['40:23', '40:28', '40:32', '40:36', '40:40', '40:44'].forEach((id, i) => pos(id, i * 76, 0));
  ['40:27', '40:31', '40:35', '40:39', '40:43'].forEach((id, i) => { size(id, 32, 3); pos(id, i * 76 + 40, 17); });
  size('40:22', 416, 52); pos('40:22', 752, null);
  fsz('40:54', 16); del('40:59');
  del('40:75', '40:76'); panel('40:60', 270, 290);
  txt('40:85', 'Pick a screen'); del('40:88', '40:92', '40:96', '40:94');
  txt('40:87', 'Best screen', 20); pos('40:87', null, 21); txt('40:91', 'Cheap screen', 20); pos('40:91', null, 21);
  panel('40:77', 370, 234);
  del('40:126'); panel('40:98', 450, 106); pos('40:98', 735, null);
  ['40:108', '40:113', '40:117', '40:121', '40:125'].forEach(id => fsz(id, 14));
  // 07 Repair Results
  txt('38:16', 'Phone Fixed!');
  del('38:25', '38:51', '38:21', '38:22', '38:52', '38:55', '38:58', '38:61', '38:73', '38:75', '38:76');
  pos('38:23', null, 380);
  pos('38:64', 470, 110); size('38:64', 740, 110); txt('38:65', 'You earned', 36); pos('38:65', null, 33); txt('38:66', '$111', 64); tw('38:66', 710); pos('38:66', null, 16);
  pos('38:68', 470, 250); size('38:68', 740, 200); txt('38:69', 'Level 4', 22); size('38:71', 704, 18); size('38:72', 486, 18); txt('38:74', 'Next: fix wet phones', 18); pos('38:74', null, 156);
  pos('38:78', 470, 490); size('38:78', 740, 70); tw('38:79', 740); pos('38:79', null, 15);
  size('38:17', 440, 525);
  panel('38:8', 1250, 610); pos('38:8', null, 235);
  // 08 RoOS Desktop
  simpleTaskbar(M('40:147'));
  del('40:183', '40:201', '40:209', '40:214', '40:226');
  txt('40:182', 'Parts'); txt('40:200', 'Phones');
  ['40:176', '40:188', '40:195', '40:219'].forEach((id, i) => { const a = M(id); if (!a) return; a.rescale(1.6); a.x = 406 + i * 252; a.y = 590; });
  // 09 RoParts – Ordering & Stock
  simpleTaskbar(M('41:2'));
  txt('41:41', 'Buy Parts');
  const t4 = M('41:44') ? M('41:44').clone() : null; if (t4) { M('41:44').parent.appendChild(t4); t4.name = 'Tab/More'; }
  [['41:42', '41:43', 'Screens'], ['41:44', '41:45', 'Batteries'], ['41:46', '41:47', 'Cameras']].forEach(([f, l, s], i) => { size(f, 150, 42); pos(f, 220 + i * 158, null); txt(l, s); tw(l, 150); });
  if (t4) { t4.resizeWithoutConstraints(150, 42); t4.x = 220 + 3 * 158; const tl = t4.findChild(k => k.type === 'TEXT'); tl.characters = 'More'; tl.resize(150, tl.height); tl.textAutoResize = 'HEIGHT'; }
  del('41:48', '41:53', '41:95', '41:181', '41:173');
  pos('41:93', 390, null);
  [['41:103', 'BEST'], ['41:117', 'CHEAP'], ['41:131', 'BEST'], ['41:159', 'LEVEL 8']].forEach(([id, s]) => txt(id, s));
  txt('41:172', 'Screen glue ×10');
  [['41:105', 'You have 2'], ['41:119', 'You have 5'], ['41:133', 'You have 0'], ['41:147', 'You have 1'], ['41:161', 'Unlocks at Level 8'], ['41:176', 'You have 14']].forEach(([id, s]) => txt(id, s, 17));
  ['41:101', '41:115', '41:129', '41:143', '41:157', '41:172'].forEach(id => fsz(id, 20));
  [['41:106', '41:108', '41:107'], ['41:120', '41:122', '41:121'], ['41:134', '41:136', '41:135'], ['41:148', '41:150', '41:149'], ['41:177', '41:179', '41:178']].forEach(([b, i, l]) => { txt(l, 'Buy'); center(b, i, l); });
  // 10 Jobs & Mail
  simpleTaskbar(M('41:224'));
  del('41:264', '41:266', '41:268', '41:307', '41:310', '41:316', '41:325', '41:346', '41:350', '41:354', '41:358');
  [['41:275', 'Noah'], ['41:283', 'Ava'], ['41:291', 'Leo'], ['41:299', 'Ruby'], ['41:277', 'FIXING'], ['41:293', 'NEED PART']].forEach(([id, s]) => txt(id, s));
  pos('41:306', null, 36);
  txt('41:309', '"My battery dies fast and gets hot!"', 22);
  [['41:313', '41:314', 'Broken', '41:315', 'Battery', 212], ['41:319', '41:320', 'Pay', '41:321', '$95', 274], ['41:322', '41:323', 'Time left', '41:324', '1:30', 336]].forEach(([r, l, ls, v, vs, y]) => {
    pos(r, null, y); txt(l, ls, 22); pos(l, null, 13); txt(v, vs, 22); pos(v, null, 13);
  });
  pos('41:329', 18, 420); size('41:329', 492, 70); txt('41:330', 'Start Fixing'); center('41:329', '41:331', '41:330');
  txt('41:345', '1 NEW'); pos('41:362', null, 86);
  txt('41:363', 'New upgrade ready!', 26); txt('41:364', 'From Fixton Council', 16); pos('41:364', null, 56);
  del('41:365'); pos('41:366', null, 96); pos('41:372', null, 206); size('41:362', 662, 300);
  txt('41:370', 'Licence II', 24); txt('41:371', 'Fix tablets and laptops', 17);
  // 11 Bloxytech – Buy & Sell Devices
  simpleTaskbar(M('41:376'));
  txt('41:415', 'Phones'); size('41:418', 110, 42); txt('41:419', 'Sell'); tw('41:419', 110);
  del('41:420', '41:422', '41:426', '41:428', '41:430');
  txt('41:425', 'Broken phones');
  [['41:442', 'Worth $420 fixed'], ['41:459', 'Worth $360 fixed'], ['41:476', 'Worth $330 fixed'], ['41:493', 'Surprise!']].forEach(([id, s]) => txt(id, s, 17));
  txt('41:501', 'Sell a phone'); txt('41:508', 'Fixed by you', 16);
  del('41:511', '41:512', '41:516', '41:517', '41:518', '41:519', '41:520', '41:521', '41:526', '41:529');
  pos('41:523', null, 190); size('41:523', 560, 90); txt('41:524', 'You get', 26); pos('41:524', null, 28); txt('41:525', '$330', 40); tw('41:525', 530); pos('41:525', null, 20);
  pos('41:532', null, 300); txt('41:533', 'Sell it!'); center('41:532', '41:534', '41:533');
  txt('41:537', 'It waits on your stand until someone buys it.', 16); pos('41:537', null, 392);
  // 12 Tutorial Overlay
  txt('42:29', 'UNCLE RAY'); txt('42:32', "Let's buy parts!"); txt('42:33', 'Walk to the PC and press E.', 26);
  // 13 Rank Up
  txt('42:57', 'Level Up!'); del('42:61', '42:68', '42:74', '42:80', '42:87');
  txt('42:62', 'NEW STUFF', 18); pos('42:62', null, 420);
  [['42:67', 'Fix wet phones'], ['42:73', 'Pro soldering iron'], ['42:79', 'Bigger shelf'], ['42:86', 'More pay per job']].forEach(([id, s]) => { txt(id, s, 20); pos(id, null, 34); });
  pos('42:63', null, 454); pos('42:69', null, 454); pos('42:75', null, 558); pos('42:81', null, 558);
  pos('42:88', null, 680); panel('42:48', 770, 800); pos('42:48', null, 140);
  // 14 Settings
  del('42:103', '42:133', '42:138', '42:158', '42:156');
  del('42:119', '42:127', '42:135', '42:140', '42:150', '42:160', '42:168', '42:173');
  txt('42:126', 'Sounds');
  ['42:118', '42:126', '42:149', '42:167', '42:172'].forEach(id => { fsz(id, 24); pos(id, null, 25); });
  txt('42:155', 'On'); size('42:151', 230, 42); pos('42:151', 630, null);
  [['42:117', 0], ['42:125', 88], ['42:148', 176], ['42:166', 264], ['42:171', 352]].forEach(([id, y]) => pos(id, null, y));
  size('42:116', 880, 432); pos('42:116', 160, null);
  panel('42:92', 1210, 562); pos('42:92', null, 259);
  // 15 Store – Passes & Cash
  del('43:15', '43:17', '43:19', '43:67', '43:75', '43:83');
  [['43:30', 'Earn double cash.'], ['43:38', 'Richer customers.'], ['43:47', 'Parts arrive at once.'], ['43:55', 'Fix 2 phones at once.']].forEach(([id, s]) => txt(id, s, 20));
  // 16 Mobile HUD
  txt('43:124', '12,480'); del('43:160'); pos('43:159', null, 38);
  // 03 Component Sheet
  txt('43:176', 'Parts are here!'); txt('43:177', 'Get them at the back door'); txt('43:188', 'New 5-star review!'); txt('43:201', 'Hurry up!'); txt('43:202', "Noah's phone: 1:30 left");
  del('43:209'); pos('43:208', null, 20);
  txt('43:288', 'Stop fixing?'); txt('43:289', 'Your work so far is saved.'); txt('43:293', 'Stop');
  txt('43:246', 'Level XP 640 / 1000');
}

// Owner rule: no fully square elements. Square tiles become circles, buttons/tabs/chips/bars become pills,
// glow panels get rounded corners with a same-colour inside border (the 4 straight glow strips cannot bend).
function roundUI(frames) {
  const PILL = /^(Button\/|Tab\/|Chip\/|Toggle\/|Segmented\/|Search|Prompt\/|Interact Prompt|Open PC|Text Input|Price Input|Step Counter|Best Value Ribbon|Key E)/;
  const BARLIKE = /(Bar|Track|Fill|Connector|Knob|Threshold|Marker)$/;
  const visiblePaint = n => ('fills' in n && Array.isArray(n.fills) && n.fills.some(f => f.visible !== false && (f.opacity === undefined || f.opacity > 0))) || ('strokes' in n && Array.isArray(n.strokes) && n.strokes.some(s => s.visible !== false));
  const colorOf = g => {
    const f = (Array.isArray(g.fills) ? g.fills : []).find(f => f.visible !== false); if (!f) return null;
    if (f.type === 'SOLID') return f.color;
    if (f.gradientStops) { let b = f.gradientStops[0]; for (const s of f.gradientStops) if (s.color.a > b.color.a) b = s; return { r: b.color.r, g: b.color.g, b: b.color.b }; }
    return null;
  };
  const done = new Set(); const count = { panels: 0, circles: 0, pills: 0, rounded: 0 };
  for (const scr of frames) {
    const all = scr.findAll(n => n.type === 'FRAME' || n.type === 'RECTANGLE');
    for (const p of all) {
      if (p.type !== 'FRAME') continue;
      const glow = p.children.find(k => k.name === 'Edge Glow'), body = p.children.find(k => k.name === 'Body');
      if (!glow || !body) continue;
      const top = glow.children ? glow.children.find(k => k.name === 'Glow Top') : null;
      const c = (top && colorOf(top)) || { r: 0.44, g: 0.66, b: 1 };
      const R = p.height <= 80 ? p.height / 2 : Math.min(28, p.height / 2);
      glow.visible = false;
      p.strokes = [{ type: 'SOLID', color: { r: c.r, g: c.g, b: c.b } }]; p.strokeWeight = 5; p.strokeAlign = 'INSIDE';
      p.cornerRadius = R; p.clipsContent = false;
      p.effects = [{ type: 'DROP_SHADOW', color: { r: c.r, g: c.g, b: c.b, a: 0.45 }, offset: { x: 0, y: 0 }, radius: 18, spread: 0, visible: true, blendMode: 'NORMAL' }];
      body.cornerRadius = Math.max(0, R - 5); body.clipsContent = true;
      done.add(p.id); done.add(body.id);
      const hd = body.children.find(k => k.name === 'Header'); if (hd) done.add(hd.id);
      count.panels++;
    }
    for (const n of all) {
      if (done.has(n.id) || n === scr) continue;
      if (n.name === 'Dim' || n.name.startsWith('Icon/') || n.name.startsWith('Glow ') || n.name === 'Close Button') continue;
      if (!visiblePaint(n)) continue;
      const w = n.width, h = n.height, cur = n.cornerRadius === figma.mixed ? 0 : (n.cornerRadius || 0);
      if (w >= 1500) { n.cornerRadius = Math.max(cur, w >= 1790 ? 40 : 28); count.rounded++; continue; }
      if (Math.abs(w - h) <= 2 && w <= 240) { n.cornerRadius = w / 2; count.circles++; continue; }
      if ((PILL.test(n.name) || BARLIKE.test(n.name)) && h <= 90) { n.cornerRadius = h / 2; count.pills++; continue; }
      n.cornerRadius = Math.max(cur, Math.round(Math.min(24, Math.max(12, Math.min(w, h) * 0.3))));
      count.rounded++;
    }
  }
  return count;
}

async function simplify() {
  const src = figma.root.children.find(p => p.name === 'Page 1');
  await src.loadAsync();
  await figma.setCurrentPageAsync(src); // the open page cannot be removed
  const old = figma.root.children.find(p => p.name === SIMPLE_PAGE);
  if (old) { await old.loadAsync(); old.remove(); }
  const page = figma.createPage(); page.name = SIMPLE_PAGE;
  MAP = new Map(); LOG = [];
  const frames = [];
  for (const s of src.children.filter(n => n.type === 'SECTION' && n.name !== 'Style Reference')) {
    const c = s.clone(); page.appendChild(c); c.x = s.x; c.y = s.y; c.name = s.name + ' – Simple';
    mapPair(s, c);
    for (const f of c.children) if (f.type === 'FRAME') { f.name = f.name + ' – Simple'; frames.push(f); }
  }
  // load every font used on the copies
  const fonts = new Map();
  for (const f of frames) for (const t of f.findAllWithCriteria({ types: ['TEXT'] })) for (const seg of t.getStyledTextSegments(['fontName'])) fonts.set(seg.fontName.family + '|' + seg.fontName.style, seg.fontName);
  await Promise.all([...fonts.values()].map(fn => figma.loadFontAsync(fn)));
  // in-game cash shows as "$" so it never looks like Robux ("R$" stays only on Robux price tags)
  let cash = 0;
  for (const f of frames) for (const t of f.findAllWithCriteria({ types: ['TEXT'] })) if (t.characters.includes('R$') && !t.characters.includes('[R$')) { t.characters = t.characters.replace(/R\$ ?/g, '$'); cash++; }
  edits();
  const round = roundUI(frames);
  await figma.setCurrentPageAsync(page);
  figma.viewport.scrollAndZoomIntoView(page.children);
  for (const f of frames) {
    const nm = f.name.split(' ')[0];
    await post('simple_' + nm + '.png', await f.exportAsync({ format: 'PNG', constraint: { type: 'SCALE', value: 0.5 } }));
  }
  await post('simple_log.json', JSON.stringify({ frames: frames.map(f => f.name), cash, round, log: LOG }, null, 1));
  return 'Simplified ' + frames.length + ' frames' + (LOG.length ? ' | ' + LOG.length + ' warnings' : '');
}

// Paints, radius and effects of sample original nodes (to plan the rounding pass).
async function paints() {
  const ids = ['39:4', '39:5', '39:7', '39:10', '39:11', '39:24', '39:31', '39:32', '39:111', '39:107', '39:172', '39:176', '39:140', '39:138', '39:143', '39:150', '39:158', '39:163', '38:19', '40:23', '40:28', '40:6', '42:136', '42:123', '40:149', '40:150', '40:151', '40:177', '41:97', '41:96', '41:106', '41:42', '42:58', '42:24', '42:11', '42:9', '43:23', '43:25', '40:55', '40:69', '43:156', '43:138'];
  const p = x => x.map(f => { const o = { t: f.type, v: f.visible !== false, o: f.opacity }; if (f.color) o.c = [f.color.r, f.color.g, f.color.b].map(v => Math.round(v * 255)); if (f.gradientStops) o.g = f.gradientStops.map(s => [Math.round(s.position * 100), Math.round(s.color.r * 255), Math.round(s.color.g * 255), Math.round(s.color.b * 255), Math.round(s.color.a * 100) / 100]); return o; });
  const out = [];
  for (const id of ids) {
    const n = await figma.getNodeByIdAsync(id); if (!n) { out.push({ id, missing: 1 }); continue; }
    const o = { id, n: n.name, t: n.type, w: Math.round(n.width), h: Math.round(n.height) };
    if ('cornerRadius' in n) o.cr = n.cornerRadius === figma.mixed ? 'mixed' : n.cornerRadius;
    if ('clipsContent' in n) o.clip = n.clipsContent;
    if ('fills' in n && Array.isArray(n.fills)) o.fi = p(n.fills);
    if ('strokes' in n && n.strokes.length) { o.st = p(n.strokes); o.sw = n.strokeWeight; o.sa = n.strokeAlign; }
    if ('effects' in n && n.effects.length) o.fx = n.effects.map(e => ({ t: e.type, r: e.radius, s: e.spread, x: e.offset && e.offset.x, y: e.offset && e.offset.y, c: e.color && [e.color.r, e.color.g, e.color.b, e.color.a].map(v => Math.round(v * 100) / 100) }));
    if ('rotation' in n && n.rotation) o.rot = n.rotation;
    out.push(o);
  }
  await post('paints.json', JSON.stringify(out, null, 1));
  return 'Paints of ' + out.length + ' nodes';
}

// ---------- 2026-10-29 owner fixes on the Simple page (edits in place, safe to rerun) ----------
const hexc = h => ({ r: parseInt(h.slice(0, 2), 16) / 255, g: parseInt(h.slice(2, 4), 16) / 255, b: parseInt(h.slice(4, 6), 16) / 255 });
const sol = (h, o) => ({ type: 'SOLID', color: hexc(h), opacity: o === undefined ? 1 : o });
function rect(parent, name, x, y, w, h, fill, r) { const n = figma.createFrame(); parent.appendChild(n); n.name = name; n.resize(w, h); n.x = x; n.y = y; n.fills = fill ? [fill] : []; n.cornerRadius = r || 0; n.clipsContent = false; return n; }
function oval(parent, name, x, y, w, h, fill) { const n = figma.createEllipse(); parent.appendChild(n); n.name = name; n.resize(w, h); n.x = x; n.y = y; n.fills = [fill]; return n; }
function text(parent, name, s, font, fs, color, x, y, w, align) {
  const t = figma.createText(); parent.appendChild(t); t.name = name; t.fontName = font; t.characters = s; t.fontSize = fs; t.fills = [sol(color)];
  if (w) { t.textAutoResize = 'HEIGHT'; t.resize(w, t.height); t.textAutoResize = 'HEIGHT'; } else t.textAutoResize = 'WIDTH_AND_HEIGHT';
  t.textAlignHorizontal = align || 'LEFT'; t.x = x; t.y = y; return t;
}
async function fixes3() {
  const page = figma.root.children.find(p => p.name === SIMPLE_PAGE);
  await page.loadAsync(); await figma.setCurrentPageAsync(page);
  const frames = []; for (const s of page.children) if (s.type === 'SECTION') for (const f of s.children) if (f.type === 'FRAME') frames.push(f);
  const F = k => frames.find(f => f.name.startsWith(k + ' '));
  const log = [];
  const fonts = new Map();
  for (const f of frames) for (const t of f.findAllWithCriteria({ types: ['TEXT'] })) for (const seg of t.getStyledTextSegments(['fontName'])) fonts.set(seg.fontName.family + '|' + seg.fontName.style, seg.fontName);
  await Promise.all([...fonts.values()].map(fn => figma.loadFontAsync(fn)));
  const has = st => [...fonts.values()].find(f => f.family === 'Montserrat' && f.style === st);
  const BOLD = has('Bold') || [...fonts.values()][0], BLACK = has('Black') || has('ExtraBold') || BOLD;

  // 1. New Customer: VIP chip on the right of Maya's row, the "M" becomes a face viewport
  const c05 = F('05'), intake = c05.findOne(n => n.name === 'Intake Card'), cust = intake.findOne(n => n.name === 'Customer');
  for (const n of cust.findAll(n => n.name === 'Chip/VIP')) n.remove();
  const chipSrc = intake.findOne(n => n.type === 'FRAME' && n.name.startsWith('Chip/'));
  if (chipSrc) {
    const vip = chipSrc.clone(); cust.appendChild(vip); vip.name = 'Chip/VIP'; vip.fills = [sol('8b5cf6')];
    const vt = vip.findOne(n => n.type === 'TEXT'); vt.characters = 'VIP'; vt.fontSize = 18; vt.fills = [sol('ffffff')];
    vip.x = Math.round(cust.width - vip.width - 20); vip.y = Math.round((cust.height - vip.height) / 2); log.push('VIP chip');
  }
  const av = cust.findOne(n => n.name === 'Avatar' || n.name.startsWith('FaceViewport'));
  if (av) {
    for (const k of av.children.slice()) k.remove();
    av.name = 'FaceViewport (ViewportFrame)'; av.clipsContent = true;
    av.fills = [{ type: 'GRADIENT_LINEAR', gradientTransform: [[0, 1, 0], [-1, 0, 1]], gradientStops: [{ position: 0, color: { r: 0.62, g: 0.8, b: 1, a: 1 } }, { position: 1, color: { r: 0.36, g: 0.58, b: 0.95, a: 1 } }] }];
    const s = av.width / 68;
    const head = oval(av, 'Head', 9 * s, 11 * s, 50 * s, 52 * s, sol('f5cd30')); head.strokes = [sol('d9a91c')]; head.strokeWeight = 2; head.strokeAlign = 'INSIDE';
    oval(av, 'Eye', 24 * s, 27 * s, 6 * s, 9 * s, sol('1b1b1b')); oval(av, 'Eye', 38 * s, 27 * s, 6 * s, 9 * s, sol('1b1b1b'));
    const smile = oval(av, 'Smile', 24 * s, 34 * s, 20 * s, 14 * s, sol('1b1b1b')); smile.arcData = { startingAngle: 0.35, endingAngle: Math.PI - 0.35, innerRadius: 0.72 };
    oval(av, 'Body', 6 * s, 58 * s, 56 * s, 30 * s, sol('e2557a'));
    log.push('face viewport');
  }

  // 2. Handback: You get $160, Extra details used $50, Total earnt $210
  const hb = c05.findOne(n => n.name === 'Handback Card'), body = hb.findOne(n => n.name === 'Body');
  for (const n of body.children.filter(n => n.name === 'Extra details used' || n.name === 'Total earnt')) n.remove();
  const yg = body.findOne(n => n.name === 'You get');
  const mk = (name, y, h, l, lfs, v, vfs, vcol) => {
    const r = yg.clone(); body.appendChild(r); r.name = name; r.y = y; r.resizeWithoutConstraints(r.width, h);
    const lab = r.findOne(n => n.type === 'TEXT' && n.name === 'Label'), val = r.findOne(n => n.type === 'TEXT' && n.name === 'Value');
    lab.characters = l; lab.fontSize = lfs; lab.y = Math.round((h - lab.height) / 2);
    val.characters = v; val.fontSize = vfs; if (vcol) val.fills = [sol(vcol)]; val.y = Math.round((h - val.height) / 2);
    return r;
  };
  mk('Extra details used', yg.y + yg.height + 10, 64, 'Extra details used', 24, '$50', 30, '5fe07c');
  const tot = mk('Total earnt', yg.y + yg.height + 84, 90, 'Total earnt', 32, '$210', 46);
  const col = body.findOne(n => n.name === 'Button/Collect'); col.y = tot.y + tot.height + 24;
  const H = col.y + col.height + 30;
  body.resizeWithoutConstraints(body.width, H); hb.resizeWithoutConstraints(hb.width, H + 10);
  log.push('handback rows, card h ' + (H + 10));

  // 3. Repair HUD: a real-looking clipboard with the repair steps
  const c06 = F('06');
  for (const n of c06.children.filter(n => n.name.startsWith('Repair Steps Clipboard'))) n.remove();
  const cb = rect(c06, 'Repair Steps Clipboard', 168, 236, 392, 540, { type: 'GRADIENT_LINEAR', gradientTransform: [[0, 1, 0], [-1, 0, 1]], gradientStops: [{ position: 0, color: { r: 0.83, g: 0.57, b: 0.31, a: 1 } }, { position: 1, color: { r: 0.64, g: 0.40, b: 0.19, a: 1 } }] }, 30);
  cb.strokes = [sol('6b3f17')]; cb.strokeWeight = 4; cb.strokeAlign = 'INSIDE';
  cb.effects = [{ type: 'DROP_SHADOW', color: { r: 0, g: 0, b: 0, a: 0.35 }, offset: { x: 0, y: 10 }, radius: 24, spread: 0, visible: true, blendMode: 'NORMAL' }];
  const paper = rect(cb, 'Paper', 24, 54, 344, 462, sol('fbf7ec'), 16);
  paper.effects = [{ type: 'DROP_SHADOW', color: { r: 0.3, g: 0.18, b: 0.05, a: 0.35 }, offset: { x: 0, y: 3 }, radius: 6, spread: 0, visible: true, blendMode: 'NORMAL' }];
  const clip = rect(cb, 'Clip', 116, 14, 160, 62, { type: 'GRADIENT_LINEAR', gradientTransform: [[0, 1, 0], [-1, 0, 1]], gradientStops: [{ position: 0, color: { r: 0.9, g: 0.92, b: 0.95, a: 1 } }, { position: 1, color: { r: 0.58, g: 0.62, b: 0.68, a: 1 } }] }, 22);
  clip.strokes = [sol('5b6470')]; clip.strokeWeight = 3; clip.strokeAlign = 'INSIDE';
  oval(clip, 'Clip Hole', 60, 12, 40, 20, sol('7a4a1f'));
  text(paper, 'Title', 'Repair steps', BLACK, 30, '1b2233', 0, 36, 344, 'CENTER');
  const steps = [['Heat the glue', 'done'], ['Unscrew 4 screws', 'now'], ['Take off the screen', ''], ['Add the new screen', ''], ['Close it up', ''], ['Test the phone', '']];
  steps.forEach(([s, st], i) => {
    const y = 96 + i * 58;
    const row = rect(paper, 'Step ' + (i + 1), 16, y, 312, 50, st === 'now' ? sol('dce9ff') : null, 25);
    if (st === 'now') { row.strokes = [sol('3d82f6')]; row.strokeWeight = 3; row.strokeAlign = 'INSIDE'; }
    const dot = rect(row, 'Number', 8, 7, 36, 36, st === 'done' ? sol('22c55e') : st === 'now' ? sol('3d82f6') : sol('ffffff'), 18);
    if (!st) { dot.strokes = [sol('b8bfcc')]; dot.strokeWeight = 3; dot.strokeAlign = 'INSIDE'; }
    const nt = text(dot, 'Label', st === 'done' ? '✓' : String(i + 1), BLACK, 18, st ? 'ffffff' : '7a8396', 0, 0, 36, 'CENTER'); nt.y = Math.round((36 - nt.height) / 2);
    const lt = text(row, 'Step Label', s, st === 'now' ? BLACK : BOLD, 22, st === 'done' ? '9aa3b5' : '1b2233', 56, 0, 248);
    lt.y = Math.round((50 - lt.height) / 2);
    if (st === 'done') lt.textDecoration = 'STRIKETHROUGH';
    if (i < steps.length - 1) { const ln = rect(paper, 'Rule', 24, y + 54, 296, 2, sol('e4dcc6'), 1); }
  });
  log.push('clipboard');

  // 4. RoOS taskbar: coin + cash and the time at the bottom left
  const coinSrc = F('04').findOne(n => n.name === 'Coin');
  const clockSrc = F('03') ? F('03').findOne(n => n.name === 'Icon/clock') : null;
  for (const k of ['08', '09', '10', '11']) {
    const fr = F(k); if (!fr) continue;
    const tb = fr.findOne(n => n.type === 'FRAME' && n.name.startsWith('Taskbar')); if (!tb) continue;
    for (const n of tb.children.filter(n => n.name === 'Taskbar Coin' || n.name === 'Taskbar Clock' || n.name === 'Time')) n.remove();
    const cash = tb.findChild(n => n.type === 'TEXT' && n.name === 'Cash');
    let x = 16;
    if (coinSrc) { const c = coinSrc.clone(); tb.appendChild(c); c.name = 'Taskbar Coin'; c.rescale(40 / c.width); c.x = x; c.y = Math.round((tb.height - c.height) / 2); x += 50; }
    if (cash) { cash.characters = cash.characters.replace('$', ''); cash.x = x; cash.y = Math.round((tb.height - cash.height) / 2); x = cash.x + cash.width + 36; }
    if (clockSrc) {
      const ic = clockSrc.clone(); tb.appendChild(ic); ic.name = 'Taskbar Clock'; ic.rescale(26 / ic.width);
      for (const v of ic.findAll(n => 'strokes' in n)) if (v.strokes.length) v.strokes = [sol('c9d1e0')];
      ic.x = x; ic.y = Math.round((tb.height - ic.height) / 2); x += 36;
    }
    const tm = text(tb, 'Time', '14:20 · Day 6', BOLD, 22, 'e6eaf3', x, 0); tm.y = Math.round((tb.height - tm.height) / 2);
    log.push(k + ' taskbar');
  }

  for (const k of ['05', '06', '08']) { const f = F(k); await post('fix3_' + k + '.png', await f.exportAsync({ format: 'PNG', constraint: { type: 'SCALE', value: 0.5 } })); }
  await post('fix3_log.json', JSON.stringify(log));
  return 'Fixes: ' + log.join(', ');
}

// simplify() rebuilds the "Simple for kids" page from Page 1 and would wipe the later connector edits
// (2026-10-28: plain RoOS desktop and windows, A stamp with quality %, penalty line, the 04b Customer Arrives frame
// with its billboard and E-key prototype link, centred desktop apps). Port those into edits() before running it again.
// Dump the Simple page: tree + PNG per frame (to plan edits by name).
async function dumpSimple() {
  const page = figma.root.children.find(p => p.name === SIMPLE_PAGE);
  await page.loadAsync(); await figma.setCurrentPageAsync(page);
  const names = [];
  for (const s of page.children) {
    const fs = s.type === 'SECTION' ? s.children.filter(f => f.type === 'FRAME') : (s.type === 'FRAME' ? [s] : []);
    for (const f of fs) {
      const k = f.name.split(' ')[0];
      await post('s_tree_' + k + '.json', JSON.stringify(tree(f, 0)));
      await post('s_' + k + '.png', await f.exportAsync({ format: 'PNG', constraint: { type: 'SCALE', value: 0.5 } }));
      names.push(f.name + ' @' + Math.round(f.x) + ',' + Math.round(f.y) + ' ' + Math.round(f.width) + 'x' + Math.round(f.height) + ' in ' + s.name);
    }
  }
  await post('s_index.json', JSON.stringify(names, null, 1));
  return 'Dumped ' + names.length + ' simple frames';
}
// ---------- 2026-11-01 owner fixes: Buy Parts list + cart, Phone Fixed steps, handback, fault-unknown intake ----------
// Edits copies of 05/07/09 and swaps them in only when every edit worked (prototype links to 05 are re-pointed).
const cp = p => JSON.parse(JSON.stringify(p));
async function fixes4() {
  const page = figma.root.children.find(p => p.name === SIMPLE_PAGE);
  await page.loadAsync(); await figma.setCurrentPageAsync(page);
  const frames = []; for (const s of page.children) if (s.type === 'SECTION') for (const f of s.children) if (f.type === 'FRAME') frames.push(f);
  const F = k => frames.find(f => f.name.startsWith(k + ' '));
  const fonts = new Map();
  for (const f of frames) for (const t of f.findAllWithCriteria({ types: ['TEXT'] })) for (const seg of t.getStyledTextSegments(['fontName'])) fonts.set(seg.fontName.family + '|' + seg.fontName.style, seg.fontName);
  await Promise.all([...fonts.values()].map(fn => figma.loadFontAsync(fn)));
  const has = st => [...fonts.values()].find(f => f.family === 'Montserrat' && f.style === st);
  const BOLD = has('Bold') || [...fonts.values()][0], BLACK = has('Black') || has('ExtraBold') || BOLD, SEMI = has('SemiBold') || BOLD;
  const log = [];
  const S = {}; // shared paints
  const vc = (box, n) => { n.y = Math.round((box - n.height) / 2); };
  const T = (parent, name, s, font, fs, fills, x, y, w, align) => { const t = text(parent, name, s, font, fs, 'ffffff', x, y, w, align); if (fills) t.fills = cp(fills); return t; };

  // ----- 07 Phone Fixed: grade + % + steps, one small "Pays $140 at pickup" line -----
  const edit07 = f => {
    const body = f.findOne(n => n.name === 'Results Panel').findOne(n => n.name === 'Body');
    const prof = body.findOne(n => n.name === 'Payout/Profit');
    S.xp = cp(body.findOne(n => n.name === '+45 XP').fills);
    S.grey = cp(body.findOne(n => n.name === 'Next: fix wet phones').fills);
    S.yellow = cp(prof.findOne(n => n.name === 'Value').fills);
    const pFill = cp(prof.fills), pStroke = cp(prof.strokes), pSW = prof.strokeWeight;
    body.findOne(n => n.name === 'Payout').remove(); body.findOne(n => n.name === 'XP Gain').remove();
    const dev = body.findOne(n => n.type === 'TEXT' && n.name === 'iPhone 12 · Screen'); dev.characters = 'RoPhone X · Screen'; dev.name = 'Device';
    const sp = rect(body, 'Steps', 470, 100, 740, 352, null, 24); sp.fills = pFill; sp.strokes = pStroke; sp.strokeWeight = pSW;
    T(sp, 'Title', 'Steps', BOLD, 26, null, 22, 16);
    const steps = [['Heat the glue', 1], ['Unscrew 4 screws', 1], ['Take off the screen', 1], ['Add the new screen', 0], ['Close it up', 1], ['Test the phone', 1]];
    steps.forEach(([s, ok], i) => {
      const y = 62 + i * 46;
      const dot = rect(sp, 'Tick', 22, y, 32, 32, sol(ok ? '22c55e' : 'f5b731'), 16);
      const tk = T(dot, 'Label', '✓', BLACK, 18, null, 0, 0, 32, 'CENTER'); vc(32, tk);
      const nm = T(sp, 'Step', s, BOLD, 22, null, 70, 0); nm.y = y + Math.round((32 - nm.height) / 2);
      const r = T(sp, 'Result', ok ? 'Perfect' : 'Good', BOLD, 20, [sol(ok ? '5fe07c' : 'f5c542')], 518, 0, 200, 'RIGHT'); r.y = y + Math.round((32 - r.height) / 2);
    });
    const pay = T(body, 'Pays Line', 'Pays $140 at pickup', SEMI, 22, S.grey, 470, 470, 740, 'CENTER');
    pay.setRangeFills(5, 9, cp(S.yellow)); pay.setRangeFontName(5, 9, BLACK);
    body.findOne(n => n.name === 'Actions').y = 510;
  };

  // ----- 05 New Customer (fault unknown) and handback -----
  const edit05 = f => {
    const cap = f.children.find(n => n.type === 'TEXT' && n.characters.startsWith('A ·')); if (cap) cap.characters = 'A · FAULT UNKNOWN';
    const ic = f.findOne(n => n.name === 'Intake Card'), ib = ic.findOne(n => n.name === 'Body');
    const cb = ib.findOne(n => n.name === 'Close Button'); if (cb) cb.remove();
    ib.findOne(n => n.name === 'Speech Bubble').findOne(n => n.type === 'TEXT').characters = '"I dropped it and now it won\'t turn on"';
    const dg = ib.findOne(n => n.name === 'Diagnosis');
    for (const c of dg.children.filter(n => n.name.startsWith('Chip/'))) c.remove();
    dg.resizeWithoutConstraints(780, 130);
    const rd = dg.findOne(n => n.name === 'Device Render'); rd.resizeWithoutConstraints(102, 102); rd.cornerRadius = 51; rd.y = 14;
    const pi = rd.children[0]; pi.rescale(52 / pi.width); pi.x = Math.round((102 - pi.width) / 2); pi.y = Math.round((102 - pi.height) / 2);
    const dn = dg.findOne(n => n.type === 'TEXT' && n.name === 'iPhone 12'); dn.characters = 'RoPhone X'; dn.name = 'Device Name'; dn.x = 140; dn.y = 26;
    T(dg, 'Colour', 'Space Grey', SEMI, 22, S.grey, 140, 72);
    const offer = ib.findOne(n => n.name === 'Offer');
    const wr = rect(ib, 'Waits', 20, 431, 780, 64, null, 0); wr.fills = cp(offer.fills); wr.strokes = cp(offer.strokes); wr.strokeWeight = offer.strokeWeight; wr.cornerRadius = offer.cornerRadius;
    const wl = T(wr, 'Label', 'Waits', BOLD, 22, S.grey, 20, 0); vc(64, wl);
    const tr = rect(wr, 'Wait Bar', 130, 24, 500, 16, null, 8); tr.fills = cp(rd.fills);
    rect(tr, 'Fill', 0, 0, 340, 16, sol('22c55e'), 8);
    const wt = T(wr, 'Time', '~5 min', BOLD, 22, null, 640, 0, 120, 'RIGHT'); vc(64, wt);
    offer.y = 511; offer.resizeWithoutConstraints(780, 90);
    const ol = offer.findOne(n => n.name === 'Label'), ov = offer.findOne(n => n.name === 'Value');
    ol.characters = 'Estimate'; vc(90, ol);
    ov.characters = '$60–$160'; ov.fontSize = 44; ov.textAutoResize = 'NONE'; ov.resize(620, 56); ov.textAutoResize = 'HEIGHT'; vc(90, ov);
    const ox = T(offer, 'XP', '+30 XP', BLACK, 24, S.xp, 650, 0, 115, 'RIGHT'); vc(90, ox);
    const acts = ib.findOne(n => n.name === 'Actions'); acts.y = 621;
    ib.findOne(n => n.name === 'Button/Decline').findOne(n => n.type === 'TEXT').characters = 'Decline';
    const acc = ib.findOne(n => n.name === 'Button/Accept Job'), al = acc.findOne(n => n.type === 'TEXT'), ai = acc.findOne(n => n.name === 'Icon/check');
    al.characters = 'Accept Job'; const tot = ai.width + 10 + al.width; ai.x = Math.round((acc.width - tot) / 2); al.x = ai.x + ai.width + 10;
    T(ib, 'Footnote', 'Exact price after the diagnosing machine scans it', SEMI, 18, S.grey, 0, 719, 820, 'CENTER');
    ib.resizeWithoutConstraints(820, 760); ic.resizeWithoutConstraints(830, 770);

    const hc = f.findOne(n => n.name === 'Handback Card'), hb = hc.findOne(n => n.name === 'Body');
    const yg = hb.findOne(n => n.name === 'You get'); yg.name = 'Grade Pay'; yg.y = 320; yg.resizeWithoutConstraints(780, 72);
    const gl = yg.findOne(n => n.name === 'Label'), gv = yg.findOne(n => n.name === 'Value');
    gl.characters = 'Grade A'; gl.fontSize = 30; vc(72, gl); gv.characters = '$140'; vc(72, gv);
    const ex = hb.findOne(n => n.name === 'Extra details used'); ex.y = 402;
    for (const n of hb.children.filter(n => n.name === 'XP Row')) n.remove();
    const xr = ex.clone(); hb.appendChild(xr); xr.name = 'XP Row'; xr.y = 476;
    xr.findOne(n => n.name === 'Label').characters = 'XP';
    const xv = xr.findOne(n => n.name === 'Value'); xv.characters = '+45 XP'; xv.fills = cp(S.xp);
    const tt = hb.findOne(n => n.name === 'Total earnt'); tt.y = 550; tt.findOne(n => n.name === 'Value').characters = '$190';
    const col = hb.findOne(n => n.name === 'Button/Collect'); col.y = 664;
    hb.resizeWithoutConstraints(820, 774); hc.resizeWithoutConstraints(830, 784);
  };

  // ----- 09 Buy Parts: categories on the left, a vertical list with quantity, cart on the right -----
  const edit09 = f => {
    const body = f.findOne(n => n.name === 'RoParts Window').findOne(n => n.name === 'Body');
    const hd = body.findOne(n => n.name === 'Header'), cat = body.findOne(n => n.name === 'Catalogue');
    const cards = cat.children.filter(n => n.name.startsWith('Part Card/'));
    const s0 = cards[0], s0r = s0.findOne(n => n.name === 'Part Render'), s0b = s0.findOne(n => n.name === 'Button/Add');
    const P = { card: cp(s0.fills), cardSt: cp(s0.strokes), cardSW: s0.strokeWeight, inset: cp(s0r.fills), insetSt: cp(s0r.strokes), blue: cp(s0b.fills), btnFx: cp(s0b.effects),
      yellow: cp(s0.findOne(n => n.name === 'Price').fills), white: cp(s0.findAllWithCriteria({ types: ['TEXT'] })[0].fills), grey: cp(s0.findOne(n => n.type === 'TEXT' && n.characters.startsWith('You have')).fills) };
    // sidebar from the header tabs
    const on = hd.findOne(n => n.name === 'Tab/Shop'), off = hd.findOne(n => n.name === 'Tab/My stock');
    const side = rect(body, 'Categories', 20, 86, 250, 704, null, 0);
    ['Screens', 'Batteries', 'Cameras', 'Speakers', 'Glue & tools'].forEach((s, i) => {
      const b = (i === 0 ? on : off).clone(); side.appendChild(b); b.name = 'Category/' + s; b.resizeWithoutConstraints(250, 56); b.cornerRadius = 28; b.x = 0; b.y = i * 68;
      const l = b.findOne(n => n.type === 'TEXT'); l.characters = s; l.fontSize = 20; l.textAutoResize = 'NONE'; l.resize(250, 30); l.textAutoResize = 'HEIGHT'; l.x = 0; vc(56, l);
    });
    for (const t of hd.children.filter(n => n.name.startsWith('Tab/'))) t.remove();
    const hdg = cat.findChild(n => n.type === 'TEXT'); if (hdg) hdg.remove();
    cat.x = 290; cat.y = 86; cat.resizeWithoutConstraints(900, 704); cat.clipsContent = false; cat.name = 'Parts List';
    cards.forEach((card, i) => {
      const row = rect(cat, 'Part Row/' + card.name.slice(10), 0, i * 112, 900, 100, null, 24);
      row.fills = cp(P.card); row.strokes = cp(P.cardSt); row.strokeWeight = P.cardSW;
      const locked = !!card.findOne(n => n.name === 'Button/Locked');
      const texts = card.findAllWithCriteria({ types: ['TEXT'] }).filter(n => n.parent === card);
      const nm = texts[0], pr = texts.find(n => n.name === 'Price'), st = texts[texts.length - 1];
      const rd = card.findOne(n => n.name === 'Part Render'); row.appendChild(rd); rd.resizeWithoutConstraints(72, 72); rd.cornerRadius = 36; rd.x = 16; rd.y = 14;
      const ic = rd.children[0]; ic.rescale(40 / ic.width); ic.x = Math.round((72 - ic.width) / 2); ic.y = Math.round((72 - ic.height) / 2);
      row.appendChild(nm); nm.textAutoResize = 'WIDTH_AND_HEIGHT'; nm.fontSize = 22; nm.x = 104; nm.y = 16;
      const chip = card.findOne(n => n.name.startsWith('Chip/'));
      if (chip) { row.appendChild(chip); chip.x = 104; chip.y = 54; }
      row.appendChild(st); st.textAutoResize = 'WIDTH_AND_HEIGHT'; st.x = chip ? 104 + chip.width + 10 : 104; st.y = chip ? 54 + Math.round((chip.height - st.height) / 2) : 58;
      row.appendChild(pr); pr.fontSize = 28; pr.textAutoResize = 'NONE'; pr.resize(110, 36); pr.textAutoResize = 'HEIGHT'; pr.textAlignHorizontal = 'RIGHT'; pr.x = 356; vc(100, pr);
      const trk = rect(row, 'Quantity', 488, 24, 216, 52, null, 26); trk.fills = cp(P.inset);
      ['×1', '×5', '×10'].forEach((q, j) => {
        const sel = j === (i === 1 ? 1 : 0);
        const pl = rect(trk, 'Qty ' + q, 6 + j * 70, 6, 64, 40, null, 20); if (sel) pl.fills = cp(P.blue);
        const lt = T(pl, 'Label', q, BLACK, 18, sel ? P.white : P.grey, 0, 0, 64, 'CENTER'); vc(40, lt);
      });
      if (locked) trk.opacity = 0.4;
      const btn = card.findOne(n => n.name.startsWith('Button/')); row.appendChild(btn); btn.resizeWithoutConstraints(160, 56); btn.cornerRadius = 28; btn.x = 724; btn.y = 22;
      const bl = btn.findOne(n => n.type === 'TEXT'), bi = btn.findOne(n => n.name.startsWith('Icon/'));
      if (!locked) bl.characters = 'Add';
      const w = bi.width + 8 + bl.width; bi.x = Math.round((160 - w) / 2); bl.x = bi.x + bi.width + 8; vc(56, bl); vc(56, bi);
      card.remove();
    });
    // cart
    const cart = rect(body, 'Cart', 1210, 86, 460, 704, null, 28); cart.fills = cp(P.card); cart.strokes = cp(P.cardSt); cart.strokeWeight = P.cardSW;
    T(cart, 'Title', 'Cart · 3 items', BOLD, 26, P.white, 24, 22);
    [['Screen glue ×10', '$8', 1], ['iPhone 12 screen', '$60', 2]].forEach(([s, p, q], k) => {
      const it = rect(cart, 'Cart Item/' + s, 24, 76 + k * 100, 412, 88, null, 22); it.fills = cp(P.inset);
      T(it, 'Name', s, BOLD, 20, P.white, 18, 16); T(it, 'Price', p, BLACK, 20, P.yellow, 18, 48);
      const mk = (lbl, x) => { const b = rect(it, lbl === '+' ? 'Plus' : 'Minus', x, 24, 40, 40, null, 20); b.fills = cp(P.card); b.strokes = cp(P.grey); b.strokeWeight = 2; b.strokeAlign = 'INSIDE'; const t = T(b, 'Label', lbl, BLACK, 22, P.white, 0, 0, 40, 'CENTER'); vc(40, t); };
      mk('−', 270); mk('+', 354);
      const qt = T(it, 'Qty', String(q), BLACK, 22, P.white, 310, 0, 44, 'CENTER'); vc(88, qt);
    });
    T(cart, 'Arrives', 'Arrives in 30s', SEMI, 26, P.grey, 0, 420, 460, 'CENTER');
    T(cart, 'Total Label', 'Total', BOLD, 24, P.white, 24, 506);
    T(cart, 'Total', '$128', BLACK, 40, P.yellow, 24, 494, 412, 'RIGHT');
    const po = rect(cart, 'Button/Place Order', 24, 568, 412, 72, null, 36); po.fills = cp(P.blue); po.effects = cp(P.btnFx);
    const pl = T(po, 'Label', 'Place Order', BOLD, 28, P.white, 0, 0, 412, 'CENTER'); vc(72, pl);
    T(cart, 'Balance', 'Balance after: $12,352', SEMI, 16, P.grey, 0, 658, 460, 'CENTER');
  };

  const jobs = [['07', edit07], ['05', edit05], ['09', edit09]];
  const done = [];
  try {
    for (const [k, fn] of jobs) {
      const o = F(k), par = o.parent;
      const c = o.clone(); par.insertChild(par.children.indexOf(o) + 1, c); c.x = o.x; c.y = o.y;
      done.push([o, c]); await fn(c); log.push(k + ' edited');
    }
  } catch (e) { for (const [, c] of done) c.remove(); throw e; }
  const remap = new Map();
  for (const [o, c] of done) { remap.set(o.id, c.id); const nm = o.name; o.remove(); c.name = nm; }
  let relinked = 0;
  for (const n of page.findAll(n => 'reactions' in n && n.reactions && n.reactions.length)) {
    let hit = false;
    const rs = n.reactions.map(r => { const o = cp(r); delete o.action; o.actions = (o.actions || []).map(a => { if (a.destinationId && remap.has(a.destinationId)) { hit = true; return Object.assign({}, a, { destinationId: remap.get(a.destinationId) }); } return a; }); return o; });
    if (hit) { await n.setReactionsAsync(rs); relinked++; }
  }
  log.push('relinked ' + relinked);
  for (const k of ['05', '07', '09']) { const f = page.findOne(n => n.type === 'FRAME' && n.parent.type === 'SECTION' && n.name.startsWith(k + ' ')); await post('fix4_' + k + '.png', await f.exportAsync({ format: 'PNG', constraint: { type: 'SCALE', value: 0.75 } })); }
  await post('fix4_log.json', JSON.stringify(log));
  return 'Fixes4: ' + log.join(', ');
}
// List every prototype link on the Simple page and whether its target still exists.
async function checkLinks() {
  const page = figma.root.children.find(p => p.name === SIMPLE_PAGE);
  await page.loadAsync(); await figma.setCurrentPageAsync(page);
  const out = [];
  for (const n of page.findAll(n => 'reactions' in n && n.reactions && n.reactions.length)) {
    for (const r of n.reactions) for (const a of (r.actions || (r.action ? [r.action] : []))) {
      const d = a.destinationId ? await figma.getNodeByIdAsync(a.destinationId) : null;
      out.push({ from: n.name, trigger: r.trigger, dest: a.destinationId, destName: d ? d.name : null, removed: d ? !!d.removed : true });
    }
  }
  await post('links.json', JSON.stringify({ links: out, flows: page.flowStartingPoints }, null, 1));
  return 'Links: ' + out.length;
}
// Re-add the prototype link: press E on "04b Customer Arrives" opens "05" (New Customer).
// (Figma drops links whose target frame is deleted, so the fixes4 swap lost it.)
async function relinkE() {
  const page = figma.root.children.find(p => p.name === SIMPLE_PAGE);
  await page.loadAsync(); await figma.setCurrentPageAsync(page);
  const fr = k => page.findOne(n => n.type === 'FRAME' && n.parent.type === 'SECTION' && n.name.startsWith(k + ' '));
  const a = fr('04b'), b = fr('05');
  await a.setReactionsAsync([{ trigger: { type: 'ON_KEY_DOWN', device: 'KEYBOARD', keyCodes: [69] }, actions: [{ type: 'NODE', destinationId: b.id, navigation: 'NAVIGATE', transition: { type: 'DISSOLVE', easing: { type: 'EASE_OUT' }, duration: 0.3 }, preserveScrollPosition: false, resetVideoPosition: false }] }]);
  return await checkLinks();
}
// ---------- 2026-11-02 owner fixes: step % + repair time, no part badges, Bloxytech Shop + My phones, Upgrades ----------
// Rerun-safe: paints come from 09's Parts List, 11 is rebuilt on a copy, 11b/11c are replaced each run.
async function fixes5() {
  const page = figma.root.children.find(p => p.name === SIMPLE_PAGE);
  await page.loadAsync(); await figma.setCurrentPageAsync(page);
  const frames = () => { const a = []; for (const s of page.children) if (s.type === 'SECTION') for (const f of s.children) if (f.type === 'FRAME') a.push(f); return a; };
  const F = k => frames().find(f => f.name.startsWith(k + ' '));
  const fonts = new Map();
  for (const f of frames()) for (const t of f.findAllWithCriteria({ types: ['TEXT'] })) for (const seg of t.getStyledTextSegments(['fontName'])) fonts.set(seg.fontName.family + '|' + seg.fontName.style, seg.fontName);
  await Promise.all([...fonts.values()].map(fn => figma.loadFontAsync(fn)));
  const has = st => [...fonts.values()].find(f => f.family === 'Montserrat' && f.style === st);
  const BOLD = has('Bold') || [...fonts.values()][0], BLACK = has('Black') || has('ExtraBold') || BOLD, SEMI = has('SemiBold') || BOLD;
  const log = [];
  const vc = (box, n) => { n.y = Math.round((box - n.height) / 2); };
  const T = (parent, name, s, font, fs, fills, x, y, w, align) => { const t = text(parent, name, s, font, fs, 'ffffff', x, y, w, align); if (fills) t.fills = cp(fills); return t; };
  const C = h => [sol(h)];

  // shared paints from 09's Parts List
  const pl = F('09').findOne(n => n.name === 'Parts List');
  const row0 = pl.children.find(n => n.name.startsWith('Part Row/'));
  const P = {
    card: cp(row0.fills), cardSt: cp(row0.strokes), cardSW: row0.strokeWeight,
    inset: cp(row0.findOne(n => n.name === 'Part Render').fills),
    blue: cp(row0.findOne(n => n.name === 'Button/Add').fills), btnFx: cp(row0.findOne(n => n.name === 'Button/Add').effects),
    yellow: cp(row0.findOne(n => n.name === 'Price').fills),
    white: cp(row0.findAllWithCriteria({ types: ['TEXT'] })[0].fills),
    grey: cp(row0.findOne(n => n.type === 'TEXT' && n.characters.startsWith('You have')).fills),
    green: C('5fe07c'), purple: C('a78bfa'),
  };
  const side = F('09').findOne(n => n.name === 'Categories');
  const TAB_ON = side.children[0], TAB_OFF = side.children[1];

  // icons cloned from anywhere on the page
  const iconSrc = new Map();
  const icon = (parent, nm, size, col, x, y) => {
    if (!iconSrc.has(nm)) iconSrc.set(nm, page.findOne(k => k.type === 'FRAME' && k.name === 'Icon/' + nm && k.width > 10));
    const src = iconSrc.get(nm); if (!src) { log.push('no icon ' + nm); return null; }
    const c = src.clone(); parent.appendChild(c); c.name = 'Icon/' + nm; c.fills = [];
    c.rescale(size / Math.max(c.width, c.height));
    for (const v of c.findAll(k => k.type !== 'FRAME')) { if ('strokes' in v && v.strokes.length) v.strokes = [sol(col)]; if ('fills' in v && Array.isArray(v.fills) && v.fills.length) v.fills = [sol(col)]; }
    c.x = Math.round(x); c.y = Math.round(y); return c;
  };
  const chip = (parent, s, bg, x, y, fs, fg) => {
    const c = rect(parent, 'Chip/' + s, x, y, 10, 10, sol(bg), 0);
    const t = T(c, 'Label', s, BLACK, fs || 13, C(fg || 'ffffff'), 12, 0);
    c.resize(Math.round(t.width + 24), Math.round(t.height + 12)); t.y = 6; c.cornerRadius = Math.round(c.height / 2); return c;
  };
  const card = (parent, name, x, y, w, h, r) => { const c = rect(parent, name, x, y, w, h, null, r === undefined ? 24 : r); c.fills = cp(P.card); c.strokes = cp(P.cardSt); c.strokeWeight = P.cardSW; return c; };
  const inset = (parent, name, x, y, w, h, r) => { const c = rect(parent, name, x, y, w, h, null, r === undefined ? 20 : r); c.fills = cp(P.inset); return c; };
  const pill = (parent, name, label, x, y, w, h, fill, fg, fs, ic) => {
    const b = rect(parent, name, x, y, w, h, null, Math.round(h / 2)); b.fills = Array.isArray(fill) ? cp(fill) : [sol(fill)];
    const t = T(b, 'Label', label, BOLD, fs || 22, C(fg || 'ffffff'), 0, 0); vc(h, t);
    let i = null; if (ic) i = icon(b, ic, Math.round(fs * 1.05 || 22), fg || 'ffffff', 0, 0);
    const tw = (i ? i.width + 10 : 0) + t.width; let sx = Math.round((w - tw) / 2);
    if (i) { i.x = sx; vc(h, i); sx += i.width + 10; } t.x = sx; return b;
  };
  const bar = (parent, name, x, y, w, h, frac, col, ghost) => {
    const tr = inset(parent, name, x, y, w, h, Math.round(h / 2));
    if (ghost) rect(tr, 'Before', 0, 0, Math.round(w * ghost), h, sol('475569'), Math.round(h / 2));
    rect(tr, 'Fill', 0, 0, Math.max(h, Math.round(w * frac)), h, sol(col), Math.round(h / 2)); return tr;
  };
  // a simple drawn phone: body, screen and the fault on it
  const phone = (parent, cx, cy, w, h, edge, kind) => {
    const g = rect(parent, 'Phone', Math.round(cx - w / 2), Math.round(cy - h / 2), w, h, sol('0b0f1a'), Math.round(w * 0.2));
    g.strokes = [sol(edge)]; g.strokeWeight = Math.max(3, Math.round(w / 22)); g.strokeAlign = 'INSIDE';
    const pd = Math.round(w * 0.1), sw = w - 2 * pd, sh = h - 2 * pd;
    const sc = rect(g, 'Screen', pd, pd, sw, sh, sol(kind === 'battery' ? '2a1016' : '141b2d'), Math.round(w * 0.12)); sc.clipsContent = true;
    if (kind === 'new') sc.fills = [{ type: 'GRADIENT_LINEAR', gradientTransform: [[0, 1, 0], [-1, 0, 1]], gradientStops: [{ position: 0, color: { r: 0.6, g: 0.47, b: 1, a: 1 } }, { position: 1, color: { r: 0.33, g: 0.55, b: 1, a: 1 } }] }];
    const crack = (sx, sy, s) => {
      const v = figma.createVector(); sc.appendChild(v); v.name = 'Crack';
      const P2 = (a, b) => (sx + a * s).toFixed(1) + ' ' + (sy + b * s).toFixed(1);
      v.vectorPaths = [{ windingRule: 'NONE', data: 'M ' + P2(0, 0) + ' L ' + P2(-0.35, -0.45) + ' M ' + P2(0, 0) + ' L ' + P2(0.4, -0.3) + ' L ' + P2(0.55, -0.55) + ' M ' + P2(0, 0) + ' L ' + P2(0.1, 0.5) + ' L ' + P2(-0.05, 0.9) + ' M ' + P2(0, 0) + ' L ' + P2(-0.45, 0.25) + ' M ' + P2(0.1, 0.5) + ' L ' + P2(0.45, 0.65) }];
      v.fills = []; v.strokes = [sol('e5e7eb')]; v.strokeWeight = Math.max(1.5, w / 40); v.strokeCap = 'ROUND'; v.strokeJoin = 'ROUND';
    };
    const batt = (bx, by, bw) => {
      const bh = Math.round(bw / 2);
      const o = rect(sc, 'Battery', Math.round(bx - bw / 2), Math.round(by - bh / 2), bw, bh, null, Math.round(bh / 4)); o.strokes = [sol('ef4444')]; o.strokeWeight = Math.max(2, Math.round(bw / 14)); o.strokeAlign = 'INSIDE';
      rect(sc, 'Battery Nub', Math.round(bx + bw / 2), Math.round(by - bh / 5), Math.max(2, Math.round(bw / 12)), Math.round(bh * 2 / 5), sol('ef4444'), 1);
      rect(o, 'Charge', Math.round(bw / 7), Math.round(bh / 4), Math.round(bw / 6), Math.round(bh / 2), sol('ef4444'), 2);
    };
    if (kind === 'crack') crack(sw * 0.58, sh * 0.32, sw * 0.9);
    if (kind === 'battery') batt(sw / 2, sh / 2, Math.round(sw * 0.55));
    if (kind === 'two') { crack(sw * 0.6, sh * 0.28, sw * 0.7); batt(sw / 2, sh * 0.78, Math.round(sw * 0.42)); }
    if (kind === 'mystery') { const q = T(sc, 'Mystery', '?', BLACK, Math.round(w * 0.62), null, 0, 0, sw, 'CENTER'); vc(sh, q); }
    if (kind === 'water') { const s = Math.round(sw * 0.3); icon(sc, 'drop', s, '60a5fa', sw * 0.18, sh * 0.25); icon(sc, 'drop', Math.round(s * 1.3), '60a5fa', sw * 0.45, sh * 0.42); icon(sc, 'drop', Math.round(s * 0.8), '60a5fa', sw * 0.22, sh * 0.62); }
    return g;
  };
  // window chrome: keep Header (Title + Close Button) and nothing else
  const strip = (f, title, tabs, on) => {
    const win = f.findOne(n => n.name.endsWith(' Window') && n.type === 'FRAME');
    const body = win.findOne(n => n.name === 'Body'), hd = body.findOne(n => n.name === 'Header');
    for (const c of body.children.slice()) if (c !== hd) c.remove();
    for (const c of hd.children.slice()) if (c.name !== 'Close Button' && c.name !== 'Title') c.remove();
    const tt = hd.findOne(n => n.name === 'Title'); tt.characters = title;
    let x = tt.x + tt.width + 40;
    tabs.forEach((lb, i) => {
      const b = (i === on ? TAB_ON : TAB_OFF).clone(); hd.appendChild(b); b.name = 'Tab/' + lb[0];
      const l = b.findOne(n => n.type === 'TEXT'); l.characters = lb[0]; l.fontSize = 18; l.textAutoResize = 'WIDTH_AND_HEIGHT';
      const w = l.width + 48 + (lb[1] ? 34 : 0); b.resizeWithoutConstraints(w, 44); b.cornerRadius = 22; b.x = x; b.y = 13; l.x = 24; vc(44, l);
      if (lb[1]) { const d = rect(b, 'Badge', Math.round(l.x + l.width + 8), 10, 24, 24, sol('ef4444'), 12); const dt = T(d, 'Label', lb[1], BLACK, 13, null, 0, 0, 24, 'CENTER'); vc(24, dt); }
      x += w + 10;
    });
    return { win, body, hd };
  };

  // ----- 07 Phone Fixed: % next to Perfect/Good, and how long it took -----
  {
    const body = F('07').findOne(n => n.name === 'Results Panel').findOne(n => n.name === 'Body');
    const sp = body.findOne(n => n.name === 'Steps');
    const pct = [96, 100, 95, 70, 94, 91]; // average 91% = the A stamp
    sp.children.filter(n => n.name === 'Result').forEach((r, i) => {
      const ok = pct[i] >= 90, w = ok ? 'Perfect' : 'Good', s = w + '  ' + pct[i] + '%';
      r.characters = s; r.fills = C(ok ? '5fe07c' : 'f5c542'); r.setRangeFills(w.length + 2, s.length, cp(P.white)); r.setRangeFontName(w.length + 2, s.length, BLACK);
    });
    const gr = body.findOne(n => n.name === 'Grade');
    for (const n of gr.children.filter(n => n.name === 'Repair Time')) n.remove();
    const rt = rect(gr, 'Repair Time', 0, 432, 10, 44, null, 22); rt.fills = cp(P.inset);
    const ci = icon(rt, 'clock', 24, 'c9d1e0', 18, 10);
    const tl = T(rt, 'Label', 'Took 2:35', BOLD, 22, P.white, 52, 0); vc(44, tl);
    rt.resizeWithoutConstraints(Math.round(tl.x + tl.width + 20), 44); rt.x = Math.round((gr.width - rt.width) / 2);
    log.push('07 % + time');
  }

  // ----- 09 Buy Parts: no Best/Cheap/Used/Level badges -----
  {
    let n = 0;
    for (const row of pl.children.filter(k => k.name.startsWith('Part Row/'))) {
      for (const c of row.children.filter(k => k.name.startsWith('Chip/'))) { c.remove(); n++; }
      const nm = row.findAllWithCriteria({ types: ['TEXT'] })[0]; nm.y = 18;
      const st = row.findOne(k => k.type === 'TEXT' && (k.characters.startsWith('You have') || k.characters.startsWith('Unlocks')));
      if (st) { st.x = 104; st.y = 56; }
    }
    log.push('09 badges removed ' + n);
  }

  // ----- 11 / 11b / 11c -----
  const f11 = F('11'), sec = f11.parent;
  for (const f of frames().filter(f => f.name.startsWith('11b ') || f.name.startsWith('11c '))) f.remove();
  const mk = (dx, name) => { const c = f11.clone(); sec.appendChild(c); c.x = f11.x + dx; c.y = f11.y; c.name = name; return c; };
  const shop = mk(0, '11 Bloxytech – Shop (new) – Simple'), mine = mk(2040, '11b Bloxytech – My Phones – Simple'), upg = mk(4080, '11c Upgrades – Simple');
  try {

  // 11 Shop
  {
    const { body } = strip(shop, 'Bloxytech', [['Shop'], ['My phones', '3']], 0);
    let x = 16;
    [['All deals', null], ['Cracked screen', 'ef4444'], ['Battery', 'f59e0b'], ['Water damage', '3b82f6'], ['Mystery', 'a855f7'], ['I can fix it', 'check']].forEach(([s, dot], i) => {
      const c = rect(body, 'Filter/' + s, x, 86, 10, 44, null, 22); c.fills = i === 0 ? cp(P.blue) : cp(P.inset);
      let tx = 20;
      if (dot === 'check') { icon(c, 'check', 18, '5fe07c', 16, 13); tx = 42; } else if (dot) { oval(c, 'Dot', 18, 17, 10, 10, sol(dot)); tx = 38; }
      const t = T(c, 'Label', s, BOLD, 17, i === 0 ? P.white : P.grey, tx, 0); vc(44, t);
      c.resize(Math.round(t.x + t.width + 20), 44); x += c.width + 10;
    });
    const tm = T(body, 'Fresh Deals', 'New deals in 0:54', BOLD, 17, P.grey, 1474, 0, 200, 'RIGHT'); tm.y = 86 + Math.round((44 - tm.height) / 2);
    icon(body, 'clock', 20, '94a3b8', 1674 - tm.width - 30, 98);
    const deals = [
      { b: 'CRACKED', bc: 'ef4444', k: 'crack', e: '3b4a6b', n: 'RoPhone 17', c: 'Midnight', s: 'grandma_rose', ac: 'f472b6', r: '4.8', q: 'Cracked screen. Otherwise works fine!', hi: 'check', ht: 'Screen fix · you have the parts', hc: '5fe07c', p: '$230', w: 'Worth $760 fixed', btn: 'Buy' },
      { b: 'DEAD BATTERY', bc: 'f59e0b', k: 'battery', e: 'f0a3b5', n: 'RoPhone 16', c: 'Rose', s: 'TechDeals', ac: '60a5fa', r: '4.5', q: "Won't hold a charge. Selling cheap!", hi: 'hint', ht: 'Battery swap · order a battery first', hc: 'f5c542', p: '$180', w: 'Worth $560 fixed', btn: 'Buy' },
      { b: 'MYSTERY', bc: 'a855f7', k: 'mystery', e: 'e5e7eb', n: 'RoPhone SE', c: 'White', s: 'xX_Gamer_Xx', ac: 'f59e0b', r: '3.4', q: 'Found it in a drawer. ???', hi: 'target', ht: 'Unknown fault · scan it to find out', hc: 'a78bfa', p: '$95', w: 'Could be worth up to $420', btn: 'Risk it' },
      { b: 'WATER DAMAGE', bc: '3b82f6', k: 'water', e: 'e8c26a', n: 'RoPhone 17 Pro', c: 'Gold', s: 'PhoneFlipper99', ac: '22c55e', r: '4.1', q: 'Fell in the bath. Turns on, then dies.', hi: 'lock', ht: 'Board fix · unlocks at Level 6', hc: '94a3b8', p: '$310', w: 'Worth $980 fixed', btn: 'Buy' },
      { b: '2 PROBLEMS', bc: 'eab308', k: 'two', e: '7dd3b0', n: 'RoPhone 15', c: 'Mint', s: 'bargain_bin', ac: 'a78bfa', r: '3.9', q: 'My kid broke it somehow.', hi: 'check', ht: 'Screen + battery · two jobs, more XP', hc: '5fe07c', p: '$140', w: 'Worth $480 fixed', btn: 'Buy' },
      { b: 'SOLD', bc: '64748b', k: 'sold', e: '6b7280', n: 'RoPhone 16 Mini', c: 'Graphite', s: 'cheapskate', ac: '94a3b8', r: '4.0', q: 'Screen flickers sometimes.', hi: 'clock', ht: 'Bought by another shop 20s ago', hc: '94a3b8', p: '$120', w: 'Worth $400 fixed', btn: 'Sold' },
    ];
    deals.forEach((d, i) => {
      const cw = 542, ch = 317, x0 = 16 + (i % 3) * (cw + 16), y0 = 146 + Math.floor(i / 3) * (ch + 16);
      const cd = card(body, 'Deal/' + d.n + ' ' + d.c, x0, y0, cw, ch);
      const rd = inset(cd, 'Device Render', 14, 14, 160, 289);
      phone(rd, 80, 152, 86, 156, d.e, d.k);
      chip(rd, d.b, d.bc, 10, 10, 12);
      const nm = T(cd, 'Name', d.n, BLACK, 24, P.white, 192, 20);
      T(cd, 'Colour', d.c, SEMI, 16, P.grey, Math.round(nm.x + nm.width + 8), 26);
      const av = oval(cd, 'Seller Avatar', 192, 60, 26, 26, sol(d.ac)); const al = T(cd, 'Seller Initial', d.s[0].toUpperCase(), BLACK, 13, null, 192, 0, 26, 'CENTER'); al.y = 60 + Math.round((26 - al.height) / 2);
      const sn = T(cd, 'Seller', d.s, BOLD, 16, P.grey, 226, 0); sn.y = 60 + Math.round((26 - sn.height) / 2);
      const si = icon(cd, 'star', 18, 'f5c542', sn.x + sn.width + 12, 64);
      const rr = T(cd, 'Rating', d.r, BOLD, 16, C('f5c542'), (si ? si.x + si.width + 4 : sn.x + sn.width + 12), 0); rr.y = sn.y;
      T(cd, 'Quote', '"' + d.q + '"', SEMI, 17, P.white, 192, 100, 334);
      icon(cd, d.hi, 18, d.hc, 192, 160);
      T(cd, 'Hint', d.ht, BOLD, 15, C(d.hc), 218, 160, 310);
      const pr = T(cd, 'Price', d.p, BLACK, 38, P.yellow, 192, 206);
      const wt = T(cd, 'Worth', d.w, SEMI, 15, P.grey, 192, 256, 200);
      const sold = d.k === 'sold', btnFill = sold ? cp(P.inset) : d.btn === 'Risk it' ? C('8b5cf6') : cp(P.blue);
      const b = pill(cd, 'Button/' + d.btn, d.btn, 404, 238, 124, 60, btnFill, sold ? '64748b' : 'ffffff', 22, sold ? null : d.btn === 'Buy' ? 'cart' : null);
      if (!sold) b.effects = cp(P.btnFx);
      if (sold) {
        pr.fills = C('64748b'); pr.textDecoration = 'STRIKETHROUGH';
        for (const k of cd.children) if (k !== b && k.name !== 'Price') k.opacity = 0.55;
        const st = rect(rd, 'Sold Stamp', 22, 128, 116, 46, null, 10); st.strokes = [sol('ef4444')]; st.strokeWeight = 4; st.strokeAlign = 'INSIDE';
        const sl = T(st, 'Label', 'SOLD', BLACK, 26, C('ef4444'), 0, 0, 116, 'CENTER'); vc(46, sl); st.rotation = 14;
      }
    });
    log.push('11 shop');
  }

  // 11b My phones
  {
    const { body } = strip(mine, 'Bloxytech', [['Shop'], ['My phones', '3']], 1);
    [['up', '5fe07c', 'Profit this week', '+$1,240', '5fe07c'], ['phone', '93c5fd', 'Phones sold', '7', 'ffffff'], ['star', 'f5c542', 'Best sale', '+$520', 'f5c542']].forEach(([ic, icol, lb, v, vcol], i) => {
      const t = card(body, 'Stat/' + lb, 16 + i * 358, 86, 346, 96);
      const cc = inset(t, 'Icon Circle', 18, 18, 60, 60, 30); icon(cc, ic, 30, icol, 15, 15);
      T(t, 'Label', lb, BOLD, 16, P.grey, 94, 20); T(t, 'Value', v, BLACK, 30, C(vcol), 94, 42);
    });
    T(body, 'Shop Title', 'In your shop', BOLD, 24, P.white, 16, 200);
    T(body, 'Slots', '3 of 6 shelf slots', BOLD, 16, P.grey, 786, 205, 300, 'RIGHT');
    const rows = [
      { n: 'RoPhone 17', d: 'Midnight · from grandma_rose', e: '3b4a6b', k: 'new', chip: ['✓ FIXED · 98%', '16a34a'], paid: 'Paid $230', act: 'ready' },
      { n: 'RoPhone 16', d: 'Rose · from TechDeals', e: 'f0a3b5', k: 'battery', chip: ['NEEDS A BATTERY', 'd97706'], paid: 'Paid $180', act: ['Fix it', 'wrench', P.blue] },
      { n: 'RoPhone SE', d: 'White · from xX_Gamer_Xx', e: 'e5e7eb', k: 'mystery', chip: ['NOT SCANNED', '7c3aed'], paid: 'Paid $95', act: ['Scan it', 'target', C('8b5cf6')] },
    ];
    rows.forEach((r, i) => {
      const y = 244 + i * 134, rw = card(body, 'Phone Row/' + r.n, 16, y, 1070, 120);
      if (r.act === 'ready') { rw.strokes = C('22c55e'); rw.strokeWeight = 3; rw.strokeAlign = 'INSIDE'; }
      const rd = inset(rw, 'Device Render', 14, 12, 72, 96, 18); phone(rd, 36, 48, 50, 84, r.e, r.k);
      T(rw, 'Name', r.n, BLACK, 24, P.white, 106, 18); T(rw, 'Detail', r.d, SEMI, 16, P.grey, 106, 50);
      const c = chip(rw, r.chip[0], r.chip[1], 106, 76, 13);
      T(rw, 'Paid', r.paid, BOLD, 16, P.grey, Math.round(c.x + c.width + 14), 80);
      if (r.act === 'ready') { const t = T(rw, 'Ready', 'Ready to sell', BLACK, 20, C('5fe07c'), 830, 0, 210, 'RIGHT'); vc(120, t); }
      else { const b = pill(rw, 'Button/' + r.act[0], r.act[0], 860, 32, 180, 56, r.act[2], 'ffffff', 20, r.act[1]); b.effects = cp(P.btnFx); }
    });
    const tip = inset(body, 'Tip', 16, 718, 1070, 66, 33);
    icon(tip, 'hint', 26, 'f5c542', 22, 20);
    const tt = T(tip, 'Label', 'Fix it PERFECT on every step to get the best price!', BOLD, 18, P.white, 62, 0); vc(66, tt);
    // selected phone panel
    const pn = card(body, 'Sell Panel', 1102, 86, 572, 698, 28);
    const rd = inset(pn, 'Device Render', 24, 24, 130, 190, 24); phone(rd, 65, 95, 80, 150, '3b4a6b', 'new');
    chip(pn, 'GOOD AS NEW', '16a34a', 176, 34, 13);
    T(pn, 'Name', 'RoPhone 17', BLACK, 32, P.white, 176, 72); T(pn, 'Detail', 'Midnight · new screen fitted', SEMI, 17, P.grey, 176, 118);
    for (let s = 0; s < 5; s++) icon(pn, 'star', 26, 'f5c542', 176 + s * 32, 156);
    const of = inset(pn, 'Offer', 24, 236, 524, 170, 24);
    T(of, 'Label', 'Bloxytech pays', BOLD, 18, P.grey, 0, 18, 524, 'CENTER');
    T(of, 'Value', '$740', BLACK, 64, P.yellow, 0, 44, 524, 'CENTER');
    const pc = chip(of, '+$510 PROFIT', '16a34a', 0, 126, 14); pc.x = Math.round((524 - pc.width) / 2);
    [['You paid', '$230', P.white], ['Parts used (screen)', '$0 · had it', P.white], ['Repair quality', '98% · Perfect', C('5fe07c')], ['XP for selling', '+60 XP', P.purple]].forEach(([l, v, vf], i) => {
      const y = 426 + i * 36; T(pn, 'Row Label', l, SEMI, 17, P.grey, 28, y); T(pn, 'Row Value', v, BLACK, 17, vf, 300, y, 244, 'RIGHT');
    });
    const sb = pill(pn, 'Button/Sell', 'Sell for $740', 24, 576, 524, 64, C('22c55e'), 'ffffff', 26, 'cash'); sb.effects = cp(P.btnFx);
    pill(pn, 'Button/Keep', 'Keep it', 24, 652, 256, 36, cp(P.inset), 'c9d1e0', 17);
    pill(pn, 'Button/Display', 'Put on display', 292, 652, 256, 36, cp(P.inset), 'c9d1e0', 17);
    log.push('11b my phones');
  }

  // 11c Upgrades
  {
    const { win, body, hd } = strip(upg, 'Upgrades', [['All'], ['Tools'], ['Workstation'], ['Shop']], 0);
    win.name = 'Upgrades Window';
    const lp = inset(hd, 'Level Pill', 1030, 13, 430, 44, 22);
    icon(lp, 'rank', 24, 'a78bfa', 14, 10);
    const lt = T(lp, 'Label', 'Level 4', BLACK, 17, P.white, 46, 0); vc(44, lt);
    const lb = bar(lp, 'XP Bar', 128, 17, 130, 10, 0.8, '8b5cf6'); lb.fills = C('0b1220');
    const lx = T(lp, 'XP', '2,085 / 2,600 XP', BOLD, 15, P.grey, 270, 0); vc(44, lx);
    const ups = [
      { cat: 'TOOL', n: 'Pro Screwdriver', ic: 'driver', col: '3b82f6', lv: 3, of: 5, next: 'Next: screws come out 25% faster', price: '$900' },
      { cat: 'WORKSTATION', n: 'Heat Pad', ic: 'heat', col: 'ef4444', lv: 2, of: 5, next: 'Next: glue softens in 4.5s (was 6s)', price: '$1,800', sel: 1 },
      { cat: 'TOOL', n: 'Precision Pick', ic: 'pick', col: '64748b', lv: 3, of: 3, next: 'Cables unclip with a wider perfect zone', max: 1 },
      { cat: 'WORKSTATION', n: 'Phone Scanner', ic: 'target', col: '06b6d4', lv: 1, of: 3, next: "Next: shows a mystery phone's fault before you buy", price: '$2,500' },
      { cat: 'SHOP', n: 'Bigger Shelves', ic: 'shelf', col: '22c55e', lv: 2, of: 4, next: 'Next: hold 40 parts (was 30)', price: '$1,200' },
      { cat: 'SHOP', n: 'Second Workbench', ic: 'bench', col: '475569', lv: 0, of: 1, next: 'Fix two phones at once and serve more customers', lock: 'Unlocks at Level 5' },
    ];
    ups.forEach((u, i) => {
      const cw = 346, ch = 347, x0 = 16 + (i % 3) * (cw + 16), y0 = 86 + Math.floor(i / 3) * (ch + 16);
      const cd = card(body, 'Upgrade/' + u.n, x0, y0, cw, ch);
      if (u.sel) { cd.strokes = C('f5b731'); cd.strokeWeight = 4; cd.strokeAlign = 'INSIDE'; chip(cd, 'CAN BUY', '16a34a', 244, 18, 12); }
      const cc = rect(cd, 'Icon Circle', 18, 18, 64, 64, sol(u.col), 32); icon(cc, u.ic, 34, 'ffffff', 15, 15);
      T(cd, 'Category', u.cat, BLACK, 12, P.grey, 96, 26);
      T(cd, 'Name', u.n, BLACK, 22, P.white, 96, 44, 236);
      const sw = (310 - (u.of - 1) * 8) / u.of;
      for (let k = 0; k < u.of; k++) rect(cd, 'Pip', Math.round(18 + k * (sw + 8)), 104, Math.round(sw), 10, k < u.lv ? sol(u.max ? '5fe07c' : 'f5b731') : sol('2a3550'), 5);
      T(cd, 'Level', u.lock ? 'Not built yet' : 'Level ' + u.lv + ' of ' + u.of, BOLD, 16, u.max ? C('5fe07c') : P.white, 18, 128);
      T(cd, 'Next', u.next, SEMI, 17, P.grey, 18, 160, 310);
      if (u.max) pill(cd, 'Button/Maxed', 'MAXED', 18, 275, 310, 54, cp(P.inset), '5fe07c', 20, 'check');
      else if (u.lock) pill(cd, 'Button/Locked', u.lock, 18, 275, 310, 54, cp(P.inset), '94a3b8', 17, 'lock');
      else { const b = pill(cd, 'Button/Buy', u.price, 18, 275, 310, 54, C('f5b731'), '1b2233', 22, 'cash'); b.effects = cp(P.btnFx); }
    });
    // detail panel for the selected upgrade
    const pn = card(body, 'Upgrade Detail', 1102, 86, 572, 710, 28);
    const cc = rect(pn, 'Icon Circle', 24, 24, 96, 96, sol('ef4444'), 48); icon(cc, 'heat', 52, 'ffffff', 22, 22);
    T(pn, 'Name', 'Heat Pad', BLACK, 34, P.white, 140, 30);
    const l1 = chip(pn, 'LV 2', '334155', 140, 82, 15);
    icon(pn, 'right', 22, '94a3b8', l1.x + l1.width + 10, 86);
    chip(pn, 'LV 3', 'd97706', l1.x + l1.width + 42, 82, 15);
    T(pn, 'About', 'Softens screen glue so it lifts off cleanly. A hotter pad means less waiting on every screen job.', SEMI, 18, P.grey, 24, 146, 524);
    [['Glue softening time', '6.0s → 4.5s', 0.8, 0.6], ['Screen job time', '48s → 45s', 0.8, 0.75]].forEach(([l, v, a, b], i) => {
      const y = 250 + i * 86;
      T(pn, 'Stat Label', l, BOLD, 18, P.white, 24, y); T(pn, 'Stat Value', v, BLACK, 18, C('5fe07c'), 300, y, 248, 'RIGHT');
      bar(pn, 'Stat Bar', 24, y + 36, 524, 14, b, '22c55e', a);
    });
    T(pn, 'Unlocks Label', 'Also unlocks', BOLD, 17, P.grey, 24, 432);
    T(pn, 'Unlocks', 'Back glass repairs', BLACK, 17, C('f5b731'), 248, 432, 300, 'RIGHT');
    T(pn, 'Note Left', 'Works straight away', SEMI, 16, P.grey, 24, 588);
    T(pn, 'Note Right', "You'll have $10,680 left", SEMI, 16, P.grey, 248, 588, 300, 'RIGHT');
    const ub = pill(pn, 'Button/Upgrade', 'Upgrade for $1,800', 24, 618, 524, 68, C('f5b731'), '1b2233', 26, 'up'); ub.effects = cp(P.btnFx);
    log.push('11c upgrades');
  }

  } catch (e) { shop.remove(); mine.remove(); upg.remove(); throw e; }
  // swap the rebuilt 11 in, grow the section for 11b/11c
  f11.remove(); shop.name = '11 Bloxytech – Shop – Simple';
  sec.resizeWithoutConstraints(Math.max(sec.width, upg.x + upg.width + 100), sec.height);
  for (const k of ['07', '09', '11', '11b', '11c']) { const f = F(k); await post('fix5_' + k + '.png', await f.exportAsync({ format: 'PNG', constraint: { type: 'SCALE', value: 0.75 } })); }
  await post('fix5_log.json', JSON.stringify(log));
  return 'Fixes5: ' + log.join(', ');
}
// Polish after fixes5: filled stars, timer icon next to its text, the two iPhone 12 screen rows told apart.
async function polish5() {
  const page = figma.root.children.find(p => p.name === SIMPLE_PAGE);
  await page.loadAsync(); await figma.setCurrentPageAsync(page);
  const fr = k => page.findOne(n => n.type === 'FRAME' && n.parent.type === 'SECTION' && n.name.startsWith(k + ' '));
  const fonts = new Map();
  for (const k of ['09', '11', '11b']) for (const t of fr(k).findAllWithCriteria({ types: ['TEXT'] })) for (const seg of t.getStyledTextSegments(['fontName'])) fonts.set(seg.fontName.family + '|' + seg.fontName.style, seg.fontName);
  await Promise.all([...fonts.values()].map(fn => figma.loadFontAsync(fn)));
  let stars = 0;
  for (const k of ['11', '11b']) for (const s of fr(k).findAll(n => n.name === 'Icon/star')) { for (const v of s.findAll(n => n.type === 'VECTOR')) v.fills = [sol('f5c542')]; stars++; }
  const f11 = fr('11'), tm = f11.findOne(n => n.name === 'Fresh Deals'), ck = tm.parent.children.find(n => n.name === 'Icon/clock');
  tm.textAutoResize = 'WIDTH_AND_HEIGHT'; tm.x = 1674 - Math.round(tm.width); if (ck) ck.x = tm.x - 28;
  const r2 = fr('09').findOne(n => n.name === 'Part Row/iPhone 12 screen Aftermarket');
  if (r2) r2.findAllWithCriteria({ types: ['TEXT'] })[0].characters = 'iPhone 12 cheap screen';
  for (const k of ['09', '11', '11b']) await post('pol5_' + k + '.png', await fr(k).exportAsync({ format: 'PNG', constraint: { type: 'SCALE', value: 0.75 } }));
  return 'Polish5: stars ' + stars + ', timer, row2 ' + !!r2;
}
// 2026-11-02: My phones - the "Sell for $740" button becomes a price slider with "Sells in 0:30" under it.
async function priceSlider() {
  const page = figma.root.children.find(p => p.name === SIMPLE_PAGE);
  await page.loadAsync(); await figma.setCurrentPageAsync(page);
  const f = page.findOne(n => n.type === 'FRAME' && n.parent.type === 'SECTION' && n.name.startsWith('11b '));
  const pn = f.findOne(n => n.name === 'Sell Panel');
  const fonts = new Map();
  for (const t of pn.findAllWithCriteria({ types: ['TEXT'] })) for (const seg of t.getStyledTextSegments(['fontName'])) fonts.set(seg.fontName.family + '|' + seg.fontName.style, seg.fontName);
  await Promise.all([...fonts.values()].map(fn => figma.loadFontAsync(fn)));
  const has = st => [...fonts.values()].find(x => x.family === 'Montserrat' && x.style === st);
  const BOLD = has('Bold'), BLACK = has('Black') || BOLD, SEMI = has('SemiBold') || BOLD;
  const sb = pn.findOne(n => n.name === 'Button/Sell'); if (sb) sb.remove();
  for (const n of pn.children.filter(n => n.name === 'Price Slider')) n.remove();
  const of = pn.findOne(n => n.name === 'Offer'); of.findOne(n => n.name === 'Label').characters = 'Your price';
  const inset = cp(of.fills);
  const grey = cp(pn.findOne(n => n.name === 'Row Label').fills);
  const sl = rect(pn, 'Price Slider', 24, 570, 524, 74, null, 0);
  const frac = (740 - 400) / (900 - 400), w = 524;
  const tr = rect(sl, 'Track', 0, 14, w, 14, null, 7); tr.fills = inset;
  rect(tr, 'Fill', 0, 0, Math.round(w * frac), 14, sol('22c55e'), 7);
  const th = rect(sl, 'Thumb', Math.round(w * frac - 19), 2, 38, 38, sol('ffffff'), 19);
  th.strokes = [sol('22c55e')]; th.strokeWeight = 5; th.strokeAlign = 'INSIDE';
  th.effects = [{ type: 'DROP_SHADOW', color: { r: 0, g: 0, b: 0, a: 0.35 }, offset: { x: 0, y: 3 }, radius: 6, spread: 0, visible: true, blendMode: 'NORMAL' }];
  const lo = text(sl, 'Min', '$400', BOLD, 15, 'ffffff', 0, 50); lo.fills = cp(grey);
  const hi = text(sl, 'Max', '$900', BOLD, 15, 'ffffff', 0, 50, w, 'RIGHT'); hi.fills = cp(grey);
  const st = text(sl, 'Sells In', 'Sells in 0:30', BLACK, 18, 'ffffff', 0, 48, w, 'CENTER');
  await post('slider_11b.png', await f.exportAsync({ format: 'PNG', constraint: { type: 'SCALE', value: 0.75 } }));
  await post('slider_panel.png', await pn.exportAsync({ format: 'PNG', constraint: { type: 'SCALE', value: 1.5 } }));
  return 'Slider added';
}
// 2026-11-02: My phones - no Keep it / Put on display; "Sells in 0:30" big under the slider to fill the space.
async function sliderOnly() {
  const page = figma.root.children.find(p => p.name === SIMPLE_PAGE);
  await page.loadAsync(); await figma.setCurrentPageAsync(page);
  const f = page.findOne(n => n.type === 'FRAME' && n.parent.type === 'SECTION' && n.name.startsWith('11b '));
  const pn = f.findOne(n => n.name === 'Sell Panel'), sl = pn.findOne(n => n.name === 'Price Slider');
  for (const t of pn.findAllWithCriteria({ types: ['TEXT'] })) for (const seg of t.getStyledTextSegments(['fontName'])) await figma.loadFontAsync(seg.fontName);
  for (const n of pn.children.filter(n => n.name === 'Button/Keep' || n.name === 'Button/Display')) n.remove();
  sl.y = 580; sl.resizeWithoutConstraints(524, 104);
  const lo = sl.findOne(n => n.name === 'Min'), hi = sl.findOne(n => n.name === 'Max'), st = sl.findOne(n => n.name === 'Sells In');
  lo.y = 40; hi.y = 40;
  st.characters = 'Sells in 0:30'; st.fontSize = 34; st.y = 58;
  st.fills = [sol('ffffff')]; st.setRangeFills(9, 13, [sol('5fe07c')]);
  await post('slider2_11b.png', await f.exportAsync({ format: 'PNG', constraint: { type: 'SCALE', value: 0.75 } }));
  await post('slider2_panel.png', await pn.exportAsync({ format: 'PNG', constraint: { type: 'SCALE', value: 1.5 } }));
  return 'Slider only, Sells in ' + Math.round(st.y + st.height + sl.y) + ' of ' + Math.round(pn.height);
}
// 2026-11-02: reusable "Are you sure? Yes / No" popup. Component (text properties) on frame 03b in Components,
// shown in use over My phones on frame 11d. Rerun-safe: both frames are rebuilt each run.
async function confirmPopup() {
  const page = figma.root.children.find(p => p.name === SIMPLE_PAGE);
  await page.loadAsync(); await figma.setCurrentPageAsync(page);
  const frames = () => { const a = []; for (const s of page.children) if (s.type === 'SECTION') for (const f of s.children) if (f.type === 'FRAME') a.push(f); return a; };
  const F = k => frames().find(f => f.name.startsWith(k + ' '));
  for (const k of ['11d', '03b']) { const old = F(k); if (old) old.remove(); }
  const f11b = F('11b'), f03 = F('03');
  const fonts = new Map();
  for (const t of f11b.findAllWithCriteria({ types: ['TEXT'] })) for (const seg of t.getStyledTextSegments(['fontName'])) fonts.set(seg.fontName.family + '|' + seg.fontName.style, seg.fontName);
  await Promise.all([...fonts.values()].map(fn => figma.loadFontAsync(fn)));
  const has = st => [...fonts.values()].find(x => x.family === 'Montserrat' && x.style === st);
  const BOLD = has('Bold'), BLACK = has('Black') || BOLD, SEMI = has('SemiBold') || BOLD;
  const row0 = F('09').findOne(n => n.name.startsWith('Part Row/'));
  const P = { card: cp(row0.fills), inset: cp(row0.findOne(n => n.name === 'Part Render').fills), btnFx: cp(row0.findOne(n => n.name === 'Button/Add').effects),
    grey: cp(row0.findOne(n => n.type === 'TEXT' && n.characters.startsWith('You have')).fills) };
  const win = f11b.findOne(n => n.name.endsWith(' Window'));
  const vc = (box, n) => { n.y = Math.round((box - n.height) / 2); };

  // component frame 03b
  const s03 = f03.parent;
  const cf = figma.createFrame(); s03.appendChild(cf); cf.name = '03b Confirm Popup – Component – Simple'; cf.resize(1920, 1080); cf.x = f03.x + 2040; cf.y = f03.y; cf.fills = [sol('0e1526')];
  s03.resizeWithoutConstraints(Math.max(s03.width, cf.x + 1920 + 100), s03.height);
  const W = 560, H = 370;
  const comp = figma.createComponent(); cf.appendChild(comp); comp.name = 'Confirm Popup'; comp.resize(W, H); comp.x = 60; comp.y = 300;
  comp.fills = cp(P.card); comp.cornerRadius = 28; comp.strokes = cp(win.strokes); comp.strokeWeight = win.strokeWeight; comp.strokeAlign = 'INSIDE'; comp.effects = cp(win.effects); comp.clipsContent = false;
  const ic = rect(comp, 'Icon Circle', (W - 88) / 2, 30, 88, 88, sol('3b82f6'), 44);
  const q = text(ic, 'Icon', '?', BLACK, 52, 'ffffff', 0, 0, 88, 'CENTER'); vc(88, q);
  const tt = text(comp, 'Title', 'Are you sure?', BLACK, 34, 'ffffff', 0, 136, W, 'CENTER');
  const ms = text(comp, 'Message', 'Sell RoPhone 17 for $740?', SEMI, 22, 'ffffff', 40, 188, W - 80, 'CENTER'); ms.fills = cp(P.grey);
  const btn = (name, label, x, fill) => {
    const b = rect(comp, name, x, 270, 230, 68, null, 34); b.fills = fill; b.effects = cp(P.btnFx);
    const l = text(b, 'Label', label, BLACK, 26, 'ffffff', 0, 0, 230, 'CENTER'); vc(68, l); return l;
  };
  const nl = btn('Button/No', 'No', 40, cp(P.inset)), yl = btn('Button/Yes', 'Yes', 290, [sol('22c55e')]);
  const K = {
    title: comp.addComponentProperty('Title', 'TEXT', 'Are you sure?'),
    msg: comp.addComponentProperty('Message', 'TEXT', 'Sell RoPhone 17 for $740?'),
    yes: comp.addComponentProperty('Yes label', 'TEXT', 'Yes'),
    no: comp.addComponentProperty('No label', 'TEXT', 'No'),
  };
  tt.componentPropertyReferences = { characters: K.title }; ms.componentPropertyReferences = { characters: K.msg };
  yl.componentPropertyReferences = { characters: K.yes }; nl.componentPropertyReferences = { characters: K.no };
  comp.description = 'Reusable Yes/No confirm popup. Change Title, Message and button labels in the instance; recolour Icon Circle and Button/Yes per action (green = good, red = delete or lose something).';
  const cap = (s, x) => { const t = text(cf, 'Caption', s, BLACK, 18, 'ffffff', x, 250, W, 'LEFT'); t.fills = cp(P.grey); };
  cap('MAIN COMPONENT', 60);
  const inst = (parent, props, col, x, y) => {
    const i = comp.createInstance(); parent.appendChild(i); i.x = x; i.y = y;
    i.setProperties({ [K.title]: props[0], [K.msg]: props[1], [K.yes]: props[2], [K.no]: props[3] });
    if (col) { i.findOne(n => n.name === 'Icon Circle').fills = [sol(col)]; i.findOne(n => n.name === 'Button/Yes').fills = [sol(col)]; }
    return i;
  };
  cap('EXAMPLE · DELETE', 680); inst(cf, ['Are you sure?', 'Delete RoPhone SE? You can\'t get it back.', 'Yes, delete', 'No'], 'ef4444', 680, 300);
  cap('EXAMPLE · BUY', 1300); inst(cf, ['Are you sure?', 'Buy Heat Pad Lv 3 for $1,800?', 'Yes', 'No'], null, 1300, 300);

  // in use: over My phones
  const sec = f11b.parent;
  const ex = f11b.clone(); sec.appendChild(ex); ex.name = '11d Confirm Sell – Simple'; ex.x = f11b.x + 4080; ex.y = f11b.y;
  sec.resizeWithoutConstraints(Math.max(sec.width, ex.x + 1920 + 100), sec.height);
  const dim = rect(ex, 'Popup Dim', 0, 0, 1920, 1080, { type: 'SOLID', color: { r: 0, g: 0, b: 0 }, opacity: 0.55 }, 0);
  inst(ex, ['Are you sure?', 'Sell RoPhone 17 for $740?', 'Yes', 'No'], null, (1920 - W) / 2, (1080 - H) / 2);

  await post('confirm_03b.png', await cf.exportAsync({ format: 'PNG', constraint: { type: 'SCALE', value: 0.75 } }));
  await post('confirm_11d.png', await ex.exportAsync({ format: 'PNG', constraint: { type: 'SCALE', value: 0.75 } }));
  return 'Confirm popup: component + 2 examples + 11d';
}
// 2026-11-02 v2, perigrade's format: icon tile, title, message, details box (2 rows), Cancel + action button, small note.
// Component set "Confirm Popup" with Type = Danger / Normal. Auto layout, so hiding details or the note shrinks the card.
async function confirmPopup2() {
  const page = figma.root.children.find(p => p.name === SIMPLE_PAGE);
  await page.loadAsync(); await figma.setCurrentPageAsync(page);
  const frames = () => { const a = []; for (const s of page.children) if (s.type === 'SECTION') for (const f of s.children) if (f.type === 'FRAME') a.push(f); return a; };
  const F = k => frames().find(f => f.name.startsWith(k + ' '));
  for (const k of ['11d', '03b']) { const old = F(k); if (old) old.remove(); }
  const f11b = F('11b'), f03 = F('03');
  const fonts = new Map();
  for (const t of f11b.findAllWithCriteria({ types: ['TEXT'] })) for (const seg of t.getStyledTextSegments(['fontName'])) fonts.set(seg.fontName.family + '|' + seg.fontName.style, seg.fontName);
  await Promise.all([...fonts.values()].map(fn => figma.loadFontAsync(fn)));
  const has = st => [...fonts.values()].find(x => x.family === 'Montserrat' && x.style === st);
  const BOLD = has('Bold'), BLACK = has('Black') || BOLD, SEMI = has('SemiBold') || BOLD;
  const row0 = F('09').findOne(n => n.name.startsWith('Part Row/'));
  const P = { card: cp(row0.fills), inset: cp(row0.findOne(n => n.name === 'Part Render').fills), btnFx: cp(row0.findOne(n => n.name === 'Button/Add').effects),
    grey: cp(row0.findOne(n => n.type === 'TEXT' && n.characters.startsWith('You have')).fills) };
  const win = f11b.findOne(n => n.name.endsWith(' Window'));
  const W = 520, RED = 'e25c5c', BLUE = '3b82f6', GREEN = '22c55e', LGREEN = '5fe07c', YEL = 'f5c542';
  const recol = (fx, h) => fx.map(e => e.color ? Object.assign({}, e, { color: Object.assign({}, hexc(h), { a: e.color.a }) }) : e);
  const AL = (parent, name, dir, gap, fill, r) => {
    const n = figma.createFrame(); parent.appendChild(n); n.name = name; n.layoutMode = dir; n.itemSpacing = gap || 0;
    n.fills = fill || []; n.cornerRadius = r || 0; n.clipsContent = false; n.primaryAxisSizingMode = 'AUTO'; n.counterAxisSizingMode = 'AUTO'; return n;
  };
  const pad = (n, x, y) => { n.paddingLeft = x; n.paddingRight = x; n.paddingTop = y; n.paddingBottom = y; };
  const FT = (parent, name, s, font, fs, fills, align) => { const t = text(parent, name, s, font, fs, 'ffffff', 0, 0, 0, align); t.fills = cp(fills); t.layoutSizingHorizontal = 'FILL'; t.textAutoResize = 'HEIGHT'; return t; };
  const HT = (parent, name, s, font, fs, fills) => { const t = text(parent, name, s, font, fs, 'ffffff', 0, 0, 0, 'LEFT'); t.fills = cp(fills); return t; };
  const C = h => [sol(h)];
  const boldPart = (t, part) => { const i = t.characters.indexOf(part); if (i < 0) return; t.setRangeFontName(i, i + part.length, BOLD); t.setRangeFills(i, i + part.length, C('ffffff')); };

  // frame 03b
  const s03 = f03.parent;
  const cf = figma.createFrame(); s03.appendChild(cf); cf.name = '03b Confirm Popup – Component – Simple'; cf.resize(1920, 1080); cf.x = f03.x + 2040; cf.y = f03.y; cf.fills = C('0e1526');
  s03.resizeWithoutConstraints(Math.max(s03.width, cf.x + 1920 + 100), s03.height);

  // icon components (swap them with the Icon property)
  const ico = name => { const c = figma.createComponent(); cf.appendChild(c); c.name = 'Confirm Icon/' + name; c.resize(56, 56); c.fills = []; c.clipsContent = false; return c; };
  const iBox = ico('Box');
  rect(iBox, 'Body', 7, 22, 42, 28, sol('c98a4b'), 4); rect(iBox, 'Lid', 4, 13, 48, 13, sol('e3a764'), 3); rect(iBox, 'Tape', 24, 13, 8, 37, sol('f4dcaa'), 1);
  const iPhone = ico('Phone');
  const pb = rect(iPhone, 'Body', 14, 3, 28, 50, sol('0b0f1a'), 8); pb.strokes = C('ffffff'); pb.strokeWeight = 3; pb.strokeAlign = 'INSIDE';
  rect(pb, 'Screen', 6, 7, 16, 34, sol('8b7bff'), 3);
  const iUp = ico('Upgrade');
  const av = figma.createVector(); iUp.appendChild(av); av.name = 'Arrow';
  av.vectorPaths = [{ windingRule: 'NONE', data: 'M 28 48 L 28 12 M 13 27 L 28 12 L 43 27' }];
  av.fills = []; av.strokes = C('ffffff'); av.strokeWeight = 8; av.strokeCap = 'ROUND'; av.strokeJoin = 'ROUND';
  const iTrash = ico('Trash');
  rect(iTrash, 'Lid', 9, 10, 38, 6, sol('ffffff'), 3); rect(iTrash, 'Handle', 22, 5, 12, 6, sol('ffffff'), 3);
  const tb = rect(iTrash, 'Bin', 13, 19, 30, 32, sol('ffffff'), 5);
  for (const x of [8, 14, 20]) rect(tb, 'Line', x - 1, 6, 3, 20, sol('94a3b8'), 1.5);

  // the two variants
  const def = { title: 'Sell this box?', msg: 'Sell 3 × SE Screen back for half price.', r1l: 'You get back', r1v: '+$33', r2l: 'Shelf after', r2v: '5 / 6 boxes',
    cancel: 'Cancel', action: 'Sell for $33', note: 'This can\'t be undone' };
  const makeVariant = type => {
    const D = type === 'Danger';
    const c = figma.createComponent(); cf.appendChild(c); c.name = 'Type=' + type;
    c.layoutMode = 'VERTICAL'; c.resize(W, 100); c.primaryAxisSizingMode = 'AUTO'; c.counterAxisSizingMode = 'FIXED'; c.counterAxisAlignItems = 'CENTER'; c.itemSpacing = 18; pad(c, 32, 32);
    c.fills = cp(P.card); c.cornerRadius = 28; c.strokes = D ? C(RED) : cp(win.strokes); c.strokeWeight = win.strokeWeight; c.strokeAlign = 'INSIDE';
    c.effects = D ? recol(cp(win.effects), RED) : cp(win.effects); c.clipsContent = false;
    const tile = AL(c, 'Icon Tile', 'HORIZONTAL', 0, C(D ? RED : BLUE), 22); tile.primaryAxisSizingMode = 'FIXED'; tile.counterAxisSizingMode = 'FIXED'; tile.resize(84, 84);
    tile.primaryAxisAlignItems = 'CENTER'; tile.counterAxisAlignItems = 'CENTER';
    tile.effects = [{ type: 'INNER_SHADOW', color: { r: 0, g: 0, b: 0, a: 0.25 }, offset: { x: 0, y: -6 }, radius: 0, spread: 0, visible: true, blendMode: 'NORMAL' }];
    const ii = iBox.createInstance(); tile.appendChild(ii); ii.name = 'Icon';
    const tg = AL(c, 'Text', 'VERTICAL', 8); tg.layoutSizingHorizontal = 'FILL';
    FT(tg, 'Title', def.title, BLACK, 32, C('ffffff'), 'CENTER');
    FT(tg, 'Message', def.msg, SEMI, 20, P.grey, 'CENTER');
    const det = AL(c, 'Details', 'VERTICAL', 12, cp(P.inset), 18); pad(det, 22, 18); det.layoutSizingHorizontal = 'FILL';
    const row = (k, l, v, col) => { const r = AL(det, 'Row ' + k, 'HORIZONTAL', 12); r.layoutSizingHorizontal = 'FILL'; r.primaryAxisAlignItems = 'SPACE_BETWEEN';
      HT(r, 'Row ' + k + ' Label', l, SEMI, 19, P.grey); HT(r, 'Row ' + k + ' Value', v, BLACK, 19, C(col)); };
    row(1, def.r1l, def.r1v, LGREEN); row(2, def.r2l, def.r2v, 'ffffff');
    const br = AL(c, 'Buttons', 'HORIZONTAL', 16); br.layoutSizingHorizontal = 'FILL';
    const btn = (name, label, fill, stroke) => {
      const b = AL(br, name, 'HORIZONTAL', 0, fill, 32); b.counterAxisSizingMode = 'FIXED'; b.resize(100, 64); b.layoutSizingHorizontal = 'FILL';
      b.primaryAxisAlignItems = 'CENTER'; b.counterAxisAlignItems = 'CENTER'; b.effects = cp(P.btnFx);
      if (stroke) { b.strokes = C(stroke); b.strokeWeight = 2; b.strokeAlign = 'INSIDE'; }
      HT(b, name.split('/')[1] + ' Label', label, BLACK, 24, C('ffffff'));
    };
    btn('Button/Cancel', def.cancel, cp(P.inset), '3b4a6e'); btn('Button/Action', def.action, C(D ? RED : GREEN));
    FT(c, 'Note', def.note, SEMI, 16, P.grey, 'CENTER');
    return c;
  };
  const vD = makeVariant('Danger'), vN = makeVariant('Normal');
  const set = figma.combineAsVariants([vD, vN], cf); set.name = 'Confirm Popup';
  vD.x = 40; vD.y = 40; vN.x = W + 80; vN.y = 40;
  set.resizeWithoutConstraints(W * 2 + 120, Math.max(vD.height, vN.height) + 80); set.x = 60; set.y = 150;
  set.fills = C('131c30'); set.cornerRadius = 24; set.strokes = C('9747ff'); set.strokeWeight = 2; set.dashPattern = [10, 6];
  const K = {};
  const addT = (k, name) => { K[k] = set.addComponentProperty(name, 'TEXT', def[k]); };
  addT('title', 'Title'); addT('msg', 'Message'); addT('r1l', 'Row 1 label'); addT('r1v', 'Row 1 value'); addT('r2l', 'Row 2 label'); addT('r2v', 'Row 2 value');
  addT('cancel', 'Cancel label'); addT('action', 'Action label'); addT('note', 'Note');
  K.detOn = set.addComponentProperty('Show details', 'BOOLEAN', true);
  K.noteOn = set.addComponentProperty('Show note', 'BOOLEAN', true);
  K.icon = set.addComponentProperty('Icon', 'INSTANCE_SWAP', iBox.id);
  for (const v of [vD, vN]) {
    const f = n => v.findOne(x => x.name === n);
    f('Title').componentPropertyReferences = { characters: K.title };
    f('Message').componentPropertyReferences = { characters: K.msg };
    f('Row 1 Label').componentPropertyReferences = { characters: K.r1l }; f('Row 1 Value').componentPropertyReferences = { characters: K.r1v };
    f('Row 2 Label').componentPropertyReferences = { characters: K.r2l }; f('Row 2 Value').componentPropertyReferences = { characters: K.r2v };
    f('Cancel Label').componentPropertyReferences = { characters: K.cancel }; f('Action Label').componentPropertyReferences = { characters: K.action };
    f('Note').componentPropertyReferences = { characters: K.note, visible: K.noteOn };
    f('Details').componentPropertyReferences = { visible: K.detOn };
    f('Icon').componentPropertyReferences = { mainComponent: K.icon };
    try { boldPart(f('Message'), '3 × SE Screen'); } catch (_) { }
  }
  set.description = 'Reusable confirm popup. Type: Danger (red, can\'t undo) or Normal (green). Set Title, Message, 2 detail rows, button labels and Note in the instance; swap the Icon; turn off Show details / Show note to hide them. Bold a word in Message with a font override.';
  const cap = (s, x, y) => { const t = text(cf, 'Caption', s, BLACK, 18, 'ffffff', x, y, 0, 'LEFT'); t.fills = cp(P.grey); };
  cap('COMPONENT  ·  TYPE = DANGER (CAN\'T UNDO)  /  NORMAL', 60, 112);

  const inst = (parent, type, props, x, y) => {
    const i = (type === 'Danger' ? vD : vN).createInstance(); parent.appendChild(i);
    const o = {}; for (const k in props) if (k in K) o[K[k]] = props[k];
    i.setProperties(o); i.x = x; i.y = y; return i;
  };
  const style = (i, bold, v1, v2) => {
    const m = i.findOne(n => n.name === 'Message'); m.setRangeFontName(0, m.characters.length, SEMI); m.setRangeFills(0, m.characters.length, cp(P.grey)); if (bold) boldPart(m, bold);
    if (v1) i.findOne(n => n.name === 'Row 1 Value').fills = C(v1); if (v2) i.findOne(n => n.name === 'Row 2 Value').fills = C(v2);
  };
  cap('EXAMPLE  ·  BUY', 1300, 152);
  const eb = inst(cf, 'Normal', { title: 'Buy Heat Pad Lv 3?', msg: 'Makes your Heat Pad work faster.', r1l: 'Costs', r1v: '$1,800', r2l: 'Money after', r2v: '$10,680',
    cancel: 'Cancel', action: 'Buy for $1,800', noteOn: false, icon: iUp.id }, 1300, 190);
  style(eb, 'Heat Pad', YEL, 'ffffff');
  const iy = set.y + set.height + 70;
  cap('ICONS  ·  SWAP WITH THE ICON PROPERTY', 60, iy);
  [iBox, iPhone, iUp, iTrash].forEach((c, k) => { c.x = 60 + k * 100; c.y = iy + 44; });

  // in use: over My phones
  const sec = f11b.parent;
  const ex = f11b.clone(); sec.appendChild(ex); ex.name = '11d Confirm Sell – Simple'; ex.x = f11b.x + 4080; ex.y = f11b.y;
  sec.resizeWithoutConstraints(Math.max(sec.width, ex.x + 1920 + 100), sec.height);
  rect(ex, 'Popup Dim', 0, 0, 1920, 1080, { type: 'SOLID', color: { r: 0, g: 0, b: 0 }, opacity: 0.55 }, 0);
  const es = inst(ex, 'Normal', { title: 'Sell RoPhone 17?', msg: 'Sell RoPhone 17 for your price.', r1l: 'You get', r1v: '+$740', r2l: 'Sells in', r2v: '0:30',
    cancel: 'Cancel', action: 'Sell for $740', noteOn: false, icon: iPhone.id }, 0, 0);
  style(es, 'RoPhone 17', LGREEN, 'ffffff');
  es.x = Math.round((1920 - es.width) / 2); es.y = Math.round((1080 - es.height) / 2);

  await post('confirm2_03b.png', await cf.exportAsync({ format: 'PNG', constraint: { type: 'SCALE', value: 0.75 } }));
  await post('confirm2_11d.png', await ex.exportAsync({ format: 'PNG', constraint: { type: 'SCALE', value: 0.75 } }));
  await post('confirm2_danger.png', await vD.exportAsync({ format: 'PNG', constraint: { type: 'SCALE', value: 1.5 } }));
  return 'Confirm popup v2: set ' + Math.round(set.width) + 'x' + Math.round(set.height) + ', 11d popup ' + Math.round(es.width) + 'x' + Math.round(es.height);
}
// 2026-11-04: Studio spec of every frame on the Simple page, in the FigmaUIBuilder format (see figma-plugin/code.js).
// Differences: instance children are walked too; vectors, stars and small vector-only groups (icons, drawn phones)
// are flattened into PNGs (Roblox has no vectors); ellipses become fully rounded boxes; layer names become
// PascalCase with the role at the end ("Button/Yes" -> "YesButton", "Icon/drop" -> "DropIcon").
const r2s = v => Math.round(v * 100) / 100;
const hexs = c => [c.r, c.g, c.b].map(x => Math.round(x * 255).toString(16).padStart(2, '0')).join('');
function gradSpecS(p) {
  const [[a, b, c]] = p.gradientTransform;
  const rot = Math.round(Math.atan2(b, a) * 180 / Math.PI);
  const gs = [c, a + c, b + c, a + b + c];
  const g0 = Math.min(...gs), g1 = Math.max(...gs), span = (g1 - g0) || 1;
  const stops = p.gradientStops.map(s => ({ t: (s.position - g0) / span, c: s.color }));
  const at = t => {
    if (t <= stops[0].t) return stops[0].c; if (t >= stops[stops.length - 1].t) return stops[stops.length - 1].c;
    for (let i = 0; i < stops.length - 1; i++) { const A = stops[i], B = stops[i + 1]; if (t >= A.t && t <= B.t) { const k = (t - A.t) / ((B.t - A.t) || 1); return { r: A.c.r + (B.c.r - A.c.r) * k, g: A.c.g + (B.c.g - A.c.g) * k, b: A.c.b + (B.c.b - A.c.b) * k, a: A.c.a + (B.c.a - A.c.a) * k }; } }
    return stops[0].c;
  };
  const inner = stops.filter(s => s.t > 0.001 && s.t < 0.999);
  const out = [{ t: 0, c: at(0) }, ...inner, { t: 1, c: at(1) }];
  return { rot, stops: out.map(s => [r2s(s.t * 1000) / 1000, hexs(s.c), r2s(s.c.a)]) };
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
const VECT = new Set(['VECTOR', 'STAR', 'POLYGON', 'LINE', 'BOOLEAN_OPERATION']);
const pascal = s => s.split(/[^A-Za-z0-9]+/).filter(Boolean).map(w => w[0].toUpperCase() + w.slice(1)).join('');
function studioName(n) {
  const raw = n.name.trim();
  const m = raw.match(/^(Button|Icon|Chip|Tab)\s*[\/ ]\s*(.+)$/i);
  if (m) return (pascal(m[2]) || 'X') + m[1][0].toUpperCase() + m[1].slice(1).toLowerCase();
  return pascal(raw) || n.type[0] + n.type.slice(1).toLowerCase();
}
const blurry = n => 'effects' in n && n.effects.some(e => e.visible && (e.type === 'LAYER_BLUR' || ((e.type === 'DROP_SHADOW' || e.type === 'INNER_SHADOW') && e.radius > 0)));
function flattenable(n) {
  if (VECT.has(n.type)) return true;
  // Roblox text has no letter spacing: tracked captions ("NEW STUFF") become pictures
  if (n.type === 'TEXT' && n.letterSpacing !== figma.mixed && n.letterSpacing &&
      ((n.letterSpacing.unit === 'PIXELS' && Math.abs(n.letterSpacing.value) > 0.3) || (n.letterSpacing.unit === 'PERCENT' && Math.abs(n.letterSpacing.value) > 1.5))) return true;
  if (n.type === 'ELLIPSE' && n.arcData && (n.arcData.innerRadius > 0 || n.arcData.endingAngle - n.arcData.startingAngle < 2 * Math.PI - 0.01)) return true; // rings and arcs
  if (n.type === 'TEXT' || Math.max(n.width, n.height) > 320) return false;
  const noText = !('children' in n) || !n.findOne(d => d.type === 'TEXT');
  if (noText && Math.max(n.width, n.height) <= 140 && (blurry(n) || ('children' in n && n.findOne(d => blurry(d))))) return true; // small glowing things
  if (!('children' in n)) return false;
  let vec = false, txt = false;
  for (const d of n.findAll(() => true)) { if (d.type === 'TEXT') txt = true; if (VECT.has(d.type) && d.visible) vec = true; }
  return vec && !txt;
}
const djb = bytes => { let h1 = 5381, h2 = 52711; for (let i = 0; i < bytes.length; i++) { h1 = (h1 * 33) ^ bytes[i]; h2 = (h2 * 33) ^ bytes[i]; } return 'v' + (h1 >>> 0).toString(16) + (h2 >>> 0).toString(16) + bytes.length.toString(16); };
// per-corner radii [tl, tr, br, bl]
function radiiOf(n) {
  if (n.type === 'ELLIPSE') { const r = Math.min(n.width, n.height) / 2; return [r, r, r, r]; }
  if (!('cornerRadius' in n)) return [0, 0, 0, 0];
  if (n.cornerRadius === figma.mixed) return [n.topLeftRadius, n.topRightRadius, n.bottomRightRadius, n.bottomLeftRadius];
  const r = n.cornerRadius || 0; return [r, r, r, r];
}
// radius a box needs at each corner so it never pokes out of a rounded clipping ancestor (Roblox clips square)
function clipRadii(X, Y, W, H, clips) {
  const need = [0, 0, 0, 0];
  for (const c of clips) {
    const d = [[X - c.x, Y - c.y], [(c.x + c.w) - (X + W), Y - c.y], [(c.x + c.w) - (X + W), (c.y + c.h) - (Y + H)], [X - c.x, (c.y + c.h) - (Y + H)]];
    for (let i = 0; i < 4; i++) { const R = c.r[i]; if (!R) continue; const [a, b] = d[i]; if (a < R && b < R) need[i] = Math.max(need[i], R - Math.max(0, Math.max(a, b))); }
  }
  return need.some(v => v > 0.5) ? need.map(r2s) : null;
}
const NONLINEAR = t => t === 'GRADIENT_RADIAL' || t === 'GRADIENT_ANGULAR' || t === 'GRADIENT_DIAMOND';
// can Studio draw this node's own look exactly? (solid or linear gradient, one fill, no shadows)
function needsBake(n) {
  if (n.type === 'TEXT' || !('fills' in n)) return false;
  const fx = ('effects' in n) ? n.effects.filter(e => e.visible !== false && e.type !== 'BACKGROUND_BLUR') : [];
  const fills = Array.isArray(n.fills) ? n.fills.filter(p => p.visible !== false && (p.opacity === undefined || p.opacity > 0)) : [];
  if (fx.length) return true;
  if (n.dashPattern && n.dashPattern.length && n.strokes && n.strokes.length) return true; // Studio strokes can't dash
  if (fills.some(p => NONLINEAR(p.type))) return true;
  if (fills.length > 1) return true;
  return false;
}
async function postImg(ctx, bytes, w, h) {
  const key = djb(bytes);
  if (!ctx.flat.has(key)) { ctx.flat.set(key, [w, h, 'png']); await post('img_' + key + '.png', bytes); }
  return key;
}
// a temporary plain frame with the node's fills, corners and the chosen effects, at the node's place on the page
// (a copy, not the node with its children hidden: hiding children collapses auto-layout frames, 2026-11-04)
function tempLike(n, effects, withStroke) {
  const ell = n.type === 'ELLIPSE';
  const t = ell ? figma.createEllipse() : figma.createFrame(); figma.currentPage.appendChild(t);
  t.resize(Math.max(1, n.width), Math.max(1, n.height)); t.x = n.absoluteTransform[0][2]; t.y = n.absoluteTransform[1][2];
  t.fills = Array.isArray(n.fills) ? n.fills : [];
  if (!ell) { t.clipsContent = false; const r = radiiOf(n); t.topLeftRadius = r[0]; t.topRightRadius = r[1]; t.bottomRightRadius = r[2]; t.bottomLeftRadius = r[3]; }
  if (withStroke && 'strokes' in n && n.strokes.length) {
    t.strokes = n.strokes; t.strokeAlign = n.strokeAlign;
    if (n.strokeWeight !== figma.mixed) t.strokeWeight = n.strokeWeight;
    else if (!ell) { t.strokeTopWeight = n.strokeTopWeight; t.strokeRightWeight = n.strokeRightWeight; t.strokeBottomWeight = n.strokeBottomWeight; t.strokeLeftWeight = n.strokeLeftWeight; }
    if (n.dashPattern && n.dashPattern.length) t.dashPattern = n.dashPattern;
    if (n.strokeJoin !== figma.mixed) t.strokeJoin = n.strokeJoin;
  }
  t.effects = effects; return t;
}
// Picture of the node's own look: its children are made fully transparent (opacity 0, not hidden: hiding them
// collapses auto-layout frames), its own opacity is set to 1, and everything is put back afterwards.
async function bake(n, o, ctx) {
  const ax = n.absoluteTransform[0][2], ay = n.absoluteTransform[1][2];
  const kids = ('children' in n) ? n.children.map(c => [c, c.opacity]) : [];
  const op = n.opacity, effects = n.effects;
  for (const [c] of kids) c.opacity = 0;
  n.opacity = 1;
  const shot = async (maxScale) => {
    const rb = n.absoluteRenderBounds; if (!rb) return null;
    const sc = Math.min(maxScale, 1024 / Math.max(rb.width, rb.height));
    const bytes = await n.exportAsync({ format: 'PNG', constraint: { type: 'SCALE', value: sc } });
    return { hash: await postImg(ctx, bytes, Math.round(rb.width * sc), Math.round(rb.height * sc)), x: r2s(rb.x - ax), y: r2s(rb.y - ay), w: r2s(rb.width), h: r2s(rb.height) };
  };
  try {
    const rb = n.absoluteRenderBounds; if (!rb) return;
    const dashed = n.dashPattern && n.dashPattern.length > 0;
    if (Math.max(rb.width, rb.height) <= 1024) { // the whole look as one picture
      const s = await shot(2); if (!s) return;
      o.bake = Object.assign({ m: 'full' }, s);
      delete o.fills; delete o.strokes; delete o.fx; delete o.sw; delete o.sa;
    } else { // big window: whole look (glow included) as a softer copy behind, a sharper fill picture on top,
      // and the outline as a crisp Studio stroke
      const fx = effects.filter(e => e.visible !== false);
      let sh = null;
      if (fx.some(e => e.type === 'DROP_SHADOW')) sh = await shot(1);
      n.effects = fx.filter(e => e.type === 'INNER_SHADOW');
      const body = await shot(2);
      n.effects = effects;
      if (!body) return;
      o.bake = { m: 'split', body: body.hash, bx: body.x, by: body.y, bw: body.w, bh: body.h };
      if (sh) o.bake.sh = sh;
      delete o.fills; delete o.fx;
      if (dashed) { delete o.strokes; delete o.sw; delete o.sa; }
    }
    ctx.nBaked++;
  } finally {
    if (n.effects !== effects) n.effects = effects;
    n.opacity = op;
    for (const [c, v] of kids) c.opacity = v;
  }
}
// PT: the parent's absoluteTransform. Positions and rotation are in the parent's own (possibly rotated) frame,
// because Studio nests rotations (a rotated stamp's text was turned twice, 2026-11-04).
const absRot = M => Math.atan2(-M[1][0], M[0][0]) * 180 / Math.PI;
async function nodeSpecS(n, PT, ctx, clips) {
  clips = clips || [];
  const T = n.absoluteTransform, w = n.width, h = n.height;
  const px = PT[0][2], py = PT[1][2];
  const ax = T[0][0] * w / 2 + T[0][1] * h / 2 + T[0][2] - px, ay = T[1][0] * w / 2 + T[1][1] * h / 2 + T[1][2] - py;
  const cx = PT[0][0] * ax + PT[1][0] * ay, cy = PT[0][1] * ax + PT[1][1] * ay; // into the parent's frame
  const o = { n: studioName(n), t: n.type, x: r2s(cx - w / 2), y: r2s(cy - h / 2), w: r2s(w), h: r2s(h) };
  const parentTurned = Math.abs(absRot(PT)) > 0.05, selfTurned = Math.abs(absRot(T)) > 0.05;
  if (n.visible === false) o.hid = 1;
  if ('opacity' in n && n.opacity !== 1) o.op = r2s(n.opacity);
  if (flattenable(n) && n.visible !== false && !parentTurned) {
    // a picture of the node, boxed by what it actually draws (strokes stick out of the layer box)
    const rb = n.absoluteRenderBounds; if (!rb || rb.width < 0.5 || rb.height < 0.5) { o.hid = 1; return o; }
    const op = n.opacity; n.opacity = 1;
    const sc = Math.min(2, 1024 / Math.max(rb.width, rb.height));
    const bytes = await n.exportAsync({ format: 'PNG', constraint: { type: 'SCALE', value: sc } });
    n.opacity = op;
    const key = await postImg(ctx, bytes, Math.round(rb.width * sc), Math.round(rb.height * sc));
    o.t = 'FRAME'; o.x = r2s(rb.x - px); o.y = r2s(rb.y - py); o.w = r2s(rb.width); o.h = r2s(rb.height);
    const cr = clipRadii(rb.x, rb.y, rb.width, rb.height, clips); if (cr) o.ccr = cr;
    o.fills = [{ t: 'IMAGE', o: 1, hash: key, mode: 'FIT', sf: 1 }];
    ctx.nFlat++;
    return o;
  }
  let rot = absRot(T) - absRot(PT); if (rot > 180) rot -= 360; if (rot < -180) rot += 360;
  if (Math.abs(rot) > 0.05) o.rot = r2s(rot);
  if ('clipsContent' in n && n.clipsContent) o.clip = 1;
  if ('fills' in n && Array.isArray(n.fills)) { const f = n.fills.map(paintSpecS).filter(Boolean); if (f.length) o.fills = f; f.forEach(p => { if (p.hash) ctx.hashes.add(p.hash); }); }
  if ('strokes' in n && n.strokes.length) {
    const s = n.strokes.map(paintSpecS).filter(Boolean);
    if (s.length && n.strokeWeight !== figma.mixed && n.strokeWeight > 0) { o.strokes = s; o.sw = n.strokeWeight; o.sa = n.strokeAlign; if (n.strokeJoin === 'ROUND') o.sj = 'R'; }
    else if (s.length && n.strokeWeight === figma.mixed) { o.strokes = s; o.sw = n.strokeTopWeight; o.sa = n.strokeAlign; }
  }
  const rr = radiiOf(n);
  if (rr[0] === rr[1] && rr[1] === rr[2] && rr[2] === rr[3]) { if (rr[0] > 0) o.cr = r2s(rr[0]); }
  else o.crs = rr.map(r2s);
  if (n.type !== 'TEXT' && !selfTurned) { const cr = clipRadii(T[0][2], T[1][2], w, h, clips); if (cr) o.ccr = cr; }
  if ('effects' in n && n.effects.length) {
    const fx = n.effects.filter(e => e.visible && (e.type === 'DROP_SHADOW' || e.type === 'INNER_SHADOW'))
      .map(e => ({ t: e.type === 'DROP_SHADOW' ? 'D' : 'I', c: hexs(e.color), a: r2s(e.color.a), x: e.offset.x, y: e.offset.y, r: e.radius, s: e.spread || 0 }));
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
    if (n.fills !== figma.mixed && !n.fills.length) o.hid = 1;
    if (n.fills === figma.mixed) { const f = n.getRangeFills(0, 1).map(paintSpecS).filter(Boolean); if (f.length) o.fills = f; }
    await figma.loadFontAsync(fn);
    const full = n.characters;
    const c1 = n.clone(); figma.currentPage.appendChild(c1); c1.textAutoResize = 'WIDTH_AND_HEIGHT'; const h1 = c1.height, w1 = c1.width;
    let lines = 1;
    if (n.textAutoResize !== 'WIDTH_AND_HEIGHT') { c1.textAutoResize = 'NONE'; c1.resize(Math.max(1, n.width), h1); c1.textAutoResize = 'HEIGHT'; lines = Math.max(1, Math.round(c1.height / h1)); }
    // where Figma wraps: grow the text word by word and note the space before each new line. Those spaces become
    // line breaks, so Roblox wraps at the same words (it wrapped earlier and then shrank the paragraph, 2026-11-04)
    const breaks = new Set();
    if (lines > 1) {
      const ends = []; for (let i = 0; i < full.length; i++) if (full[i] === ' ') ends.push(i); ends.push(full.length);
      let prevL = 1, prevSpace = -1;
      for (const i of ends) {
        c1.characters = full.slice(0, i);
        const L = Math.round(c1.height / h1);
        if (L > prevL) { if (prevSpace >= 0) breaks.add(prevSpace); prevL = L; }
        prevSpace = i;
      }
    }
    o.oneW = r2s(w1); o.lines = lines; o.lineH = r2s(h1);
    c1.remove();
    const brk = (str, start) => breaks.size ? str.split('').map((ch, j) => (ch === ' ' && breaks.has(start + j)) ? '\n' : ch).join('') : str;
    if (breaks.size) o.s = brk(full, 0);
    // mixed colour, weight or strike-through -> Roblox rich text (the first run is the label's own style)
    const segs = n.getStyledTextSegments(['fills', 'fontName', 'textDecoration']);
    const RW = { Black: 'heavy', Heavy: 'heavy', ExtraBold: 'extrabold', Bold: 'bold', SemiBold: 'semibold', Medium: 'medium', Regular: 'regular', Light: 'light' };
    const segCol = s => { const p = (s.fills || []).find(x => x.type === 'SOLID' && x.visible !== false); return p ? hexs(p.color) : null; };
    if (segs.length > 1 || (segs.length === 1 && segs[0].textDecoration === 'STRIKETHROUGH')) {
      const b = segs[0], esc = s => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
      const cs = s => n.textCase === 'UPPER' ? s.toUpperCase() : n.textCase === 'LOWER' ? s.toLowerCase() : s;
      o.rt = segs.map(s => {
        let t = esc(cs(brk(s.characters, s.start))); const at = [];
        if (segCol(s) && segCol(s) !== segCol(b)) at.push('color="#' + segCol(s) + '"');
        if (s.fontName.style !== b.fontName.style) at.push('weight="' + (RW[s.fontName.style.replace(/\s*Italic/, '')] || 'bold') + '"');
        if (at.length) t = '<font ' + at.join(' ') + '>' + t + '</font>';
        if (s.textDecoration === 'STRIKETHROUGH') t = '<s>' + t + '</s>';
        return t;
      }).join('');
    }
  }
  if (!selfTurned && n.visible !== false && !ctx.isRoot && needsBake(n)) await bake(n, o, ctx);
  ctx.isRoot = false;
  if ('children' in n && n.children.length) {
    o.k = [];
    // rounded clipping only tracked in unturned frames (absolute boxes)
    const kc = (!selfTurned && 'clipsContent' in n && n.clipsContent && rr.some(r => r > 0)) ? clips.concat([{ x: T[0][2], y: T[1][2], w, h, r: rr }]) : clips;
    for (const c of n.children) o.k.push(await nodeSpecS(c, T, ctx, kc));
  }
  return o;
}
async function exportStudio() {
  const page = figma.root.children.find(p => p.name === SIMPLE_PAGE);
  await page.loadAsync(); await figma.setCurrentPageAsync(page);
  const fonts = new Map();
  for (const t of page.findAllWithCriteria({ types: ['TEXT'] })) for (const seg of t.getStyledTextSegments(['fontName'])) fonts.set(seg.fontName.family + '|' + seg.fontName.style, seg.fontName);
  await Promise.all([...fonts.values()].map(fn => figma.loadFontAsync(fn)));
  const frames = []; for (const s of page.children) if (s.type === 'SECTION') for (const f of s.children) if (f.type === 'FRAME') frames.push(f);
  frames.sort((a, b) => a.name.localeCompare(b.name, undefined, { numeric: true }));
  const ctx = { hashes: new Set(), flat: new Map(), nFlat: 0, nBaked: 0, isRoot: true }, list = [], used = new Set();
  for (const f of frames) {
    const code = (f.name.match(/^(\d+[a-z]?)\s/) || [, ''])[1];
    let nm = pascal(f.name.replace(/^\d+[a-z]?\s+/, '').replace(/\(.*?\)/g, '').replace(/[–-]\s*Simple\s*$/i, ''));
    while (used.has(nm)) nm += 'X'; used.add(nm);
    const T = f.absoluteTransform;
    ctx.isRoot = true;
    const s = await nodeSpecS(f, T, ctx, []);
    s.n = nm; delete s.fills; delete s.cr; delete s.crs; delete s.fx; delete s.strokes; delete s.bake; // the frame fill is the Figma backdrop, not UI
    await post('spec_' + nm + '.json', JSON.stringify(s));
    // full-size render with the backdrop hidden, to compare with Studio 1:1
    const keepFills = f.fills; f.fills = [{ type: 'SOLID', color: { r: 0x8a / 255, g: 0xa0 / 255, b: 0xb8 / 255 } }];
    await post('render_' + nm + '.png', await f.exportAsync({ format: 'PNG', constraint: { type: 'SCALE', value: 1 } }));
    f.fills = keepFills;
    list.push({ code, name: nm, figma: f.name, w: Math.round(f.width), h: Math.round(f.height) });
  }
  const sizes = {};
  for (const h of ctx.hashes) {
    const img = figma.getImageByHash(h); if (!img) continue;
    const bytes = await img.getBytesAsync(); const sz = await img.getSizeAsync();
    const isJpg = bytes[0] === 0xFF && bytes[1] === 0xD8;
    sizes[h] = [sz.width, sz.height, isJpg ? 'jpg' : 'png'];
    await post('img_' + h + (isJpg ? '.jpg' : '.png'), bytes);
  }
  for (const [k, v] of ctx.flat) sizes[k] = v;
  await post('spec_index.json', JSON.stringify({ screens: list, images: sizes }));
  return 'Studio spec: ' + list.length + ' frames, ' + ctx.hashes.size + ' image fills, ' + ctx.flat.size + ' pictures (' + ctx.nFlat + ' flattened, ' + ctx.nBaked + ' baked looks)';
}
const STEP = exportStudio;
STEP().then(async msg => { await post('result.txt', msg); figma.closePlugin(msg); })
  .catch(async e => { const m = 'ERROR: ' + (e && e.message ? e.message : String(e)) + '\n' + (e && e.stack ? e.stack : ''); try { await post('result.txt', m); } catch (_) { } figma.closePlugin(m.split('\n')[0]); });
