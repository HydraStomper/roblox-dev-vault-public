// Full-colour item icons for Medieval Last Stand, in the UI style: clean silhouettes, flat-shaded facets
// (light side / dark side), gold trim, gem accents, and one dark ink outline. 24x24 design grid.
// richIcon(id, name, x, y, size, opts) -> absolutely positioned <svg> with coordinates pre-scaled
// (no viewBox scaling, which Figma's HTML import gets wrong).
const INK = '#1a130c';
const G = { gold: '#f2c14a', goldLight: '#ffe08a', goldDark: '#c58a1e', steel: '#d4dce5', steelDark: '#97a3b0', steelLight: '#f2f6fa',
  wood: '#9a6232', woodDark: '#6e4220', woodLight: '#b97b45', leather: '#7a4c2a', crimson: '#b5303a', crimsonDark: '#7e1b21',
  blue: '#2f7fe0', blueLight: '#8cc8ff', blueDark: '#174a99', white: '#ffffff', cream: '#f3e2bf', creamDark: '#d9bf8c' };

const rotPts = (pts, deg) => { const a = deg * Math.PI / 180, c = Math.cos(a), s = Math.sin(a); return pts.map(([x, y]) => [12 + (x - 12) * c - (y - 12) * s, 12 + (x - 12) * s + (y - 12) * c]); };
const rect = (x1, y1, x2, y2) => [[x1, y1], [x2, y1], [x2, y2], [x1, y2]];
const circ = (cx, cy, r, n = 28) => Array.from({ length: n }, (_, i) => [cx + r * Math.cos(i / n * 2 * Math.PI), cy + r * Math.sin(i / n * 2 * Math.PI)]);
const star = (cx, cy, r1, r2, n, ph = -Math.PI / 2) => Array.from({ length: n * 2 }, (_, i) => { const r = i % 2 ? r2 : r1, a = ph + i / (n * 2) * 2 * Math.PI; return [cx + r * Math.cos(a), cy + r * Math.sin(a)]; });
// a shape: { p: points, f: fill, o: outline (default true) }
const S = (p, f, o = true) => ({ p, f, o });
const rotate = (shapes, deg) => shapes.map(s => ({ ...s, p: rotPts(s.p, deg) }));

function faceted(cx, cy, pts, light, dark) { // split a convex outline into light (left/top) and dark (right/bottom) halves along the centre
  return pts.map((p, i) => { const q = pts[(i + 1) % pts.length], mx = (p[0] + q[0]) / 2 - cx, my = (p[1] + q[1]) / 2 - cy; return S([[cx, cy], p, q], (mx + my < 0) ? light : dark, false); });
}

const ICONS = {
  gem: () => [
    S([[6, 4], [18, 4], [22, 9], [12, 22], [2, 9]], G.blue),
    S([[6, 4], [9, 9], [2, 9]], G.blueLight, false), S([[6, 4], [18, 4], [15, 9], [9, 9]], '#b9e0ff', false), S([[18, 4], [22, 9], [15, 9]], '#5aa2f2', false),
    S([[2, 9], [9, 9], [12, 22]], '#3f8ae6', false), S([[9, 9], [15, 9], [12, 22]], G.blue, false), S([[15, 9], [22, 9], [12, 22]], G.blueDark, false),
    S([[6, 4], [18, 4], [22, 9], [12, 22], [2, 9]], 'none'), S(star(8, 6.4, 1.6, 0.45, 4), G.white, false),
  ],
  coin: () => [
    S(circ(12, 12, 10.2), G.goldDark), S(circ(12, 11.2, 9.4), G.gold, false), S(circ(12, 11.2, 7), G.goldDark, false), S(circ(12, 11.6, 6.4), '#e7ad2f', false),
    S(star(12, 11.6, 4.2, 1.8, 5), G.goldLight), S([[5.5, 6.5], [8, 4.4], [9, 5.2], [6.6, 7.4]], G.white, false),
  ],
  xp: () => { const out = star(12, 12.6, 11, 4.8, 5); return [S(out, G.gold), ...faceted(12, 12.6, out, G.goldLight, G.goldDark), S(out, 'none'), S(star(12, 12.6, 2.2, 0.7, 4), G.white, false)]; },
  crate: (o = {}) => [
    S(rect(3, 7, 21, 21.5), G.wood), S(rect(3, 7, 21, 9.5), G.woodLight, false),
    S(rect(3, 11.8, 21, 12.6), G.woodDark, false), S(rect(3, 16.2, 21, 17), G.woodDark, false),
    S([[3, 4.5], [21, 4.5], [21, 7.5], [3, 7.5]], G.woodLight), S(rect(3, 4.5, 21, 5.5), '#d4955a', false),
    S(rect(3, 4.5, 5.5, 21.5), G.gold), S(rect(18.5, 4.5, 21, 21.5), G.goldDark),
    S([[9.5, 9.5], [14.5, 9.5], [14.5, 15], [12, 17], [9.5, 15]], G.gold), S([[10.8, 10.8], [13.2, 10.8], [13.2, 14.2], [12, 15.2], [10.8, 14.2]], o.gemColor || G.crimson, false),
  ],
  potion: () => [
    S(rect(9.8, 1.5, 14.2, 4), G.woodLight), S(rect(10.4, 3.6, 13.6, 8.4), '#cfe9ff'),
    S(circ(12, 15, 7.4), '#bfe3ff'), S([...circ(12, 15, 7.4).filter(p => p[1] >= 14.2), [4.6, 14.2]].sort((a, b) => Math.atan2(a[1] - 15, a[0] - 12) - Math.atan2(b[1] - 15, b[0] - 12)), '#e0405a', false),
    S([[5.6, 14.6], [18.4, 14.6], [18.2, 15.4], [5.8, 15.4]], '#ff8a9a', false), S([[7.2, 11.5], [9, 9.6], [9.8, 10.4], [8, 12.4]], G.white, false), S(circ(12, 15, 7.4), 'none'),
    S(rect(9.4, 3.8, 14.6, 5), G.gold),
  ],
  bandage: () => rotate([S(rect(3, 8.5, 21, 15.5), G.cream), S(rect(3, 8.5, 21, 10), '#fff4dc', false), S(rect(9, 8.5, 15, 15.5), G.creamDark), S(rect(10.4, 11.4, 11.4, 12.4), '#b8995e', false), S(rect(12.6, 11.4, 13.6, 12.4), '#b8995e', false), S(rect(11.5, 10, 12.5, 11), '#b8995e', false), S(rect(11.5, 12.8, 12.5, 13.8), '#b8995e', false)], -35),
  crown: () => [
    S([[2.5, 7], [7.5, 12.5], [12, 3.5], [16.5, 12.5], [21.5, 7], [19.5, 18], [4.5, 18]], G.gold),
    S([[12, 3.5], [16.5, 12.5], [21.5, 7], [19.5, 18], [12, 18]], G.goldDark, false), S([[2.5, 7], [7.5, 12.5], [12, 3.5], [16.5, 12.5], [21.5, 7], [19.5, 18], [4.5, 18]], 'none'),
    S(rect(4, 18, 20, 21.5), G.goldDark), S(circ(12, 13.5, 2), G.crimson), S(circ(7, 15.5, 1.3), G.blue), S(circ(17, 15.5, 1.3), G.blue),
    S(circ(2.5, 7, 1.4), G.goldLight), S(circ(12, 3.5, 1.4), G.goldLight), S(circ(21.5, 7, 1.4), G.goldLight),
  ],
  trophy: () => [
    S([[4.6, 4], [6.8, 4], [6.8, 9.5], [4.8, 9.5], [3, 7.5], [3, 5.6]], G.goldDark), S([[19.4, 4], [17.2, 4], [17.2, 9.5], [19.2, 9.5], [21, 7.5], [21, 5.6]], G.goldDark),
    S([[5.5, 2.5], [18.5, 2.5], [17.5, 10], [12, 14.5], [6.5, 10]], G.gold), S([[12, 2.5], [18.5, 2.5], [17.5, 10], [12, 14.5]], G.goldDark, false), S([[5.5, 2.5], [18.5, 2.5], [17.5, 10], [12, 14.5], [6.5, 10]], 'none'),
    S(rect(10.8, 14, 13.2, 17.5), G.goldDark), S(rect(7, 17.5, 17, 21.5), G.woodDark), S(rect(8, 18.6, 16, 19.6), G.gold, false), S(star(12, 7.4, 2.6, 1.1, 5), G.goldLight, false),
  ],
  banner: () => [
    S(rect(4, 2.5, 20, 4.5), G.gold), S([[6, 4.5], [18, 4.5], [18, 21.5], [12, 17.5], [6, 21.5]], G.crimson), S([[12, 4.5], [18, 4.5], [18, 21.5], [12, 17.5]], G.crimsonDark, false),
    S([[6, 4.5], [18, 4.5], [18, 21.5], [12, 17.5], [6, 21.5]], 'none'), S([[12, 7], [15, 10.5], [12, 14], [9, 10.5]], G.gold), S(circ(4, 3.5, 1.4), G.goldLight), S(circ(20, 3.5, 1.4), G.goldLight),
  ],
  helm: () => [
    S([[5, 22], [5, 10], [7, 5.2], [12, 2.6], [17, 5.2], [19, 10], [19, 22], [14.2, 22], [14.2, 17.5], [9.8, 17.5], [9.8, 22]], G.steel),
    S([[12, 2.6], [17, 5.2], [19, 10], [19, 22], [14.2, 22], [14.2, 17.5], [12, 17.5]], G.steelDark, false),
    S([[5, 22], [5, 10], [7, 5.2], [12, 2.6], [17, 5.2], [19, 10], [19, 22], [14.2, 22], [14.2, 17.5], [9.8, 17.5], [9.8, 22]], 'none'),
    S(rect(6.6, 9.4, 17.4, 12), '#2a2f36'), S(rect(11, 12, 13, 16), '#2a2f36'), S(rect(11, 0.6, 13, 9.4), G.gold), S([[11, 0.6], [13, 0.6], [16, 2.5], [12, 2.5]], G.crimson),
  ],
  backpack: () => [
    S(rect(5, 7, 19, 22), G.leather), S(rect(12, 7, 19, 22), '#61391d', false), S(rect(5, 7, 19, 22), 'none'),
    S([[7, 3], [17, 3], [18, 11], [6, 11]], '#9a6236'), S(rect(10.5, 9.5, 13.5, 13), G.gold), S(rect(7, 15, 17, 19), '#9a6236'), S(rect(3.5, 11, 5, 19), G.woodDark), S(rect(19, 11, 20.5, 19), G.woodDark),
  ],
  shield: () => [
    S([[12, 1.5], [20.5, 4.5], [19.6, 13], [12, 22.5], [4.4, 13], [3.5, 4.5]], G.gold),
    S([[12, 3.6], [18.6, 6], [17.8, 12.6], [12, 20], [6.2, 12.6], [5.4, 6]], G.crimson, false), S([[12, 3.6], [18.6, 6], [17.8, 12.6], [12, 20]], G.crimsonDark, false),
    S([[12, 1.5], [20.5, 4.5], [19.6, 13], [12, 22.5], [4.4, 13], [3.5, 4.5]], 'none'), S(circ(12, 11, 2.6), G.gold), S(circ(11.3, 10.3, 0.9), G.goldLight, false),
  ],
  sword: () => rotate([
    S([[12, 1], [13.6, 3], [13.6, 15], [10.4, 15], [10.4, 3]], G.steel), S([[12, 1], [13.6, 3], [13.6, 15], [12, 15]], G.steelDark, false), S([[12, 1], [13.6, 3], [13.6, 15], [10.4, 15], [10.4, 3]], 'none'),
    S([[6.5, 15], [17.5, 15], [16.5, 17], [7.5, 17]], G.gold), S(rect(11, 17, 13, 20.6), G.leather), S(circ(12, 21.8, 1.7), G.crimson)], 45),
  dagger: () => rotate([
    S([[12, 4], [13.3, 6], [13.3, 15], [10.7, 15], [10.7, 6]], G.steel), S([[12, 4], [13.3, 6], [13.3, 15], [12, 15]], G.steelDark, false), S([[12, 4], [13.3, 6], [13.3, 15], [10.7, 15], [10.7, 6]], 'none'),
    S([[8.4, 15], [15.6, 15], [15, 16.6], [9, 16.6]], G.gold), S(rect(11.1, 16.6, 12.9, 19.4), G.leather), S(circ(12, 20.5, 1.4), '#3ccf7a')], 45),
  axe: () => rotate([
    S(rect(11, 3, 12.9, 23), G.wood), S(rect(12, 3, 12.9, 23), G.woodDark, false), S(rect(11, 3, 12.9, 23), 'none'),
    S([[12.9, 3.5], [16, 2], [20.5, 4], [21.5, 9], [19.5, 13], [16, 11.2], [12.9, 10]], G.steel), S([[12.9, 6.8], [21.2, 6.8], [21.5, 9], [19.5, 13], [16, 11.2], [12.9, 10]], G.steelDark, false),
    S([[12.9, 3.5], [16, 2], [20.5, 4], [21.5, 9], [19.5, 13], [16, 11.2], [12.9, 10]], 'none'), S(rect(10.4, 4.5, 13.5, 8.6), G.gold)], 35),
  spear: () => rotate([
    S(rect(11.3, 8, 12.7, 23.5), G.wood), S(rect(12, 8, 12.7, 23.5), G.woodDark, false), S(rect(11.3, 8, 12.7, 23.5), 'none'),
    S([[12, 0.5], [14.8, 6], [12, 8.6], [9.2, 6]], G.steel), S([[12, 0.5], [14.8, 6], [12, 8.6]], G.steelDark, false), S([[12, 0.5], [14.8, 6], [12, 8.6], [9.2, 6]], 'none'),
    S(rect(10.6, 8.4, 13.4, 10), G.gold), S([[11.2, 10], [12.8, 10], [14, 13.5], [10, 13.5]], G.crimson)], 45),
  mace: () => rotate([
    S(rect(11, 9, 13, 23), G.wood), S(rect(12, 9, 13, 23), G.woodDark, false), S(rect(11, 9, 13, 23), 'none'),
    S(star(12, 6, 6.2, 3.6, 6, 0), G.steelDark), S(circ(12, 6, 3.9), G.steel), S([[12, 2.1], [15.9, 6], [12, 9.9]], G.steelDark, false), S(circ(12, 6, 3.9), 'none'),
    S(rect(10.2, 9.6, 13.8, 11), G.gold), S(rect(10.2, 19.5, 13.8, 20.8), G.gold)], 40),
  bow: () => {
    const arc = (r1, r2) => { const p = []; for (let i = 0; i <= 18; i++) { const a = -1.2 + 2.4 * i / 18; p.push([3 + r2 * Math.cos(a), 12 + r2 * Math.sin(a)]); } for (let i = 18; i >= 0; i--) { const a = -1.2 + 2.4 * i / 18; p.push([3 + r1 * Math.cos(a), 12 + r1 * Math.sin(a)]); } return p; };
    return [S([[5.6, 1.2], [6.4, 1.2], [6.4, 22.8], [5.6, 22.8]], G.cream, false), S(arc(13.4, 16.2), G.wood), S(arc(14.8, 16.2), G.woodLight, false), S(arc(13.4, 16.2), 'none'),
      S(rect(14.9, 10.3, 17.6, 13.7), G.leather), S(circ(5.9, 1.6, 1.3), G.gold), S(circ(5.9, 22.4, 1.3), G.gold), S([[7, 11.6], [21, 11.6], [21, 12.4], [7, 12.4]], G.woodDark, false), S([[22.8, 12], [19.6, 10.2], [19.6, 13.8]], G.steel)];
  },
  crossbow: () => {
    const prod = []; for (let i = 0; i <= 16; i++) { const a = -2.6 + 2.06 * i / 16; prod.push([12 + 11 * Math.cos(a), 15 + 11 * Math.sin(a)]); } for (let i = 16; i >= 0; i--) { const a = -2.6 + 2.06 * i / 16; prod.push([12 + 9 * Math.cos(a), 15 + 9 * Math.sin(a)]); }
    return [S(rect(11, 6, 13, 23), G.wood), S(rect(12, 6, 13, 23), G.woodDark, false), S(rect(11, 6, 13, 23), 'none'), S(prod, G.steel), S([[3, 10.3], [21, 10.3], [21, 11], [3, 11]], G.cream, false),
      S(rect(11.6, 3.5, 12.4, 10), G.woodLight, false), S([[12, 0.8], [13.5, 4], [10.5, 4]], G.steel), S(rect(10.4, 18, 13.6, 19.6), G.gold), S(rect(10.4, 12, 13.6, 13.4), G.gold)];
  },
  thrown: () => rotate([
    S([[12, 1], [14.3, 6], [12, 15], [9.7, 6]], G.steel), S([[12, 1], [14.3, 6], [12, 15]], G.steelDark, false), S([[12, 1], [14.3, 6], [12, 15], [9.7, 6]], 'none'),
    S(rect(11, 15, 13, 18.6), G.leather), S(circ(12, 20.6, 2.6), G.gold), S(circ(12, 20.6, 1.3), '#14100c', false)], 35),
  lock: () => {
    const sh = []; for (let i = 0; i <= 12; i++) { const a = Math.PI + Math.PI * i / 12; sh.push([12 + 5.6 * Math.cos(a), 10 + 5.6 * Math.sin(a)]); } for (let i = 12; i >= 0; i--) { const a = Math.PI + Math.PI * i / 12; sh.push([12 + 3.6 * Math.cos(a), 10 + 3.6 * Math.sin(a)]); }
    return [S(sh, G.steel), S(rect(6.4, 9.6, 8.4, 11.5), G.steel), S(rect(15.6, 9.6, 17.6, 11.5), G.steel), S(rect(4.5, 11, 19.5, 22), G.gold), S(rect(12, 11, 19.5, 22), G.goldDark, false),
      S(rect(4.5, 11, 19.5, 22), 'none'), S(circ(12, 15.4, 1.8), '#3a2a12', false), S(rect(11.3, 15.6, 12.7, 19), '#3a2a12', false)];
  },
  wheel: () => {
    const out = []; for (let i = 0; i < 8; i++) { const a1 = i / 8 * 2 * Math.PI, a2 = (i + 1) / 8 * 2 * Math.PI, p = [[12, 12]]; for (let k = 0; k <= 4; k++) { const a = a1 + (a2 - a1) * k / 4; p.push([12 + 10 * Math.cos(a), 12 + 10 * Math.sin(a)]); } out.push(S(p, i % 2 ? G.crimson : G.gold, false)); }
    return [S(circ(12, 12, 11), G.goldDark), ...out, S(circ(12, 12, 10), 'none'), S(circ(12, 12, 2.6), G.goldLight), S([[9.5, 0.4], [14.5, 0.4], [12, 4.4]], G.steel)];
  },
};

function richIcon(id, name, x, y, size, opts = {}) {
  const make = ICONS[name];
  if (!make) return '';
  const k = size / 24, sw = Math.max(1, 1.25 * k);
  const shapes = make(opts);
  const path = pts => 'M' + pts.map(([px, py]) => (px * k).toFixed(1) + ' ' + (py * k).toFixed(1)).join(' L') + ' Z';
  let body = '';
  // ink outline behind outlined shapes first, then the fills on top: a clean single outline around the silhouette
  for (const s of shapes) if (s.o && s.f !== 'none') body += `<path d="${path(s.p)}" fill="${INK}" stroke="${INK}" stroke-width="${(sw * 2).toFixed(1)}" stroke-linejoin="round"/>`;
  for (const s of shapes) if (s.f !== 'none') body += `<path d="${path(s.p)}" fill="${s.f}"/>`;
  for (const s of shapes) if (s.f === 'none') body += `<path d="${path(s.p)}" fill="none" stroke="${INK}" stroke-opacity=".35" stroke-width="${(sw * 0.6).toFixed(1)}" stroke-linejoin="round"/>`;
  return `<svg id="${id}" style="position:absolute;left:${x}px;top:${y}px;overflow:visible;${opts.extra || ''}" width="${size}" height="${size}" viewBox="0 0 ${size} ${size}">${body}</svg>`;
}

module.exports = { richIcon, RICH_ICONS: Object.keys(ICONS) };
