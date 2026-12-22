// Local bridge for the Phone UI Simplifier dev plugin: GET serves files, POST saves exports/reports.
// Usage: node bridge-server.js <servedDir> <outDir>   (listens on localhost:8790 only, IPv4 and IPv6 loopback)
const http = require('http'), fs = require('fs'), path = require('path');
const SERVE = process.argv[2], OUT = process.argv[3], PORT = 8790;
fs.mkdirSync(OUT, { recursive: true });
const handler = (req, res) => {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'GET,POST,OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', '*');
  if (req.method === 'OPTIONS') { res.writeHead(204); return res.end(); }
  const name = path.basename(decodeURIComponent(req.url.split('?')[0]));
  if (req.method === 'GET') {
    const f = path.join(SERVE, name);
    if (!name || !fs.existsSync(f)) { res.writeHead(404); return res.end('missing'); }
    const ext = path.extname(name).toLowerCase();
    const type = ext === '.json' ? 'application/json' : ext === '.js' ? 'text/javascript' : ext === '.jpg' ? 'image/jpeg' : 'image/png';
    res.writeHead(200, { 'Content-Type': type });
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
