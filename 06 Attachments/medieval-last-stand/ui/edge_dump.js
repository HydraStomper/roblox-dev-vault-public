// Headless Edge --dump-dom that works with Edge 157+: its stdout no longer reaches a node pipe, so the
// DOM goes through a file (PowerShell Start-Process -RedirectStandardOutput).
const fs = require('fs'), path = require('path'), { execFileSync } = require('child_process');
const EDGE = 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe';
module.exports = function dumpDom(url, args = []) {
  const out = path.join(process.env.TEMP, 'mls-dump-' + process.pid + '.html');
  try { fs.unlinkSync(out); } catch (e) {}
  const list = ['--headless=new', '--disable-gpu', ...args, '--dump-dom', url].map(a => "'" + (/ /.test(a) ? '"' + a.replace(/ /g, '%20') + '"' : a).replace(/'/g, "''") + "'").join(',');
  execFileSync('powershell', ['-NoProfile', '-Command', `Start-Process '${EDGE}' -ArgumentList ${list} -Wait -RedirectStandardOutput '${out}' -RedirectStandardError '${out}.err'`], { stdio: 'ignore' });
  return fs.readFileSync(out, 'utf8');
};
