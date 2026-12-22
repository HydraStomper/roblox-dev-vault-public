---
type: project
tags: [project, handoff, alexandria]
status: active
---
# Alexandria handoff: Phase 11, Sea Road Dash start and lane keeping (2026-11-13, Mac)
Project note: [[Alexandria Driving Game]]. Before this: [[Alexandria Handoff Phase 10]] (section 4 "Not tested / known").

## What changed
- **Safe start.** `TrafficService.clearGap(cf, t, speed, look)` returns the closest a traffic car gets to the bike lane along an 80 studs/s path over the next 2.5 s. `BikeService.startPiece()` tries every road piece from 2 to last-4 and starts the run on the clearest one (the bike gets the attribute `StartPiece`). Traffic moves on server time, so the answer is different at each GO. Scoring is untouched.
- **Lane keeping.** `BikeController.assistTarget` aims at the lane centre (x 17) one road piece ahead, so it follows the bends, and writes `DriveInput.steerAssist` (max 0.35, eased in). `VehicleController` adds it to the steering (one line). It is 0 when: the stick is past 0.1, a wheelie is held or the front is up, more than 9 studs from the lane centre, or not riding. It is 0 in every other mode. No `VehicleSim` change.
- Scripts changed (length / hash = sum of bytes x31 mod 2^32, same in Studio and the vault): BikeService 9,579 / 3669164522, TrafficService 7,845 / 2209175742, BikeController 15,565 / 3149591959, DriveInput 974 / 452113431, VehicleController 10,975 / 1174066731. All five match Studio.

## Tested (Studio Play, Mode = Bike set, then cleared; saved place has no Mode)
- Before the fix, 4 unsteered runs (GO sent to the server) lasted 67.4 s, 1.6 s, 15.1 s and 7.2 s. The 1.6 s one ended at the minimum run time (rider not seated); the others hit traffic. The road bends right a little, so a bike that is not steered drifts left into the car lane.
- First lane-keeping version (sideways offset only) was too weak on the bends: the bike left the lane and hit a car at about 15 s. Replaced by the aim-ahead version.
- After the fix, unsteered runs started on pieces 37, 39, 25 and 13 (not always piece 2). The longest watched: over 2 minutes with no crash, the largest sideways drift 1.9 studs at 100 studs/s. Two more runs were still riding after 18 s. Close passes happened without touching a car.
- A small left stick nudge (steer -0.25 for 0.25 s) moved the bike from x 17.9 to 12.2, and it came back to 17.9 within 2.5 s. A big held steer (0.5 for 0.6 s) was not pulled back, because it left the 9 stud zone: the rider can override.
- No script errors from our scripts on server or client (only Studio plugin noise).

## Not tested
- The WHEELIE gate in play (checked by reading the code only; my test code could not reach the live DriveInput).
- The phone stick and a real keyboard A/D (the test steering used the Studio test attributes; the code reads `SteerFloat`).
- Many more than ~7 runs, or a start with traffic bunched everywhere (the best piece is picked, but there is no minimum gap check).
- A bike stopped against the kerb: it just sits there, the run does not end (not changed).
- A phone frame rate; two players.
- Studio dropped its connection twice during long Play sessions and reconnected under a new id; the scripts survived. The Save call then said "no unsaved changes", so the place version number was not read.

## Daily gift and quests (2026-11-13, place version 172, Mode cleared)
Builds the checklist item "Daily reward, quests" from [[Alexandria Handoff Phase 10]]. Picture: `06 Attachments/alexandria/daily_quests_hud_2026-11-13.jpg`.

- **Daily gift** (`DailyService` + `DailyController`, Free Roam and Lobby): a DAILY GIFT button (pulses while a gift waits) opens a panel with seven dots, one big CLAIM button and the streak. One claim per UTC day: 20 coins, +10 per streak day up to day 7 (80). Day after the last claim: streak +1. Missed days: streak drops by ONE, never below 1, no other loss, and the panel says "Welcome back! Your streak went down one. No worries!". Saved as `daily = { last (UTC day number), streak }`.
- **Quests** (`QuestService` + `QuestController`, Free Roam): a QUESTS tracker on the left under the TAXIS button, a "NEW IN 14H" timer.
  - MAIN: deliver 3 passengers (+60), then 6 (+120), then 10 (+200, repeats). Extra deliveries carry over; it never resets.
  - SMALL, reset at UTC midnight: pass 3 cars close (+20), drift 2 combos (+20), chain 2 close passes (+25).
  - Done quests turn into a green CLAIM button; claiming pays with confetti, fanfare and a banner.
  - Progress comes from new hooks: `TaxiService.onFare`, `TrafficService.onPassed` (after a paid close pass; bike's `onPass` is untouched), `TrickService.onDrift`. Saved as `quests = { day, tier, main, p, c }`; `p` and `c` are made by QuestService, so older profiles load.
- **Server authority:** remotes `Daily` ({action="get"|"claim"}) and `Quest` ({action="get"|"claim", id 0..3}) go through RemoteGuard with validate and a 0.4 s limit. Coins use `PlayerData.AddCoins`. Nothing is ever taken away.
- **Admin:** RESET DAILY (daily and the small quests start fresh) and SKIP DAY (one calendar day passes; press twice to miss a day), via `AdminService.Register`. Any press sets AdminTouched. There is no leaderboard in the game yet, so there was nothing to withhold credit from.
- `PlaceConfig.MODULES`: DailyService and DailyController = FreeRoam,Lobby; QuestService and QuestController = FreeRoam.
- Script sizes / hash (Studio equals vault): DailyService 4,392 / 3438014427, QuestService 4,943 / 3145137100, DailyController 4,314 / 3375499429, QuestController 4,959 / 2985743617, PlaceConfig 3,579 / 2668091564, PlayerData 7,105 / 2397552056, TaxiService 19,382 / 3099998978, TrafficService 8,096 / 2888260170, TrickService 2,914 / 3925316044 (hash = h*31+byte mod 2^32).

### Tested (Studio Play, real mouse clicks unless noted)
- Free Roam: tracker and DAILY GIFT button show with no overlap; the panel opens; CLAIM +20 gave 20 coins, "+20 COINS!", streak 1.
- Admin SKIP DAY then CLAIM: streak 2 (+30), then 3 (+40). SKIP DAY twice then CLAIM: streak 2 (+30) with the kind message (softening).
- RESET DAILY made the gift claimable again.
- Main quest: three real taxi fares (taxi moved by script to the passenger and the drop marker; the server paid them) counted 1/3, 2/3, 3/3; a real click on CLAIM paid +60 and the next step became "Deliver 6, +120" (picture in the log).
- Lobby mode: the DAILY GIFT button shows top left, no errors. Mode attribute cleared again.
- No script errors from the game on server or client (only the usual plugin and untrusted asset noise).

### Not tested
- Small quests (close pass, drift combo, chain) were not driven; they use the same `record` path as fares.
- A real UTC midnight rollover (only the admin skip), and the NEW IN timer reaching 0.
- Saving across a rejoin on a live server (Studio uses an in-memory store); an older profile without the new fields (the fill-in code is simple but not run on a real old profile).
- Phone layout and small screens; two players at once.
- The banner "+20 COINS!" overlaps the streak line for two seconds on purpose; sounds not auditioned.

## Store presentation assets (2026-11-13)
- Made: `06 Attachments/alexandria/store/` icon_512 and thumb_1..4 (JPEG, under 300 KB each), description, tags and name options in [[Alexandria Store Page]]. Script: `06 Attachments/scripts/alexandria/store/compose_store_art.py`.
- How: in Studio Edit I set the camera by `screen_capture` (camera and look-at positions), with a temporary taxi, bike, booth, barrier, cones, gantry and race car cloned from ServerStorage into a folder `_StoreShot` and the sun at ClockTime 16.4-17.0. Everything was deleted and ClockTime put back to 14.5 afterwards; the Workspace `Mode` was never set (nil), nothing was saved to the place.
- Composed in Python (Pillow): navy and yellow check strips, big name, mode label. Name is the placeholder SEA ROAD RUSH.

### Not checked
- **Resolution:** Studio captures are only 1046x601, so the 1920x1080 thumbnails and the icon are upscaled and a little soft. Roblox may want sharper art; a higher-resolution capture would need a bigger Studio window or a Blender render.
- How Roblox crops and shows thumbnails and the icon (rounded icon corners, thumbnail on phones); the check strips and text sit away from the edges but this was not seen on the live page.
- No lobby picture. Checkpoint and Racing show the grey-box-free art but are staged in Edit, not from a real play session (no officer, no live cars).
- Mid-day stars show faintly in the sky in the taxi shot (a Studio time-of-day quirk).
- Description facts (car shop, fuel, paint, friends) came from the vault notes, not re-played; two-player play untested.
- Nothing was uploaded or published, the audience was not touched.


## Client-trust fixes (BikeService, RaceService), 2026-11-13
**Changed:** `BikeService`, `RaceService`, and one small branch in `RaceController` (the friendly message). Place saved as **version 177**, Mode attribute cleared. Hashes (size / djb2): BikeService 10,131 / 455259051, RaceService 16,213 / 779561572, RaceController 8,885 / 268717757.
- **Wheelies:** the bike's wheelie is only a visual weld on the client, so the server cannot see it. The client number is now a claim only. The server pays at most `MAX_WHEELIE_SHARE` (0.5) of the seconds it saw the bike really moving (speed along the road above 15 studs/s), and never more than 25 s a run. Coin rate unchanged. **Limit:** a modified client can still claim the maximum (half the moving time, up to 25 s = 500 points); it can no longer claim the whole run.
- **Races:** the server tracks the distance the car really drove. A jump larger than 1.6 x top speed x the step time + 20 studs is a teleport. At each gate the leg since the last gate must be at least 0.8 of the straight distance between the two gates (less 30 studs) and not faster than 1.6 x top speed. A bad leg spoils the lap; at the finish line the lap gives no coins, no raceBest, and the client shows "Lap not counted, try again!". MIN_LAP stays. Players who used the admin panel skip these checks (their scores are already excluded).
- **Tested in Studio Play (Mode Racing):** a real start through the Race remote; a lap with the car moved by script along a straight line through all gates at 90 studs/s counted (Lap message, +30 coins); a lap with the car teleported onto each gate every 1.3 s was rejected (Rejected message, no Lap, no coins). **Mode Bike:** a run with a claimed wheelie of 3600 s paid 4.6 s (the cap at 0.35, since raised to 0.5); a claim of 2 s on a short run paid 1.8 s at 0.35. No errors in the console. The final 0.5 constant was not re-run in Play.
- **NOT tested:** live server, phones, lag or packet loss, two players, a real hand-driven lap through all seven gates (only scripted straight lines), the "Lap not counted" text on screen (only the Rejected message arriving), a legal car that is flipped or reset mid-lap, Studio place edits made by the owner's other account at the same time.

## Weekly leaderboards (2026-11-13, place version 181, Mode cleared)
Picture: `06 Attachments/alexandria/leaderboard_layout_2026-11-13.jpg`. It is a **layout render drawn from the real test data, NOT a Studio screenshot** (the Mac screen capture came back black).

- **Built:** `LeaderboardService` (server; Lobby, Free Roam, Bike, Racing) and `LeaderboardController` (client; same modes), both in `PlaceConfig.MODULES`. Three boards: Free Roam fare coins (adds up), Sea Road Dash best run points, Racing best lap (centiseconds, lower wins). One OrderedDataStore per board per week, name `LB_<board>_<os.time()//604800>` (a UTC week that starts Thursday 00:00; old weeks are never read).
- **Writers (only these):** `TaxiService` (after a paid fare), `BikeService.finish` (run points), `RaceService` (each valid lap) call `LeaderboardService.submit`. Improve-only (race and bike), values kept in memory and flushed at most every 20 s per player and on leave; everything is in pcall; a failed read means nothing is written. AdminTouched players never get an entry.
- **Client asks only** `{action="get"}` on the `Board` remote (RemoteGuard, 1 s limit, no text or numbers in). Reply: top 10 plus the player's own rank. The top list is scanned (200 entries) at most every 90 s per board for all players. Names are DisplayNames (looked up with UserService, cached).
- **UI:** LEADERBOARD button at x 0.86, y 0.38 (under SETTINGS 0.25 and ADMIN 0.315), three tabs, top 10 in two columns of 5, "You: #13 - 300" bar, "Resets in 6 days", empty state "Be the first this week!". Past 200 the own rank says "You: 200+".
- **Studio test hook:** in Studio only, `ServerStorage.LeaderboardTest` (BindableFunction) lets a test script seed made-up players into the memory store and call `submit`.
- Hashes (size / h*31+byte): LeaderboardService 11,358 / 1943607280, LeaderboardController 5,053 / 2453498095, TaxiService 19,489 / 3993798116, BikeService 10,237 / 3980373810, RaceService 16,336 / 1559659732, PlaceConfig 3,684 / 2978826439. Studio equals vault.

### Tested (Studio Play, memory store because Studio DataStore access is off)
- Empty boards: all three empty, "Be the first this week!" text set, "Play to join the board!", "Resets in 6 days".
- 14 made-up players on coins, 11 on bike, 3 on race, plus the real player through `submit`: coins sorted descending, top 10 only, own rank "13" with 300 (250 + 50 added); bike own rank 6 with 3300 (a worse 100 was ignored); race sorted ascending, own 5000 ranked 2 behind 4710 (a worse 9000 ignored).
- Real admin path: pressing an admin action (Admin remote) set AdminTouched; coin, bike and race submits afterwards gave no entry (boards show no "you").
- No script errors on server or client (only the expected "Studio access to APIs is not allowed" line, which switches to memory).
- Button positions read from the client at 800x600: LEADERBOARD 688,170 96x33; SETTINGS 704,92; ADMIN 704,131 (ends y 164); no overlap; DAILY and the quest tracker are on the left.

### NOT tested
- **Real mouse clicks:** the Studio mouse tool timed out, so the button open/close and tab clicks were never clicked (the panel was shown by setting Visible and data by firing the remote). The tab click handler is untested.
- **Any real screenshot** of the board (screen capture was black); phone size; text fit with long DisplayNames.
- **Live DataStore:** OrderedDataStore reads, writes, page scan, real `UserService` names, the 20 s flush, flush on leave, shutdown flush. A real week rollover (the week key is computed, not waited for). Two real players.
- The scores arrived through `submit`, not through a real fare, bike run or race lap (those paths were tested earlier; the one new line in each is a plain call).
- Top 10 can include players below you when fewer than 10 people are on a board (e.g. race ranks 3 and 4 in the test). That is the public top list, not a "behind you" list; the owner may want to decide.
- Bike and Racing modes: the button position was not checked against their HUD.


## Phone pass (OptimizePlace + PhoneLightingController), 2026-11-13, place version 183, Mode cleared
New: `ServerStorage.Tools.OptimizePlace`, client `PhoneLightingController` (in `PlaceConfig.MODULES`, all modes). Rules, numbers and how to rerun after a map import: [[Alexandria Phone Pass]]. Hashes (size / djb2): OptimizePlace 9,338 / 2144121288, PhoneLightingController 2,195 / 767285981, PlaceConfig 3,751 / 1813438415; all match Studio.
- **Applied:** 550 parts lost CastShadow (shadow casters 2,024 to 1,474). Collision counts unchanged (1,264).
- **Tested in Studio Play after apply:** taxi along the sea road (about 1,150 studs, no fall-through, stopped by an obstacle and by the east tunnel stop wall), one Sea Road Dash run (start, 74 m, result), one Racing run through the start/finish gate (Gate message). Second `apply()` changed 0.
- **NOT tested:** frame rate, memory, draw calls or triangles on a real phone (no counter available); `PhoneLightingController` itself in Play (Studio on a Mac has no touch, and the quality level was not forced low, so the effects were not seen turning off; only the code was read); building walls, bridge and bollards by driving into each (collision property counts are identical before and after, so they were not driven one by one); the Studio console tool returned no output, so "no errors" rests on scripts running and replying, not on a log; the bigger map (run `report()` after the import first; flat-part shadow rule and the 3 stud rule are untested on new art); lights and shadow quality (ShadowMap, Future) not compared.

## Map step 4 begins: sea road extended east with Stanley Bridge (2026-11-13, Windows PC, place version 184, Mode cleared)
Continues the other session that stopped at the usage limit after importing the building kit and city landmarks (29 templates; see the plan note `00 Inbox/Alexandria - reference comparison and plan 2026-11-13`).
- **New tool** `ServerStorage.Tools.ExtendSeaFront` (vault copy hash 9,355 / 371123871 = Studio).
  - It adds onto the end of `SeaFrontSlice` without rebuilding it: 4 city pieces (46-49), **Stanley Bridge** on pieces 50-61 (L11a, 4 x L11b, 2 x L11c, 4 x L11b turned, L11a turned; up 4 m and down), 4 city pieces (62-65), and the east tunnel moved to the new end (x 2650).
  - Each bridge piece is a Model `Bridge<i>` with `Index` and `Bridge = true`, and a WorldPivot at the deck centre, so every system reads it like a K01 piece.
  - City side of the bridge: `Landmarks.StanleyCove`, with water, a beach, then a sidewalk, apartments and backdrop set 144 studs further back, plus quay walls and side walls at both ends.
  - It refuses a second run (slice attribute `ExtendedEast`).
- `OptimizePlace.apply()` re-run: shadows off on 196 more decoration parts (casters 2,216 to 2,020); collision counts unchanged.
- Nothing else changed: taxi pickups and drop-offs stay on pieces 3-43, the Checkpoint on 12, the race circuit on 3-42. Traffic, the bike loop and the tunnel stop follow the new end on their own.
- Pictures: `studio_stanley_bridge_sea_2026-11-13.jpg`, `studio_stanley_bridge_road_2026-11-13.jpg`, `studio_stanley_cove_2026-11-13.jpg`, `studio_stanley_bridge_top_2026-11-13.jpg` (Edit-mode camera).

### Tested (Studio Play)
- Free Roam: the taxi, driven by the test hook from piece 47, climbed the bridge (hull about 2 studs above the deck at every piece, top deck 16 studs), came down, carried on and stopped at the new east tunnel's stop wall.
- Traffic cars on the bridge follow the deck height (within about 1.2 studs between piece centres).
- Sea Road Dash: a run started (on piece 17). The bike, put at piece 65 at 90 studs/s, went into the east tunnel and came out of the west tunnel at the same speed.
- No script errors on the server or client.

### Not tested / known
- The cove's side walls are plain backdrop-grey blocks (same style as the backdrops); real buildings at the cove ends would look better.
- Driving by hand over the bridge (only the test hook), the bike on the bridge's slopes in a real run, a phone.
- The **street kit** (K08-K12, `alexandria_streets.py`, pictures `streets_v1_*`) is built and QA-clean but **waits for the owner's yes**; nothing of it is in Studio.
- Next in step 4: the districts behind the sea road (they need the street kit), traffic and taxi places over the new stretch, the full-screen map.

## Street kit in Studio (owner: "Yes to all", 2026-11-13, place version 186)
- `streets_v1.fbx` imported with Import 3D (Scale Factor 4, File Dimensions 594.4 x 25.2 x 70 studs; Insert Using Scene Position, Anchored); 39 meshes.
- `ImportCityKit` taught K08 Street2, K09 Cross2, K10 Tee2, K11 SeaTee and K12 Corner2.
  - Collision: road surfaces (and the K11 median) are boxes. Each pavement mesh holds both sides or all corners, so it keeps its precise shape (`PreciseConvexDecomposition`), never a box over the road.
  - Tool hash 21,529 / 1523199126, vault equals Studio.
- Templates made in `ServerStorage.CityKit` (K08 54.4 x 64, K09 and K10 54.4 square, K11 80.8 x 64, K12 65.2 square).
- Checked with rays on test copies (then deleted): road hits Asphalt; pavement hits Slab 0.6 studs higher (0.15 m) only where there is pavement; the junction arms are road.
- **Placing note:** these templates' road surface is 0.2 studs below their pivot. The origin marker's centre, not its bottom, became the pivot. Place them **0.2 studs higher** than a K01 to meet the sea road level (K01 asphalt is at its pivot).
- Not placed in the map yet: the districts behind the sea road are next.

## District C behind the sea road (owner: "Yes, build it", 2026-11-13, place version 189)
- New edit-time tool `ServerStorage/Tools/BuildDistrict.luau` (hash 19,359 / 44341191, vault equals Studio), with paints and sign names in `ServerStorage/Tools/CityPaints.luau` (generated from `alexandria_buildings.py`; hash 2,460 / 2129264573).
  - Sea road piece 47 is now a **K11 SeaTee** (same Index 47), and the city row there is removed so the entrance avenue starts at the sea road.
  - `Workspace.District_C`: a 3 x 3 grid of junctions (rows 210/450/690, columns 0/240/480 studs inland from piece 47), K09 crossroads, K10 T-junctions and K12 bends chosen by how many arms meet; K08 streets between them; paving slabs on every other cell; backdrop walls on 3 sides.
  - 69 buildings from B01-B04 (3 towers at most), the mosque and the church on inner avenue corners; each repainted, with a shop sign; 1,978 parts in all.
  - 8 taxi stops (Shatby Avenue, Kite Shop Corner, Sporting Market, Mosque Square, Library Street, Tram Depot Road, West Gate, Church Lane): invisible parts with `PlaceName`, `Side` and `Pavement`.
- Taxi: `TaxiConfig.Place` gains `pos`/`out`; `TaxiService` (hash 20,990 / 746829242) reads every `District_*.TaxiStops`, uses them as drop-offs and as pickup spots (never the first ride), and the passenger steps out on the pavement and walks away.
- Pictures: `studio_district_c_aerial.jpg`, `studio_district_c_avenue.jpg`, `studio_district_c_entrance.jpg`.

### Tested (Studio Play, Free Roam with Mode cleared, then Mode put back to "Racing" before saving)
- Drove a taxi from the sea road into the entrance avenue and up to the first bend: road height steady (y 2.1), no bumps at the kit joins.
- Taxi jobs over many rides: drop-offs at Mosque Square and Tram Depot Road paid fares; pickups came from district pavements; sea road places still work. No errors on server or client.

### Not done / not tested
- Traffic does not drive into the district yet (it still only uses the sea road pieces).
- `OptimizePlace.apply()` not re-run for the district's parts; phone FPS not measured.
- The sea road lamp of piece 47 stands in the K11 median at the entrance (looks fine, but check it from a car).
- Stanley Cove's end walls are still plain grey.
- Next: districts B, D and E, landmarks placement, full-screen map, playtest-gap fixes.

## Traffic in District C (owner: "Traffic in district", 2026-11-13, place version 190)
- `TrafficService` (hash 11,120 / 1730102386, vault equals Studio) adds, for every `Workspace.District_*`, a ring of two closed lanes round the grid's outer streets (corners A1, A3, C3, C1 from the `Junction_*` pivots), one each way, 7 studs right of the centre line, turning on the bend's own curve (radius 38 studs). 4 cars per lane, 36 and 40 studs/s. Not in Sea Road Dash (Bike mode keeps only the sea road lanes).
- The client needed no change: TrafficController already draws any number of lanes and wraps closed loops.
- Pictures: `studio_district_c_traffic_aerial.jpg`, `studio_district_c_traffic_street.jpg`.

### Tested (Studio Play, Free Roam with Mode cleared, then "Racing" put back before saving)
- 4 lanes, 20 cars published. Every 4 studs round both district lanes (928 points) a ray hits the street asphalt; car height equals the road surface.
- Watched from above and behind a car: cars keep right, follow the bends, oncoming cars pass in the other lane. No server or client errors.

### Not tested / known
- The inner streets (row B, column 2) and the entrance avenue have no traffic; cars there would cross the ring at junctions with no stopping.
- Driving a taxi among the district cars (they should wait behind you as on the sea road) and close passes in the district were not tried by hand.
- Bike mode was not run after the change (the district lanes are skipped there by code).

## District B, Downtown / Raml (owner: "Build next district", 2026-11-13, place version 192)
- Next in the map plan's build order (C, then B, D, E). Placed west of Raml Square behind the bay: entered from sea road piece 4 (now a K11 SeaTee), near the west tunnel; a 4 x 3 grid of junctions (6 blocks) runs east behind the bay.
- The bay's city row reaches 327 studs inland there, so B's ground starts at u 340 with its own fourth wall; the entrance avenue (364 studs) runs to it between two rows of buildings with walls behind them.
- `BuildDistrict` is now one tool for every district: `require(...BuildDistrict:Clone())("B")` (no name = "C"). Each district is an entry in `DISTRICTS` (entry piece, rows, cols, ground, seed, specials, taxi stops). Hash 23,972 / 1082025595, vault equals Studio.
  - New for all districts: a block of old flats faces the flat side of every outer T-junction, so the border wall no longer shows in the gap. District C was rebuilt with the same seed (same buildings plus 5 fillers: 74 buildings, 2,122 parts).
  - The district folder carries `RingCorners` (e.g. "A1,A4,C4,C1"); `TrafficService` (hash 11,323 / 752270287) reads it for the ring of cars, so any grid size works.
- B: 12 junctions, 119 buildings (3 towers), the church, 10 taxi stops (Downtown Avenue, Old Market Street, Cotton Exchange, Juice Corner, Fish Market, Clock Lane, Spice Street, Book Street, Fountain Corner, Bell Tower Lane), 3,347 parts.
- `OptimizePlace.apply()` run on both districts: shadows off on 1,835 small or flat parts (collision untouched). Whole Workspace now 9,330 parts, 5,210 shadow casters.
- Pictures: `studio_district_b_aerial.jpg`, `studio_district_b_entrance.jpg`, `studio_district_b_avenue.jpg`, `studio_district_b_drive.jpg`.

### Tested
- Edit: rays every 3 studs over every road surface in B and C (24,270 points): no building covers a road. No two buildings' walls overlap.
- Studio Play (Free Roam, Mode cleared, then "Racing" put back before saving): a taxi drove from the sea road up B's entrance avenue to the first junction at a steady height. Traffic: 6 lanes, 28 cars; both B ring lanes (2,378 and 2,290 studs) on asphalt at every 4-stud point. 18 district taxi stops in the Workspace. No errors.

### Not tested / known
- No taxi ride was run to a B stop (TaxiService reads every `District_*` the same way as C, where rides were tested).
- The traffic test ran before the gap fillers were added (the streets did not change).
- Phone FPS with both districts not measured. The entrance avenue's last stretch is a plain filler piece (no kerb stripes), as in C.
- B is not joined to C or to Raml Square by road yet (the plan's canal road and tram road come later).

## District D, Sidi Gaber / Smouha (owner: "Build District D", 2026-11-13, place version 194)
- Entered from sea road piece 64 (now a K11 SeaTee), between Stanley Bridge and the east tunnel. A 4 x 3 grid (6 blocks) with the entrance on column 2; the west half stands behind Stanley Cove. The cove reaches u 240, so D's ground starts at u 260 with its own fourth wall (rows 360/600/840).
- 12 junctions, 105 buildings (3 towers), the mosque, 10 taxi stops (Sidi Gaber Avenue, Station Road, Bakery Lane, Toy Shop Corner, Sports Club Gate, Smouha Gardens, Ice Cream Street, Garden Avenue, Mall Corner, Bicycle Street), 3,043 parts.
- **Fix for all districts:** the mosque and church are deeper (93 and 106 studs) than the 70 studs a cross street leaves clear, and they were landing at the end of a row, so each overlapped a shop row on the cross street (C, B and D all had one; my earlier check only compared parts named Walls and missed the church). A special now stands in the middle of its stretch with ordinary buildings either side. C, B and D were rebuilt (same seeds, so different rows from before: C 74 buildings, B 119, D 105).
- `BuildDistrict` hash 25,453 / 381057662, vault equals Studio.
- `OptimizePlace.apply()` re-run on all three districts. Whole Workspace now 12,339 parts, 6,969 shadow casters.
- Pictures: `studio_district_d_aerial.jpg`, `studio_district_d_entrance.jpg`, `studio_district_d_avenue.jpg`.

### Tested
- Edit: no building part overlaps another building in C, B or D (every part over 6 studs checked); rays every 3 studs over every road (38,478 points): nothing covers a road.
- Studio Play (Free Roam, Mode cleared, then "Racing" put back before saving): a taxi drove from the sea road up D's avenue to the far junction at a steady height. Traffic: 8 lanes, 36 cars; all 6 district ring lanes on asphalt at every 4-stud point. 28 district taxi stops. No server errors.

### Not tested / known
- No taxi ride run to a B or D stop (same code as C, where rides worked).
- Phone FPS with three districts not measured (12k parts; streaming radius 1024).
- C's buildings were reshuffled by the fix, so the earlier C pictures are out of date.
- Next by the plan: District E (San Stefano / Montaza), then joining roads (canal road, tram road) and landmarks.

## District E, San Stefano / Montaza (owner: "Build District E", 2026-11-13, place version 195)
- The sea road ended at the east tunnel just after District D, so it was extended first: `ExtendSeaFront(18)` (new option: `cityOnly` count; adds straight city pieces after the last one and moves the east tunnel; can be run again) made pieces 66-83; the road now ends at x 3802. Tool hash 10,002 / 151991410, vault equals Studio.
- E: entered from piece 74 (K11 SeaTee); a 3 x 3 grid running east from the entrance, ground from the sea road row (u 98), rows 210/450/690. 9 junctions, 77 buildings (3 towers), the church, 8 taxi stops (San Stefano Avenue, Lemon Tree Lane, Seashell Street, Balloon Market, Montaza Road, Pigeon Lane, Puppet Theatre Corner, Sunset Street), 2,211 parts.
- `BuildDistrict` hash 26,304 / 246414443, vault equals Studio. The four districts in the plan (B, C, D, E) are all built.
- `OptimizePlace.apply()` on District E and the slice's new pieces (935 parts). Whole Workspace now 15,365 parts, 8,709 shadow casters.
- Pictures: `studio_district_e_aerial.jpg`, `studio_district_e_entrance.jpg`, `studio_district_e_avenue.jpg`.

### Tested
- Edit: no building overlaps another in E; rays every 3 studs over E's roads (9,870 points): nothing covers a road. One TunnelEast left.
- Studio Play, Free Roam (Mode cleared): 10 lanes, 44 cars; every lane, including the sea road lanes now 5,364 studs long, hits road at every 4-stud point. A taxi drove from the sea road into E at a steady height. 36 district taxi stops.
- Studio Play, Mode = Bike: 3 sea road lanes only (no district lanes), the new tunnel's stop wall is open for the loop. No server errors in either run. Mode put back to "Racing" before saving.

### Not tested / known
- No actual Sea Road Dash run was ridden to the new tunnel; no taxi ride to a B, D or E stop.
- The sea road still has 6 cars per lane, now over a longer road (sparser traffic on the sea road).
- Phone FPS with four districts not measured (15k parts).
- The plan's E landmarks (tower hotel, palace gardens gate) are not built; joining roads between districts (canal road, tram road) are next in the plan.

## Districts joined: the canal road (owner: "Join the districts", then picked "Canal road", 2026-11-13, place version 197)
- New tool `ServerStorage/Tools/BuildCanalRoad.luau` (hash 16,078 / 1288688204, vault equals Studio): the canal road, 1,120 studs inland (piece 47's frame), 5,260 studs from a tunnel in the west (v 2920) to one in the east (v -2340).
  - North side: pavement, a row of buildings facing the road, the north wall, open at each exit. South side: pavement, a 4-stud stone parapet (cars cannot reach the water), the canal (56 studs of water 5 studs down between stone copings), a quay walk, buildings facing the canal, the south wall.
  - A K10 T-junction wherever a district's exit street arrives (read from each district folder's `CanalExit` attribute). Ends: the L04 tunnel mouth, dark floor, invisible stop wall, end walls.
  - 4 taxi stops on the north kerb: Canal Market, Lantern Quay, Canal Gardens, Boat House Corner. 250 buildings (2 towers), 6,850 parts.
- `BuildDistrict` (hash 28,298 / 515242962): every district has an `exit` back-row junction, straight on from its entrance avenue (B C4, C C1, D C2, E C3). The exit street runs out through the back wall to the canal road, with buildings both sides and walls behind them. All four districts rebuilt (C 88, B 120, D 111, E 91 buildings).
- `TrafficService` (hash 12,614 / 1907051174): two canal lanes from tunnel to tunnel (keep right, 6 cars each, 44 and 48 studs/s), not in Sea Road Dash. `TaxiService` (hash 21,017 / 342296417) also reads `CanalRoad.TaxiStops`.
- A taxi can now go sea road → any district → its exit street → canal road → the next district's exit → back to the sea road.
- `OptimizePlace.apply()` on all districts and the canal road. Whole Workspace now 23,227 parts, 12,991 shadow casters.
- Pictures: `studio_canal_road_aerial.jpg`, `studio_canal_road_street.jpg`, `studio_canal_road_drive.jpg`.

### Tested
- Edit: no building overlaps any other across all districts and the canal road; rays every 3 studs over every road (69,579 points): nothing covers a road (the 4 hits on D's bend C1 are the bend's inner corner pavement, read as road by its box collision). Each exit street is road every 4 studs from the district to the canal road, no height step.
- Studio Play (Free Roam, Mode cleared, then "Racing" put back before saving): 12 lanes, 56 cars; both canal lanes (5,312 studs) on road at every 4-stud point. 40 taxi stops in all. A taxi drove out of C's exit street at full throttle across the canal road: the parapet stopped it at road height. A taxi drove 1,297 studs east along the canal road past D's junction at a steady height and earned close passes on canal traffic. No server errors.

### Not tested / known
- No full loop driven by hand (turns at the T-junctions were not driven by the test hook); no taxi ride to a canal stop.
- **Phone budget:** 23k parts now, up from 9k before the districts. Phone FPS not measured. If a low-end phone drops under 30 FPS, the canal road's far-bank buildings (about half its 6,850 parts) are the first thing to cut or simplify.
- From the road, the parapet hides most of the water (it reads clearly from above).
- Not done from the plan yet: the tram road, landmarks (big square, stadium, station, mall, tower hotel, palace gardens), the full-screen map.
## Racing vs bots (EASY / MEDIUM / HARD), 2026-11-13, place version 200, Mode cleared
New: `Shared.RaceBots` (path + speed profile, shared by server and client); changed: `RaceService`, `RaceController`, `LeaderboardService`, `LeaderboardController`. All five match the vault (size / djb2): RaceBots 4,705 / 1305375185, RaceService 24,792 / 3050157506, RaceController 16,350 / 4054117037, LeaderboardService 11,819 / 3683134486, LeaderboardController 5,279 / 925734081. Review image: `06 Attachments/screenshots/alexandria_race_review.jpg`.
- **How:** RACE! on the start card sends `{action="start", mode="race", diff}`; the server builds 3 bots (3 of the 7 other looks, lanes 10.5 / 24 / 17, grid 52-74 studs behind the line, player at 30), moves them each Heartbeat as a distance along the circuit (speed = level share x 190 studs/s x U-turn profile 0.45..1) and sends a snapshot every 0.5 s (progress, speed factor, place, lap); clients draw anchored copies of `ReplicatedStorage.RaceBotCar` (made by the server from the Supercar, no scripts or constraints, no collision) and move them every frame, soft bump on touch (same push as the traffic). EASY 78 percent with a 0.5x slow-down for 1-1.6 s every 7-12 s, MEDIUM 92 percent with 0.8x for 0.7-1 s every 14-20 s, HARD 100 percent, no mistakes. A bot more than 0.03 laps ahead of the player eases off (up to 18 percent); nobody speeds up, so the leader is never punished.
- **Prize:** paid once in `finishRace` when the player's 3rd lap is through the finish gate (`race.done`); place = 1 + bots already finished. A rejected lap (teleport, gate distance, speed) or the admin panel (`AdminTouched`) = no prize and no win-board entry. Race laps pay no lap coins and do not touch the best lap or the best-lap board; practice is unchanged. First win per level per UTC day: +50 percent, stored in `data.raceDay` (made on first use, no template change). Win boards `winE/winM/winH` add 1 per paid 1st.
- **Economy** (`06 Attachments/scripts/design/alexandria_race_sim.py`, taxi about 118 a minute): first run with 40/25/15, 70/45/25, 120/75/40 gave at most 42 percent of the taxi, and a casual kid (80 percent of top speed) won nothing on MEDIUM or HARD. Raised MEDIUM to 90/55/30 and HARD to 160/100/55 (4th stays 10). Now: EASY 16-21 percent, MEDIUM 5-48 percent, HARD 5-17 percent for kids up to 98 percent of top speed, and a 110 percent player who wins everything gets about 86 percent on HARD (101 a minute). Nothing exceeds the taxi. Assumes a 26 s lap and 20 s between races.
- **Lap pace:** 100 percent = the Supercar's 190 studs/s on straights, so a HARD bot laps in about 29 s on the 5,097 stud circuit, not 22 s; a hand-driven lap with turbo may be faster than that. `RaceBots.TOP_SPEED` is the one number to raise if HARD should be harder.
- **Tested in Studio Play (real clicks on the start card for EASY; the other races started by firing the same Race remote from a client script, because mouse injection timed out):** EASY race: 3 bots appeared, position box and lap counter updated, car moved along the road by script at 1.2x top speed finished 1st, podium showed YOU 1st, +40 and +20 first-win bonus (coins 0 to 60), RACE AGAIN button clicked for real. MEDIUM slow run (0.75x) finished 4th: +10 coins. HARD with a 1,500 stud jump mid-lap: 3 bots, 4th place, "A lap was not counted: no prize", coins unchanged (an earlier slow run that I accidentally teleported by restarting my test driver gave the same, no pay). One finish paid exactly once (no second payment on the podium). No errors from our scripts on server or client (console showed only Roblox's own character script and untrusted-asset warnings). Win-board writes ran against the in-memory fallback (DataStore is off in Studio).
- **NOT tested:** a real hand-driven race (the car was moved by script, so steering, suspension and bumping bots at speed are untested; the bump code never fired); a phone (layout checked only at the Studio viewport, the position box sits left of the timer clear of QUIT and the right-hand buttons); lag or packet loss on the bot snapshots; two players racing at once (each race has its own bots, but not tried); the 6-tab leaderboard layout was not opened in Play and no real rows exist for the win boards; HARD and EASY not driven to a finish by script apart from the cases above; the 2nd and 3rd place prizes and a MEDIUM/HARD win (code path same as the tested ones). The Studio connection dropped twice during the work (new studio id each time); scripts were re-hashed and matched after each.
## Phone speed check and the sea-front buildings (owner picked "Phone speed check", 2026-11-13, place version 204, Mode empty)
**Measured** (Studio Edit, read by script; still NO frame rate on a real phone). Exact triangles per mesh were read with `AssetService:CreateEditableMeshAsync` for all 529 distinct MeshIds (1 could not be read; cache in the ServerStorage attribute `TriCache`, JSON MeshId -> triangles). Plain parts counted as 12. Load per road spot = every visible part whose centre is within the streaming radius (StreamingTargetRadius 1024, min 64) of one of 251 sample points on road surfaces; this is what a phone may have loaded, not what is on screen (frustum culling and Roblox's automatic mesh LOD cut it further).
| | Before | After |
|---|---|---|
| Triangles, whole Workspace | 4,075,338 | 3,123,642 |
| SeaFrontSlice | 2,297,662 | 1,345,966 |
| Loaded at R 1024, average spot | 1,035,118 | 793,511 |
| Loaded at R 1024, worst spot | 1,480,436 (x 2724, z -1640) | 1,114,756 (x 2794, z -1506) |
| Spots over 1M at R 1024 | (not counted) | 30 of 251 |
| Loaded at R 512, worst spot | 626,028 | 465,758 |
| Parts | 23,226 | 24,668 |
Budget from [[Performance]]: about 1M triangles on screen and 1,000 draw calls on the baseline device (docs example). Distinct MeshIds 529, 9 materials, 1 texture, 0 lights.

**Heaviest items before the change:** K03 apartment 15,952 triangles per copy x 77 = 1.23M; K05 palm 6,168 x 81 = 0.50M; K02 promenade 4,046 x 74 = 0.30M; B01c 2,990 x 115 = 0.34M.

**Done:** new edit-time tool `ServerStorage.Tools.SeaFrontBuildings` (vault copy `06 Attachments/scripts/alexandria/ServerStorage/Tools/SeaFrontBuildings.luau`, 10,518 / 415281139, Studio equals vault). It replaced the 74 K03 apartments along the sea road (62 in `SeaFrontSlice.City`, 12 in `Landmarks.StanleyCove`) with 121 approved building-kit copies: 54 B01 old flats and 67 B02 shop rows, repainted, shop-named and trimmed as in the districts (seed 4207). Slots that follow on with at most a 4 degree turn form runs (19 runs), so 48-stud old flats can span the bay's 3 degree bends; a slot with a district right behind it (a B01 would reach 5 studs further back) gets B02 only. The 27 bend fillers (`Facade`) were resized to just under the lower building beside them. A second run of the tool rebuilds the same slots from the road pieces. BuildSeaFront and ExtendSeaFront still place K03: run SeaFrontBuildings after them. Picture `06 Attachments/alexandria/seafront_buildings_2026-11-13.jpg`.

**Checked:** no solid part of the 121 buildings reaches in front of the front line (0 of 242 solid parts). Overlap scan: neighbours touch wall to wall, bases sit on the sidewalk, the two end buildings touch the tunnel mouths' plinth and bands (the K03 did too), one B01 at the cove's east end pokes about 5 studs into the cove side wall behind it. Studio Play: taxi moved onto piece 8 and driven with the test hook: 330 studs at up to 98 studs/s, never fell (lowest 2.1); unsteered it drifted over the sea-side kerb on the bend and stopped on a promenade palm (known no-road-edges gap, not the buildings).

**Not done / next for the phone:**
- Real phone FPS still unmeasured: the owner should try it on a low-end phone (needs publishing) or Studio's Device Simulator.
- Palms: a lighter K05 palm (about 1,500 triangles) would save about 0.4M; it is a visual change, so build it in Blender and show the owner first.
- `CityKitPreview` (115,892 triangles, the old test street) is still in the Workspace; it can move to ServerStorage on the owner's word.
- K02 promenade (4,046 per piece) and the canal road (623,694) are the next largest.
## Landmarks, tram road, city map (owner: "do all those now", 2026-11-13, place version 210, Mode empty)
- **Old test street** `CityKitPreview` moved to `ServerStorage.Parked` (not deleted).
- **District R (Raml Centre)**: new entry in `BuildDistrict` (entry piece 22, rows 240/700, cols -828/-300/0, ground 130, exit B3, new optional `canalU` = 911.7 because piece 22 is not on the z -2000 line). BuildDistrict now also clears SeaFrontBuildings copies and bend fillers from an entry slot. Built: 6 junctions, 117 buildings, 5 taxi stops. `BuildCanalRoad` re-run (5 junctions now). The avenue (column v 0) runs from the sea road at Raml Square to the canal road; centre line checked as road all the way. Known: the avenue is 3 degrees off the canal road's square, so one canal building next to the T stands about 2 studs onto the avenue's pavement.
- **PlaceLandmarks** (new tool): L15 stadium, L14 Main Station, L13 Big Square in District R; L16 Sidi Gaber station in District D; L21 sports club facing the canal road between C and D (fenced, own ground, canal wall split, taxi stop "Sports Club"); L20 mall and L18 tower hotel on the sea road's city side (pieces 68, 71); L12 library, L22 memorial park, L19 palace gardens on stone platforms in the sea (pieces 43, 7, 80) with the promenade wall opened. 71 kit buildings/walls cleared. Overlap check clean except promenade wall ends and flat paving. TaxiConfig.PLACES gained 5 sea-road landmark stops. Not placed: L17 flyover (no two-level crossing yet). Known: station and mall lay-bys sit behind the pavement (a shallow step), not open to the road.
- **BuildTramRoad** (new tool): 4 steel rails (standard gauge, one track per lane) along the avenue u 50..880, 4 tram stops (approved L07 shelter). No tram running yet: Fable built **T01 tram** (`06 Attachments/scripts/modeling/alexandria_tram.py`, `tram_v1.fbx`, pictures `tram_v1_*.jpg`, 2,372 tris), waiting for the owner's yes; not imported.
- **City map**: `BakeCityMap` (edit tool) writes `Shared.CityMapData` (511 road pieces, 87 land shapes, 69 names); `CityMapController` (Free Roam, PlaceConfig updated): MAP button under LEADERBOARD, G key, gamepad Select; zoom 3 steps, drag, YOU arrow, landmark and district names, stop names from zoom 2. Tested in Studio Play with real clicks (open, zoom out). Temporary UI look (no Figma). Re-run BakeCityMap after map changes.
- Pictures: `city_map_`, `landmark_station_`, `landmark_library_`, `landmark_stadium_`, `landmark_mall_hotel_`, `tram_avenue_2026-11-13.jpg`.
- **Not done / not tested**: triangle re-measure after the landmarks (143 new meshes still uncounted in `TriCache`); taxi rides to the new stops; driving the avenue by hand; phone layout of the map; the tram car (needs the owner's yes, then import and a mover along `TramRoad` Start/Finish).
- Hashes (Studio = vault): BuildDistrict 29,765 / 991525088; PlaceLandmarks 12,262 / 1844977627; BuildTramRoad 3,618 / 2088976671; BakeCityMap 7,641 / 143001936; CityMapController 8,950 / 943939128; PlaceConfig 3,785 / 820641480; TaxiConfig 4,969 / 556805051.

### Racing vs bots: HARD speed raised (2026-11-13)
- Owner said raise HARD. `DIFFS.HARD.speed` 1 -> 1.24 in `RaceService` (about 235 studs/s, a HARD lap of about 22 s). `RaceBots.TOP_SPEED` stays 190, so EASY and MEDIUM are unchanged. RaceService now 24,795 bytes, hash 479892918 (Studio matches).
- NOT tested in Play: only the number changed. The Supercar tops out at 190 studs/s, so a HARD bot is faster than the car on a straight. The sim (`design/alexandria_race_sim.py`, HARD 1.24) shows nobody up to 110% skill wins HARD; rubber banding (up to 18%) only helps a trailing player. HARD pays 10 coins unless the player can beat 124%. Check what boost/drift really reaches before keeping 1.24; 1.10 to 1.15 is the other candidate.
