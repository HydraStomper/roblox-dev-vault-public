// Compare the Studio screens with the design, element by element, in 1080p design pixels.
// Studio side: UIReview dump printed as "MLSR|screen|name|parent|x|y|w|h|visible|strokePx,transp,enabled,mode|class" lines
// into Studio's log. Design side: studio/spec_<Screen>.json (positions relative to the parent, children in k).
// usage: node compare_rects.js [tolerance px] [screen]
const fs = require('fs'), path = require('path');
const tol = Number(process.argv[2] || 3), only = process.argv[3];
const logDir = path.join(process.env.LOCALAPPDATA, 'Roblox', 'logs');
const logs = fs.readdirSync(logDir).filter(f => f.endsWith('.log'))
  .map(f => ({ f, t: fs.statSync(path.join(logDir, f)).mtimeMs })).sort((a, b) => b.t - a.t).slice(0, 6);
let lines = [];
for (const { f } of logs) {
  const text = fs.readFileSync(path.join(logDir, f), 'utf8');
  const end = text.lastIndexOf('MLSR|END');
  if (end < 0) continue;
  // take the last complete dump only (after the last MLSR|START)
  lines = text.slice(Math.max(0, text.lastIndexOf("MLSR|START", end)), end).split(/\r?\n/).map(l => { const i = l.indexOf('MLSR|'); return i >= 0 ? l.slice(i) : null; }).filter(Boolean);
  break;
}
const studio = {};
for (const l of lines) {
  const p = l.split('|');
  if (p.length < 11) continue;
  const [, screen, name, parent, x, y, w, h, vis, stroke, cls] = p;
  (studio[screen] = studio[screen] || []).push({ name, parent, x: +x, y: +y, w: +w, h: +h, vis: vis === '1', stroke, cls });
}
// keep only the newest dump per screen (a screen dumped twice keeps the later half)
for (const s in studio) {
  const seen = new Map(); const out = [];
  for (const e of studio[s]) { const key = e.parent + '/' + e.name; if (!seen.has(key)) seen.set(key, 0); seen.set(key, seen.get(key) + 1); out.push(e); }
}
const report = [];
for (const screen of Object.keys(studio)) {
  if (only && screen !== only) continue;
  const spec = JSON.parse(fs.readFileSync(path.join(__dirname, 'spec_' + screen + '.json'), 'utf8'));
  const byName = {}, byPair = {};
  const walk = (n, ox, oy, parent) => {
    const ax = ox + (n.x || 0), ay = oy + (n.y || 0);
    const e = { name: n.n, parent, x: ax, y: ay, w: n.w, h: n.h, sw: n.strokes ? n.sw : 0, so: n.strokes ? n.strokes[0].o : 0, text: n.s };
    (byName[n.n] = byName[n.n] || []).push(e);
    byPair[parent + '/' + n.n] = e;
    for (const c of n.k || []) walk(c, ax, ay, n.n);
  };
  walk(spec, 0, 0, '');
  const rows = [];
  let matched = 0;
  for (const s of studio[screen]) {
    let d = byPair[s.parent + '/' + s.name];
    if (!d && byName[s.name] && byName[s.name].length === 1) d = byName[s.name][0];
    if (!d) continue;
    matched++;
    const dx = s.x - d.x, dy = s.y - d.y, dw = s.w - d.w, dh = s.h - d.h;
    const issues = [];
    if (Math.max(Math.abs(dx), Math.abs(dy)) > tol) issues.push(`pos ${dx.toFixed(0)},${dy.toFixed(0)}`);
    if (Math.max(Math.abs(dw), Math.abs(dh)) > tol) issues.push(`size ${dw.toFixed(0)},${dh.toFixed(0)}`);
    const [spx, str, sen] = (s.stroke || '').split(',');
    if (d.sw && !s.stroke) issues.push(`stroke missing (design ${d.sw}px)`);
    else if (d.sw && Math.abs(+spx - d.sw) > 0.6) issues.push(`stroke ${(+spx).toFixed(1)}px vs ${d.sw}px`);
    if (s.stroke && sen === '0') issues.push('stroke disabled');
    if (issues.length) rows.push(`${s.parent}/${s.name} [${s.cls}${s.vis ? '' : ', hidden'}] ${issues.join('; ')}`);
  }
  report.push(`== ${screen}: ${studio[screen].length} studio, ${matched} matched, ${rows.length} off`);
  report.push(...rows);
}
console.log(report.join('\n'));
