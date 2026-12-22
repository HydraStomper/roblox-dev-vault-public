---
type: project
tags: [project, alexandria, art, ui, overhaul]
status: in-progress
---
# Alexandria: visual overhaul (2026-11-19)

Project: [[Alexandria Driving Game]]. Owner: "the map feels bland, the car models are sub par, the ocean looks old, the game looks like 2017. We need a UI overhaul, a map overhaul and a model overhaul." Standards: [[Kids Audience Rules]], [[Game Feel]], [[UI Style Guide]], [[Models and Building]], [[Lighting Presets]], [[Performance]].

**Map ownership changed (owner, 2026-11-19):** the map is now owned by the map-and-world session below, no longer by the Fable account.

## Why it looks old (measured 2026-11-19, place v336)
- `Lighting.LightingStyle = Soft`: Roblox calls this "a flat, retro-Roblox look". Nothing modern can show through it.
- Sea: one bright flat cyan terrain-water sheet (waves 0.22), no depth colour, no foam, a grey block on the horizon.
- Cars: flat single-colour plastic parts, no SurfaceAppearance (no paint gloss or reflections), flat grey disc rims, no tyre detail, no emissive lights.
- HUD: 15 text buttons spread down both screen edges (TAXIS, BIKES, BOOK, PAINT, DAILY GIFT on the left; MODES, STORE, SETTINGS, ADMIN, LEADERBOARD, MAP, INVITE on the right), a radio label and a gift icon. Many words, no icons.
- Map: the ground ends behind Raml Station (void at least 400 studs west and north); streets are bare (few props, one asphalt tone, flat pavements).

## Direction: bright, chunky and glossy (owner 2026-11-20: "whatever will make kids stay longer")
One look for the whole game, chosen for kids' retention: **bright saturated colours and chunky, readable shapes** (like the kids' hits that hold players longest), with **modern lighting and glossy materials** so it never looks 2017. Never gritty, never dark, never fine detail that disappears on a phone.
- **Density beats realism:** every few seconds of driving the player sees something to look at or do (a landmark, a jump, a shortcut, a coin trail, a busy stop, animals, boats, people waving). This is the map's main job.
- Cars stay glossy (clear-coat paint, real rims, glowing lights) but with bold body colours and slightly chunkier proportions; no realism for its own sake.
- Colour: one bright palette across map, cars and UI (taxi yellow, teal sea, warm sand, white buildings with colourful awnings and shutters).

| Part | Take | Leave |
|---|---|---|
| Light | `LightingStyle = Realistic`, sun shadows, warm afternoon sun, blue sky with soft clouds, light atmosphere haze, gentle bloom on lamps and windows | Night or dusk as default, heavy fog, dark grading |
| Sea | Deep blue in the middle, turquoise near the wall, real waves (Terrain waves 0.4-0.6, reflectance up), white foam strip along the sea wall, boats and buoys far out | Flat single colour, the grey block on the horizon |
| Cars and bikes | Glossy clear-coat paint (SurfaceAppearance with high metalness/roughness balance), real 5-spoke or multi-spoke rims, tyre sidewall and tread, glass with tint and reflection, emissive head and tail lights, small trims (badges without brand, mirrors, door handles), smooth bodies with bevelled edges | Brand logos or real model names, flat untextured plastic |
| City | Varied pavement tiles, kerbs with paint, road markings and patched asphalt, lamp posts, palms, benches, shop awnings, signs, parked cars, trees, planters, kiosks, people on pavements | Bare grey ground, empty map edges |
| UI | One theme module (`Shared.UITheme`): dark navy glass-like panels (nearly opaque), taxi yellow as the action colour, teal as the second, white chunky rounded text (FredokaOne or GothamBlack), UICorner 12-16 px, soft UIStroke; **icon buttons** in one compact side rail, coins and gems in a top bar, a speedometer bottom right, every menu opens with the same pop animation | Text-only buttons, buttons on both edges, different looks per menu |

**Reference looks (look only, never copied: no names, logos, layouts or art):** the clean modern driving-city look of popular Roblox driving games (for example Drive World and Greenville: glossy cars, real lighting, busy streets), bright kid-friendly HUDs of top simulators (icon rail, top currency bar), and the real Alexandria Corniche (sea wall, palms, tram, yellow-and-black taxis).

## Budgets (phone first, Day 9 numbers)
- Streaming radius 512 (min 128) stays. Scene at spawn now 245-252k triangles and 570-600 draw calls: the overhaul must not raise them more than 20 percent; target lower.
- Car: at most about 8-12k triangles and 3-4 SurfaceAppearance texture sets per car; textures 512 or 1024 px. Rims and tyres shared between cars.
- `LightingStyle = Realistic` with `PrioritizeLightingQuality = true` (phones drop view distance first). Check that `PhoneLightingController` still lightens effects on touch devices.
- Every change: Studio Play check, no new Output errors, phone-size viewport check.

## Work split (one owner per area; everything else read-only)
| Session | Model | Owns | First deliverable (show the owner before building the rest) |
|---|---|---|---|
| ui-overhaul | Sonnet | new `Shared.UITheme`, HUD layout, all menu looks in `StarterPlayerScripts.Controllers.*` (look and layout only, never game logic or remotes) | HUD + Showroom + Store redone in the theme, screenshots |
| models-overhaul | Opus | `ServerStorage.Taxis`, `Bikes`, `TestVehicles`, `ReplicatedStorage.TrafficModels`, `TaxiModels`, `Workspace.ParkedCars`, Blender sources in `06 Attachments/alexandria/` | Classic Saloon and one bike rebuilt to the new look, driven in Play, screenshots |
| map-world | Opus | `Lighting`, `Terrain` (water), `Workspace` map folders (SeaFrontSlice, District_*, CanalRoad, TramRoad, CityLandmarks, StreetLife, GapFill), map builder tools in `ServerStorage.Tools` | Lighting + sky + sea + one dressed street stretch near spawn, screenshots |
| advisor (the starting session, Opus) | Opus | this note, reviews, the Studio queue | Style brief (this note), review of every first deliverable before the rest is built |

Never touch: `VehicleSim`, `VehicleConfig`, game services and remotes (unless the advisor agrees), "Loot The Luggage".

## Studio rules (one Studio, three sessions)
- Before Play: `get_studio_state`; if someone is playing, wait. Save with `save_place` before every Play, stop Play as soon as the test ends, keep each Play under about 3 minutes.
- Before Play, set `Workspace` attribute `Mode = FreeRoam` and set it back to `Lobby` before saving.
- Edit only your own area; shared scripts only with small targeted edits.
- If Studio drops or the place closes (the network has dropped twice), wait, `list_roblox_studios` again, and check your edits are still there before going on.
- Do not publish. `git pull --rebase`, commit only your own files, push after each step.
- Each session writes a short result block at the end of this note when a step is done, and messages the advisor with its screenshots or a summary before building past its first deliverable.

## Result: ui-overhaul, steps 1-3 (2026-11-19, place v339)
- New `Shared.UITheme` (strict): navy near-opaque panels (16 px corners, soft stroke), yellow action / teal second, FredokaOne text (min 12 px), glossy buttons, one pop animation (0.7 to 1, 0.28 s Back Out), coin bar, chips, and `UITheme.rail(icon, caption, colour, order, onClick)`.
- HUD: 12 text buttons became tiles of ONE 3-column icon rail on the left edge under the coin bar (TAXIS, BIKES, STORE, GIFT, PAINT, BOOK, MODES, MAP, TOP, SET, INVITE, ADMIN). Same handlers and remotes. Coins are a top-left coin bar; fare tag sits beside it; Store chips moved to the right edge; friend-bonus chip under the goal pill.
- Showroom (`ShopController`) and Store (`StoreController`) rebuilt on UITheme. Play-checked in FreeRoam (886x542 viewport): no new Output errors (only the old `rbxassetid://920587237` asset warning).
- Other menus (Settings, Daily, Map, Leaderboard, Paint, Stickers, Radio, Quests, Friends, Admin) still use the old `UIKit` look: waiting for the advisor's yes.
- Known: the rail overlaps the quest list under it at phone size; panels sit close to Roblox's top-left menu buttons; not yet tested at 844x390 phone emulation or touch.

## Result: ui-overhaul, step 4 (all other menus, place v344+)
- `Shared.UIKit` builders (button, panel, label, round, stroke, show, pop, setButton) now delegate to `UITheme`, so every UIKit menu (Settings, Daily, Map, Leaderboard, Paint, Stickers, Quests, Friends, Admin, Lobby modes, Radio, Fleet, Gift, Tutorial, Bike, Race) has the one navy/yellow/teal look and the same pop. No controller changes were needed. `UIKit.C` colours are remapped to the theme palette.
- Play-checked in FreeRoam: Paint shop and Settings screenshots fine, no new Output errors. Not individually opened: Daily, Map, Leaderboard, Stickers, Quests, Friends, Admin, Lobby modes, race/bike screens (they use the same builders). Phone-size (844x390) and touch not tested yet.

## Result: ui-overhaul, fix round after advisor review (place v351+)
- Rail: slim, 3 columns of 58x52 px tiles, six main actions (TAXIS, BIKES, STORE, GIFT, MODES, MAP) plus one MORE tile that opens a small grid with PAINT, BOOK, TOP, SET, INVITE, ADMIN. Rail is 192x174 px at 1x (scales up to 1.5x on big screens).
- Top bar: `UITheme.topInset()` (GuiInset, at least 58 px + 4) now keeps every panel and the coin bar below Roblox's menu buttons; panels are centred in the remaining space.
- Store card text wraps to 2 lines; Showroom list rows use one fixed name size.
- Top banners stacked: goal pill, rush chip/banner (y 0.125), tutorial card (y 0.20, was on top of rush), friend chip beside rush chip. Quest list moved right of the rail (x 0.25, y 0.34).
- HUD themed: all UIKit/TaxiController builders use UITheme; yellow outlines became the soft theme stroke; speed readout bigger with an aligned km/h; RADIO chip moved up. Key hints were already hidden on touch.
- Checked: desktop-size Play (886x542), no new Output errors. Phone 844x390 NOT emulated (Studio's device picker could not be driven); layout checked by arithmetic: rail ends y 278, speed block starts y 292, quest list x 211 beside rail (ends x 204), tutorial y 78-121 below rush banner (49-74) and above quest list (133).
- Self-score (1-5): silhouette 4, consistency 4, clarity 4, polish 3 (speed readout km/h stroke, quest text small on phone), wow 3.

## Result: ui-overhaul, round 2 after advisor review 2 (place v359)
- MORE grid now lives in its own top layer (`HudMore`, DisplayOrder 50) with a transparent backdrop: it sits above every HUD piece and an outside tap closes it. Every modal panel gets a black 0.5 backdrop that also closes it on tap.
- Quest list is a "QUESTS n/4" chip beside the rail (x = rail width + 24 px, scaled with the rail) that expands on tap; starts closed. Tutorial card moved to x 0.41-0.79 so it never covers the rail.
- Speed block: number (40 px) and "km/h" (20 px) share one bottom-aligned row.
- Checked at a 886x541 viewport in Play (numbers read from the running client): rail x 12-204 / y 46-220, quest chip x 216, tutorial card x 363, MORE popup opens right of the rail. A narrower 602x542 run showed the MORE popup above the tutorial card. An 886x395 viewport was reached by resizing the Studio window (phone-height), but I could not bring Studio to the front for screenshots (Chrome stayed on top), so there are NO new phone screenshots. Window restored to 1280x812.
- Self-score (1-5): silhouette 4, consistency 4, clarity 4, polish 3, wow 3. Not re-checked visually after the last quest/tutorial position change.

## Result: ui-overhaul, phone text-fit pass (not yet saved to Roblox; Studio saves were timing out)
- Checked by script at a 762x386 Play viewport (TextFits, no screenshots). Menus at 0 non-fitting labels: Showroom, Store (PASSES, COINS, OFFERS), Paint, Stickers, Daily, Settings, Admin, Fleet, Leaderboard, quests chip, tutorial card, rail. City map pin labels are sized by the map zoom code and are not counted. Last two HUD labels (goal distance, speed number) were changed but the confirming sweep was interrupted, so they are unverified.
- Changes: `UITheme.label` wraps by default; button labels use 90% x 84% of the button; Showroom panel wider (aspect 2.0, 97% size) with a full-width turbo card; Store pages scroll with 3-column cards 190 px tall (coins note moved to the panel foot); taller Paint studio swatches, Sticker tabs, Admin buttons; taller Settings and Fleet text boxes; goal distance, FUEL/TURBO bars and key hints sized to at least 12 px.
- Studio scripts hold these edits; place save pending (network). Mode attribute left at FreeRoam in the open Studio session: must be set back to Lobby before the next save.

## Result: models-overhaul first deliverable (2026-11-20, place v371)
- Classic Saloon and Sport600 in the new look, all 6 copies (`ServerStorage.Taxis`/`Bikes`, `TestVehicles`, `ReplicatedStorage.TaxiModels`); rigs unchanged (same part Sizes and CFrames, 0 broken joints, mass 185.7 before and after).
- Chunky 5-spoke rims and treaded tyres, one shared set (asset 116712247032671, `alexandria_wheels_v4.py`); Saloon check band, flares and chrome unbevelled (`alexandria_saloon_trims_v4.py`). Triangles: Saloon about 13.3k (was 14.3k); car tyre 672, car rim 572, bike tyre 576, bike rim 428.
- Gloss: Roblox ignores roughness/metalness maps without a ColorMap, and a ColorMap hides part Color. So each SurfaceAppearance gets a white ColorMap tinted by `SurfaceAppearance.Color`, and a `PaintSync` script in each model copies part Color into it, so PaintService paints still work unchanged (checked live). Paint roughness 0.08, metal 0 (metal 0.5 turned the yellow muddy). Dark tinted Glass, Neon head/tail lights and roof sign. Sport600 factory colour bold red.
- Driven in Free Roam with held keys: no roll in three runs (lowest up-vector 0.94, including wall hits at 66-74 studs/s). The owner's flip report was not reproduced; the visual parts are massless and non-colliding, and VehicleSim excludes the car from its rays.
- Self-score: silhouette 3, consistency 4, clarity 4, polish 4, wow 3. Next: a chunkier Saloon body before rolling out to the other 19 vehicles, traffic and parked cars. Scripts: `vehicle_look_v4.luau` (full look), `vehicle_gloss_reapply.luau`.
- Known limit: Paint Studio paints that change Material (Neon, Chrome) only change colour on panels with a SurfaceAppearance.

## Result: map-world first deliverable (2026-11-21, place v382)
- **Light:** `LightingStyle = Realistic` (Prioritize on), Brightness 3.5, ClockTime 15.2, latitude 31, Ambient 70,74,88 / Outdoor 115,120,135, EnvironmentDiffuse 0.6, **EnvironmentSpecular 0.7** (car gloss), ShadowSoftness 0.15. Atmosphere Density 0.27, Haze 0.9, blue Decay 140,175,215 (the pink-grey horizon band is gone). Bloom 0.5/24/1.7, SunRays 0.04, CityGrade contrast 0.1, saturation 0.12. Old values are kept in the Lighting attribute `OldLighting_v336`.
- **Sky:** original sky kept plus Terrain `Clouds` (Cover 0.55). The asset-pack sky (clear_day_azure_000) showed seams between faces in Roblox; it is parked in `ServerStorage.MapBackup`.
- **Sea:** water 10,84,132, transparency 0.5, reflectance 0.45, waves 0.45 at speed 14 (old values in the Terrain attribute `OldWater_v336`). Along 17 sea-wall pieces around spawn, the water is deepened to -44 with a 5-step sand slope out to 200 studs: turquoise at the wall fading to deep blue, with no hard line. A white foam band (3 fading strips) runs at the wall foot. The "grey block on the horizon" was the warm haze band where the water ends; it is gone with the new Atmosphere.
- **Props v2** (bright, chunky, glossy, made in Blender; asset 136388569507444; source `06 Attachments/alexandria/map_props_v2.blend`, builder `06 Attachments/scripts/modeling/alexandria_map_props_v2.py`): planter, bollard, bin, buoy, fishing boat, ice-cream cart, fountain, beach set, lighthouse, dolphin, seagull, awning, kicker ramp. 8.7k triangles for the whole set; templates in `ServerStorage.MapProps`.
- **Moments near spawn (road pieces 16-30):** moored boats and a buoy line (17-25), an ice-cream cart and planters on the promenade (17-26), beach strips with umbrellas at 18 and 26, Raml plaza as the friends' hub (fountain with a spray that switches off past 300 studs, kerb bollards, planters, ice-cream cart, benches, bins), two dolphins leaping every 7 s (23), a red-and-white lighthouse on a sand island 330 studs out (25), and seagulls circling over the plaza.
- **Animation:** `Workspace.SeaFrontSlice.Sea.LifeAnim`, a Script with RunContext Client, animates models tagged `MapLife` (Bob, Jump, Circle, Spray). Nothing replicates, and models over 700 studs away are skipped. Seen working in Play (buoys bob).
- **Tool:** `ServerStorage.Tools.MapWorldDress` (vault copy `06 Attachments/scripts/alexandria/ServerStorage/Tools/MapWorldDress.luau`) re-applies every step: prepare, sea(1-3), foam, life, plaza, beaches, awnings, stunts.
- **Measured** (Studio Play, client, the same 3 fixed views at spawn: spawn->sea, road->east, road->station):

| | Before (v371) | After (v382) |
|---|---|---|
| Triangles | 220-239k | 209-214k |
| Draw calls | 331-358 | 350-353 |

  Within the +20 percent budget; the triangle count read lower after, which is streaming variance.
- **Phones:** `PhoneLightingController` still works with the new effects (it acts on effect type): in lean mode Bloom 0.50 -> 0.30 and SunRays off.
- **Skipped on purpose:** extra awnings (the kit's shop rows already have them; 3 test awnings came out oversized and were removed). **Kicker ramps not placed:** traffic loops through the district streets and the stadium edge is only a thin strip, so there is no safe open ground near spawn. Proposal: a stunt park as part of the next step (the empty ground behind Raml Station).
- **Coin-trail spots for a later gameplay piece:** (1) the kerb lane of sea-road pieces 22-25, the straight past the plaza; (2) the curve at pieces 16-18 alongside the first beach strip; (3) the side street south from the plaza (x about -30); (4) the promenade view lane at piece 25 facing the lighthouse.
- **Not checked:** a real phone; the dolphin leap seen in Play (it is under water 5 of every 7 s and the check landed in that window); colours judged only in Studio Edit and Play on a Mac.

## Result: map-world map edge and Raml Park (2026-11-22, place v403)
- **Holes closed:** the void behind Raml Station was an empty strip about 200 studs wide (x -405 to -199) running 800 studs inland (z -1715 to -925), plus gaps along z -1700. Filled only where a downward ray hit nothing. The park strip now sits on one flat `ParkGround` part (grass material, top 0.3, terrain lowered under it, because terrain grass rendered about 2 studs above its voxel line). `GapFill` is gone: BehindStation was removed, and the 3 small crack slabs are kept as paving recoloured to match the plaza (`StreetLife.RamlStretch.PlazaInfill`). Backup: `ServerStorage.MapBackup.GapFill_v392`.
- **Grey walls removed:** 14 `SeaFrontSlice.Edge` Backdrop walls plus the two long Backdrop walls on the District B and District R edges, which boxed the strip in like a canyon. The real city and sky now show behind the station. Backups are in `MapBackup`.
- **Raml Park** (`StreetLife.RamlPark`): a cream walk with a terracotta border, planters and palms, and a walled stunt pad (180 x 220, dark asphalt, 4-stud soft teal walls with white caps) with **3 tabletop kicker lanes** (15 degrees up, 8 flat, 9-degree landing about 32 studs). **Car entry:** a paved driveway from the tram street (x -92) along z -1696 into the park's sea-side end, then a gap in the pad's sea-side wall (x -238 to -214).
- **Library repainted** (pale-blue glass roof, cream walls). It no longer reads as a grey wedge on the horizon. **Seagulls** are white with grey wing tips, smaller, flying 48-60 high and 60-150 studs out.
- **Drive tests** (Studio Play, W held; full = W held to the end, medium = W released early):

| Line | Classic Saloon | Sport600 | Minibus |
|---|---|---|---|
| West kickers | full 81/s, up >= 0.95, pass; medium 49/s pass | full 100/s pass; medium 71/s pass | full 72/s pass; medium reached full speed (the bus responds about 3 s late), pass |
| East kickers | full 84/s pass; medium 70/s pass | full 97/s pass; medium 67/s pass | full 72/s pass; medium reached full speed, pass |
| Centre kickers | full 84/s, max y 8.4, pass | not run (same geometry as the side lanes) | not run |

  Every pass ended upright (lowest up-vector 0.93); no car got stuck.
- **Pipes removed:** the half-pipe (60-degree walls) and the quarter-pipes failed. At full speed the Saloon drifted onto a half-pipe wall and ended upside down. Head-on, it climbed a quarter-pipe and stuck tilted against the deck backstop. They are parked in `MapBackup.ParkPipes` and replaced by the centre kicker lane. Pipes need a gentler profile (about 35-40 degrees, a wider flat bottom) or a bikes-only area before they come back.
- **Measured** (Play, the same 3 fixed views at spawn): 158-217k triangles, 147-339 draw calls (v382: 209-214k, 350-353). Lower, mostly because the grey wall is gone from V3; streaming after the teleport may also lower it a little.
- **Not checked:** a real phone; the Sport600 and Minibus on the centre lane; how the park looks at ground level from the tram-street entry (seen only from above).

## Result: models-overhaul, all 20 vehicles in v5 (2026-11-22, place v430)
- Owner approved the chunky v5 lineup ("Yes, put them in"). Every vehicle for sale (Classic Saloon, 9 cars, 10 bikes) plus Patrol, Gold VIP taxi, traffic models and 49 parked cars now use the v5 bodies: domed roofs, big arch flares, thick bumpers, big lamps, bold price-ladder palette, one signature detail each, shared chrome-white 5-spoke wheels (knobbly tyres on Dirt 125/450 and the Buggy).
- Assets: wheels 120554064708263, Saloon 93197569783643, cars 86851552574237, bikes 80190114037358 (113367556602656 is a polluted Saloon upload, unused). Import tool `ServerStorage.Tools.V5Import` (repo `scripts/alexandria/ServerStorage/Tools/V5Import.luau`), data `06 Attachments/alexandria/v5/`, export `scripts/modeling/alexandria_v5_export.py`.
- Rigs unchanged (part names, Hull, DriveSeat, wheel centres); new trims (Board, Stripe, Bumper on sports cars, flag, flyscreen) are Massless, no collide/query/touch, welded, not in PaintConfig.PARTS. Traffic and parked copies keep their colours and get no taxi livery. Gold VIP taxi is a gold Saloon body (repaired after a wrong coupe pass).
- Checked: v5 Saloon taxi drove 233 studs in Play (W + turn, upright 0.995); PaintSync follows a paint change and restores; all 10 cars plus Gold and Patrol settle upright in a drop test; no new Output errors. Not checked: a ride on any bike (test spawns are not bound to controls), phone-size view.
