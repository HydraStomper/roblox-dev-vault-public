// HUD Builder: local dev plugin. Builds a 1920x1080 HUD frame from spec.json (layer boxes measured from the
// HTML mockup) in the Chunky Gradient Simulator UI style, with the stud texture as a tiled image fill.
// Files come from the bridge (bridge-server.js) on localhost:8795; a PNG of the result is posted back.
const BR = 'http://localhost:8795/';
const OL = { r: 11 / 255, g: 20 / 255, b: 26 / 255 };
const PAL = { green: ['7cfc00', '3fbf00'], blue: ['27c6ff', '1a8ce8'], purple: ['b02bff', '7a1bd8'], yellow: ['ffd21f', 'f5a300'], red: ['ff5a5a', 'd31212'], orange: ['ffa033', 'f07a10'] };
const INSET = '1e2a2f';
const STUD_PX = 96, STUD_TILE = 230; // one tile = 4x4 studs, shown 96 px wide

const rgb = h => ({ r: parseInt(h.slice(0, 2), 16) / 255, g: parseInt(h.slice(2, 4), 16) / 255, b: parseInt(h.slice(4, 6), 16) / 255 });
const solid = (c, o) => ({ type: 'SOLID', color: c, opacity: o === undefined ? 1 : o });
const grad = (a, b) => ({ type: 'GRADIENT_LINEAR', gradientTransform: [[0, 1, 0], [-1, 0, 1]], gradientStops: [{ position: 0, color: Object.assign(rgb(a), { a: 1 }) }, { position: 1, color: Object.assign(rgb(b), { a: 1 }) }] });
const sh = (type, c, a, x, y) => Object.assign({ type, color: Object.assign({}, c, { a }), offset: { x, y }, radius: 0, spread: 0, visible: true, blendMode: 'NORMAL' }, type === 'DROP_SHADOW' ? { showShadowBehindNode: false } : {});
const WHITE = { r: 1, g: 1, b: 1 }, BLACK = { r: 0, g: 0, b: 0 };
const FX_BOX = [sh('INNER_SHADOW', WHITE, 0.45, 0, 4), sh('INNER_SHADOW', BLACK, 0.18, 0, -5), sh('DROP_SHADOW', OL, 1, 0, 4)];
const FX_BAR = [sh('INNER_SHADOW', BLACK, 0.4, 0, 4), sh('DROP_SHADOW', OL, 1, 0, 4)];
const FX_FILL = [sh('INNER_SHADOW', WHITE, 0.45, 0, 4), sh('INNER_SHADOW', BLACK, 0.18, 0, -5), sh('DROP_SHADOW', OL, 1, 4, 0)];
const TEXT_NAMES = { v: 'ValueLabel', s: 'CaptionLabel', p: 'PriceLabel', Num: 'NumLabel', Name: 'NameLabel', Label: 'Label' };
const ICON_NAMES = { 'cloud.png': 'OxygenIcon', 'water.png': 'WaterIcon', 'shoe.png': 'SpeedIcon', 'cash.png': 'CashIcon', 'fire.png': 'FireIcon', 'human.png': 'SavedIcon', 'hose.png': 'HoseIcon', 'upgrade.png': 'UpgradeBadge' };

const hashes = {};
async function imageHash(name) {
  if (!hashes[name]) {
    const res = await fetch(BR + name);
    if (!res.ok) throw new Error('bridge missing ' + name);
    hashes[name] = figma.createImage(new Uint8Array(await res.arrayBuffer())).hash;
  }
  return hashes[name];
}
const colorOf = cls => Object.keys(PAL).find(k => cls.includes(k));
const parseCss = s => { const m = s.match(/[\d.]+/g).map(Number); return { r: m[0] / 255, g: m[1] / 255, b: m[2] / 255 }; };

async function studFill() { return { type: 'IMAGE', imageHash: await imageHash('stud.png'), scaleMode: 'TILE', scalingFactor: STUD_PX / STUD_TILE }; }

async function build(n, parent, ox, oy, parentId) {
  if (n.cls.includes('Studs')) return; // studs become an image fill on their box
  const x = n.x - ox, y = n.y - oy;
  if (n.tag === 'img') {
    const r = figma.createRectangle(); parent.appendChild(r);
    r.name = n.id || ICON_NAMES[n.src] || n.src.replace('.png', 'Icon');
    r.resize(n.w, n.h); r.x = x; r.y = y;
    r.fills = [{ type: 'IMAGE', imageHash: await imageHash(n.src), scaleMode: 'FIT' }];
    return;
  }
  if (n.text !== undefined) {
    const t = figma.createText(); parent.appendChild(t);
    t.fontName = { family: 'Montserrat', style: n.it ? 'Black Italic' : 'Black' };
    t.characters = n.text; t.fontSize = n.fs;
    t.name = TEXT_NAMES[n.cls.find(c => TEXT_NAMES[c])] || 'Label';
    t.fills = [solid(parseCss(n.col))];
    const thin = n.cls.includes('ts');
    t.strokes = [solid(OL)]; t.strokeWeight = thin ? 2 : 3; t.strokeAlign = 'OUTSIDE'; t.strokeJoin = 'ROUND';
    t.effects = [sh('DROP_SHADOW', OL, 1, 0, thin ? 2 : 3)];
    t.lineHeight = n.text.includes('\n') ? { value: Math.round(n.fs * 1.1), unit: 'PIXELS' } : { value: 100, unit: 'PERCENT' };
    t.textAlignVertical = 'CENTER';
    const centered = n.cls.includes('Label') || n.ta === 'center';
    let bx = x, bw = n.w;
    if (n.cls.includes('Label') && (parentId === 'TimerBar' || parentId === 'TankBar')) { bx += 30; bw -= 30; } // CSS padding-left 30
    if (centered) {
      t.textAlignHorizontal = 'CENTER'; t.textAutoResize = 'NONE'; t.resize(bw, n.h); t.x = bx; t.y = y;
    } else {
      t.textAlignHorizontal = 'LEFT'; t.textAutoResize = 'WIDTH_AND_HEIGHT'; t.x = bx; t.y = Math.round(y + n.h / 2 - t.height / 2);
    }
    return;
  }
  // container
  const f = figma.createFrame(); parent.appendChild(f);
  f.name = n.id || (n.cls.includes('Fill') ? 'Fill' : 'TextGroup');
  f.resize(Math.max(1, n.w), Math.max(1, n.h)); f.x = x; f.y = y; f.fills = []; f.clipsContent = false;
  const c = colorOf(n.cls);
  if (n.cls.includes('box')) {
    f.fills = [grad(PAL[c][0], PAL[c][1]), await studFill()];
    f.strokes = [solid(OL)]; f.strokeWeight = 4; f.strokeAlign = 'INSIDE'; f.cornerRadius = 4; f.effects = FX_BOX;
  } else if (n.cls.includes('bar')) {
    f.fills = [solid(rgb(INSET))];
    f.strokes = [solid(OL)]; f.strokeWeight = 4; f.strokeAlign = 'INSIDE'; f.cornerRadius = 4; f.effects = FX_BAR; f.clipsContent = true;
    f.setPluginData('barColor', c);
  } else if (n.cls.includes('Fill')) {
    const pc = parent.getPluginData('barColor');
    f.fills = [grad(PAL[pc][0], PAL[pc][1]), await studFill()]; f.effects = FX_FILL;
  }
  for (const k of n.k || []) await build(k, f, n.x, n.y, n.id || parentId);
  // the bar's outline must sit above its fill: move the stroke to an overlay frame
  if (n.cls.includes('bar')) {
    const o = figma.createFrame(); f.appendChild(o); o.name = 'Outline'; o.resize(f.width, f.height); o.x = 0; o.y = 0;
    o.fills = []; o.strokes = [solid(OL)]; o.strokeWeight = 4; o.strokeAlign = 'INSIDE'; o.cornerRadius = 4;
    f.strokes = [];
  }
}

async function run() {
  await Promise.all([figma.loadFontAsync({ family: 'Montserrat', style: 'Black' }), figma.loadFontAsync({ family: 'Montserrat', style: 'Black Italic' })]);
  const spec = await (await fetch(BR + 'spec.json')).json();
  const page = figma.currentPage;
  for (const old of page.children.filter(c => c.name === 'HUD')) old.remove();
  const hud = figma.createFrame(); page.appendChild(hud);
  hud.name = 'HUD'; hud.resize(1920, 1080); hud.x = 0; hud.y = 0; hud.clipsContent = true;
  hud.fills = [{ type: 'IMAGE', imageHash: await imageHash('bg_blur.jpg'), scaleMode: 'FILL' }]; // preview backdrop only, not UI
  for (const k of spec.k) await build(k, hud, spec.x, spec.y, 'HUD');
  figma.viewport.scrollAndZoomIntoView([hud]);
  const png = await hud.exportAsync({ format: 'PNG', constraint: { type: 'SCALE', value: 1 } });
  await fetch(BR + 'hud_figma.png', { method: 'POST', body: png });
  let count = 0; hud.findAll(() => { count++; return false; });
  await fetch(BR + 'result.txt', { method: 'POST', body: 'OK ' + count + ' layers' });
  return 'HUD built: ' + count + ' layers';
}

// ---------- Studio import spec (same format as the Aura UI Builder, read by FigmaUIBuilder.luau) ----------
async function post(name, body) { await fetch(BR + name, { method: 'POST', body }); }
const r2 = v => Math.round(v * 100) / 100;
const hex = c => [c.r, c.g, c.b].map(x => Math.round(x * 255).toString(16).padStart(2, '0')).join('');
function gradSpec(p) {
  const [[a, b, c], [d, e, f]] = p.gradientTransform;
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
  }
  if ('cornerRadius' in n) { if (n.cornerRadius === figma.mixed) o.cr = n.topLeftRadius; else if (n.cornerRadius) o.cr = n.cornerRadius; }
  if ('effects' in n && n.effects.length) {
    const fx = n.effects.filter(e => e.visible && (e.type === 'DROP_SHADOW' || e.type === 'INNER_SHADOW'))
      .map(e => ({ t: e.type === 'DROP_SHADOW' ? 'D' : 'I', c: hex(e.color), a: r2(e.color.a), x: e.offset.x, y: e.offset.y, r: e.radius, s: e.spread || 0 }));
    if (fx.length) o.fx = fx;
  }
  if (n.type === 'TEXT') {
    const fn = n.fontName === figma.mixed ? n.getRangeFontName(0, 1) : n.fontName;
    o.s = n.characters; o.ff = fn.family; o.fw = fn.style; o.fs = n.fontSize === figma.mixed ? n.getRangeFontSize(0, 1) : n.fontSize;
    o.ah = n.textAlignHorizontal; o.av = n.textAlignVertical; o.ar = n.textAutoResize;
    if (n.lineHeight !== figma.mixed && n.lineHeight.unit === 'PIXELS') o.lh = n.lineHeight.value;
    await figma.loadFontAsync(fn);
    const c1 = n.clone(); figma.currentPage.appendChild(c1); c1.textAutoResize = 'WIDTH_AND_HEIGHT'; const h1 = c1.height, w1 = c1.width;
    let lines = n.characters.split('\n').length; // explicit line breaks only; these labels never wrap
    o.oneW = r2(w1); o.lines = lines; o.lineH = r2(h1 / lines);
    c1.remove();
  }
  if ('children' in n && n.type !== 'INSTANCE' && n.children.length) {
    const ax = T[0][2], ay = T[1][2]; o.k = [];
    for (const c of n.children) o.k.push(await nodeSpec(c, ax, ay, ctx));
  }
  return o;
}
async function exportSpec() {
  const page = figma.currentPage;
  const screens = page.children.filter(n => n.type === 'FRAME' && Math.round(n.width) === 1920 && Math.round(n.height) === 1080);
  const ctx = { hashes: new Set() }, names = [];
  for (const f of screens) {
    const T = f.absoluteTransform;
    const s = await nodeSpec(f, T[0][2], T[1][2], ctx);
    delete s.fills; // the frame fill is the preview backdrop, not UI
    await post('spec_' + f.name + '.json', JSON.stringify(s));
    names.push(f.name);
  }
  const sizes = {};
  for (const h of ctx.hashes) {
    const img = figma.getImageByHash(h); if (!img) continue;
    const bytes = await img.getBytesAsync(); const sz = await img.getSizeAsync();
    const isJpg = bytes[0] === 0xFF && bytes[1] === 0xD8;
    sizes[h] = [sz.width, sz.height, isJpg ? 'jpg' : 'png'];
    await post('img_' + h + (isJpg ? '.jpg' : '.png'), bytes);
  }
  await post('spec_index.json', JSON.stringify({ screens: names, images: sizes }));
  await post('result.txt', 'SPEC ' + names.join(',') + ' images ' + Object.keys(sizes).length);
  return 'Spec exported: ' + names.join(', ') + ' | images ' + Object.keys(sizes).length;
}

const COMMANDS = { build: run, spec: exportSpec };
(COMMANDS[figma.command] || (async () => 'Unknown command: ' + figma.command))().then(msg => figma.closePlugin(msg)).catch(async e => {
  const msg = 'ERROR: ' + (e && e.message ? e.message : String(e));
  try { await fetch(BR + 'result.txt', { method: 'POST', body: msg }); } catch (_) {}
  figma.closePlugin(msg);
});
