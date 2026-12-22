// node compare-alpha.js <oldDir> <newDir>
// For every PNG in both folders: how many pixels changed alpha by > 40 after a re-cut, and how many solid pixels were
// recoloured (pockets painted with the outline colour).
// Prints "name changedPixels percent" for changed files, then a JSON list of them on the last line.
const fs = require('fs'), path = require('path'), { execFileSync } = require('child_process');
const [oldDir, newDir] = process.argv.slice(2).map(p => path.resolve(p));
const EDGE = 'C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe';
const names = fs.readdirSync(newDir).filter(f => f.endsWith('.png') && fs.existsSync(path.join(oldDir, f)));
const data = {};
for (const n of names) data[n] = ['data:image/png;base64,' + fs.readFileSync(path.join(oldDir, n)).toString('base64'), 'data:image/png;base64,' + fs.readFileSync(path.join(newDir, n)).toString('base64')];
const page = path.join(process.env.TEMP, 'compare-alpha.html');
fs.writeFileSync(page, `<!doctype html><body><pre id="out"></pre><script>
const D = ${JSON.stringify(data)};
for (const n in D) D[n].forEach((u, i) => { const im = document.createElement('img'); im.id = n + '|' + i; im.src = u; document.body.appendChild(im); });
window.addEventListener('load', () => {
  const res = {};
  const px = im => { const c = document.createElement('canvas'); c.width = im.naturalWidth; c.height = im.naturalHeight; const g = c.getContext('2d'); g.drawImage(im, 0, 0); return g.getImageData(0, 0, c.width, c.height); };
  for (const n in D) {
    const a = px(document.getElementById(n + '|0')), b = px(document.getElementById(n + '|1'));
    if (a.width !== b.width || a.height !== b.height) { res[n] = { size: a.width + 'x' + a.height + ' -> ' + b.width + 'x' + b.height }; continue; }
    let up = 0, rgb = 0;
    for (let i = 3; i < a.data.length; i += 4) {
      if (Math.abs(b.data[i] - a.data[i]) > 40) up++; // either direction
      else if (a.data[i] > 200 && Math.max(Math.abs(b.data[i - 3] - a.data[i - 3]), Math.abs(b.data[i - 2] - a.data[i - 2]), Math.abs(b.data[i - 1] - a.data[i - 1])) > 40) rgb++; // repainted solid pixels (filled pockets)
    }
    res[n] = { up, rgb, pct: Math.round(up / (a.width * a.height) * 10000) / 100 };
  }
  document.getElementById('out').textContent = JSON.stringify(res);
});
</script></body>`);
const dom = execFileSync(EDGE, ['--headless=old', '--disable-gpu', '--user-data-dir=' + path.join(process.env.TEMP, 'pickaxe-hud-edge'), '--virtual-time-budget=30000', '--dump-dom', 'file:///' + page.replace(/\\/g, '/')], { maxBuffer: 100 * 1024 * 1024 }).toString();
const m = dom.match(/<pre id="out">([\s\S]*?)<\/pre>/);
const res = JSON.parse(m[1]);
const changed = [];
for (const n of Object.keys(res).sort()) {
  const r = res[n];
  if (r.size || r.up > 30 || r.rgb > 30) { changed.push(n); console.log(n.padEnd(22), r.size ? 'size ' + r.size : r.up + ' px (' + r.pct + '%)' + (r.rgb ? ', ' + r.rgb + ' px recoloured' : '')); }
}
console.log(JSON.stringify(changed));
