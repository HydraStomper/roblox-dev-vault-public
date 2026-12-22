// Measures hud.html into the FigmaUIBuilder spec format (same shape as the Figma plugin's "Export Studio spec"),
// so the Studio import costs no Figma calls. The Figma frame was imported 1:1 from this same page.
// Runs inside the page (build.js spec injects it); prints JSON into <pre id="spec">.
window.addEventListener('load', function () {
  const OL = '140d1e';
  // Studio names: anything clickable ends in "Button" so the builder makes it an ImageButton at AnchorPoint 0.5, 0.5
  const RENAME = { DoubleSwingsOffer: 'DoubleSwingsButton', DoubleWinsOffer: 'DoubleWinsButton', StarterPack: 'StarterPackButton', WinsPlus: 'WinsPlusButton', FriendBoostPlus: 'FriendBoostButton' };
  const col = c => { const m = c.match(/[\d.]+/g).map(Number); return { hex: m.slice(0, 3).map(v => Math.round(v).toString(16).padStart(2, '0')).join(''), a: m.length > 3 ? m[3] : 1 }; };
  const rotOf = el => { const t = getComputedStyle(el).transform; if (!t || t === 'none') return 0; const m = t.match(/matrix\(([^)]+)\)/); if (!m) return 0; const [a, b] = m[1].split(',').map(Number); return Math.round(Math.atan2(b, a) * 18000 / Math.PI) / 100; };
  const r2 = v => Math.round(v * 100) / 100;
  const srcName = img => img.getAttribute('src').replace(/^.*\//, '');

  function box(el, prect) {
    const r = el.getBoundingClientRect(), w = el.offsetWidth, h = el.offsetHeight;
    return { x: r2(r.left + r.width / 2 - w / 2 - prect.left), y: r2(r.top + r.height / 2 - h / 2 - prect.top), w: r2(w), h: r2(h) };
  }
  function nameOf(el, parent) {
    if (el.id) return RENAME[el.id] || el.id;
    const pid = parent && parent.id;
    if (el.classList.contains('badge')) return 'Badge';
    if (el.tagName === 'IMG') {
      if (pid === 'BarFill') return 'FillImage';
      if (parent.classList.contains('price')) return 'CoinIcon';
      return 'Icon';
    }
    if (el.classList.contains('t')) {
      if (parent.classList.contains('badge')) return 'BadgeLabel';
      if (parent.classList.contains('price')) return el.textContent.trim() === 'ONLY' ? 'OnlyLabel' : 'PriceLabel';
      if (pid === 'StarterPack') return 'TitleLabel';
      return 'Label';
    }
    if (pid === 'MenuButton') return 'MenuIcon';
    if (parent && !parent.id && parent.parentElement && parent.parentElement.id === 'MenuButton') return 'Line' + ([...parent.children].indexOf(el) + 1);
    if (parent && parent.classList.contains('price')) return 'Price';
    return 'Frame';
  }
  function node(el, parent, prect) {
    const cs = getComputedStyle(el), b = box(el, prect), n = Object.assign({ n: nameOf(el, parent), t: 'FRAME' }, b);
    const rot = rotOf(el); if (rot) n.rot = -rot; // spec rotation is Figma's (counter-clockwise); the builder flips it
    if (el.tagName === 'IMG') {
      n.t = 'RECTANGLE';
      n.fills = [{ t: 'IMAGE', o: 1, file: srcName(el), mode: el.classList.contains('icon') || el.closest('.price') || /Icon|Plus|Cluster/.test(el.id || '') ? 'FIT' : 'STRETCH' }];
      return n;
    }
    if (el.classList.contains('t')) {
      n.t = 'TEXT';
      n.s = el.textContent.trim();
      n.ff = 'Fredoka'; n.fw = 'Bold';
      n.fs = parseFloat(cs.fontSize);
      const c = col(cs.color); n.fills = [{ t: 'SOLID', c: c.hex, o: c.a }];
      n.ah = cs.textAlign === 'center' ? 'CENTER' : (el.style.right ? 'RIGHT' : 'LEFT');
      n.av = 'CENTER';
      n.ar = cs.textAlign === 'center' ? 'NONE' : 'WIDTH_AND_HEIGHT';
      n.lines = 1; n.lineH = n.fs;
      if (parent.classList.contains('badge')) { n.ah = 'CENTER'; n.ar = 'NONE'; n.x = 0; n.w = parent.offsetWidth; } // centred "!"
      const sw = parseFloat(cs.webkitTextStrokeWidth) || 0;
      if (sw) { n.strokes = [{ t: 'SOLID', c: OL, o: 1 }]; n.sw = sw / 2; n.sa = 'OUTSIDE'; n.sj = 'R'; }
      if (cs.textShadow && cs.textShadow !== 'none') n.fx = [{ t: 'D', c: OL, a: 1, x: 0, y: 4, r: 0, s: 0 }];
      return n;
    }
    // frame: background colour or gradient, border, corner, clip, image background from a .bg child
    const fills = [];
    if (el.id === 'GoalBanner') fills.push({ t: 'GRADIENT_LINEAR', o: 1, rot: 0, stops: [[0, OL, 0], [0.18, OL, 0.6], [0.82, OL, 0.6], [1, OL, 0]] });
    else if (el.classList.contains('badge')) fills.push({ t: 'SOLID', c: 'e0192b', o: 1 });
    else { const bg = col(cs.backgroundColor); if (bg.a > 0) fills.push({ t: 'SOLID', c: bg.hex, o: bg.a }); }
    const bgImg = [...el.children].find(k => k.tagName === 'IMG' && k.classList.contains('bg'));
    if (bgImg) fills.push({ t: 'IMAGE', o: 1, file: srcName(bgImg), mode: 'STRETCH' });
    if (fills.length) n.fills = fills;
    const bw = parseFloat(cs.borderTopWidth) || 0;
    if (bw > 0 && cs.borderTopStyle !== 'none') { n.strokes = [{ t: 'SOLID', c: col(cs.borderTopColor).hex, o: 1 }]; n.sw = bw; n.sa = 'INSIDE'; }
    const cr = cs.borderTopLeftRadius;
    if (cr && cr !== '0px') n.cr = cr.endsWith('%') ? Math.min(b.w, b.h) * parseFloat(cr) / 100 : parseFloat(cr);
    if (cs.overflow === 'hidden') n.clip = 1;
    if (cs.boxShadow && cs.boxShadow !== 'none' && el.classList.contains('badge')) n.fx = [{ t: 'D', c: OL, a: 1, x: 0, y: 3, r: 0, s: 0 }];
    const r = el.getBoundingClientRect(), inner = { left: r.left + r.width / 2 - b.w / 2, top: r.top + r.height / 2 - b.h / 2 };
    const kids = [...el.children].filter(k => !(k.tagName === 'IMG' && k.classList.contains('bg')));
    if (kids.length) n.k = kids.map(k => node(k, el, inner));
    return n;
  }
  const screen = document.querySelector('.screen'), sr = screen.getBoundingClientRect();
  const spec = { n: 'PickaxeHUD', t: 'FRAME', x: 0, y: 0, w: 1920, h: 1080, k: [...screen.children].filter(k => k.id !== 'PreviewBackdrop').map(k => node(k, screen, sr)) };
  document.getElementById('spec').textContent = JSON.stringify(spec);
});
