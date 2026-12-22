// Saves what the STS Frame Builder plugin posts, and serves icon files to it. Run: node bridge.js   Port 8799, files land in ../export.
// GET /icons lists every icon name in upload_order.json; GET /icon/<name> sends that icon's PNG (so the plugin can add icons Figma lacks).
const http = require('http'), fs = require('fs'), path = require('path');
const dir = path.join(__dirname, '..', 'export');
const order = JSON.parse(fs.readFileSync(path.join(__dirname, '..', '..', 'upload_order.json'), 'utf8').replace(/^﻿/, ''));
fs.mkdirSync(dir, { recursive: true });
http.createServer((req, res) => {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Headers', '*');
  if (req.method === 'OPTIONS') { res.end(); return; }
  if (req.method === 'POST' && req.url.startsWith('/save/')) {
    const chunks = [];
    req.on('data', c => chunks.push(c));
    req.on('end', () => { fs.writeFileSync(path.join(dir, decodeURIComponent(path.basename(req.url))), Buffer.concat(chunks)); res.end('ok'); });
    return;
  }
  if (req.method === 'GET' && req.url === '/icons') { res.end(JSON.stringify(order.map(o => o.name))); return; }
  if (req.method === 'GET' && req.url.startsWith('/icon/')) {
    const o = order.find(x => x.name === decodeURIComponent(req.url.slice(6)));
    if (o && fs.existsSync(o.path)) { res.setHeader('Content-Type', 'image/png'); res.end(fs.readFileSync(o.path)); return; }
  }
  res.statusCode = 404; res.end();
}).listen(8799, () => console.log('bridge on 8799'));
