// Runs inside screens_<theme>.html (studio_spec.js injects it). Measures every screen into the FigmaUIBuilder
// spec format and prints it into <pre id="spec">. Pictures (img, CSS url() backgrounds, svg drawings) go out as
// data URLs in <pre id="images">; the Node side hashes them.
// Tree rule: the HTML is drawn flat, so an element whose box sits inside an earlier "container" (a button, card,
// plate or window) becomes that container's child. Labels and icons then move with their button when it animates.
(async function () {
  const PREVIEW_ONLY = new Set(['GameView', 'Backdrop', 'ShowcaseStandIn']); // the game view behind the HUD is a preview, never built
  const NOT_CONTAINER = /(Back|Shade|Frame|Crest|Scrim|Rays|Fade|Pattern|TitleRow)$/;
  // clickable things end in "Button" so FigmaUIBuilder makes ImageButtons at AnchorPoint 0.5, 0.5
  const cap = s => s.charAt(0) + s.slice(1).toLowerCase();
  const RENAME = [
    [/^Menu(Shop|Loadout|Locker|Mastery|Settings|Daily|Watch)$/, (m, a) => a + 'Button'],
    [/^\w*Close$/, () => 'CloseButton'],
    [/^(ShopTab|LockerTab)([A-Z]+)$/, (m, a, b) => cap(b) + 'TabButton'],
    [/^(Weapon\d+|Title\d+|Crate\d|GemPack\d|Lucky\d+x|Armor\d|Slot\d|Bag\d|FreeSpin)$/, m => m + 'Button'],
    [/^\w+(Toggle|Add|Buy)$/, m => m + 'Button'],
  ];
  const rename = id => { for (const [re, f] of RENAME) if (re.test(id)) return id.replace(re, f); return id; };
  const r2 = v => Math.round(v * 100) / 100;
  const images = {}; let imgN = 0;
  const addImage = url => { for (const k in images) if (images[k] === url) return k; const k = 'i' + (++imgN); images[k] = url; return k; };

  function col(c) {
    const m = (c || '').match(/[\d.]+/g); if (!m) return null;
    const v = m.map(Number);
    return { hex: v.slice(0, 3).map(x => Math.round(x).toString(16).padStart(2, '0')).join(''), a: v.length > 3 ? v[3] : 1 };
  }
  // split on commas that are not inside brackets
  function splitTop(s) { const out = []; let d = 0, cur = ''; for (const ch of s) { if (ch === '(') d++; if (ch === ')') d--; if (ch === ',' && d === 0) { out.push(cur.trim()); cur = ''; } else cur += ch; } if (cur.trim()) out.push(cur.trim()); return out; }
  function linear(bg) {
    const m = bg.match(/^linear-gradient\((.*)\)$/s); if (!m) return null;
    const parts = splitTop(m[1]); let deg = 180;
    if (/deg$/.test(parts[0])) deg = parseFloat(parts.shift()); else if (/^to /.test(parts[0])) { const t = parts.shift(); deg = t.includes('right') ? 90 : t.includes('left') ? 270 : t.includes('top') ? 0 : 180; }
    const stops = parts.map((p, i) => { const c = col(p.match(/rgba?\([^)]*\)/)[0]); const pm = p.match(/([\d.]+)%\s*$/); return [pm ? parseFloat(pm[1]) / 100 : i / (parts.length - 1), c.hex, c.a]; });
    return { t: 'GRADIENT_LINEAR', o: 1, rot: deg - 90, stops };
  }
  function shadows(bs) {
    const out = [];
    if (!bs || bs === 'none') return out;
    for (const p of splitTop(bs)) {
      const c = col((p.match(/rgba?\([^)]*\)/) || ['rgb(0,0,0)'])[0]);
      const nums = p.replace(/rgba?\([^)]*\)/, '').match(/-?[\d.]+px/g) || [];
      const [x, y, blur, spread] = nums.map(parseFloat).concat([0, 0, 0, 0]);
      out.push({ c, x, y, blur, spread, inset: /inset/.test(p) });
    }
    return out;
  }
  async function svgToPng(svg) {
    const w = svg.width.baseVal.value, h = svg.height.baseVal.value, k = 2;
    const clone = svg.cloneNode(true); clone.setAttribute('xmlns', 'http://www.w3.org/2000/svg'); clone.removeAttribute('style');
    const img = new Image(); img.src = 'data:image/svg+xml;charset=utf-8,' + encodeURIComponent(new XMLSerializer().serializeToString(clone));
    await img.decode();
    const c = document.createElement('canvas'); c.width = Math.ceil(w * k); c.height = Math.ceil(h * k);
    c.getContext('2d').drawImage(img, 0, 0, c.width, c.height);
    return c.toDataURL('image/png');
  }
  const isText = el => el.tagName === 'DIV' && el.children.length === 0 ? el.textContent.trim() !== '' : (el.tagName === 'DIV' && [...el.children].every(k => k.tagName === 'SPAN') && el.textContent.trim() !== '');
  function textRect(el) { const r = document.createRange(); r.selectNodeContents(el); return r.getBoundingClientRect(); }

  // one flat record per drawn element, in drawing order, with an absolute box; real DOM nesting is kept
  async function record(el) {
    const cs = getComputedStyle(el), rect = el.getBoundingClientRect();
    if (PREVIEW_ONLY.has(el.id) || cs.display === 'none') return null;
    const n = { n: el.id || '', abs: { x: rect.left, y: rect.top, w: rect.width, h: rect.height } };
    const rot = (() => { const t = cs.transform; if (!t || t === 'none') return 0; const m = t.match(/matrix\(([^)]+)\)/); if (!m) return 0; const [a, b] = m[1].split(',').map(Number); return Math.round(Math.atan2(b, a) * 18000 / Math.PI) / 100; })();
    if (rot) { n.rot = -rot; n.abs = { x: rect.left + rect.width / 2 - el.offsetWidth / 2, y: rect.top + rect.height / 2 - el.offsetHeight / 2, w: el.offsetWidth, h: el.offsetHeight }; }
    const op = parseFloat(cs.opacity); if (op < 1) n.op = op;
    if (el.tagName === 'svg') {
      n.kind = 'img'; n.fills = [{ t: 'IMAGE', o: 1, img: addImage(await svgToPng(el)), mode: 'STRETCH' }];
      if (el.dataset.border) n.border = 1;
      return n;
    }
    if (el.tagName === 'IMG') { n.kind = 'img'; n.fills = [{ t: 'IMAGE', o: 1, img: addImage(el.getAttribute('src')), mode: 'FIT' }]; return n; }
    if (isText(el)) {
      n.kind = 'text'; n.t = 'TEXT';
      const tr = textRect(el), fam = cs.fontFamily, fw = parseInt(cs.fontWeight, 10);
      n.s = el.textContent.trim().replace(/\s+/g, ' ');
      if (el.children.length) { // coloured runs (the small "+300XP") as rich text
        // a smaller span keeps its own size (the builder sets TextSize to the design size so TextScaled keeps the ratio)
        n.rt = [...el.childNodes].map(k => {
          if (k.nodeType === 3) return k.textContent;
          const ks = getComputedStyle(k), size = parseFloat(ks.fontSize), own = parseFloat(cs.fontSize);
          const sizeAttr = Math.abs(size - own) > 0.5 ? ` size="${Math.round(size)}"` : '';
          const weight = ks.fontWeight !== cs.fontWeight ? ` weight="${ks.fontWeight}"` : '';
          return `<font color="#${col(ks.color).hex}"${sizeAttr}${weight}>${k.textContent}</font>`;
        }).join('').trim();
      }
      if (/Cinzel/.test(fam)) { n.ff = 'Merriweather'; n.fw = 'Black'; } else { n.ff = 'Montserrat'; n.fw = fw >= 900 ? 'Black' : fw >= 800 ? 'ExtraBold' : 'Bold'; }
      n.fs = parseFloat(cs.fontSize); n.lineH = n.fs * 1.21; n.lines = 1;
      const c = col(cs.color); n.fills = [{ t: 'SOLID', c: c.hex, o: c.a }];
      n.ah = cs.textAlign === 'center' ? 'CENTER' : cs.textAlign === 'right' ? 'RIGHT' : 'LEFT';
      n.av = 'CENTER'; n.ar = 'NONE';
      // box = the real text, 10% wider so Roblox's heading font has room, kept on the same side
      const w = tr.width * 1.1, extra = w - tr.width;
      const x = n.ah === 'LEFT' ? tr.left : n.ah === 'RIGHT' ? tr.left - extra : tr.left - extra / 2;
      n.abs = { x, y: rect.top, w, h: rect.height };
      if (cs.textShadow && cs.textShadow !== 'none') { n.strokes = [{ t: 'SOLID', c: '1a130c', o: 0.55 }]; n.sw = 1.2; n.sa = 'OUTSIDE'; n.sj = 'R'; }
      return n;
    }
    // box: fills, strokes, radius, clip
    n.kind = 'box';
    const fills = [];
    const bg = col(cs.backgroundColor); if (bg && bg.a > 0) fills.push({ t: 'SOLID', c: bg.hex, o: bg.a });
    const bi = cs.backgroundImage;
    if (bi && bi !== 'none') {
      for (const layer of splitTop(bi)) {
        if (layer.startsWith('url(')) fills.push({ t: 'IMAGE', o: 1, img: addImage(layer.slice(4, -1).replace(/^"|"$/g, '')), mode: 'FILL' });
        else if (layer.startsWith('linear-gradient')) { const g = linear(layer); if (g) { const i = fills.findIndex(f => f.t === 'SOLID'); if (i >= 0) fills.splice(i, 1); fills.push(g); } }
      }
    }
    if (fills.length) n.fills = fills;
    for (const s of shadows(cs.boxShadow)) {
      if (s.x === 0 && s.y === 0 && s.blur === 0 && s.spread > 0 && !n.strokes) { n.strokes = [{ t: 'SOLID', c: s.c.hex, o: s.c.a }]; n.sw = s.spread; n.sa = s.inset ? 'INSIDE' : 'OUTSIDE'; }
    }
    const cr = parseFloat(cs.borderTopLeftRadius); if (cr > 0) n.cr = Math.min(cr, Math.min(rect.width, rect.height) / 2);
    if (cs.overflow === 'hidden' && el.children.length) n.clip = 1;
    n.container = !!el.id && !NOT_CONTAINER.test(el.id) && !el.dataset.border;
    const kids = [];
    for (const k of el.children) { const r = await record(k); if (r) kids.push(r); }
    if (kids.length) n.kids = kids;
    return n;
  }

  const inside = (a, b) => a.x >= b.x - 1 && a.y >= b.y - 1 && a.x + a.w <= b.x + b.w + 1 && a.y + a.h <= b.y + b.h + 1;
  // nest flat siblings into the deepest earlier container that holds them
  function nest(list) {
    const top = [];
    for (const n of list) {
      if (n.kids) n.kids = nest(n.kids);
      let level = top, holder = null;
      for (;;) {
        let found = null;
        for (let i = level.length - 1; i >= 0; i--) { const c = level[i]; if (c.container && c !== n && inside(n.abs, c.abs) && !(c.abs.w === n.abs.w && c.abs.h === n.abs.h && c.abs.x === n.abs.x)) { found = c; break; } }
        if (!found) break;
        holder = found; found.kids = found.kids || []; level = found.kids;
      }
      level.push(n);
    }
    return top;
  }
  // names: Studio names must be unique among siblings; unnamed parts get a role name
  // a box that draws nothing and holds nothing is left out (no empty frames in Studio)
  const empty = n => n.kind === 'box' && !n.fills && !n.strokes && !(n.kids && n.kids.length);
  function finish(n, parentAbs, used) {
    if (n.kids) n.kids = n.kids.filter(c => !empty(c));
    let name = n.n ? rename(n.n) : (n.kind === 'text' ? 'Label' : n.kind === 'img' ? 'Icon' : n.abs.h <= 4 ? 'Trim' : 'Plate');
    let k = 2; const base = name; while (used.has(name)) name = base + k++;
    used.add(name);
    const out = { n: name };
    for (const key of ['t', 's', 'rt', 'ff', 'fw', 'fs', 'lineH', 'lines', 'ah', 'av', 'ar', 'fills', 'strokes', 'sw', 'sa', 'sj', 'cr', 'clip', 'op', 'rot', 'border']) if (n[key] !== undefined) out[key] = n[key];
    out.x = r2(n.abs.x - parentAbs.x); out.y = r2(n.abs.y - parentAbs.y); out.w = r2(n.abs.w); out.h = r2(n.abs.h);
    if (n.kids && n.kids.length) { const u = new Set(); out.k = n.kids.map(c => finish(c, n.abs, u)); }
    return out;
  }

  const specs = [];
  for (const screen of document.querySelectorAll('.screen')) {
    const sr = screen.getBoundingClientRect(), flat = [];
    for (const el of screen.children) { const r = await record(el); if (r) flat.push(r); }
    const u = new Set();
    specs.push({ n: screen.id, t: 'FRAME', x: 0, y: 0, w: 1920, h: 1080, k: nest(flat).filter(c => !empty(c)).map(c => finish(c, { x: sr.left, y: sr.top }, u)) });
  }
  document.getElementById('images').textContent = JSON.stringify(images);
  document.getElementById('spec').textContent = JSON.stringify(specs);
})().catch(e => { document.getElementById('spec').textContent = JSON.stringify({ error: String(e && e.stack || e) }); });
