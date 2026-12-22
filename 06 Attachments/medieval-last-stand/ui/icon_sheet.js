// Review sheet for the full-colour icons: each icon on a blue item card (big) and on a dark plate (small, HUD size).
// node icon_sheet.js -> icon_sheet.html (1920x1080)
const fs = require('fs'), path = require('path');
const { richIcon, RICH_ICONS } = require('./icons_rich');
const T = f => 'data:image/jpeg;base64,' + fs.readFileSync(path.join(__dirname, 'textures', f + '.jpg')).toString('base64');
const card = T('baked_card_metal'), plate = T('baked_plate_metal'), bg = T('baked_bg_grunge');
const names = { gem: 'GEM', coin: 'COIN', xp: 'XP', crate: 'CRATE', potion: 'POTION', bandage: 'BANDAGE', crown: 'VIP', trophy: 'TROPHY', banner: 'BANNER', helm: 'ARMOR',
  backpack: 'BACKPACK', shield: 'SHIELD', sword: 'SWORD', dagger: 'DAGGER', axe: 'AXE', spear: 'SPEAR', mace: 'MACE', bow: 'BOW', crossbow: 'CROSSBOW', thrown: 'KNIVES', lock: 'LOCKED', wheel: 'SPIN' };
let h = '';
RICH_ICONS.forEach((n, i) => {
  const x = 40 + (i % 8) * 232, y = 40 + Math.floor(i / 8) * 330;
  h += `<div style="position:absolute;left:${x}px;top:${y}px;width:212px;height:212px;border-radius:3px;background:#0d3c80 url(${card}) center/cover;box-shadow:0 0 0 1.5px #a9844a,0 4px 10px rgba(0,0,0,.55)"></div>`;
  h += richIcon('Big' + n, n, x + 36, y + 22, 140);
  h += `<div style="position:absolute;left:${x}px;top:${y + 178}px;width:212px;text-align:center;font:900 18px Montserrat;color:#fff;text-shadow:0 2px 2px rgba(0,0,0,.6)">${names[n] || n}</div>`;
  h += `<div style="position:absolute;left:${x}px;top:${y + 226}px;width:212px;height:56px;border-radius:3px;background:#2a2420 url(${plate}) center/cover;box-shadow:inset 0 0 0 1px rgba(201,164,92,.6)"></div>`;
  h += richIcon('Small' + n, n, x + 12, y + 237, 34) + `<div style="position:absolute;left:${x + 58}px;top:${y + 242}px;font:900 22px Montserrat;color:#f3c75a">1,250</div>`;
});
fs.writeFileSync(path.join(__dirname, 'icon_sheet.html'), `<!doctype html><html><head><meta charset="utf-8"><link href="https://fonts.googleapis.com/css2?family=Montserrat:wght@800;900&display=block" rel="stylesheet"></head>
<body style="margin:0"><section class="screen" id="IconSheet" style="position:relative;width:1920px;height:1080px;overflow:hidden;background:#120d09 url(${bg}) 0 0/1920px 1080px">${h}</section></body></html>`);
console.log(RICH_ICONS.length, 'icons');
