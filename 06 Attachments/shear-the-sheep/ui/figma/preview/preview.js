// Runs plugin/code.js against a stand-in figma object and writes one HTML page per frame, so the layout can be looked at
// without Figma. It uses the reference frame's real numbers. Text gradients show as their top colour. Run: node preview.js
const fs = require('fs'), path = require('path');
const root = path.join(__dirname, '..', '..', '..');
const order = JSON.parse(fs.readFileSync(path.join(root, 'ui', 'upload_order.json'), 'utf8').replace(/^﻿/, ''));
let uid = 1000;
class N {
  constructor(type) {
    Object.assign(this, { type, id: 'p:' + uid++, name: '', x: 0, y: 0, width: 100, height: 100, fills: [], strokes: [], strokeWeight: 1, strokeAlign: 'INSIDE', effects: [], cornerRadius: 0, opacity: 1, children: [], parent: null, visible: true, clipsContent: false });
  }
  appendChild(c) { if (c.parent) c.parent.children.splice(c.parent.children.indexOf(c), 1); c.parent = this; this.children.push(c); }
  resize(w, h) { this.width = w; this.height = h; }
  remove() { if (this.parent) this.parent.children.splice(this.parent.children.indexOf(this), 1); }
  clone() {
    const c = new N(this.type);
    for (const k of Object.keys(this)) if (!['id', 'children', 'parent'].includes(k)) c[k] = JSON.parse(JSON.stringify(this[k]));
    c.parent = this.parent; if (this.parent) this.parent.children.push(c);
    return c;
  }
}
const V = [[0, 1, 0], [-1, 0, 1]];
const hexc = h => { const n = parseInt(h.slice(1), 16); return { r: (n >> 16 & 255) / 255, g: (n >> 8 & 255) / 255, b: (n & 255) / 255 }; };
const S = (h, o) => ({ type: 'SOLID', color: hexc(h), opacity: o === undefined ? 1 : o });
const Gd = (a, b, oa, ob) => ({ type: 'GRADIENT_LINEAR', gradientTransform: V, gradientStops: [{ position: 0, color: Object.assign(hexc(a), { a: oa === undefined ? 1 : oa }) }, { position: 1, color: Object.assign(hexc(b), { a: ob === undefined ? 1 : ob }) }] });
const DS = (h, y) => ({ type: 'DROP_SHADOW', color: Object.assign(hexc(h), { a: 1 }), offset: { x: 0, y }, radius: 0, spread: 0, visible: true });
const IS = (a, s) => ({ type: 'INNER_SHADOW', color: { r: 1, g: 1, b: 1, a }, offset: { x: 0, y: 0 }, radius: 0, spread: s, visible: true });
function R(name, w, h, o) { const n = new N('RECTANGLE'); n.name = name; n.width = w; n.height = h; Object.assign(n, o); return n; }
function Tx(name, family, size, o) { const n = new N('TEXT'); Object.assign(n, { name, family, fontSize: size, characters: '', textAlignHorizontal: 'LEFT', textAlignVertical: 'CENTER' }, o); return n; }
const kit = new N('FRAME'); kit.id = '22:3';
const O = [S('#FFC300'), S('#FF9500')];
const orange = Gd('#FFC300', '#FF9500');
[
  R('BarStroke', 646, 93, { strokes: [S('#000000')], strokeWeight: 5, strokeAlign: 'OUTSIDE' }),
  R('BarBase', 646, 93, { fills: [S('#2F2F2F')] }),
  R('BarFace', 646, 87, { fills: [Gd('#A3A3A3', '#616161')], strokes: [Gd('#D9D9D9', '#FFFFFF', 1, 0.5)], strokeWeight: 4 }),
  Tx('TitleText', 'Inter', 48, { fills: [S('#FFFFFF')], strokes: [S('#000000')], strokeWeight: 3, effects: [DS('#000000', 2)] }),
  R('Body', 646, 476, { fills: [S('#000000', 0.3)], strokes: [S('#000000')], strokeWeight: 5, strokeAlign: 'OUTSIDE', effects: [IS(0.25, 9), DS('#000000', 3)] }),
  R('Row', 628, 82, { fills: [S('#000000', 0.5)], strokes: [S('#000000')], strokeWeight: 3 }),
  Tx('RowText', 'Inter', 40, { fills: [S('#FFFFFF')], strokes: [S('#000000')], strokeWeight: 3, effects: [DS('#000000', 2)] }),
  R('SliderTrack', 382, 24, { fills: [orange], strokes: [S('#1A1A1A')], strokeWeight: 3, cornerRadius: 3 }),
  R('SliderKnob', 34, 34, { fills: [orange], strokes: [S('#1A1A1A')], strokeWeight: 3, cornerRadius: 3, effects: [IS(0.4, 5)] }),
  R('ToggleTrack', 60, 26, { fills: [S('#000000', 0.8)], strokes: [S('#1A1A1A')], strokeWeight: 3, cornerRadius: 3, effects: [IS(0.25, 6)] }),
  R('ToggleOff', 38, 38, { fills: [Gd('#FA572E', '#FF0000')], strokes: [S('#1A1A1A')], strokeWeight: 3, cornerRadius: 3, effects: [IS(0.4, 5)] }),
  R('ToggleOn', 38, 38, { fills: [Gd('#F3FA2E', '#44FF00')], strokes: [S('#1A1A1A')], strokeWeight: 3, cornerRadius: 3, effects: [IS(0.4, 5)] }),
  R('CloseBg', 56, 57, { fills: [Gd('#FF008C', '#FF0004')], strokes: [Gd('#FFA8A8', '#FFFFFF', 1, 0.5)], strokeWeight: 2 }),
  R('CloseStroke', 56, 57, { strokes: [S('#200000')], strokeWeight: 3, strokeAlign: 'OUTSIDE', effects: [DS('#200000', 2)] }),
  Object.assign(Tx('CloseX', 'Montserrat', 39, { fills: [S('#FFFFFF')], strokes: [S('#590909')], strokeWeight: 3, effects: [DS('#590909', 2)], characters: 'x', textAlignVertical: 'TOP' }), { width: 25, height: 48 }),
  R('BtnBg', 182, 57, { fills: [Gd('#FF008C', '#FF0004'), { type: 'STUDS' }], strokes: [Gd('#FFA8A8', '#FFFFFF', 1, 0.5)], strokeWeight: 2 }),
  R('BtnStroke', 182, 57, { strokes: [S('#200000')], strokeWeight: 3, strokeAlign: 'OUTSIDE', effects: [DS('#200000', 2)] }),
  Tx('BtnText', 'Montserrat', 39, { fills: [S('#FFFFFF')], strokes: [S('#590909')], strokeWeight: 3, effects: [DS('#590909', 2)] }),
].forEach(n => kit.appendChild(n));
const icons = new N('FRAME'); icons.id = '22:22';
order.forEach(o => { const r = R(o.name, 100, 100, { fills: [{ type: 'IMAGE', file: o.path, key: o.name }] }); icons.appendChild(r); });
const pg = new N('PAGE'); pg.id = '22:2';
global.figma = {
  command: process.env.STS_CMD || 'build',
  loadFontAsync: async () => {},
  getNodeByIdAsync: async id => ({ '22:2': pg, '22:3': kit, '22:22': icons })[id],
  setCurrentPageAsync: async () => {},
  createFrame: () => new N('FRAME'),
  createRectangle: () => new N('RECTANGLE'),
  closePlugin: msg => { console.log(msg); render(); },
};
const esc = s => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;');
const css = (c, o) => `rgba(${Math.round(c.r * 255)},${Math.round(c.g * 255)},${Math.round(c.b * 255)},${o})`;
function uri(f) { return 'file:///' + f.replace(/\\/g, '/').replace(/ /g, '%20').replace(/\(/g, '%28').replace(/\)/g, '%29').replace(/'/g, '%27'); }
function layers(fills) {
  const out = [];
  [...fills].reverse().forEach(p => {
    if (p.type === 'SOLID') { const c = css(p.color, p.opacity); out.push(`linear-gradient(${c},${c})`); }
    if (p.type === 'GRADIENT_LINEAR') { const a = p.gradientStops; out.push(`linear-gradient(180deg,${css(a[0].color, a[0].color.a)},${css(a[1].color, a[1].color.a)})`); }
    if (p.type === 'IMAGE') out.push(`url('${uri(p.file)}') center/cover no-repeat`);
    if (p.type === 'STUDS') out.push(`repeating-linear-gradient(90deg,rgba(255,255,255,.10) 0 13px,rgba(255,255,255,0) 13px 23px),repeating-linear-gradient(0deg,rgba(255,255,255,.10) 0 13px,rgba(255,255,255,0) 13px 23px)`);
  });
  return out;
}
function draw(n) {
  if (n.visible === false) return '';
  const st = [`left:${n.x}px`, `top:${n.y}px`, `width:${n.width}px`, `height:${n.height}px`, `opacity:${n.opacity}`];
  if (n.type === 'TEXT') {
    const fam = n.family === 'Inter' ? "'Inter'" : "'Montserrat'", wt = n.family === 'Inter' ? 900 : 800;
    const f = n.fills[0], col = f.type === 'SOLID' ? css(f.color, 1) : css(f.gradientStops[0].color, 1);
    const sc = css(n.strokes[0].color, 1), sw = n.strokeWeight * 2, dy = n.effects[0] ? n.effects[0].offset.y : 0;
    const ai = n.textAlignVertical === 'TOP' ? 'flex-start' : 'center';
    const ja = { LEFT: 'flex-start', CENTER: 'center', RIGHT: 'flex-end' }[n.textAlignHorizontal];
    return `<div class=t style="${st.join(';')};font:${wt} ${n.fontSize}px/1.2 ${fam};color:${col};-webkit-text-stroke:${sw}px ${sc};paint-order:stroke fill;filter:drop-shadow(0 ${dy}px 0 ${sc});display:flex;align-items:${ai};justify-content:${ja};text-align:${n.textAlignHorizontal.toLowerCase()}"><span>${esc(n.characters)}</span></div>`;
  }
  const sh = [];
  (n.strokes || []).forEach(p => {
    const c = p.type === 'SOLID' ? css(p.color, p.opacity) : css(p.gradientStops[0].color, 0.9);
    sh.push((n.strokeAlign === 'OUTSIDE' ? '' : 'inset ') + `0 0 0 ${n.strokeWeight}px ${c}`);
  });
  (n.effects || []).forEach(e => {
    const c = css(e.color, e.color.a);
    if (e.type === 'INNER_SHADOW') sh.push(`inset 0 0 0 ${e.spread}px ${c.replace(/[\d.]+\)$/, (+e.color.a * 0.5) + ')')}`);
    if (e.type === 'DROP_SHADOW') { const out = n.strokeAlign === 'OUTSIDE' ? n.strokeWeight : 0; sh.push(`0 ${e.offset.y}px 0 ${out}px ${c}`); }
  });
  if (sh.length) st.push(`box-shadow:${sh.join(',')}`);
  const l = layers(n.fills || []);
  if (l.length) st.push(`background:${l.join(',')}`);
  if (n.cornerRadius) st.push(`border-radius:${n.cornerRadius}px`);
  if (n.clipsContent) st.push('overflow:hidden');
  return `<div style="${st.join(';')}">${n.children.map(draw).join('')}</div>`;
}
// the same tree as data, for the Studio importer
function dump(n) {
  const paint = p => p.type === 'SOLID' ? { t: 'S', c: p.color, o: p.opacity } : p.type === 'GRADIENT_LINEAR' ? { t: 'G', a: p.gradientStops[0].color, b: p.gradientStops[1].color } : p.type === 'IMAGE' ? { t: 'I', k: p.key } : { t: 'T' };
  const o = { n: n.name, k: n.type[0], x: Math.round(n.x * 10) / 10, y: Math.round(n.y * 10) / 10, w: Math.round(n.width * 10) / 10, h: Math.round(n.height * 10) / 10 };
  if (n.visible === false) o.hid = true;
  if (n.opacity !== 1) o.op = n.opacity;
  if (n.fills.length) o.f = n.fills.map(paint);
  if (n.strokes.length) { o.s = n.strokes.map(paint)[0]; o.sw = n.strokeWeight; o.sa = n.strokeAlign === 'OUTSIDE' ? 1 : 0; }
  if (n.effects.length) o.fx = n.effects.map(e => ({ t: e.type === 'DROP_SHADOW' ? 'D' : 'I', c: e.color, y: e.offset.y, sp: e.spread }));
  if (n.cornerRadius) o.r = n.cornerRadius;
  if (n.clipsContent) o.clip = true;
  if (n.type === 'TEXT') { o.txt = n.characters; o.sz = n.fontSize; o.fam = n.family; o.ha = n.textAlignHorizontal; o.va = n.textAlignVertical; }
  if (n.children.length) o.c = n.children.map(dump);
  return o;
}function render() {
  const out = path.join(__dirname, 'html');
  fs.mkdirSync(out, { recursive: true });
  const head = `<!doctype html><meta charset=utf-8><link rel=preconnect href=https://fonts.gstatic.com><link href="https://fonts.googleapis.com/css2?family=Inter:wght@900&family=Montserrat:wght@800&display=block" rel=stylesheet><style>html,body{margin:0;background:#222}div{position:absolute;box-sizing:border-box}.t{white-space:pre-wrap;word-break:normal}.t span{display:block;width:100%}</style>`;
  const names = [], spec = {};
  pg.children.forEach(f => {
    const copy = Object.assign(Object.create(N.prototype), f, { x: 0, y: 0 });
    fs.writeFileSync(path.join(out, f.name + '.html'), head + `<body>${draw(copy)}`);
    names.push(f.name);
    spec[f.name] = dump(copy);
  });
  fs.writeFileSync(path.join(out, 'frames.txt'), names.join('\n'));
  fs.writeFileSync(path.join(root, 'export', process.env.STS_CMD === 'buildNew' ? 'ui_spec_new.json' : 'ui_spec.json'), JSON.stringify(spec));
}
eval(fs.readFileSync(path.join(root, 'ui', 'figma', 'plugin', 'code.js'), 'utf8'));
