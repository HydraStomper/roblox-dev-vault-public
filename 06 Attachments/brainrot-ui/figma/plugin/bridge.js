// Serves icon files and exports, and saves what the Brainrot UI Builder plugin posts. Run: node bridge.js
// Port 8801. Plugin posts land in ../export. GET /file/<name> serves ../export for upload_image and Studio fetches.
// GET /vault/<name> serves the shared Luau modules in 06 Attachments/scripts/ui.
const http = require('http'), fs = require('fs'), path = require('path');
const icons = JSON.parse(fs.readFileSync(path.join(__dirname, 'icons.json'), 'utf8').replace(/^﻿/, ''));
const dir = path.join(__dirname, '..', 'export');
const scripts = path.join(__dirname, '..', '..', '..', 'scripts', 'ui');
fs.mkdirSync(dir, { recursive: true });
const send = (res, file, type) => {
  if (!fs.existsSync(file)) { res.statusCode = 404; res.end(); return; }
  res.setHeader('Content-Type', type);
  res.end(fs.readFileSync(file));
};
http.createServer((req, res) => {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Headers', '*');
  if (req.method === 'OPTIONS') { res.end(); return; }
  const name = path.basename(decodeURIComponent(req.url));
  if (req.method === 'GET' && req.url.startsWith('/icon/')) {
    const ic = icons.find(i => i.name === name);
    if (!ic) { res.statusCode = 404; res.end(); return; }
    send(res, ic.path, 'image/png');
    return;
  }
  if (req.method === 'GET' && req.url.startsWith('/file/')) {
    send(res, path.join(dir, name), /\.png$/.test(name) ? 'image/png' : /\.jpg$/.test(name) ? 'image/jpeg' : 'application/json');
    return;
  }
  if (req.method === 'GET' && req.url.startsWith('/vault/')) { send(res, path.join(scripts, name), 'text/plain'); return; }
  if (req.method === 'POST' && req.url.startsWith('/save/')) {
    const chunks = [];
    req.on('data', c => chunks.push(c));
    req.on('end', () => { fs.writeFileSync(path.join(dir, name), Buffer.concat(chunks)); res.end('ok'); });
    return;
  }
  res.statusCode = 404; res.end();
}).listen(8801, () => console.log('bridge on 8801'));
