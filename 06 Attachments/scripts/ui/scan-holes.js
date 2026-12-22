// node scan-holes.js <dir>
// Finds see-through spots INSIDE each PNG: pixels below alpha 250 that the transparent outside can't reach.
// Also reports leftover background colour (pink, magenta-like) on solid pixels. Prints "name holes / pink" per file.
const fs = require('fs'), path = require('path'), { execFileSync } = require('child_process');
const dir = path.resolve(process.argv[2]);
const EDGE = 'C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe';
const data = {};
for (const f of fs.readdirSync(dir).filter(f => f.endsWith('.png'))) data[f] = 'data:image/png;base64,' + fs.readFileSync(path.join(dir, f)).toString('base64');
const page = path.join(process.env.TEMP, 'scan-holes.html');
fs.writeFileSync(page, `<!doctype html><body><pre id="out"></pre><script>
const D = ${JSON.stringify(data)};
for (const n in D) { const im = document.createElement('img'); im.id = n; im.src = D[n]; document.body.appendChild(im); }
window.addEventListener('load', () => {
  const res = {};
  for (const n in D) {
    const im = document.getElementById(n), W = im.naturalWidth, H = im.naturalHeight, c = document.createElement('canvas');
    c.width = W; c.height = H; const g = c.getContext('2d'); g.drawImage(im, 0, 0); const d = g.getImageData(0, 0, W, H).data;
    const N = W * H, out = new Uint8Array(N), st = [];
    const clear = i => d[i * 4 + 3] < 250;
    for (let x = 0; x < W; x++) for (const y of [0, H - 1]) { const i = y * W + x; if (clear(i) && !out[i]) { out[i] = 1; st.push(i); } }
    for (let y = 0; y < H; y++) for (const x of [0, W - 1]) { const i = y * W + x; if (clear(i) && !out[i]) { out[i] = 1; st.push(i); } }
    while (st.length) { const q = st.pop(), x = q % W; for (const t of [x > 0 ? q - 1 : -1, x < W - 1 ? q + 1 : -1, q - W, q + W]) if (t >= 0 && t < N && !out[t] && clear(t)) { out[t] = 1; st.push(t); } }
    // inner see-through spots, grouped
    const seen = new Uint8Array(N), holes = [];
    for (let s = 0; s < N; s++) {
      if (out[s] || seen[s] || !clear(s)) continue;
      const q2 = [s]; seen[s] = 1; let n = 0, x0 = W, y0 = H, x1 = 0, y1 = 0, amin = 255;
      while (q2.length) {
        const q = q2.pop(), x = q % W, y = (q - x) / W; n++; amin = Math.min(amin, d[q * 4 + 3]);
        x0 = Math.min(x0, x); y0 = Math.min(y0, y); x1 = Math.max(x1, x); y1 = Math.max(y1, y);
        for (const t of [x > 0 ? q - 1 : -1, x < W - 1 ? q + 1 : -1, q - W, q + W]) if (t >= 0 && t < N && !seen[t] && !out[t] && clear(t)) { seen[t] = 1; q2.push(t); }
      }
      if (n >= 4) holes.push({ n, box: [x0, y0, x1 - x0 + 1, y1 - y0 + 1], amin });
    }
    // pink: solid pixels that look like the magenta key (R and B high, G low, R ~= B)
    let pink = 0;
    for (let i = 0; i < N; i++) { const r = d[i * 4], gg = d[i * 4 + 1], b = d[i * 4 + 2]; if (d[i * 4 + 3] >= 250 && r > 200 && b > 200 && gg < 40 && Math.abs(r - b) < 30) pink++; }
    res[n] = { W, H, holes, pink };
  }
  document.getElementById('out').textContent = JSON.stringify(res);
});
</script></body>`);
const dom = execFileSync(EDGE, ['--headless=old', '--disable-gpu', '--user-data-dir=' + path.join(process.env.TEMP, 'pickaxe-hud-edge'), '--virtual-time-budget=30000', '--dump-dom', 'file:///' + page.replace(/\\/g, '/')], { maxBuffer: 100 * 1024 * 1024 }).toString();
const res = JSON.parse(dom.match(/<pre id="out">([\s\S]*?)<\/pre>/)[1]);
for (const n of Object.keys(res).sort()) {
  const r = res[n];
  const holes = r.holes.map(h => h.n + 'px@' + h.box.join(',') + (h.amin > 0 ? ' (partly see-through, min alpha ' + h.amin + ')' : ''));
  console.log(n.padEnd(22), (r.W + 'x' + r.H).padEnd(10), 'holes: ' + (holes.join(' | ') || '-'), ' pink: ' + r.pink);
}
