// Look options for the Medieval Last Stand UI. Each theme sets the card colour, the surface and button finish,
// the window background texture and the window frame. Layout, fonts and gold/parchment text stay the same.
// classic = the first version (blue cards, brush leather/crimson, chevron panel, scooped frame).
const fs = require('fs');
const path = require('path');
const { writePNG } = require('../../mamba-ui/px');

const hash = (x, y, s = 1) => { const v = Math.sin(x * 127.1 + y * 311.7 + s * 74.7) * 43758.5453; return v - Math.floor(v); };
const smooth = (x, y, s) => { // value noise
  const xi = Math.floor(x), yi = Math.floor(y), xf = x - xi, yf = y - yi, u = xf * xf * (3 - 2 * xf), v = yf * yf * (3 - 2 * yf);
  const a = hash(xi, yi, s), b = hash(xi + 1, yi, s), c = hash(xi, yi + 1, s), d = hash(xi + 1, yi + 1, s);
  return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v;
};
function texture(file, w, h, fn) {
  if (fs.existsSync(file)) return;
  const d = Buffer.alloc(w * h * 4);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const c = fn(x, y), o = (y * w + x) * 4;
    d[o] = Math.max(0, Math.min(255, c[0])); d[o + 1] = Math.max(0, Math.min(255, c[1])); d[o + 2] = Math.max(0, Math.min(255, c[2])); d[o + 3] = 255;
  }
  writePNG(file, { w, h, data: d });
}

// Frame corner ornaments: one connected piece per corner. Paths are written for the top-left corner
// (corner point 0,0, frame edges along +x and +y) and mirrored with sx/sy. Only absolute M/L/C/Q/Z commands.
function flip(d, cx, cy, sx, sy) {
  const t = d.match(/[MLCQZ]|-?\d*\.?\d+/g); let out = '', axis = 0;
  for (const tok of t) {
    if (/[MLCQZ]/.test(tok)) { out += tok + ' '; axis = 0; continue; }
    const v = parseFloat(tok);
    out += (axis === 0 ? (cx + sx * v) : (cy + sy * v)).toFixed(1) + ' ';
    axis = 1 - axis;
  }
  return out.trim();
}
function cornerOrnament(kind, cx, cy, sx, sy, gold, hi) {
  const ink = '#1a130c', crimson = '#8f2129';
  const P = (d, attrs) => `<path d="${flip(d, cx, cy, sx, sy)}" ${attrs}/>`;
  if (kind === 'plate') {
    // tapered gold corner plate: thick at the corner, thinning to points along both edges, curved inside
    const plate = 'M -5 -5 L 70 -5 C 80 -5 86 1 92 8 L 32 8 C 18 8 8 18 8 32 L 8 92 C 1 86 -5 80 -5 70 Z';
    return P(plate, `fill="${gold}" stroke="${ink}" stroke-width="1.6" stroke-linejoin="round"`) +
      P('M 62 3 L 3 3 L 3 62', `fill="none" stroke="${hi}" stroke-width="1.6" stroke-linecap="round"`) +
      P('M 13 13 C 22 15 28 21 31 31 C 21 28 15 22 13 13 Z', `fill="${gold}" stroke="${ink}" stroke-width="1"`) +
      P('M 1 -10 L 12 1 L 1 12 L -10 1 Z', `fill="${hi}" stroke="${ink}" stroke-width="1.6" stroke-linejoin="round"`) +
      P('M 1 -4 L 6 1 L 1 6 L -4 1 Z', `fill="${crimson}"`);
  }
  // scroll: one gold line that curls in, runs along the edge, turns the corner and curls in again,
  // tied to an inner bracket by a short diagonal, with leaf tips and a gem at the corner
  const scroll = 'M 10 67 C 8 64 10 60 14 61 C 19 62 20 69 15 72 C 8 76 0 70 0 58 L 0 0 L 58 0 C 70 0 76 8 72 15 C 69 20 62 19 61 14 C 60 10 64 8 67 10';
  const inner = 'M 13 44 L 13 13 L 44 13';
  return P(scroll, `fill="none" stroke="${ink}" stroke-width="8.5" stroke-linecap="round" stroke-linejoin="round"`) +
    P(inner + ' M 0 0 L 13 13', `fill="none" stroke="${ink}" stroke-width="5.5" stroke-linecap="round" stroke-linejoin="round"`) +
    P(scroll, `fill="none" stroke="${hi}" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"`) +
    P(inner + ' M 0 0 L 13 13', `fill="none" stroke="${gold}" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"`) +
    P('M 44 13 C 48 9 53 10 56 13 C 53 16 48 17 44 13 Z', `fill="${gold}" stroke="${ink}" stroke-width="1"`) +
    P('M 13 44 C 9 48 10 53 13 56 C 16 53 17 48 13 44 Z', `fill="${gold}" stroke="${ink}" stroke-width="1"`) +
    P('M 0 -12 L 12 0 L 0 12 L -12 0 Z', `fill="${hi}" stroke="${ink}" stroke-width="1.8" stroke-linejoin="round"`) +
    P('M 0 -5 L 5 0 L 0 5 L -5 0 Z', `fill="${crimson}"`);
}

function makeTheme(name, OUT, uri, C) {
  const W = 1440, H = 800;
  const SHADE = '0 4px 10px rgba(0,0,0,.55)';
  const smoothCrimson = (r = 3) => `background:linear-gradient(180deg,#b3313a 0%,#8f2129 48%,#6a141b 100%);border-radius:${r}px;box-shadow:inset 0 0 0 1px rgba(240,215,154,.85),inset 0 2px 0 rgba(255,255,255,.18),${SHADE};overflow:hidden;`;

  // tex-<grunge|stone>-<scratch|brushed>: Forged frame, blue cards and crimson buttons kept, textures from ui-resources.com
  if (name.startsWith('tex-')) {
    const [, bg, btn] = name.split('-');
    const T = f => 'data:image/jpeg;base64,' + fs.readFileSync(path.join(OUT, 'textures', f + '.jpg')).toString('base64');
    const bgTex = T('baked_bg_' + bg), btnTex = T('baked_btn_' + btn), card = T('baked_card_metal'), plate = T('baked_plate_metal');
    const forged = makeTheme('forged', OUT, uri, C);
    return {
      name, cardBg: `#0d3c80 url(${card}) center/cover`, cardHole: '#14478c', cardRim: '#c9a45c',
      surfaceBg: `#2a2420 url(${plate}) center/cover`,
      surfaceCss: (r = 3) => `background:#2a2420 url(${plate}) center/cover;border-radius:${r}px;box-shadow:inset 0 0 0 1px rgba(201,164,92,.6),inset 0 1px 0 rgba(255,255,255,.08),${SHADE};overflow:hidden;`,
      surfaceHole: '#3a332d',
      buttonCss: (r = 3) => `background:#8f2129 url(${btnTex}) center/cover;border-radius:${r}px;box-shadow:inset 0 0 0 1px rgba(240,215,154,.85),inset 0 2px 0 rgba(255,255,255,.15),${SHADE};overflow:hidden;`,
      panel(id, x, y, w, h) {
        // same Forged frame, new background texture
        return forged.panel(id, x, y, w, h).replace(/url\(data:image\/png;base64,[^)]+\) 0 0\/1440px 800px no-repeat/, `url(${bgTex}) 0 0/1440px 800px no-repeat`);
      },
    };
  }

  if (name === 'forged') {
    // dark walnut planks
    const f = path.join(OUT, 'tex_forged_planks.png');
    texture(f, W, H, (x, y) => {
      const ph = 72, row = Math.floor(y / ph), yy = y % ph, joint = (Math.floor((x + hash(row, 3) * 900) / 420));
      const tone = 0.82 + hash(row, joint, 2) * 0.3, grain = Math.sin(x * 0.018 + Math.sin(y * 0.11 + row) * 2.4 + row * 7) * 0.5 + smooth(x / 40, y / 6, row) * 0.6;
      let c = [38, 26, 17].map(v => v * tone + grain * 7);
      if (yy < 2 || (x + hash(row, 3) * 900) % 420 < 2) c = [12, 8, 5];
      else if (yy < 4) c = c.map(v => v + 6);
      return c;
    });
    const tex = uri(f);
    return {
      name, cardBg: 'linear-gradient(180deg,#3d434c 0%,#262a31 55%,#181b20 100%)', cardHole: '#262a31', cardRim: '#c9a45c',
      surfaceCss: (r = 3) => `background:linear-gradient(180deg,#2e3238 0%,#1c1f24 100%);border-radius:${r}px;box-shadow:inset 0 0 0 1px rgba(201,164,92,.6),inset 0 1px 0 rgba(255,255,255,.08),${SHADE};overflow:hidden;`,
      surfaceHole: '#25282e', buttonCss: smoothCrimson,
      panel(id, x, y, w, h) {
        const gold = '#c9a45c', hi = '#f0d79a';
        const corner = (cx, cy, sx, sy) => cornerOrnament(process.env.CORNER || 'scroll', cx, cy, sx, sy, gold, hi);
        return `<div id="${id}Back" style="position:absolute;left:${x}px;top:${y}px;width:${w}px;height:${h}px;background:#120d09 url(${tex}) 0 0/${W}px ${H}px no-repeat;box-shadow:0 12px 40px rgba(0,0,0,.6);"></div>` +
          `<div id="${id}Shade" style="position:absolute;left:${x}px;top:${y}px;width:${w}px;height:${h}px;background:radial-gradient(ellipse at 50% 40%,rgba(0,0,0,0) 40%,rgba(0,0,0,.45) 100%);"></div>` +
          // the border sits in a box 16 px bigger on every side so the corner gems are inside it (the Studio import
          // turns this one picture into a 9-slice border shared by every window)
          `<svg id="${id}Frame" data-border="1" style="position:absolute;left:${x - 16}px;top:${y - 16}px;overflow:visible" width="${w + 32}" height="${h + 32}" viewBox="0 0 ${w + 32} ${h + 32}"><g transform="translate(8 8)">` +
          `<rect x="5" y="5" width="${w + 6}" height="${h + 6}" fill="none" stroke="#1a130c" stroke-width="9"/>` +
          `<rect x="5" y="5" width="${w + 6}" height="${h + 6}" fill="none" stroke="${gold}" stroke-width="4"/>` +
          `<rect x="17" y="17" width="${w - 18}" height="${h - 18}" fill="none" stroke="${gold}" stroke-opacity=".55" stroke-width="1.5"/>` +
          corner(8, 8, 1, 1) + corner(w + 8, 8, -1, 1) + corner(8, h + 8, 1, -1) + corner(w + 8, h + 8, -1, -1) + `</g></svg>` +
          // the crest on top of the frame is its own small picture
          `<svg id="${id}Crest" style="position:absolute;left:${x + w / 2 - 28}px;top:${y - 9}px;overflow:visible" width="56" height="42" viewBox="0 0 56 42">` +
          `<path d="M2 1.5 L54 1.5 L50 23.5 L28 39.5 L6 23.5 Z" fill="#8f2129" stroke="${hi}" stroke-width="3" stroke-linejoin="round"/>` +
          `<path d="M28 8.5 L36 18.5 L28 28.5 L20 18.5 Z" fill="${hi}"/></svg>`;
      },
    };
  }

  if (name === 'stone') {
    const f = path.join(OUT, 'tex_stone_blocks.png');
    texture(f, W, H, (x, y) => {
      const bh = 84, bw = 168, row = Math.floor(y / bh), xo = x + (row % 2) * bw / 2, col = Math.floor(xo / bw), bx = xo % bw, by = y % bh;
      if (bx < 3 || by < 3) return [13, 12, 11];
      const tone = 0.8 + hash(row, col, 5) * 0.35, n = smooth(x / 9, y / 9, 3) * 9 + smooth(x / 40, y / 40, 4) * 8;
      let c = [40, 38, 35].map(v => v * tone + n - 6);
      if (by < 6 || bx < 6) c = c.map(v => v + 8);
      if (by > bh - 5 || bx > bw - 5) c = c.map(v => v - 8);
      return c;
    });
    const tex = uri(f);
    return {
      name, cardBg: 'linear-gradient(180deg,#22654b 0%,#14432f 58%,#0b2a1e 100%)', cardHole: '#14432f', cardRim: '#c9a45c',
      surfaceCss: (r = 3) => `background:linear-gradient(180deg,#3c3935 0%,#282623 100%);border-radius:${r}px;box-shadow:inset 0 0 0 1px rgba(201,164,92,.55),inset 0 1px 0 rgba(255,255,255,.07),${SHADE};overflow:hidden;`,
      surfaceHole: '#32302c', buttonCss: smoothCrimson,
      panel(id, x, y, w, h) {
        const cap = (cx, cy, k) => `<rect x="${cx - 19}" y="${cy - 19}" width="38" height="38" fill="#c9a45c" stroke="#1a130c" stroke-width="2"/><rect x="${cx - 12}" y="${cy - 12}" width="24" height="24" fill="#8a6a35"/>` +
          `<path d="M${cx} ${cy - 9} L${cx + 9} ${cy} L${cx} ${cy + 9} L${cx - 9} ${cy} Z" fill="#f0d79a"/>`;
        return `<div id="${id}Back" style="position:absolute;left:${x}px;top:${y}px;width:${w}px;height:${h}px;background:#151413 url(${tex}) 0 0/${W}px ${H}px no-repeat;box-shadow:0 12px 40px rgba(0,0,0,.6);"></div>` +
          `<div id="${id}Shade" style="position:absolute;left:${x}px;top:${y}px;width:${w}px;height:${h}px;background:linear-gradient(180deg,rgba(0,0,0,.15),rgba(0,0,0,.5));"></div>` +
          `<svg id="${id}Frame" style="position:absolute;left:${x - 14}px;top:${y - 14}px;overflow:visible" width="${w + 28}" height="${h + 28}" viewBox="0 0 ${w + 28} ${h + 28}">` +
          `<rect x="7" y="7" width="${w + 14}" height="${h + 14}" fill="none" stroke="#4e4943" stroke-width="14"/>` +
          `<path d="M0 ${h + 28} L0 0 L${w + 28} 0" fill="none" stroke="#7a7268" stroke-width="2.5"/><path d="M${w + 28} 0 L${w + 28} ${h + 28} L0 ${h + 28}" fill="none" stroke="#1d1a17" stroke-width="2.5"/>` +
          `<rect x="14" y="14" width="${w}" height="${h}" fill="none" stroke="#c9a45c" stroke-width="2"/>` +
          cap(7, 7) + cap(w + 21, 7) + cap(7, h + 21) + cap(w + 21, h + 21) + `</svg>`;
      },
    };
  }

  if (name === 'iron') {
    const f = path.join(OUT, 'tex_iron_plate.png');
    texture(f, W, H, (x, y) => {
      const n = smooth(x / 60, y / 60, 7) * 10 + smooth(x / 14, y / 14, 8) * 5 + (hash(x >> 1, y >> 1, 9) - 0.5) * 3;
      const dent = Math.max(0, 1 - Math.hypot((x % 90) - 45, (y % 90) - 45) / 40) * smooth(Math.floor(x / 90), Math.floor(y / 90), 2);
      return [24, 25, 28].map(v => v + n + dent * 7);
    });
    const tex = uri(f);
    return {
      name, cardBg: 'linear-gradient(180deg,#6a4a27 0%,#47301a 58%,#2c1d0f 100%)', cardHole: '#47301a', cardRim: '#c9a45c',
      surfaceCss: (r = 3) => `background:linear-gradient(180deg,#363a40 0%,#212328 100%);border-radius:${r}px;box-shadow:inset 0 0 0 1px rgba(201,164,92,.55),inset 0 1px 0 rgba(255,255,255,.08),${SHADE};overflow:hidden;`,
      surfaceHole: '#2b2e33', buttonCss: smoothCrimson,
      panel(id, x, y, w, h) {
        let rivets = '';
        const riv = (cx, cy) => `<circle cx="${cx}" cy="${cy}" r="4.5" fill="#9aa0a8" stroke="#141518" stroke-width="1.5"/><circle cx="${cx - 1.2}" cy="${cy - 1.2}" r="1.6" fill="#e5e8ec"/>`;
        for (let k = 70; k < w - 44; k += 52) { rivets += riv(k + 12, 12) + riv(k + 12, h + 12); }
        for (let k = 70; k < h - 44; k += 52) { rivets += riv(12, k + 12) + riv(w + 12, k + 12); }
        const plate = (cx, cy) => `<path d="M${cx} ${cy - 26} L${cx + 26} ${cy} L${cx} ${cy + 26} L${cx - 26} ${cy} Z" fill="#c9a45c" stroke="#1a130c" stroke-width="2"/>` +
          `<path d="M${cx} ${cy - 15} L${cx + 15} ${cy} L${cx} ${cy + 15} L${cx - 15} ${cy} Z" fill="#f0d79a"/><circle cx="${cx}" cy="${cy}" r="5" fill="#3a2d1f"/>`;
        return `<div id="${id}Back" style="position:absolute;left:${x}px;top:${y}px;width:${w}px;height:${h}px;background:#18191c url(${tex}) 0 0/${W}px ${H}px no-repeat;box-shadow:0 12px 40px rgba(0,0,0,.6);"></div>` +
          `<div id="${id}Shade" style="position:absolute;left:${x}px;top:${y}px;width:${w}px;height:${h}px;background:radial-gradient(ellipse at 50% 35%,rgba(0,0,0,0) 45%,rgba(0,0,0,.5) 100%);"></div>` +
          `<svg id="${id}Frame" style="position:absolute;left:${x - 12}px;top:${y - 12}px;overflow:visible" width="${w + 24}" height="${h + 24}" viewBox="0 0 ${w + 24} ${h + 24}">` +
          `<rect x="6" y="6" width="${w + 12}" height="${h + 12}" fill="none" stroke="#3b3e44" stroke-width="12"/>` +
          `<rect x="0.75" y="0.75" width="${w + 22.5}" height="${h + 22.5}" fill="none" stroke="#111214" stroke-width="1.5"/>` +
          `<rect x="12" y="12" width="${w}" height="${h}" fill="none" stroke="#c9a45c" stroke-width="2"/>` + rivets +
          plate(12, 12) + plate(w + 12, 12) + plate(12, h + 12) + plate(w + 12, h + 12) + `</svg>`;
      },
    };
  }

  return null; // classic: keep the builder's original look
}
module.exports = makeTheme;
