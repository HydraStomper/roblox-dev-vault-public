---
type: project
tags: [project, alexandria, ui, hud, layout]
status: spec (not built yet)
---
# Alexandria: HUD layout spec (ui-overhaul, 2026-11-21)

Project: [[Alexandria Driving Game]], look: [[Alexandria Visual Overhaul]]. Owner feedback (word for word): "the hud is too far apart, and some boxes overlap, and are too close to the middle of the screen, take a long while to perfect all the placement, it cant be too cluttered". Standards: [[UI Layout Rules]], [[UI Scaling and Anchor Rules]], [[Kids Audience Rules]].

## Why it was scattered
Every controller placed its own pieces with its own scale numbers, so nothing knew about the others (gift banner and rush banner in the top middle, quest list left-centre, rail wider than 25 percent of a phone, fare tag and chips floating). The fix is structural: **five zone containers, and every HUD piece lives inside one zone as a list item.** A list cannot overlap itself, so overlaps are impossible by construction and the gaps are the same everywhere.

## Rules
- Reference size 762x386 (phone landscape). Everything below is in pixels at scale s = 1. Each zone has one `UIScale` of **s = clamp(viewport height / 600, 1, 1.5)** (386 high gives 1, 1080 high gives 1.5), so desktop looks like the phone, just bigger.
- Margins 12 px from the safe edge, gaps 8 px between zones' items (6 px between small chips). Safe area: the zones sit in one `ScreenGui` (`HudZones`, DisplayOrder 4, IgnoreGuiInset true, ScreenInsets DeviceSafeInsets), so notches add to the 12 px. The top-left zone starts below Roblox's own menu buttons: y = `UITheme.topInset()` + 2 (64 px).
- **Middle zone = x 25 to 75 percent, y 20 to 80 percent of the viewport. Nothing lives there.** Only toasts (a coaching card, "+fare" pops, quest-done banner, the rush-hour start banner) may enter it, never for more than a few seconds, and they never overlap another element.
- Text 12 px minimum, 44 px minimum touch size is met by 50x46 tiles plus 6 px gaps.
- Popups (MORE grid, expanded quest list) open as overlays in the top layer (`HudMore`, DisplayOrder 50) with an outside-tap backdrop: allowed to cover anything while open.
- Fewer things visible: a piece that is not needed is hidden (rules in the table).

## Zones (anchor, position, size at s = 1)
| Zone | Anchor | Position | Size | Layout |
|---|---|---|---|---|
| TL `HudTL` | (0,0) | `UDim2.fromOffset(12, topInset+2)` | auto, max 168 wide | vertical list, gap 8, align left |
| TC `HudTC` | (0.5,0) | `UDim2.new(0.5, 0, 0, 12)` | auto, max 280 wide | vertical list, gap 6, align centre |
| TR `HudTR` | (1,0) | `UDim2.new(1, -12, 0, 12)` | auto, max 140 wide | vertical list, gap 8, align right |
| BL `HudBL` | (0,1) | `UDim2.new(0, 12, 1, -12)` | auto, 150 wide | vertical list, gap 4, align left, grows upward |
| BR (touch pad) | (1,1) | `UDim2.new(1, -12, 1, -12)` | reserved rect: x from 75 percent of the width to W-12, y from 50 percent of the height to H-12 (178 x 181 at 762x386) | the drive buttons are rearranged to fit it (3 columns x 3 rows of ~56 px buttons: GAS, BRAKE, DRIFT, TURBO, HORN, CAM, OUT); nothing else enters it. The old 36 percent wide pad reached into the middle zone, so it must shrink. |

## Elements
| # | Element | Zone | Size (px) | Visible when | Notes |
|---|---|---|---|---|---|
| 1 | Coin bar | TL slot 1 | 132 x 34 | always | existing `UITheme.coinBar`; fare tag removed (see 5) |
| 2 | Rail (main tiles + MORE) | TL slot 2 | tiles 50 x 46, gap 4, padding 5. **Wide screens (width >= 720): 3 columns, TAXIS BIKES STORE GIFT MODES MAP + MORE = 168 x 156. Narrow screens (width < 720, e.g. iPhone SE/8 at 667x375): 2 columns, MAP moves into MORE, TAXIS BIKES STORE GIFT MODES + MORE = 114 x 156.** | always | ends at x = 180 (wide) or 126 (narrow), left of the 25 percent line; MORE grid popup opens right of it |
| 3 | Quests | tile "QUESTS" inside the MORE grid, plus a tap on the goal pill (no chip in the HUD) | 50 x 46 tile | FreeRoam | tap opens the list as a popup overlay (190 x 130, right of the rail); the MORE tile and the goal pill both show a "!" when a quest can be claimed (quests are a retention driver, so they are never reachable only through MORE). Removing the chip saves 34 px of height in TL, which is what lets 667x375 fit. |
| 4 | Goal pill (arrow, goal, distance AND fare) | TC slot 1 | 260 x 36 | always | line 1 goal text 16 px, line 2 "31 m  FARE 120" 12 px. Replaces the separate fare tag. **The pill is tappable: a tap opens the quest list popup. When a quest can be claimed a small gold "!" badge (18 x 18, inside the pill, top-right corner, 4 px from the edges) shows on the pill as well as on the MORE tile.** The badge is a child inside the pill rectangle, so it adds no new HUD element and no space. |
| 5 | Coaching card (tutorial) | TC slot 2 | 280 x 44 | first minute only | counts as a toast: may reach y = 100 |
| 6 | Minimap | TR slot 1 | 84 x 84 (round) | always | existing GpsMap, `LayoutOrder` 1 |
| 7 | Status chips (stack) | TR slot 2.. | each <= 140 x 26, gap 6 | when active | **at most 2 visible**, by priority: GIFT timer (tap to claim), RUSH x2 time, FRIEND +20%, PREMIUM +10% (a lower one waits until a higher one ends). Stack ends at y = 12+84+8+2x32 = 168, above the touch pad (y 193). Chips carry icon + short text. |
| 8 | Speed block | BL, bottom row | number 34 px + "km/h" 17 px on one baseline, height 36 | seated in a vehicle | number and unit in one row |
| 9 | FUEL bar | BL, above speed | 150 x 14, label 12 px inside | seated | slim, soft stroke |
| 10 | TURBO bar | BL, above FUEL | 150 x 14 | seated | |
| 11 | Radio chip | BL, same row as speed, right side | 100 x 24 at x = 170 | seated in a car with the radio | y > 80 percent, so not in the middle zone |
| 12 | Touch drive buttons | BR | see BR row | touch devices, seated | rearranged into the reserved rect; TR chips stop at y = 168 so they never meet the buttons |

Removed from the HUD: separate fare tag (merged, #4); key-hint line (the coaching card names the keys on keyboards; Settings has no key list, so this is a decision for the advisor); separate GIFT banner, rush banner and rush chip (become chips in #7; the rush-hour start announcement is a 3 second toast); friend and premium chips (become #7 chips).
Hidden while not needed: quests chip and radio chip (only in FreeRoam / seated), speed block, bars (only seated), coaching card (tutorial done), status chips (only active ones).

## Check at 762x386, 1046x542 and 1920x1080 (script, no screenshots)
A client script collects every visible HUD element (children of the four zones, the minimap, the touch buttons, the coaching card) and reports:
1. (a) pairs of visible elements whose rectangles intersect (parent/child excluded; toasts and, while open, the MORE grid and quest popup excluded);
2. (b) elements that intrude into the middle zone (x 25-75 percent, y 20-80 percent), toasts excluded;
3. (c) `TextFits` failures among HUD labels.
All three must be 0 with MORE closed, and again with MORE open (only the grid may overlap).

## Build plan (Studio turn)
1. `UITheme.hudZone(name)` returns the zone frame (creates the `HudZones` ScreenGui, the four zones with `UIListLayout` and `UIScale`, re-scaling on viewport change).
2. Move into zones: coin bar and fare handling (TaxiController), rail (UITheme rail now lives in TL, tiles 50x46), quests chip (QuestController), goal pill (TaxiController, adds the fare to line 2), minimap, status chips (GiftController, RushHourController, SocialController, StoreController chips), speed/fuel/turbo cluster (TaxiController), radio chip (RadioController).
3. Delete the key hints, the old separate banners and the fare tag. Keep remotes and handlers unchanged (look and layout only).
4. Run the check, two fix rounds, self-score, send numbers, then save.

## Geometry model (done before building)
`06 Attachments/alexandria/hud_layout_check.js` (node) places every element by these numbers and reports overlaps and middle-zone intrusions. Result with this spec: 762x386, 844x390, 1046x542 and 1920x1080 all give 0 overlaps and 0 intrusions. The first draft failed it (touch pad 36 percent wide reached into the middle; 4 chips met the pad): both fixed above. The first draft also failed at 667x375 (rail passing the 25 percent line, quests chip meeting TURBO); the narrow-screen rail (2 columns, MAP into MORE) and the quests tile fixed it: 667x375 now gives 0 and 0 as well. The check runs 667x375, 762x386, 844x390, 1046x542 and 1920x1080.

## Known limits
- Smallest supported viewport: 667x375 (iPhone SE/8 landscape). Below about 660x370 the bottom cluster reaches the middle zone; not a target.
- Race, Checkpoint and Bike modes have their own HUDs (RaceController, CheckpointController, BikeController, TrickController): not part of this spec; the zones are free-roam driving first. Check them in a later pass.
- No HTML mock: the spec is exact pixel numbers and the checker script is the proof.

## Result: built to spec v4 (place v384 plus one later fix in the repo)
- Zones (`UITheme.hudZone`: TL, TC, TR, BL, BLR), status chips with a max of 2 visible (`UITheme.statusChip`), quest badge on the goal pill and the MORE tile (`UITheme.addQuestBadge` / `setQuestClaimable`), 2/3-column rail with MAP moving into MORE under 720 px wide, quests popup in its own top layer (tap the goal pill or the QUESTS tile in MORE), speed/fuel/turbo cluster in BL, radio chip in BLR, touch buttons rearranged into the right-quarter/bottom-half rect, key hints removed, tutorial coaching card in TC (keyboard text names W/A/D), rush announcement is a 3 s toast.
- In-Studio check (temporary `HudCheck` module, never saved): at the real viewport (fixed 800x600; Studio had no window to resize) overlaps 0, middle-zone intrusions 0, TextFits failures 0. For 667x375, 762x386, 844x390, 1046x542 and 1920x1080 the checker re-places the measured rects by the spec's anchoring rules (a model, not a real viewport): 0 / 0 / 0 at all five.
- Not done: real phone-size and desktop-size viewports, MORE-open run, negative control (640x360 should fail), screenshots. Studio disconnected during that step. The FUEL/TURBO bar label height fix (label 100% of the bar height) is in the repo but not in v384.

## Result: final build (place v392)
- Layout uses the HUD ScreenGui's AbsoluteSize (not the camera's ViewportSize, which can read 1x1 or stale): `UITheme.hudScale`, the narrow/wide rail switch (under 720 wide: 2 columns, MAP in MORE) and the zone scales re-run on `AbsoluteSize` changes.
- Touch pad is a square (`UIAspectRatioConstraint` 1) in the right quarter / bottom half; buttons are 30-36 percent of its side (>= 44 px at 667 wide).
- Real viewports measured in Play (temporary check module, deleted, not in v392): 722x430 gives 3-column rail, overlaps 0, middle-zone intrusions 0, TextFits 0, with the MORE grid closed and open. 672x386 gives a 2-column rail with MAP in MORE and text 0 (before the last button nudge). 762x386 earlier gave 3 columns.
- Geometry model of 667x375, 762x386, 844x390, 800x600, 1046x542 and 1920x1080 from measured rects: 0 / 0 / 0 at all. 640x360 fails as it should (bottom-left cluster in the middle zone): the negative control works.
- Found by the check: pad buttons overlapped on tall/narrow screens (fixed by the square pad), a 1 px corner overlap between GAS and TURBO (clearance added), FUEL/TURBO labels 11 px tall (label now 100 percent of the bar).
- Not done: screenshots (no screen_capture of Play), a second fix round on polish, self-score from the owner's eyes.
