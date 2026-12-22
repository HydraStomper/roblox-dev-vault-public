// Medieval Last Stand UI, round 3 (2026-11-21). Owner: "redo the UIs you made and make them in Figma first, then on
// Studio because they look bad". The screens added on 2026-11-20 were coded straight in Studio (Gotham text, green
// buttons, plain boxes). These are drawn in the game's own style (Forged frame, grunge textures, royal cards,
// Cinzel, gold + parchment, AI icons) and go to Figma, then to Studio through the usual import.
//   DailyRewards  7-day streak; day 2 and day 7 are daily-only weapon skins (Rust Fang, Solar)
//   CrateOpen     the reel (cards slide under a gold marker)
//   CrateResult   the words and buttons over the 3D showcase room
//   LockerTitles  the Locker's TITLES tab with a SORT button
//   ShopCrates    each crate has its own coin and gem buttons (replaces the single OPEN button)
//   GameFeedback  reference sheet for the coded in-game bits (zone arrow, hit numbers, title tag, reward burst)
// build_ui.js calls this with its own helpers.
module.exports = function (H) {
  const { C, RARITY, T, box, pic, txt, cin, leather, crimson, leatherCss, icon, itemCard, rarityTag, tag, button, tabRow, windowFrame, blurred, sharp, fadeList, sep, vdiv, bar, currency, IM, SHADOW } = H;
  const S = {};

  // ---------------------------------------------------------------- DAILY REWARDS
  function dayTile(n, x, y, w, h, glyph, label, o = {}) {
    const id = 'Day' + n, rare = o.rarity && RARITY[o.rarity];
    let s = box(id, x, y, w, h, `border-radius:3px;overflow:hidden;background:${T.cardBg};box-shadow:0 0 0 ${o.today || o.big ? 3 : 1.5}px ${o.today || o.big ? C.goldHi : C.goldDeep},0 4px 10px rgba(0,0,0,.55)${o.today ? ',0 0 22px rgba(246,220,156,.6)' : ''};`,
      `<div style="position:absolute;left:0;top:0;width:${w}px;height:44px;background:#140f0b;box-shadow:inset 0 -1px 0 ${C.goldDeep}"></div>` +
      `<div style="position:absolute;left:0;top:${h - 48}px;width:${w}px;height:48px;background:#140f0b;box-shadow:inset 0 1px 0 ${C.goldDeep}"></div>` +
      (rare ? `<div style="position:absolute;left:0;top:${h - 54}px;width:${w}px;height:6px;background:linear-gradient(90deg,${rare[0]},${rare[1]},${rare[0]})"></div>` : ''));
    s += cin(id + 'Title', 'DAY ' + n, x + w / 2, y + 9, o.big ? 26 : 21, o.big ? C.goldHi : C.gold, { align: 'center', w });
    if (o.big) s += box(id + 'Glow', x + 3, y + 47, w - 6, h - 98, 'background:linear-gradient(180deg,rgba(249,212,60,.38) 0%,rgba(249,212,60,0) 70%);');
    const art = o.big ? 210 : Math.min(w - 36, 118);
    s += icon(id + 'Icon', glyph, x + (w - art) / 2, y + (o.big ? 88 : 104), art, glyph === 'gem' ? '#5aa2f2' : C.goldHi, T.cardHole);
    if (o.name) s += cin(id + 'Name', o.name, x + w / 2, y + h - 132, o.big ? 30 : 17, rare ? rare[1] : C.goldHi, { align: 'center', w });
    if (o.rarity) s += rarityTag(id + 'Rarity', o.rarity, x + (w - (o.big ? 150 : 120)) / 2, y + h - 96, o.big ? 150 : 120, 24);
    s += txt(id + 'Amount', label, x + w / 2, y + h - 38, o.big ? 22 : 19, C.number, { align: 'center', weight: 900, w });
    if (o.only) s += tag(id + 'Only', 'ONLY HERE', x + (w - 104) / 2, y + 52, 104, 22, 12);
    if (o.claimed) s += box(id + 'Done', x, y, w, h, 'background:rgba(8,6,5,.62);border-radius:3px;') +
      box(id + 'Check', x + w / 2 - 30, y + h / 2 - 50, 60, 60, `background:${C.goldHi};border-radius:30px;box-shadow:0 0 0 3px #140c00,0 4px 10px rgba(0,0,0,.6);`) + icon(id + 'CheckIcon', 'check', x + w / 2 - 19, y + h / 2 - 39, 38, '#140c00');
    if (o.today) s += crimson(id + 'Today', x + (w - 112) / 2, y - 36, 112, 32) + cin(id + 'TodayText', 'TODAY', x + w / 2, y - 31, 17, C.goldHi, { align: 'center', w: 112 });
    return s;
  }
  S.DailyRewards = () => {
    let h = blurred();
    const X = 230, Y = 120, W = 1460, H = 840;
    h += windowFrame('DailyWindow', X, Y, W, H, 'DAILY REWARDS');
    h += txt('DailyNote', 'Come back every day! Day 7 is a legendary skin you can only get here.', X + 40, Y + 100, 20, C.parchment);
    const days = [['coin', '100 COINS'], ['sword', 'SKIN', { name: 'RUST FANG', rarity: 'Common', only: true }], ['gem', '3 GEMS'], ['coin', '250 COINS'], ['gem', '5 GEMS'], ['crate', 'CRATE', { name: 'KNIGHT CRATE' }]];
    days.forEach(([g, l, o = {}], i) => { h += dayTile(i + 1, X + 40 + i * 174, Y + 170, 160, 420, g, l, { ...o, claimed: i < 2, today: i === 2 }); });
    h += dayTile(7, X + 1090, Y + 170, 330, 420, 'sword', 'LEGENDARY SKIN', { name: 'SOLAR', rarity: 'Legendary', only: true, big: true });
    h += button('ClaimButton', 'crimson', X + W / 2 - 230, Y + 630, 460, 88, 'CLAIM DAY 3', 32);
    h += txt('DailyMiss', 'Miss 2 days and you start again from day 1.', X + W / 2, Y + 742, 18, C.parchment, { align: 'center', extra: 'opacity:.85;' });
    return h;
  };

  // ---------------------------------------------------------------- CRATE OPEN (reel)
  S.CrateOpen = () => {
    let h = blurred() + box('DarkScrim', 0, 0, 1920, 1080, 'background:rgba(6,4,3,.82);');
    h += icon('OpenCrateIcon', 'crate', 960 - 50, 96, 100, RARITY.Rare[1], T.cardHole);
    h += cin('OpenTitle', 'KNIGHT CRATE', 960, 200, 54, C.goldHi, { align: 'center' });
    h += box('ReelBand', 0, 320, 1920, 420, 'background:#0c0907;box-shadow:inset 0 3px 0 #a9844a,inset 0 -3px 0 #a9844a,0 10px 30px rgba(0,0,0,.7);');
    const cards = [['axe', 'Common'], ['sword', 'Rare'], ['helm', 'Uncommon'], ['spear', 'Epic'], ['sword', 'Legendary'], ['shield', 'Common'], ['mace', 'Rare'], ['helm', 'Uncommon'], ['dagger', 'Epic']];
    cards.forEach(([g, r], i) => {
      const x = 960 - 115 + (i - 4) * 250, y = 365, w = 230, ht = 330, id = 'ReelCard' + (i + 1), [a, b] = RARITY[r];
      h += box(id, x, y, w, ht, `border-radius:3px;overflow:hidden;background:${T.cardBg};box-shadow:0 0 0 ${i === 4 ? 3 : 1.5}px ${i === 4 ? C.goldHi : C.goldDeep},0 4px 10px rgba(0,0,0,.55);`,
        `<div style="position:absolute;left:0;top:${ht - 16}px;width:${w}px;height:16px;background:linear-gradient(90deg,${a},${b},${a})"></div>`);
      h += icon(id + 'Icon', g, x + 35, y + 50, 160, b, T.cardHole);
      h += txt(id + 'Name', r.toUpperCase(), x + w / 2, y + ht - 56, 17, b, { align: 'center', weight: 900, w });
    });
    h += box('ReelFadeLeft', 0, 323, 420, 414, 'background:linear-gradient(90deg,rgba(12,9,7,1) 0%,rgba(12,9,7,0) 100%);');
    h += box('ReelFadeRight', 1500, 323, 420, 414, 'background:linear-gradient(270deg,rgba(12,9,7,1) 0%,rgba(12,9,7,0) 100%);');
    h += box('ReelLine', 958, 330, 4, 400, `background:${C.goldHi};box-shadow:0 0 12px rgba(246,220,156,.9);`);
    h += `<svg id="ReelMarkerTop" style="position:absolute;left:928px;top:300px" width="64" height="50" viewBox="0 0 64 50"><path d="M3 3 L61 3 L32 47 Z" fill="${C.goldHi}" stroke="#1a130c" stroke-width="3"/></svg>`;
    h += `<svg id="ReelMarkerBottom" style="position:absolute;left:928px;top:710px" width="64" height="50" viewBox="0 0 64 50"><path d="M3 47 L61 47 L32 3 Z" fill="${C.goldHi}" stroke="#1a130c" stroke-width="3"/></svg>`;
    h += txt('OpenHint', 'Good luck!', 960, 790, 26, C.parchment, { align: 'center', weight: 900 });
    return h;
  };

  // ---------------------------------------------------------------- CRATE RESULT (over the 3D showcase room)
  S.CrateResult = () => {
    let h = sharp() + icon('ShowcaseStandIn', 'sword', 760, 300, 400, C.goldHi);
    h += box('ResultTopFade', 0, 0, 1920, 300, 'background:linear-gradient(180deg,rgba(8,6,5,.85) 0%,rgba(8,6,5,0) 100%);');
    h += box('ResultBottomFade', 0, 780, 1920, 300, 'background:linear-gradient(0deg,rgba(8,6,5,.9) 0%,rgba(8,6,5,0) 100%);');
    h += cin('ResultTop', 'YOU GOT', 960, 50, 30, C.parchment, { align: 'center' });
    h += cin('ResultName', 'SOLAR', 960, 88, 76, C.goldHi, { align: 'center' });
    h += rarityTag('ResultRarity', 'Legendary', 960 - 95, 186, 190, 32);
    h += txt('ResultType', 'SWORD SKIN', 960, 228, 22, C.parchment, { align: 'center', weight: 900 });
    h += leather('AgainButton', 540, 920, 400, 96) + cin('AgainButtonLabel', 'OPEN AGAIN', 740, 930, 30, C.goldHi, { align: 'center', w: 400 }) +
      icon('AgainPriceIcon', 'coin', 690, 974, 30, C.number, T.surfaceHole) + txt('AgainPrice', '400', 728, 975, 24, C.number, { weight: 900 });
    h += crimson('ClaimButton', 980, 920, 400, 96) + cin('ClaimButtonLabel', 'CLAIM', 1180, 942, 40, C.goldHi, { align: 'center', w: 400 });
    return h;
  };

  // ---------------------------------------------------------------- LOCKER: TITLES
  S.LockerTitles = () => {
    let h = blurred();
    const X = 230, Y = 120, W = 1460, H = 840, ep = RARITY.Epic[1];
    h += windowFrame('LockerWindow', X, Y, W, H, 'LOCKER') + tabRow('LockerTab', X + 500, Y + 104, ['ARMOR', 'SKINS', 'TITLES'], 2);
    h += button('SortButton', 'leather', X + 1120, Y + 104, 300, 50, 'SORT: RARITY', 18, 'sort');
    h += box('Preview', X + 40, Y + 104, 420, 620, `border-radius:3px;background:linear-gradient(180deg,#1f1913,#0e0b09);box-shadow:inset 0 0 0 1px rgba(169,132,74,.55),0 4px 10px rgba(0,0,0,.55);`) +
      icon('PreviewFigure', 'helm', X + 110, Y + 260, 280, C.goldDeep, '#14100c');
    h += leather('TagPreview', X + 70, Y + 150, 360, 84) + cin('TagPreviewTitle', 'CHAMPION', X + 250, Y + 158, 30, ep, { align: 'center', w: 360 }) + txt('TagPreviewName', 'Knight42', X + 250, Y + 198, 20, C.parchment, { align: 'center', weight: 900, w: 360 });
    h += rarityTag('PreviewRarity', 'Epic', X + 188, Y + 650);
    h += button('EquipButton', 'crimson', X + 40, Y + 744, 420, 60, 'WEAR TITLE', 24);
    const titles = [['NEWCOMER', 'Common', 'Play 1 match', 1, 1, 'worn'], ['BRAWLER', 'Common', 'Knock out 1 player', 1, 1], ['CHAMPION', 'Epic', 'Knock out 150 players', 150, 150, 'picked'], ['VICTOR', 'Uncommon', 'Win 1 match', 1, 1],
      ['SURVIVOR', 'Rare', 'Win 5 matches', 3, 5], ['VETERAN', 'Rare', 'Play 40 matches', 22, 40], ['KING OF THE HILL', 'Legendary', 'Win 50 matches', 3, 50], ['COLLECTOR', 'Uncommon', 'Own 10 skins', 6, 10]];
    let list = '';
    titles.forEach(([n, r, how, got, need, st], k) => {
      const x = (k % 2) * 466, y = Math.floor(k / 2) * 146, id = 'Title' + (k + 1), [a, b] = RARITY[r], owned = got >= need;
      list += box(id, x, y, 450, 132, leatherCss() + (st === 'picked' ? `box-shadow:inset 0 0 0 2px ${C.goldHi},0 4px 10px rgba(0,0,0,.55),0 0 16px rgba(246,220,156,.45);` : ''),
        `<div style="position:absolute;left:0;top:0;width:10px;height:132px;background:linear-gradient(180deg,${b},${a})"></div>`);
      list += icon(id + 'Icon', 'scroll', x + 22, y + 30, 70, C.parchment, T.surfaceHole);
      list += cin(id + 'Name', n, x + 106, y + 16, 22, b, { w: 330 }) + txt(id + 'How', how, x + 106, y + 52, 16, C.parchment, { w: 330 });
      list += bar(id + 'Bar', x + 106, y + 92, 230, 12, Math.min(1, got / need)) + txt(id + 'Count', owned ? 'DONE' : got + ' / ' + need, x + 432, y + 86, 16, C.number, { align: 'right', weight: 900, w: 90 });
      if (st === 'worn') list += box(id + 'Worn', x + 344, y + 14, 92, 26, `background:${C.goldHi};border-radius:2px;`) + txt(id + 'WornText', 'WORN', x + 390, y + 18, 14, '#140c00', { align: 'center', weight: 900, shadow: false, w: 92 });
      if (!owned) list += box(id + 'Lock', x, y, 450, 132, 'background:rgba(8,6,5,.45);border-radius:3px;') + icon(id + 'LockIcon', 'lock', x + 400, y + 14, 34, C.parchment, '#14100c');
    });
    h += box('TitleList', X + 500, Y + 176, 920, 584, 'overflow:hidden;', list + fadeList('TitleListFade', 0, 540, 920));
    h += txt('LockerNote', 'Your title shows above your head. Looks only.', X + 500, Y + 790, 17, C.parchment, { extra: 'opacity:.85;' });
    return h;
  };

  // ---------------------------------------------------------------- SHOP CRATES (coin + gem buttons on every crate)
  S.ShopCrates = (shopTop) => {
    let h = blurred();
    const X = 230, Y = 120, W = 1460, H = 840;
    h += windowFrame('ShopWindow', X, Y, W, H, 'SHOP') + shopTop(X, Y, W, 0) + sep('ShopLine', X + 40, Y + 170, W - 80);
    const crates = [['WOOD CRATE', 'Common', '150', '15'], ['KNIGHT CRATE', 'Rare', '400', '40'], ['ROYAL CRATE', 'Legendary', '1,000', '100']];
    crates.forEach(([n, r, coins, gems], i) => {
      const cx = X + 40 + i * 300, cy = Y + 196, k = 'Crate' + (i + 1);
      h += box(k, cx, cy, 280, 560, `border-radius:3px;overflow:hidden;box-shadow:0 0 0 ${i === 1 ? 3 : 1.5}px ${i === 1 ? C.goldHi : C.goldDeep},0 4px 10px rgba(0,0,0,.55);background:${T.cardBg};`,
        `<div style="position:absolute;left:0;top:0;width:280px;height:3px;background:linear-gradient(180deg,${C.goldHi},${C.goldDeep})"></div><div style="position:absolute;left:0;top:380px;width:280px;height:180px;background:#140f0b;box-shadow:inset 0 1px 0 ${C.goldDeep}"></div>`);
      h += rarityTag(k + 'Rarity', r, cx + 78, cy + 18) + icon(k + 'Icon', 'crate', cx + 60, cy + 70, 160, RARITY[r][1], T.cardHole);
      h += cin(k + 'Name', n, cx + 140, cy + 270, 24, C.goldHi, { align: 'center', w: 280 }) + txt(k + 'Info', 'Weapon and armor skins', cx + 140, cy + 310, 16, C.parchment, { align: 'center', w: 280 });
      h += leather(k + 'CoinsBuy', cx + 16, cy + 398, 248, 64) + icon(k + 'CoinsBuyIcon', 'coin', cx + 40, cy + 410, 40, C.number, T.surfaceHole) + cin(k + 'CoinsBuyLabel', coins, cx + 160, cy + 414, 28, C.number, { align: 'center', w: 180 });
      h += leather(k + 'GemsBuy', cx + 16, cy + 476, 248, 64) + icon(k + 'GemsBuyIcon', 'gem', cx + 40, cy + 488, 40, '#5aa2f2', T.surfaceHole) + cin(k + 'GemsBuyLabel', gems, cx + 160, cy + 492, 28, '#9fd0ff', { align: 'center', w: 180 });
    });
    h += txt('GemNote', 'Pay with coins or with gems. Gems are rare: win matches and come back daily.', X + 40, Y + H - 64, 16, C.parchment, { extra: 'opacity:.85;' });
    h += vdiv('ShopDivider', X + 960, Y + 196, 580);
    h += cin('RatesTitle', 'DROP RATES', X + 1000, Y + 196, 22) + txt('RatesFor', 'Knight Crate', X + 1000, Y + 232, 17, C.parchment);
    [['Common', '55%'], ['Uncommon', '27%'], ['Rare', '12%'], ['Epic', '5%'], ['Legendary', '1%']].forEach(([r, p], i) => {
      const ry = Y + 276 + i * 76;
      h += leather('Rate' + r, X + 1000, ry, 420, 62) + rarityTag('Rate' + r + 'Tag', r, X + 1016, ry + 19) + txt('Rate' + r + 'Value', p, X + 1400, ry + 17, 24, C.number, { align: 'right', weight: 900 });
    });
    return h;
  };

  // ---------------------------------------------------------------- IN-GAME FEEDBACK (reference for the coded parts)
  S.GameFeedback = () => {
    let h = sharp() + box('FeedbackScrim', 0, 0, 1920, 1080, 'background:rgba(6,4,3,.25);');
    const OUT = 'text-shadow:0 0 1px #1a130c,0 3px 0 #1a130c,3px 0 0 #1a130c,-3px 0 0 #1a130c,0 -3px 0 #1a130c,0 6px 10px rgba(0,0,0,.6);';
    // zone arrow
    h += `<svg id="ZoneArrow" style="position:absolute;left:860px;top:250px" width="200" height="240" viewBox="0 0 200 240"><defs><linearGradient id="za" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#f6dc9c"/><stop offset="1" stop-color="#d9a23a"/></linearGradient></defs><path d="M100 8 L192 112 L134 112 L134 232 L66 232 L66 112 L8 112 Z" fill="url(#za)" stroke="#1a130c" stroke-width="8" stroke-linejoin="round"/></svg>`;
    h += crimson('RunPlate', 740, 500, 440, 72) + cin('RunText', 'RUN THIS WAY!', 960, 512, 38, C.goldHi, { align: 'center' });
    // hit numbers
    h += cin('HitNumber', '24', 1430, 250, 60, '#ffffff', { align: 'center', w: 200, extra: OUT });
    h += cin('HitNumberHeavy', '48', 1580, 190, 84, C.goldHi, { align: 'center', w: 200, extra: OUT });
    h += cin('KoText', 'KO!', 1700, 300, 96, '#ff5a4a', { align: 'center', w: 260, extra: OUT });
    // title tag over a head
    h += leather('TitleTag', 220, 250, 300, 50) + cin('TitleTagText', 'CHAMPION', 370, 258, 26, RARITY.Epic[1], { align: 'center', w: 300 });
    h += txt('TitleTagName', 'Knight42', 370, 306, 22, '#ffffff', { align: 'center', weight: 900, w: 300, extra: OUT });
    // reward burst
    h += icon('BurstCoin1', 'coin', 640, 740, 70, C.number) + icon('BurstCoin2', 'coin', 1210, 720, 84, C.number) + icon('BurstCoin3', 'coin', 1120, 840, 56, C.number);
    h += cin('BurstText', '+250 COINS', 960, 760, 80, C.number, { align: 'center', extra: OUT });
    // new title popup
    h += crimson('NewTitleBanner', 1400, 840, 460, 60) + cin('NewTitleBannerText', 'NEW TITLE!', 1630, 849, 32, C.goldHi, { align: 'center', w: 460 });
    h += leather('NewTitlePlate', 1400, 910, 460, 100) + icon('NewTitleIcon', 'scroll', 1416, 922, 76, C.parchment, T.surfaceHole) + cin('NewTitleName', 'SURVIVOR', 1508, 924, 30, RARITY.Rare[1], { w: 340 }) + txt('NewTitleHow', 'You won 5 matches!', 1508, 966, 18, C.parchment, { w: 340 });
    // labels for the reference sheet
    [['ZONE ARROW', 960, 160], ['HIT NUMBERS', 1600, 120], ['TITLE TAG', 370, 200], ['REWARD BURST', 960, 680], ['NEW TITLE', 1630, 790]].forEach(([l, x, y], i) =>
      h += txt('Note' + (i + 1), l, x, y, 15, C.parchment, { align: 'center', weight: 900, w: 300, extra: 'opacity:.7;letter-spacing:2px;' }));
    return h;
  };
  return S;
};
