---
type: inbox
tags: [alexandria, plan, reference]
status: waiting-for-owner
---

# Sea Road Rush vs alextaxigame.com: what we are missing, and the plan (2026-11-13)

Project: [[Alexandria Driving Game]]. Last handoff: [[Alexandria Handoff Phase 10]]. Earlier gap list: [[Alexandria - playtest gaps 2026-11-13]].

Played in Chrome on the PC, guest account, version v2026.11.02. Their whole city map: `06 Attachments/alexandria/ref_alextaxi_city_map_2026-11-13.jpg`. Design ideas only; we copy no names, art or text.

## Mode by mode

| Mode | alextaxigame.com | Our game now | Missing in ours |
|---|---|---|---|
| **Map (all modes)** | One big city: the sea road from the fort to Montaza, plus street grids behind it (downtown, Raml, Shatby, Sidi Gaber, Smouha), a tram line, inland avenues, a stadium, about 60 named places, a search map (G) | One straight 3 km slice of the sea road, buildings on one side | Streets behind the sea front, junctions, districts, tram road, inland loop, a full-screen map |
| **Buildings** | Every block different: old 5 to 7 floor flats with balconies and washing, shop rows with many signs and awnings, towers, hotels, mosques, cathedrals | One apartment model repeated | 6 to 8 building types, mixed heights and colours, many shop fronts and signs |
| **Free Roam** | 4 jobs: Taxi, Motorcycle (one rider on the back, weave through traffic), Microbus route (fort to Montaza, up to 14 riders, stops), Police (siren, stop cars). Online with up to 20 players | Taxi job only | Motorcycle job, microbus route, police job (kid-safe) |
| **Taxi garage** | 8 cars in 4 classes (classic, saloon, 4x4, sport), 6 stats each | 3 taxis | 5 more taxis |
| **Checkpoint** | You walk on foot to the car window, the driver talks, tabs for driver, licence and record, a shift clock and a quota (9 stops in 6 min), "mark what's wrong" on the paper, a pay bonus for the quota. **Ranks unlock new rules shift by shift** (next shift adds the car licence, then searching the car, then a traffic post) | Buttons on a card, 8-car shift, rank title every 2 shifts that changes nothing | Walking to the window, shift clock, quota bonus, rules that unlock with rank |
| **Bike mode** | Choose the bike, choose the road (sea road or a big bridge), day / sunset x1.5 / night x2.5 points, garage of neon, exhaust, paint and sound earned by points, my best 10 runs, ride with up to 5 friends | One bike, one road, daytime | Bike choice, a second road (**Stanley Bridge**), night run, cosmetic garage |
| **Racing** | 4 circuits on real streets (sea road 9.1 km, Montaza and a bridge, a flyover, Smouha), 8 supercars same speed, online 2 to 4 racers, practice | 1 circuit on the slice, practice only | More circuits (need the bigger map) |
| **Leaderboards** | Best shift, all-time money, race times, bike, checkpoint; worldwide and friends | None | All of these |
| **Levels** | Checkpoint ranks that unlock content; bike "gears" every 100,000 points | No player level; turbo levels only; checkpoint rank is only a title | A real level system (below) |

What we already do better or the same: kid-safe rules, wheelie and close-pass combos, drift, turbo, tutorial, admin panel, the approved car-look models.

## The plan (nothing starts until you say yes)

**Who builds what.** Every new model and builder script is made by **Fable** (a Claude Fable subagent working in Blender through our existing builders, `06 Attachments/scripts/modeling/alexandria_*.py`). I check each batch (sizes, gaps, triangle counts), render pictures, and send them to you for a yes or no in batches of 2 or 3, as before. Nothing new goes into the game without your yes.

### Step 1: City map plan (pictures first, no building yet)
- A top-down plan of a bigger Alexandria, in the same style as map plan draft 1: the sea road from the fort to Montaza, **Stanley Bridge** on the sea road, and two or three districts of streets behind it (Downtown/Raml, Sidi Gaber, Smouha) with junctions, a tram road and an inland avenue that loops back to the sea road. The edges stay buildings and tunnels.
- Size chosen to keep a low-end phone at 30 FPS (streaming on, roughly 4 x 2 km in game to start, can grow).
- You approve the plan before any model is built.

### Step 2: Building variety (Fable)
- A building kit with 6 to 8 types: old flats with balconies and washing lines, narrow shop-row buildings, modern tower, hotel, corner building with a dome, mosque, church, low market. Each comes in 3 heights and several paint colours, and with 10+ invented shop signs and awnings.
- A placement tool that never puts the same building twice in a row.

### Step 3: Landmarks (Fable, batches of 2 or 3)
- **Stanley Bridge** first (arches, towers, drivable deck), then the library on the sea (a tilted round disc building), Montaza palace gate and gardens, a big square with a statue, the main railway station, the stadium, the Unknown Soldier memorial, tram stops and a tram.
- The fort, Raml square, showroom and fuel station we already have move into the new map.

### Step 4: Build the map in Studio
- Roads, junctions and districts from Step 1; traffic, passengers and taxi drop-off places spread over the whole city; the full-screen map with landmark names; road edges and kerbs so cars stay on the road (from the gap list).

### Step 5: Level system
- One **player level** for the whole game. XP comes from every mode (fares, bike points, checkpoint stops, laps). A level-up card with confetti, the level shown on the HUD, in the lobby and over your head.
- Levels unlock things: new taxis need a level as well as coins, bike-mode roads and night runs, checkpoint rules (like theirs: shift 2 adds the car licence, later a fun boot search), more race circuits.
- Checkpoint ranks actually unlock things.
- Tested end to end in Studio: earn XP in each mode, level up, unlock works, it saves (memory store) and nothing can be faked from the client.

### Step 6: More to play (after the map)
- Bike mode on Stanley Bridge, night run; 2 or 3 more race circuits on the new streets; motorcycle and microbus jobs in Free Roam; 5 more taxis; leaderboards.

## Owner's answer and Step 1 result
- 2026-11-13: owner said "Yes, start step 1" (questions 1 to 4 below not answered yet).
- Map plan draft 2: `06 Attachments/alexandria/map_plan_v2_2026-11-13.jpg`, drawn by `06 Attachments/scripts/design/alexandria_map_plan_v2.html` (render with headless Edge, 1600 x 1180). Size: about 12,300 x 4,000 studs (3 x 1 km at 4 studs a metre), smaller than the 4 x 2 km first guessed, because 4 x 2 km is 16,000 x 8,000 studs and too much for a low-end phone. Sea road about 2 minutes flat out in the starter taxi (top speed 110 studs/s).
- Road length, rough count from the plan: sea road 12k studs, tram road 10k, canal road 9k, cross streets 20k, district streets 60k: about 110k studs. District streets will use longer straight pieces, so about 600 road pieces. Each district is built and checked at 30 FPS before the next.

## Step 2: building kit batch 1 (owner: "Yes, go to step 2")
- Built by Fable with `06 Attachments/scripts/modeling/alexandria_buildings.py` (`blender -b --factory-startup --python alexandria_buildings.py -- build export render`). Files `06 Attachments/alexandria/buildings_v1.blend`, `buildings_v1.fbx` (Scale Factor 4), pictures `buildings_v1_A..D*.jpg`.
- B01 OldFlats 12 x 12 m (4/6/7 floors), B02 NarrowShopRow 8 x 10 m (2/3/4), B03 ModernTower 14 x 14 m (8/12/16). Triangles 1,280 to 3,416; qa overlaps none. Origin = middle of the front face at pavement level (K03 uses the footprint centre). Wall, shutter, awning, sign and shopfront looks are recoloured in Studio from `PAINTS`; 16 invented shop names in `SIGNS`; optional parts (balconies, washing, AC, dish, awning, canopy) in `OPTIONAL`.
- Owner: "Yes to all" (2026-11-13). Not yet: `ImportCityKit` has no entries for B ids; nothing in Studio.

## Step 2: building kit batch 2
- Same script, `-- batch2 build export render`. Files `buildings_v2.blend`, `buildings_v2.fbx` (Scale Factor 4), pictures `buildings_v2_A..E*.jpg`.
- B04 GrandHotel 24 x 16 m, 7 floors (3,964 tris); B05 DomeCorner 14 x 14 m, 5 floors, fronts on -y AND -x, dome on the corner at x = -7, y = 0 (3,916); B06 Mosque 18 x 23 m, minaret 35.5 m (2,828); B07 Church 16 x 26 m, twin towers (1,948). qa overlaps none. New look `domeA` (green, copper, verdigris, lead, gold).
- Owner: "Yes to all" (2026-11-13).

## Step 3: first landmarks (Stanley Bridge, library)
- Built by Fable: `06 Attachments/scripts/modeling/alexandria_landmarks_city.py` (`-- build export render`), `landmarks_city_v1.blend/.fbx` (Scale Factor 4), pictures `landmarks_city_v1_*.jpg`.
- Stanley Bridge is modular, 16 m pieces, origin at the road centre of each piece's start end: L11a end with two towers (33.5 m wide, 3,452 tris), L11b ramp rising 1 m per piece (940), L11c arch span (940). Chain: L11a, 4 x L11b, N x L11c at z = 4, 4 x L11b turned 180, L11a turned 180; 192 m with 2 spans. Same lanes as K01 plus 4 m walkways; deck is one flat slab per piece for colliders.
- L12 Library: 72 x 84.6 m, tilted disc roof 1.2 m at the front to 22 m at the back, granite drum with abstract blocks, sphere on a plinth, pool, plaza (3,616 tris). Entrance on the front-right of the drum, not seen in the pictures.
- Owner: "Yes to both" (2026-11-13).

## Step 3: landmarks batch 2 (square, station, stadium)
- Same script, `-- batch2 build export render`; `landmarks_city_v2.blend/.fbx`, pictures `landmarks_city_v2_*.jpg`.
- L13 BigSquare 40 x 30 m, statue on a plinth, fountain, beds, benches, lamps, bollards (2,676 tris). L14 RailwayStation 60 x 47 m with clock gable, portico, canopy, taxi lay-by, platform shed (3,996). L15 Stadium 110.8 x 86 m, white and sea-blue panels, four floodlights (3,146). qa overlaps none.
- Fable also fixed wrong-facing faces on the Stanley Bridge kerbs and re-exported `landmarks_city_v1.blend/.fbx` (shapes unchanged).
- Owner: "Yes to all" (2026-11-13).

## Step 3: landmarks batch 3 (Sidi Gaber, flyover, tower hotel, palace gate)
- Same script, `-- batch3 build export render`; `landmarks_city_v3.blend/.fbx`, pictures `landmarks_city_v3_*.jpg`. Every build now runs a normals check as well as qa.
- L16 SidiGaberStation 40 x 16 m, 18 m clock tower (1,120 tris). L17 Flyover in 16 m pieces, origin at the low end's road centre: L17c ease (+1.0 m), L17a ramp (+1.5 m), L17b level span on a pier; chain c, 3a, c, 2b, then mirrored; deck top 6.5 m, 5.8 m clear under the slab. L18 TowerHotel 20 x 20 m, 30 floors, 113.5 m crown (3,002). L19 PalaceGate 68 x 85 m with walls, gardens and a far palace with a 48 m tower (3,998).
- Owner: "Yes to all" (2026-11-13).

## Step 3: landmarks batch 4 (mall, sports club, memorial park)
- Same script, `-- batch4 build export render`; `landmarks_city_v4.blend/.fbx`, pictures `landmarks_city_v4_*.jpg`.
- L20 Mall 70 x 48 m, 3 floors, glass atrium, lay-by (1,924 tris). L21 SportsClub 80 x 60 m, clubhouse, pool, two tennis courts, gate (3,468). L22 MemorialPark 60 x 50 m, white memorial with a flame (no text), paths, trees, playground (3,802). qa and normals clean.
- Owner: "Yes to all" (2026-11-13).

## For the Studio import tool: every city landmark (L11 to L22)
- Every piece has a marker `<ID>_Origin__ref`; parts are `<ID>_<Part>__<look>`; FBX Scale Factor 4; Blender (x, y, z) arrives as Roblox (-x, z, y).
- **Front origin**: middle of the front edge at pavement level, front -y, body to +y; place on the pavement top (0.15 m above the road).
- **Start-end origin**: road centre at the piece's low/start end at deck-top level; the piece runs 16 m to +y.
- Building kit B01..B07 use the front origin too (B05 has a second front on -x).

| ID | Name | File | Origin | Size (m) | Blank boards | Notes |
|---|---|---|---|---|---|---|
| L11a | BridgeEnd | v1 | start-end | 33.5 x 16 | none | flat; towers outside the deck; both ends |
| L11b | BridgeRamp | v1 | start-end | 24.2 x 16 | none | rises 1 m |
| L11c | BridgeSpan | v1 | start-end | 24.2 x 16 | none | level |
| L12 | Library | v1 | front | 72 x 84.6 | none | entrance front-right |
| L13 | BigSquare | v2 | front | 40 x 30 | none | slab 0.35 m thick |
| L14 | RailwayStation | v2 | front | 60 x 47 | Sign 10.0 x 0.8 | lay-by x -14..14, y 0..2.8 at road level |
| L15 | Stadium | v2 | front | 110.8 x 86 | none | bowl centre y = 46 |
| L16 | SidiGaberStation | v3 | front | 40 x 16 | Sign 17.2 x 1.1 | canopy 4 m in front |
| L17a | FlyoverRamp | v3 | start-end | 10 x 16 | none | rises 1.5 m |
| L17b | FlyoverSpan | v3 | start-end | 10 x 16 | none | level; pier under y 0..1.2 |
| L17c | FlyoverEase | v3 | start-end | 10 x 16 | none | rises 1.0 m; first and last of each ramp |
| L18 | TowerHotel | v3 | front | 20 x 20 | Sign 10.0 x 3.2 on the crown | 113.5 m tall |
| L19 | PalaceGate | v3 | front | 68 x 85 | none | gate opening x -4..4 |
| L20 | Mall | v4 | front | 70 x 48 | Sign 16.0 x 3.2 | lay-by x -14..14, y 0..2.8 |
| L21 | SportsClub | v4 | front | 80 x 60 | Sign 5.2 x 0.8 | gate opening x -3..3 |
| L22 | MemorialPark | v4 | front | 60 x 50 | none | 6 m gaps mid-side |

Chains (y / z of each origin, "turned" = 180 degrees about vertical):
- Stanley Bridge 192 m: L11a 0/0; L11b 16/0, 32/1, 48/2, 64/3; L11c 80/4, 96/4; turned L11b 128/3, 144/2, 160/1, 176/0; turned L11a 192/0. Add L11c for length.
- Flyover 192 m: L17c 0/0; L17a 16/1.0, 32/2.5, 48/4.0; L17c 64/5.5; L17b 80/6.5, 96/6.5; turned L17c 128/5.5; turned L17a 144/4.0, 160/2.5, 176/1.0; turned L17c 192/0. Pier of the span at y 96 on the street median.
- Colliders: each bridge/flyover `Deck` is one flat-topped slab. Lay-bys need the kit sidewalk's kerb opened.

## Studio import of the building kit and city landmarks (2026-11-13, Windows PC)
- All six files (buildings_v1, buildings_v2, landmarks_city_v1..v4) imported with Import 3D, Scale Factor 4; 639 meshes arrived, none missing.
- `ImportCityKit` taught the B and L11-L22 pieces (looks, colliders); 29 new templates in `ServerStorage.CityKit` (13 buildings incl. height variants B01a-c, B02a-c, B03a-c; 16 landmark pieces). Place saved. Tool hash 20,637 / 1722265925, vault equals Studio.
- Not placed in the map yet (Step 4).

## Questions for you
1. Is the map size OK: start with the sea road plus 2 or 3 districts behind it (about 4 x 2 km in game), not the whole real city?
2. "Level system": do you mean one player level for the whole game (my Step 5), or the checkpoint ranks only?
3. Order: map plan → buildings → landmarks → map build → levels. Or levels first (it doesn't need the new map)?
4. Step 6 extras: all of them, or pick some?

## Stanley Bridge v3: closer to the real bridge (2026-11-14, Mac)
- Compared against real photos (Wikimedia Commons): the towers have an open arched top under a low terracotta pyramid roof (not a teal dome), a tan band, and the deck sits on piers and a thick edge beam (not round arches).
- `alexandria_landmarks_city.py`: TowerDome is now a pyramid roof (look `tile`), Finial a stone cap, a tan band (TowerBase, stone) at 5.85..6.1 m; under each deck piece an edge beam (-1.8..-0.6 m) on four square piers with plinths at the waterline. Deck top, lanes, piece chain and colliders unchanged. QA and normals clean.
- Re-exported `landmarks_city_v1.fbx/.blend` on the Mac (Blender 5.3 exports FBX headless). Pictures `stanley_v3_*.jpg`.
- Studio (place v224): uploaded through Open Cloud (asset 92781562787518; it arrives 1 m = 1 stud and turned, so it was turned back and scaled x4 until the deck matched the old template exactly), ImportCityKit rebuilt L11a/b/c and L12, and the 12 placed bridge pieces in `SeaFrontSlice.Road` were swapped in place.
