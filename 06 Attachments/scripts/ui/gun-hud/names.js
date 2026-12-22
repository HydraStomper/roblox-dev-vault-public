// Copies the cut AI pieces (ai/<sheet>_NN.png) to art/<name>.png. Run after "node build.js cut ...".
const fs = require('fs'), path = require('path');
const DIR = __dirname;
const NAMES = {
  gicons_01: 'aim', gicons_02: 'bullet', gicons_03: 'bullets', gicons_04: 'ammo_box', gicons_05: 'gold_crate', gicons_06: 'store',
  gicons_07: 'magazine', gicons_08: 'damage', gicons_09: 'potion_red', gicons_10: 'potion_blue', gicons_11: 'timer', gicons_12: 'pistol_gold',
  gicons_13: 'belt', gicons_14: 'pistols', gicons_15: 'grenade', gicons_16: 'casings',
  gui_01: 'btn_red', gui_02: 'btn_blue', gui_03: 'btn_green', gui_04: 'btn_purple', gui_05: 'wide_green', gui_06: 'wide_blue',
  gui_07: 'wide_purple', gui_08: 'wide_gold', gui_09: 'offer_rainbow', gui_10: 'offer_gold', gui_11: 'toggle_on', gui_12: 'close',
  gbar_01: 'bar_frame', gfill_01: 'bar_fill', gfill_02: 'bar_empty', gwin_01: 'window',
  // v2 (2026-11-03, "more gun style"): weapon icons and camo / hazard / ammo-crate plates
  gicons2_01: 'rifle', gicons2_02: 'scope', gicons2_03: 'shells', gicons2_04: 'revolver', gicons2_05: 'rebirth_belt', gicons2_06: 'trophy_rifles',
  gicons2_07: 'supply_drop', gicons2_08: 'tracer', gicons2_09: 'dogtags', gicons2_10: 'medal', gicons2_11: 'gear_bullet', gicons2_12: 'rocket',
  gicons2_13: 'target', gicons2_14: 'helmet', gicons2_15: 'fire_bullet', gicons2_16: 'shield',
  gui2_01: 'btn_camo_green', gui2_02: 'btn_hazard_red', gui2_03: 'btn_camo_blue', gui2_04: 'btn_camo_purple', gui2_05: 'crate_green', gui2_06: 'crate_blue',
  gui2_07: 'crate_purple', gui2_08: 'crate_gold', gui2_09: 'offer_camo', gui2_10: 'offer_hazard', gui2_11: 'dogtag_plate', gui2_12: 'plate_red',
  // Rebirth window (2026-11-03, owner: "make an actual frame with things inside", layout from their reference)
  gwin2_01: 'window_armored', gui3_01: 'info_panel', gui3_02: 'plate_green_long', gui3_03: 'btn_hazard_long', gui3_04: 'btn_red_long',
  // team notes (2026-11-03): one pistol on each side of the bar, more vibrant, auto clicker by the bar
  // (cut with "gbar2 gicons3:6" so the clicker's burst lines stay with the hand)
  gbar2_01: 'bar_frame_pistols', gicons3_01: 'clicker', gicons3_02: 'plate_purple_wide', gicons3_03: 'dogtag_red', gicons3_04: 'dogtag_blue',
  // owner: smaller pistols -> plain widened bar + the gold pistol icon and its mirror (cut.template.html WIDEN / MIRROR)
  gbar3_01: 'bar_frame_plain', gicons_12m: 'pistol_gold_left',
  // owner: rainbow paid Auto Shoot, free one goes dark while its timer runs (cut.template.html DERIVE)
  gicons3_01d: 'clicker_dim', gicons3_02r: 'plate_rainbow_wide',
};
for (const k in NAMES) fs.copyFileSync(path.join(DIR, 'ai', k + '.png'), path.join(DIR, 'art', NAMES[k] + '.png'));
console.log(Object.keys(NAMES).length + ' copied');
