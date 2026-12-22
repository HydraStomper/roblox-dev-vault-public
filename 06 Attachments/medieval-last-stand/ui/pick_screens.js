// node pick_screens.js <theme> <out.html> Name1 Name2 ...  -> a page with only those screens (for one html_to_figma call)
const fs = require('fs'), path = require('path');
const [theme, out, ...keep] = process.argv.slice(2);
const s = fs.readFileSync(path.join(__dirname, 'screens_' + theme + '.html'), 'utf8');
const head = s.slice(0, s.indexOf('<section')).replace(/<script>[\s\S]*?<\/script>/, '');
const secs = s.match(/<section class="screen" id="[^"]+">[\s\S]*?<\/section>/g).filter(x => keep.includes(x.match(/id="([^"]+)"/)[1]));
fs.writeFileSync(out, head + secs.join('\n') + '</body></html>');
console.log(secs.length, 'screens', (fs.statSync(out).size / 1e6).toFixed(1) + ' MB');
