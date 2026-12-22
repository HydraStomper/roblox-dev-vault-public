---
type: project
tags: [project, alexandria, ui, proposal, design-system]
status: proposal v2 (decisions made by the designer; nothing built)
---
# Alexandria: UI proposal v2 ("Sunny Chunky"), 2026-11-22

Project: [[Alexandria Driving Game]]. Look target: [[Alexandria Visual Overhaul]] (bright, chunky, glossy; kids stay longest). Layout (already built, v392): [[Alexandria HUD Layout]]. Vault rules used: [[UI Creation Workflow]], [[Figma to Studio Import]], [[UI Style Index]], [[Chunky Gradient Simulator UI]], [[UI Scaling and Anchor Rules]], [[UI Layout Rules]], [[UI Icons]], [[UI Animation Standards]], [[Kids Audience Rules]], [[Visual Quality Bar]], [[Taste Log]]. Owner's instruction for this version: make my own rules, follow the vault's references, and say what the UI for this game should be. So this note **decides**; the owner reacts, and the Taste Log records it.

**Nothing in this note has been built.** It is the plan and the spec to approve.

## 1. The idea in one paragraph
Alexandria is a taxi game by the sea for kids of every age. The UI should feel like a **toy dashboard**: thick-outlined, glossy, candy-bright buttons on deep blue-slate panels, big friendly numbers, every button an icon a child can read without words, and a HUD that stays in the corners so the road and the sea stay visible. The vault's reference ([[Chunky Gradient Simulator UI]]) supplies the construction (thick dark outline, vertical gradient, white heavy text with black stroke, one accent colour per screen). I add three things the reference lacks and this game needs: a **gloss highlight** (matches the glossy cars), **taxi-yellow as the brand colour** that every screen carries a trace of, and **strict phone legibility** (12 px text, 44 px taps).

## 2. Where we are, and why change (facts)
| Item | Vault reference | Alexandria now (UITheme v392) | Verdict |
|---|---|---|---|
| Outline | thick dark outline on everything | thin soft blue-grey stroke | change |
| Fill | vertical gradient, lighter top | flat navy, faint gloss on buttons | change |
| Text | white heavy, thick black stroke | white, faint stroke; dark text on yellow | change |
| Accent | one colour per screen | one navy for all, yellow/teal on buttons | change |
| Icons | Vectors set (outlined, glossy) | emoji (font fallback, differ per phone, no outline) | change |
| Layout | zones, empty middle (spec v4) | built and checked | **keep** |
| Mechanics | popups in own layer, quests badge, 2-column phone rail | built and checked | **keep** |
| Process | Figma frames, owner approval, import | skipped; no frame exists to compare to | fix |

## 3. About Figma (checked 2026-11-22)
- The official Figma MCP is now connected and its tools load in a fresh session (`create_session`, `get_design_context`, `get_variable_defs`, `use_figma`, `html_to_figma`, ...). The vault note [[Figma to Studio Import]] describes the workflow.
- The connected account is a **Starter-plan team with a View seat**. A View seat is made for looking, not drawing, and the plan has a very small monthly call allowance (see Figma's rate-limits page). The vault already records the same problem on earlier games ("about 20 calls a month", "Figma calls used up").
- **Decision:** do not make Figma the drawing tool for this game. Use the vault's proven no-Figma route: **approved HTML mockups measured to exact numbers** (the Firefighter HUD and Pickaxe HUD routes in [[Figma to Studio Import]]), then a JSON spec, then the Luau builder. Figma stays available for two things: reading any frame the owner draws themselves (`get_design_context`, `get_variable_defs`, `get_screenshot`, about 3-4 calls), and, only if the owner gives a file on a Full seat, pushing the approved HTML to Figma with `html_to_figma` as the archive master.
- If the owner would rather have Figma as the master anyway, phase 1 below produces the same frames there: one extra step, about 12 calls, owner picks the seat.

## 4. The rules (Alexandria UI Rules v1)
1. **One font:** FredokaOne (built into Roblox, round and kid-friendly). Titles, numbers, labels, everything. No second font.
2. **Text:** white fill, black stroke 2 px at 1080 (1.5 px on phones), never below 12 px on a phone, never ALL CAPS paragraphs: titles and buttons in caps, helper text in sentence case.
3. **Construction of every solid element:** 3 px ink outline (#0C1626), vertical gradient (light top, base, dark bottom), a gloss strip (white, 75 percent transparent, top 40 percent height, inset 6 percent), 4 px dark offset shadow. Tiny elements (under 20 px) drop the gloss and keep a 2 px outline.
4. **One accent colour per screen**, carried by the title bar and the primary button. The brand yellow also appears on every screen: a yellow outline accent on the close button's neighbour, the coin, or the primary button.
5. **Icons, not words,** on every HUD button; a word only as a 12 px caption. One idea per button, three words at most on any button.
6. **Corners:** 10 px panels, 8 px buttons and tiles, full pill for chips and bars (at 1080; scaled).
7. **Touch:** at least 44 x 44 px on a phone including spacing; 8 px between neighbours.
8. **Contrast:** text on any background at least 4.5:1 (white with black stroke on every gradient above 40 percent luminance is allowed because the stroke carries the contrast). Meaning is never colour only: every colour-coded thing also has an icon or a shape (red close X, green tick, grey lock).
9. **Hierarchy:** one big primary action per screen (the accent colour, largest), everything else quieter (slate or grey).
10. **Density:** HUD zones from spec v4 (middle empty, at most two status chips, quests behind a tap). Menus show at most 6 cards at once on a phone; more scroll.
11. **Motion:** one pop for every window (scale 0.7 to 1, 0.28 s Back Out; close 1 to 0.85, 0.15 s); press 0.92, release overshoot 1.06; hover grow (mouse only); nothing blocks input; under 0.4 s.
12. **Sound:** every tap clicks, every open/close whooshes, every purchase and claim has its own sound ([[Game Feel]]).
13. **Reward moments** (claim, buy, level) get a pop, confetti and a count-up; this is where kids smile.
14. **No prices without a free path:** every paid card shows "or earn it" ([[Kids Audience Rules]], fair monetisation).
15. **Safe areas:** zones stay inside the safe area; panels start below Roblox's top bar.
16. **Performance:** at most about 40 `UIStroke` and 30 `UIGradient` instances visible at once on the HUD; menus may use more but only while open; test on the phone-size run.
17. **Everything has a state:** normal, pressed, disabled (grey, lock icon), owned (green tick), busy (spinner dots).
18. **Naming:** Studio instance names equal layer names in the spec (`RailTile_Taxi`, `CoinBar`, `GoalPill`).

## 5. Tokens (exact)
| Token | Value |
|---|---|
| Ink (outline, stroke) | #0C1626 |
| Panel body / inset | #2B3E57 / #1B2A3F (blue-slate: warmer and sea-coloured next to the reference's grey-teal) |
| Soft text | #C9D6E8 |
| Title bar text | white, stroke ink |
| Brand yellow | top #FFE15A, base #FFC21A, bottom #FFA800 |
| Teal | #5EEAD4 / #19C7B0 / #0E9C8C |
| Green (buy, ok) | #9BF45A / #49C323 / #2E9A12 |
| Blue (sea, map) | #6BD0FF / #2D9BF0 / #1B6FCB |
| Purple (gift) | #C99BFF / #8E4BEA / #6A2FC4 |
| Orange (competition) | #FFC066 / #F58A1F / #D1650A |
| Red (close, no) | #FF7B7B / #E53535 / #B81C1C |
| Pink (paint) | #FF9FCA / #EC4E96 / #C42E76 |
| Grey (owned, utility) | #EDF1F5 / #A9B4C2 / #7C889A |
| Outline | 3 px at 1080 (2 px minimum on phones), text stroke 2 px (1.5 px) |
| Radius | 10 panel, 8 button/tile, full for pills |
| Shadow | 4 px offset, #000 at 45 percent |
| Gloss | white, 75 percent transparent, 40 percent height |
| Fonts | FredokaOne only |

The gradient is three stops (top, base, bottom) in one `UIGradient` (rotation 90), so a gloss strip is the only extra instance per element.

## 6. Accent colour per screen
| Screen | Accent | Primary button |
|---|---|---|
| HUD (rail, pill, chips, cluster) | neutral slate with yellow touches | tiles use role colours below |
| Showroom (Taxis, Bikes) | yellow | BUY green / DRIVE yellow |
| Store (Passes, Coins, Offers) | green | price button yellow, OWNED grey with tick |
| Quests | teal | CLAIM green |
| Daily gift, Gift chip | purple | CLAIM green |
| Paint | pink | USE / BUY |
| Map and Travel | blue | TRAVEL orange |
| Settings | grey | BACK TO TAXI yellow |
| Leaderboard | orange | tabs |
| Stickers | orange | tabs |
| Modes cards | blue | PLAY green |
| Tutorial card | yellow | SKIP grey |

## 7. Icons (own set, 24 icons)
The vault says to use the Vectors folder, but that folder is **not in the vault** (the directory is empty), and emoji are not acceptable. **Decision:** make one matched Alexandria set, per the vault's "when an icon is missing" rule ([[UI Icons]]): same outline (ink, 6 px at 256), same gradient and gloss, simple front-facing shapes with one colour each, 256 x 256 PNG with padding 16 px.
Set: taxi, bike, cart (store), gift, gamepad (modes), map pin/map, three-dots (more), paint roller, book (stickers), trophy, gear, two people (invite), spanner (admin), clipboard (quests), coin, fuel can, bolt (turbo), radio, horn, camera, exit door, star, lock, tick.
Route: draw as SVG in the HTML mock, render to PNG, `upload_image` (3 first, then the rest), keep an `IconMap` (name to `rbxassetid://`) in `06 Attachments/ui-icons/new/` and list them in [[UI Icon Index]]. The owner sees all 24 on one contact sheet at the review gate. If the owner later attaches Vectors, swapping is one file.

## 8. The screens, one by one
Sizes are at the phone master 844 x 390 unless stated; the desktop frame (1920 x 1080) uses the same layout with the HUD scale factor from the spec (up to 1.5).

### 8.1 HUD (zones from spec v4, now with the look)
| Element | Zone / size | Look |
|---|---|---|
| Coin bar | TL, 132 x 34 | slate pill, 3 px ink outline, gloss; gold coin icon left (outlined, gloss); white heavy number; count-up pulse (scale 1.15) on every gain; coins fly into it from rewards |
| Rail | TL, tiles 50 x 46, 3 columns wide / 2 narrow | tiles are role-coloured glossy gradients with ink outline: TAXIS yellow, BIKES teal, STORE green, GIFT purple, MODES blue, MAP blue (MORE grid on narrow), MORE grey; icon 26 px, caption 12 px with 2 px stroke; GIFT tile wiggles and glows when ready; "!" gold badge on MORE and QUESTS |
| MORE popup | own layer, right of rail | same slate panel look, 3 x 2 tiles: PAINT pink, BOOK orange, TOP orange, SET grey, INVITE blue, QUESTS teal, ADMIN grey (admins only) |
| Goal pill | TC, 260 x 36 | slate pill with a yellow ring; chunky yellow arrow that rotates; line 1 white 16 px goal, line 2 yellow 12 px "31 m  FARE 120"; tappable (quests); pops when the goal changes |
| Minimap | TR, 84 x 84 | round, 3 px ink ring with a yellow inner ring, north marker |
| Status chips | TR, 140 x 26, max 2 | pill with icon, accent outline by type: gift purple, rush orange, boost yellow, friend pink, premium green |
| Speed cluster | BL, 150 x 72 | big white number 34 px with black stroke, "km/h" 17 px yellow beside it on the same line; FUEL and TURBO bars 14 px: dark trough, glossy green / orange fill, a 12 px outlined label inside |
| Radio chip | BLR, 100 x 24 | teal pill |
| Touch buttons | BR, square pad | round glossy buttons with outline: GAS green (biggest), BRAKE red, DRIFT teal, TURBO orange, HORN yellow, CAM grey, OUT grey; each with an icon and a 12 px label; pressed = scale 0.9 and brighter |
| Coach card | TC, 280 x 52 | yellow-accent card with step dots and a SKIP chip |
| Toasts | centre, brief | "+120" coin pop, "QUEST DONE", "RUSH HOUR x2" (3 s), each with the pop |
The HUD stays calm: only the accent-coloured tiles and the pill pop; everything else is slate.

### 8.2 Showroom (Taxis / Bikes)
Accent yellow. Window 960 x 540 at 1080-high (scaled; on the phone it fills the safe height). Title bar yellow with "TAXIS" and the red X flush right. Left: scrolling list (4 rows visible) of vehicle names with status (OWNED green tick, lock + price). Centre: the turning car on a round platform (yellow rim), drag to spin hint. Right: name (big), class chip, six stat bars (outlined, gradient fill: speed orange, accel yellow, handling teal, brakes blue, tough green, seats purple), price with coin, **one** big primary button (BUY green / DRIVE yellow / DRIVING grey / NEED n MORE grey). Bottom full-width row: TURBO card with 5 pips and an UPGRADE button. Arrows < > under the car. Purchase: pop, confetti, "NEW TAXI!" with the speed and fare delta (already built, restyled).

### 8.3 Store
Accent green. Tabs PASSES / COINS / OFFERS (active yellow, inactive grey). Scrolling grid, 3 columns of cards 172-190 px high: big outlined icon, name, one-line benefit, "or earn it: ..." in light green, one price button (yellow R$) or OWNED (grey with tick) or SOON. Premium card shows "+10%". Purchase celebration: pop, confetti, sound.

### 8.4 Other menus (same window component)
- **Quests (popup):** teal title bar, 4 rows: text, outlined progress bar with count centred, CLAIM green when ready; weekly star chip at the bottom.
- **Daily gift:** purple; seven day cards (rainbow border on day 7), today's card glows, big CLAIM.
- **Paint:** pink; 12 colour swatches in a grid (price on each, tick when owned), Paint Studio row (gold, silver, chrome, neon), Underglow toggle, Flames row; one USE/BUY button.
- **Map and Travel:** blue; the city map with place pins (yellow dots and 12 px labels), TRAVEL button opens the list of spots.
- **Leaderboard:** orange; tabs for boards, rank rows with gold/silver/bronze medals.
- **Stickers:** orange; four tabs, 40-sticker grid, locked ones grey with "???".
- **Settings:** grey; toggles (ON green knob right, OFF red knob left), BACK TO TAXI.
- **Modes cards:** blue; four big cards, PLAY green, YOU ARE HERE grey.
- **Fleet welcome-back:** yellow; "YOUR TAXIS WORKED WHILE YOU WERE AWAY", big coin amount, COLLECT green.
- **Admin:** grey, utility look, same component, no extra design.

## 9. Process (own route, no Figma drawing)
| Phase | Work | Output | Gate |
|---|---|---|---|
| 1 | Build the HTML **style kit** (all components, all states, the 24 icons) at 1920 x 1080; **three directions** of the HUD (A: this note; B: lighter candy, bigger gloss; C: darker, flatter) at 844 x 390 and 1920 x 1080; render with headless Chrome | screenshots sent to the owner | owner picks or mixes; reaction into [[Taste Log]] |
| 2 | Finish the chosen HUD plus Showroom and Store; two fix rounds and a self-score ([[Visual Quality Bar]]); measure to exact numbers; compare to the 5 reference frames | frames + measured JSON spec | owner approves |
| 3 | Import the HUD: update `UITheme` tokens, rebuild HUD pieces (zones, chips and checks already exist), upload the icons; Play-test at phone and desktop size with the script check (0 overlaps, 0 middle-zone intrusions, 0 text-fit failures, text 12 px, taps 44 px) | place version + numbers | owner plays |
| 4 | Showroom and Store, then the other menus in groups of three | place versions | owner plays |
| 5 | Polish: sounds, press states, confetti, idle wiggles; performance pass on a low-end phone profile | final version | owner |
| 6 | Archive: save approved frames and tokens in the vault; optional push to Figma (`html_to_figma`) if a Full seat file is provided | notes + files | none |

Rough size: phase 1 one session; phase 2 one to two; phase 3 one; phase 4 two to three; phase 5 one. The current UI keeps running until each import is approved. Studio rules from [[Alexandria Visual Overhaul]] apply (one Play at a time, save after each step, Mode Lobby before saving, short scripts).

## 10. Code changes when phase 3 starts
- `Shared.UITheme`: tokens above; `button`, `panel`, `card`, `label`, `chip`, `coinBar` get outline, three-stop gradient, gloss strip, shadow and icon slot; new `UITheme.accent(name)`; `rail` tiles take an icon asset id and a role colour.
- `UIKit` already forwards to `UITheme`, so every older menu updates with the tokens.
- Kept as built: zones, status chips with priority, quest badge, MORE and quest popup layers, narrow-screen rail, square touch pad, AbsoluteSize scaling, the check script (moved to a dev-only tool, not shipped).
- Not touched: game logic, remotes, services, vehicles, map, lighting.

## 11. Risks
| Risk | Plan |
|---|---|
| Thick outlines and gradients cost on low-end phones | stroke and gradient budget (rule 16); flat 2 px stroke fallback under a frame-time threshold; measure in the phone-size Play run |
| Icon set takes long | make the 24 in one sheet, review once; start with the 12 the HUD needs |
| Style too busy | "calm HUD" rule: only role-coloured tiles and the pill carry colour; slate elsewhere; owner picks among three directions |
| Figma call limit and View seat | no drawing in Figma; reading only; fallback documented |
| Font not matching the mock | mocks use the actual FredokaOne metrics (Roblox font file) so what the owner approves is what ships |
| Scope (about 20 screens) | tiers in section 9 |

## 12. Done when
The owner has approved the HTML frames; Studio matches them at 667x375, 762x386 and desktop; the script check reads 0 / 0 / 0; every icon is uploaded and indexed; the Taste Log has the owner's reaction; this note, [[UI Style Index]] (new style "Sunny Chunky") and [[Alexandria Driving Game]] record the final style.

## 13. Decisions I made so the owner does not have to
Style base: Chunky Gradient with gloss and sea-slate panels. Corners: 8-10 px. One font: FredokaOne. Coin: gold. Icons: own 24-icon set. Figma: read-only helper, HTML mocks as the design route. Order: HUD, Showroom and Store, then the rest. Any of these the owner can overrule at the phase 1 review.
