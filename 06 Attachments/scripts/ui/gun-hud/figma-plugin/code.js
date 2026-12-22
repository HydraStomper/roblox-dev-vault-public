// Spec Frame Builder: local dev plugin (no MCP calls). Rebuilds a 1920x1080 frame from the FigmaUIBuilder-format
// spec that gun-hud/build.js measures from hud.html (spec_<Screen>.json + images.json), served by the bridge
// (hud-plugin/bridge-server.js) on localhost:8797. Replaces a frame of the same name on the current page in place.
const BR = 'http://localhost:8797/';
// a screen that took over an older frame: built in that frame's place (RebirthWindow replaced BaseWindow, 2026-11-03)
const REPLACES = { RebirthWindow: 'BaseWindow' };
const OL = { r: 20 / 255, g: 13 / 255, b: 30 / 255 };
const rgb = h => ({ r: parseInt(h.slice(0, 2), 16) / 255, g: parseInt(h.slice(2, 4), 16) / 255, b: parseInt(h.slice(4, 6), 16) / 255 });
let FILES = {};
const hashCache = {};
async function imageHash(file) {
  if (!hashCache[file]) {
    const res = await fetch(BR + file);
    if (!res.ok) throw new Error('bridge missing ' + file);
    hashCache[file] = figma.createImage(new Uint8Array(await res.arrayBuffer())).hash;
  }
  return hashCache[file];
}
async function paints(list) {
  const out = [];
  for (const p of list || []) {
    if (p.t === 'SOLID') out.push({ type: 'SOLID', color: rgb(p.c), opacity: p.o });
    else if (p.t === 'GRADIENT_LINEAR') out.push({ type: 'GRADIENT_LINEAR', gradientTransform: [[1, 0, 0], [0, 1, 0]],
      gradientStops: p.stops.map(s => ({ position: s[0], color: Object.assign(rgb(s[1]), { a: s[2] }) })) });
    else if (p.t === 'IMAGE') out.push({ type: 'IMAGE', imageHash: await imageHash(FILES[p.hash].file), scaleMode: p.mode === 'FIT' ? 'FIT' : 'FILL', opacity: p.o });
  }
  return out;
}
function place(node, n) {
  if (!n.rot) { node.x = n.x; node.y = n.y; return; }
  // spec rotation is Figma's (counter-clockwise); rotate about the box centre
  const a = n.rot * Math.PI / 180, c = Math.cos(a), s = Math.sin(a), cx = n.x + n.w / 2, cy = n.y + n.h / 2;
  node.relativeTransform = [[c, s, cx - (c * n.w / 2 + s * n.h / 2)], [-s, c, cy - (-s * n.w / 2 + c * n.h / 2)]];
}
async function build(n, parent) {
  if (n.t === 'TEXT') {
    const t = figma.createText(); parent.appendChild(t);
    t.fontName = { family: 'Fredoka', style: 'Bold' };
    t.characters = n.s; t.fontSize = n.fs; t.name = n.n;
    t.fills = await paints(n.fills);
    if (n.strokes) { t.strokes = [{ type: 'SOLID', color: OL }]; t.strokeWeight = n.fs <= 28 ? 3 : 4; t.strokeAlign = 'OUTSIDE'; t.strokeJoin = 'ROUND'; }
    if (n.fx) t.effects = [{ type: 'DROP_SHADOW', color: Object.assign({}, OL, { a: 1 }), offset: { x: 0, y: 4 }, radius: 0, spread: 0, visible: true, blendMode: 'NORMAL', showShadowBehindNode: false }];
    t.lineHeight = { value: 100, unit: 'PERCENT' };
    t.textAlignHorizontal = n.ah; t.textAlignVertical = 'CENTER';
    if (n.ar === 'NONE') { t.textAutoResize = 'NONE'; t.resize(n.w, n.h); t.x = n.x; t.y = n.y; }
    else { t.textAutoResize = 'WIDTH_AND_HEIGHT'; t.y = Math.round(n.y + n.h / 2 - t.height / 2); t.x = n.ah === 'RIGHT' ? n.x + n.w - t.width : n.x; }
    return;
  }
  const isRect = n.t === 'RECTANGLE';
  const f = isRect ? figma.createRectangle() : figma.createFrame();
  parent.appendChild(f);
  f.name = n.n;
  f.resize(Math.max(1, n.w), Math.max(1, n.h));
  f.fills = await paints(n.fills);
  if (!isRect) f.clipsContent = n.clip === 1;
  if (n.cr) f.cornerRadius = n.cr;
  if (n.strokes) { f.strokes = await paints(n.strokes); f.strokeWeight = n.sw; f.strokeAlign = n.sa || 'INSIDE'; }
  if (n.fx) f.effects = n.fx.map(e => ({ type: 'DROP_SHADOW', color: Object.assign(rgb(e.c), { a: e.a }), offset: { x: e.x, y: e.y }, radius: e.r || 0, spread: 0, visible: true, blendMode: 'NORMAL', showShadowBehindNode: false }));
  place(f, n);
  for (const k of n.k || []) await build(k, f);
}
async function run(screen) {
  await figma.loadFontAsync({ family: 'Fredoka', style: 'Bold' });
  const spec = await (await fetch(BR + 'spec_' + screen + '.json')).json();
  FILES = await (await fetch(BR + 'images.json')).json();
  const page = figma.currentPage;
  const old = page.children.find(c => c.name === screen && c.type === 'FRAME') ||
    page.children.find(c => c.name === REPLACES[screen] && c.type === 'FRAME');
  const frame = figma.createFrame(); page.appendChild(frame);
  frame.name = screen; frame.resize(1920, 1080); frame.clipsContent = true;
  frame.fills = [{ type: 'IMAGE', imageHash: await imageHash('backdrop.jpg'), scaleMode: 'FILL' }]; // preview backdrop only
  for (const k of spec.k) await build(k, frame);
  if (old) { frame.x = old.x; frame.y = old.y; old.remove(); }
  else { let right = 0; for (const c of page.children) if (c !== frame) right = Math.max(right, c.x + c.width); frame.x = right + 200; frame.y = 0; }
  figma.viewport.scrollAndZoomIntoView([frame]);
  const png = await frame.exportAsync({ format: 'PNG', constraint: { type: 'SCALE', value: 0.5 } });
  await fetch(BR + 'figma_' + screen + '.png', { method: 'POST', body: png });
  let count = 0; frame.findAll(() => { count++; return false; });
  await fetch(BR + 'result.txt', { method: 'POST', body: 'OK ' + screen + ' ' + count + ' layers' + (old ? ' (replaced)' : ' (new)') });
  return screen + ' built: ' + count + ' layers';
}
run(figma.command).then(msg => figma.closePlugin(msg)).catch(async e => {
  const msg = 'ERROR: ' + (e && e.message ? e.message : String(e));
  try { await fetch(BR + 'result.txt', { method: 'POST', body: msg }); } catch (_) {}
  figma.closePlugin(msg);
});
