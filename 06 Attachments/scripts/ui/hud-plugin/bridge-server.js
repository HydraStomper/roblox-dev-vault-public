// Local bridge for the HUD Builder dev plugin: GET serves files from <servedDir>, POST saves into <outDir>.
// Usage: node bridge-server.js <servedDir> <outDir> [port]   (loopback only, default port 8795)
const http = require('http'), fs = require('fs'), path = require('path');
const SERVE = process.argv[2], OUT = process.argv[3], PORT = Number(process.argv[4] || 8795);
fs.mkdirSync(OUT, { recursive: true });
const TYPES = { '.json': 'application/json', '.jpg': 'image/jpeg', '.png': 'image/png' };
const handler = (req, res) => {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'GET,POST,OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', '*');
  if (req.method === 'OPTIONS') { res.writeHead(204); return res.end(); }
  const name = path.basename(decodeURIComponent(req.url.split('?')[0]));
  if (req.method === 'GET') {
    const f = path.join(SERVE, name);
    if (!name || !fs.existsSync(f)) { res.writeHead(404); return res.end('missing'); }
    res.writeHead(200, { 'Content-Type': TYPES[path.extname(name).toLowerCase()] || 'application/octet-stream' });
    return fs.createReadStream(f).pipe(res);
  }
  if (req.method === 'POST') {
    const chunks = [];
    req.on('data', c => chunks.push(c));
    req.on('end', () => { fs.writeFileSync(path.join(OUT, name), Buffer.concat(chunks)); console.log('saved', name); res.writeHead(200); res.end('ok'); });
    return;
  }
  res.writeHead(405); res.end();
};
for (const host of ['127.0.0.1', '::1']) http.createServer(handler).listen(PORT, host, () => console.log('bridge on ' + host + ':' + PORT));
