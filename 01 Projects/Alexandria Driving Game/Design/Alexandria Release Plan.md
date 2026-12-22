---
type: project
tags: [project, alexandria, release]
status: waiting-for-owner
---
# Alexandria: release plan (2026-11-14)

Project: [[Alexandria Driving Game]]. Owner's goals: release-ready (the owner publishes), switch maps in game, more race circuits, a look overhaul that does **not** look AI-made.

## Where things stand
- One place, one big city: sea road (`SeaFrontSlice`, about 5 km of road), districts B, C, D, E, R behind it, canal road, tram road, Stanley Bridge v3 (place v224).
- Racing: one circuit only, hard-wired to sea road pieces 3..42 in `RaceService` (7 gates, two U-turns through median gaps); bots follow `RaceBots` paths built for that circuit.
- Free Roam has a city map (`CityMapController`) but no way to travel across it except driving.

## Phase 1: race circuits (biggest player value)
- `RaceService` gets a `CIRCUITS` table instead of fixed piece numbers: each circuit = an ordered list of gates (road piece or junction + side + label), a start grid, and a bot path made from the same points. The current circuit becomes "Sea Road" unchanged.
- New circuits on roads we already have:
  1. **Stanley Bridge Loop**: sea road out over the bridge, U-turn past it, back. Short and fast.
  2. **Downtown**: district R/C street grid, right-angle corners, short straights. Technical.
  3. **Canal Run**: canal road long straights plus two cross streets. Top-speed track.
- Race menu: pick the circuit (name, length, a real screenshot, your best time), then difficulty. Best lap and win boards per circuit.
- Check each circuit: bots finish all 3 laps at every difficulty, gates cannot be skipped, no wall or prop on the racing line.

### Phase 1 result (2026-11-14, place v226, Mode cleared)
- Done on the sea road, not yet on the district streets: `Shared.RaceCircuits` (new) lists 4 circuits of the old shape. CORNICHE (pieces 3..42, the old one), STANLEY BRIDGE (45..67, over the bridge), GRAND CORNICHE (3..82, the whole sea road), EAST SPRINT (65..82, short, two tight U-turns).
- `RaceService`: circuit 1 always built (folder `RaceTrack1`); the others are built when someone starts on them (`RaceTrack<id>`, median gaps opened) and taken down when the last racer leaves (medians put back; a gap shared with another live circuit stays open). Bot paths per circuit. Best lap: circuit 1 as before (`raceBest`, "race" board); others in `raceBests["<id>"]`, attribute `RaceBest<id>`, no board yet. Remote takes `circuit = 1..4` (validated).
- `RaceController`: circuit buttons at the top of the start card with a one-line description; gates, lamps and best lap follow the chosen circuit.
- Sizes / hash (Studio equals vault): RaceService 29,123 / 1833617234, RaceController 17,338 / 313630107, RaceCircuits 1,665 / 1833628844.
- Tested in Studio Play (car moved by a server script along the racing line at 150 studs/s): BRIDGE race on EASY, 3 laps, 1st place, +40 and +20 first-win bonus, valid; afterwards RaceTrack2 gone and the bridge medians closed again while circuit 1's stayed open. EAST SPRINT practice: lap 15.46 s saved as RaceBest4 only. GRAND CORNICHE: 7 gates at the right pieces, U-turn gaps at 3 and 82 open.
- Not tested: a real driver (keyboard, phone) on each circuit, the U-turns at real speed, bots on the bridge slope seen from a car, two players on different circuits at once, the new circuits' MEDIUM/HARD balance. Downtown and canal circuits need a new path model (streets with corners), not started.

## Phase 2: switch maps in game
- Free Roam city map (G): a **TRAVEL** list of 5 places (Sea Road, Stanley Bridge, Raml/Downtown, Canal Road, Stadium). The server moves the player and their car with a short fade; a cooldown stops spamming; not during a fare or a race.

### Phase 2 result (2026-11-14, Free Roam)
- TRAVEL button on the city map (G / MAP) opens a list of 6 places from `Shared.TravelSpots`: FORT, RAML STATION, STANLEY BRIDGE, STADIUM, CANAL ROAD, PALACE GATE. The server (`TravelService`, new, FreeRoam only) turns each into the nearest straight road piece once at start and moves the player there, in their car if they drive one (the tow method: server takes the car's physics, moves it, gives it back). Refused while a passenger boards or rides (`TaxiService.Busy`, new) and for 8 s after a trip ("Wait 7 s" on the list). Fuel does not drain (TaxiService already ignores jumps over 200 studs).
- Sizes / hash (Studio equals vault): TravelService 4,925 / 2189478989, TravelSpots 795 / 1309400971, TaxiService 21,386 / 3358220847, PlaceConfig 3,813 / 352178702, CityMapController 10,616 / 250007664.
- Tested in Studio Play: map opened with G, TRAVEL clicked with the mouse, STADIUM clicked: the player stood on the stadium road and the map closed. A second trip 1.3 s after another got "wait 7". In the taxi: STANLEY BRIDGE moved the taxi with the player still seated, upright, on the city-side lane facing the bridge; the player owns its physics again; fuel unchanged.
- Not tested: the "Finish the ride first!" refusal with a real passenger, a phone screen, two players travelling at once, the list on a small screen.

## Phase 3: look pass (the anti "AI slop" rules)
What makes a game city look generated, and the fix for each:
| Tell | Fix |
|---|---|
| Every wall a clean candy pastel | Alexandria palette: cream, sand, faded ochre, grey, washed pink; fewer saturated walls, more variation in value |
| Midday flat light, blue cartoon sky | Warm late-afternoon grade, real sea haze toward the horizon, softer shadows, slight bloom on the sea |
| Navy-blue asphalt | Neutral warm grey asphalt with darker tyre lanes and patch repairs |
| Same building twice in a row, same roofline | No identical neighbours, mirrored copies, roof clutter (tanks, dishes, railings) to break the skyline |
| Spotless surfaces | Street-level grime band on walls, darker kerbs under shop fronts, stained pavements |
| Empty pavements | Kiosks, parked cars, plastic chairs, shop crates, bollards, signs: dense near the road, sparse far away |
| Generic invented details | Real Alexandria cues: black-and-yellow taxis, the yellow tram, palms, the corniche sea wall, shop signs in two languages (invented names only) |

Detail goes where the player looks (the road edge and the first row of buildings); far rows stay cheap for phones.

### Water overhaul (2026-11-14, owner asked for a Roblox-style sea)
- The flat sea slab (27 parts of 2048 x 2048, `SeaFrontSlice.Sea`, no collision) is replaced by Terrain water, 8 studs deep with its top at y -1.2 (the old slab's top), filled only where nothing solid stands above the water line (a ray test per cell, cells split down to 16 studs at the shore), so the city, tunnels and causeway stay dry; the strip under Stanley Bridge was filled by hand. The old parts are in `ServerStorage.SeaParts_Backup` (put them back and clear the water to undo).
- Canal: Terrain water 3 studs deep on each `CanalRoad.Water` part; the parts stay as the (now hidden) collision floor, so driving in the canal behaves as before.
- Water look: WaterColor 32, 150, 178; WaveSize 0.22; WaveSpeed 12; Reflectance 0.6; Transparency 0.55.
- Checked by Studio screenshots: open sea, the bridge tower in the water, the corniche wall, the canal. Not checked: a phone's frame rate with the larger terrain, the place file size, falling into the sea in play (cars now sink instead of falling through).

### Bikes v4 (2026-11-14, place v231)
- Builder `alexandria_bikes.py` reworked in three rounds from real bikes (Wikimedia photos of a Yamaha R6 and a Harley Softail) and Sketchfab's most-liked stylized motorcycles (looked at for style only): real engines (finned forward-leaning cylinder, round crankcase, gearbox, side covers), a V-twin on the cruiser, sport fairings with twin lights, belly pan and up-swept tail, knobby dirt tyres and number plates, deep cruiser fenders and floorboards, adventure side cases, racks, chain guards, radiators, calipers. Look: muted warm palette (bike-only colour names `bk*` plus cream, rust, mint, sky, mustard, oxblood, olive, tangerine, sandy, slate), two tank stripes, round 24-sided tyres, every hard edge bevelled (Bevel 0.009 m, 2 segments, corners over 55 degrees) with hardened and weighted normals. 10.7k to 17k triangles a bike; every part under 20k.
- Export `bikes_v4.glb` (one file, all 10) and `bikes_v4.blend`; pictures `bikes_v4_34_2026-11-14.jpg` (also v2 and v3 sheets). Uploaded as asset 136749136410681.
- Studio: the meshes were swapped into the already rigged bikes (`ServerStorage.TestVehicles` x10 and `ServerStorage.Bikes.Commuter`), mapped wheel to wheel (scale 4.00 on all), every Weld / WeldConstraint re-pointed (wheel welds keep their spin by a new C1), attachments (grips, pegs) kept in place; new parts (Stripe, and side plates on the dirt bikes) welded to Chassis or SteerPivot. Colours set from the look names (c^(1/1.6)).
- Tested: Sea Road Dash (Bike mode) on the new Commuter: seated, 100 studs/s, upright, 400 studs in 4 s, no game errors. Screenshot of 3 bikes standing on the road.
- Not tested: riding the other 9 bikes (they are used by the showroom / Free Roam), wheelie and crash on the new meshes, a phone's frame rate.

### Cars v2 polish (2026-11-14, place v233)
- `alexandria_cars.py`: rounder bodies (shoulder radius 0.07 -> 0.17 m, sill 0.05 -> 0.09 m, roof and bonnet crown 0.012 -> 0.04 m, car bodies only) and the same edge polish as the bikes (`polish()`: one-segment bevel 0.012 m on corners over 55 degrees, hardened and weighted normals). 10.5k to 13.8k triangles a car (was about 7k). Colours unchanged (the approved look). The Classic Saloon taxi has its own builder (`alexandria_taxi_v2.py`) and is not in this batch.
- `cars_v2.glb` (git-ignored, rebuilds from the script) uploaded as asset 101778687198276; meshes swapped into 21 copies keeping each copy's own colour, material and attributes: `ServerStorage.TestVehicles` (10), `ServerStorage.Taxis` (ModernSaloon, SportCoupe), `ReplicatedStorage.TaxiModels` (ModernSaloon, SportCoupe), `ReplicatedStorage.TrafficModels` (8; they never had the taxi livery stripes, so those were not added). Scale 4.00 on all.
- Tested: Racing practice in the swapped Supercar with a real held W key: 475 studs in 4 s, upright, crossed the start line (lap timer started). Free Roam screenshot: the swapped City Hatch and a swapped traffic wagon on the sea road.
- Test lesson: `DriveInput` required from an execute_luau script is a separate copy from the game's, so setting `gas` there does nothing; drive with user_keyboard_input instead. (Sea Road Dash moved earlier only because it accelerates on its own.)
- Not tested: every car driven, traffic at full density on a phone.

### Cars look pass v3 (2026-11-15)
- `alexandria_cars.py`: arch lips, rocker strips, window rubber, wipers, aerial, reversing lights, headlight surrounds (boxes and thin tubes; Supercar has no arch lips, its nose is narrower than the body). Sheets `cars_v3_front_2026-11-15.jpg`, `cars_v3_rear_2026-11-15.jpg`.
- Only the Dark, Chrome and Lens meshes changed. `cars_v3_swap.glb` (those parts plus Seats as the position anchor) uploaded as asset 139912719033918 and applied with `MeshPart:ApplyMesh` to 20 copies (TestVehicles 9, Taxis 2, TaxiModels 2, TrafficModels 7), scale 4.00, colours and welds kept. Asset 79762593289582 (whole cars, parts named "m.###") is unused: glTF names parts after the mesh data, so name the mesh data before exporting.
- Tested: buggy (unchanged) predicted a zero move, so the placement maths is right; Studio screenshot of 3 cars; every swapped part still has its enabled weld. Not tested: a hand-driven lap in each car, phone frame rate. Dune Buggy, Classic Saloon taxi and bikes are not in this pass.

### Classic Saloon taxi v3 (2026-11-14, place v234)
- `alexandria_taxi_v2.py`: same rounder body (shoulder 0.17 m, sill 0.09 m) and edge polish as the other cars; 14.3k triangles (was 8.5k), no part overlaps. Uploaded as asset 132843956703245 and swapped into its 4 copies (31 parts each, scale 4.00, colours kept): `ServerStorage.Taxis.ClassicSaloon` (the template every player's taxi spawns from), `ReplicatedStorage.TaxiModels.ClassicSaloon`, `ServerStorage.TestVehicles.Taxi_ClassicSaloon`, `ServerStorage.Parked.CityKitPreview.TaxiProp`.
- Tested: Free Roam, the player's own spawned taxi driven with a held W: 107 studs/s, 540 studs in 3.5 s, upright, the tutorial moved on.
- Studio note: Open Cloud started answering 401 "Invalid Grant" to every call mid-session; signing in again did not help, quitting and reopening Studio did (feedback sent to Roblox).
- glTF from this exporter arrives with "_Node" on each part's model name (the cars and bikes did not); the swap script strips it.

### Look pass 1: light and colour (2026-11-14, place v236)
- The navy roads and candy walls came from the lighting, not the paint: EnvironmentDiffuseScale and EnvironmentSpecularScale were 1, so the blue sky tinted the whole city (the asphalt colour is 50, 51, 54 grey).
- Lighting now (old values kept as `Orig_*` attributes on Lighting and on its Atmosphere; copy them back to undo): ClockTime 15.6 (was 14.5), Brightness 2.8 (3), Ambient 96, 90, 84 (70 grey), OutdoorAmbient 150, 140, 128 (70 grey), EnvironmentDiffuseScale 0.35 (1), EnvironmentSpecularScale 0.3 (1), ColorShift_Top 255, 236, 210 (black), ShadowSoftness 0.35 (0.2). Atmosphere Density 0.32, Offset 0.2, Color 214, 216, 220, Decay 232, 206, 178, Glare 0.15, Haze 1.1. New ColorCorrection `CityGrade`: Tint 255, 247, 236, Saturation -0.06, Contrast 0.07, Brightness 0.01. PhoneLightingController does not touch any of these.
- Palette: 2,037 placed parts recoloured (wallA 953, shutterA 455, shopA 391, awnA 238), each with its old colour in an `OrigColor` attribute. Candy to faded: wallA 235,165,144 -> 216,176,156; 165,204,229 -> 182,193,198; 169,222,193 -> 198,204,184; 232,181,81 -> 218,180,110; 208,130,93 -> 196,140,108. Shutters: teal 0,148,144 -> 52,112,110; green 48,120,60 -> 70,104,74; blue 53,105,165 -> 66,96,128. Shop and awning colours a little softer (for example 208,48,39 -> 186,64,52). Cream, off-white, sand, brown, grey kept. `ServerStorage.Tools.CityPaints` (vault and Studio, 2,594 / 2144600721) has the new colours, so new placements match.
- Checked by Studio screenshots, before and after, on the corniche and a district street. Not checked: night or sunset, a phone screen.

### Street life 1: parked cars (2026-11-14, place v237)
- `Workspace.ParkedCars`: 49 cars on the district and canal streets (24 % of the 262 straight K08 pieces, random side, seed 1452), parked up on the pavement against the kerb as in Alexandria, so both lanes stay free for the taxi. Never within 44 studs of a taxi stop, a junction or corner piece, or a landmark, and never where something already stands on the pavement (OverlapParams box test).
- Each is a clone of a `ReplicatedStorage.TrafficModels` car (hatch, wagon, saloon, pickup, 4x4), anchored, its meshes non-colliding; one invisible box `Collider` per car. Paint mostly white, silver and beige, a few dark red, navy, black and pale blue.
- Checked by a Studio screenshot of a district street. Not checked: a phone's frame rate with the parked cars streamed in, a taxi fare that ends next to one.

### Street life 2: kiosks, cafe sets, fruit crates (2026-11-14, place v238)
- New builder `06 Attachments/scripts/modeling/alexandria_street_life.py` (uses the city kit helpers; same edge polish as the vehicles): P01 Kiosk (snack and newspaper kiosk with awning, counter, drinks fridge, blank sign board; 770 triangles), P02 CafeSet (round table, a white and a red plastic chair; 1.6k), P03 Crates (three fruit crates with oranges and melons; 3.4k). GLB uploaded as asset 89145022388606.
- Templates in `ServerStorage.StreetProps` (Kiosk, CafeSet, Crates): anchored, meshes non-colliding, one invisible `Collider` each, pivot at the base, kiosk front on -Z.
- `Workspace.StreetLife`: 27 kiosks facing the street, 15 cafe sets and 12 crate stacks along the pavement in front of shop fronts only (a shopA / awnA / signA part within 10 studs behind), never within 40 studs of a taxi stop or junction, never on top of anything (lamps, benches, parked cars). Seeds 2611 / 2612.
- Checked by a Studio screenshot (a cafe set under a shop awning). Not checked: a phone's frame rate, passengers walking past them.

### Buildings look pass 2 (2026-11-14, place v245)
- Matched against Wikimedia Commons street photos of Alexandria (Al Bahareya Street, a downtown side street): louvred shutters mostly shut, deep balconies with dark iron rails, air-con boxes and dishes on the fronts, a dark damp band at street level, roofs full of tanks, dishes and column stubs with rebar.
- `alexandria_buildings.py`: louvred shutters (painted leaf plus dark gaps), many shut over the pane (random per building, fixed seed); window frames 0.24 m deep (was 0.12) and dark glass; balconies 1.2 to 1.35 m deep with a 0.2 m slab, a moulded edge under it and two stone consoles, three-sided iron bars; a wall-bracket dish on one floor of every OldFlats; damp band (`Plinth`, uneven height runs) on B01, B04, B06, B07; roofs: black tanks (two on B01, one on B02, three on B03, two on B04), concrete column stubs with rebar (`RoofJunk`, `RoofRail`), TV masts; towers: columns one block proud of the floor bands, window mullions (`Mullions`), air-con boxes on about a third of the floors.
- No bevels. Triangles at or below before for every type, paid for by dropping faces nobody can see (backs against walls, floors on roofs): B01a 2,126 to 2,122, B01b 2,994 to 2,924, B01c 3,416 to 3,314, B02a/b/c 1,280/1,788/2,320 to 1,122/1,446/1,782, B03a/b/c 1,808/2,416/3,024 to 1,328/1,576/1,836, B04 3,964 to 3,916, B05 3,916 to 3,776, B06 2,828 to 2,626, B07 1,948 to 1,874.
- Before/after renders: `06 Attachments/alexandria/buildings_v3_review/` (approved by the owner).
- Studio: `buildings_v3.glb` uploaded as asset 108878184358890 (arrives 1 m = 1 stud, so x4; no extra turn against the `<ID>_Origin__ref` marker, offsets under 0.001 stud). Swapped part by part into the 13 `ServerStorage.CityKit` templates and all 831 placed copies (District B/C/D/E/R, CanalRoad.Buildings, SeaFrontSlice.City, and 18 in SeaFrontSlice.Landmarks.StanleyCove). Each copy keeps its paint, material, attributes (`Look`, `OrigColor`), tags and children (sign SurfaceGuis); parts a copy had removed stay removed; new parts (`RoofJunk`, `RoofRail`, `Tank`, `Mullions`, `Plinth` on B06/B07) were added. Fixed looks moved to the new colours: glass 48,57,64; towerglass 57,78,87; plinth 99,93,84; tank 44,44,46. Models carry `BldV3 = true`.
- Studio lessons: `MeshPart:ApplyMesh` took about 13 s a building (hours for the city); cloning the new MeshPart and moving properties over took 20 s for all 808. Both reset CollisionFidelity to Default and setting it afterwards does not stick: colliding parts (Walls, Base) were made with `AssetService:CreateMeshPartAsync(..., {CollisionFidelity = Box})` and cloned, so they stay Box (the mosque court wall stays PreciseConvexDecomposition, as before).
- Checked by Studio screenshots on a District B street and the corniche. Not checked: a phone's frame rate, the new parts' draw-call cost (+2 to +4 MeshParts per building, about 2,300 in all), K03 apartments (not in this pass, still the old bright glass).

## Still to do (the owner's list, in order)
1. Street props polish (lamp, palm, bench, bus stop, planters): light bevel on the bench and planters only, then ImportCityKit and swap the placed copies (they are many: keep triangles low).
2. Buildings and landmarks: B01-B07 done (look pass 2 above). Still open: darker kerb under shop fronts, no two identical buildings side by side, K03 apartments and the landmark models.
3. Street life: done for parked cars, kiosks, cafe sets and crates; still possible: bollards, street vendors, pedestrians.
4. Real Alexandria cues: black-and-yellow taxi livery option, the yellow tram on the tram road.
5. Racing: Downtown and Canal circuits (needs a street-corner path model, not the sea-road U-turn shape); boards for circuits 2-4.
6. Ride-test all 10 bikes and drive all 10 cars; wheelie and crash on the new bike meshes.
7. Phase 4 release checklist below; the owner publishes.
8. Merge `alexandria/stanley-bridge-real-look` into `main` after each step (done 2026-11-14 for everything up to here).

## Phase 4: release checklist
- Phone at 30+ FPS with streaming on; triangle and part counts per district.
- Save/load: a failed DataStore call never wipes a profile; rejoin keeps coins and cars.
- All remotes validated and rate-limited (RemoteGuard); admin panel only for the owner.
- Kid rules: no chat-free text, nothing scary, no pay-to-win.
- Store page, icon and thumbnails redone from the new look ([[Alexandria Store Page]]); text written plainly, not in an AI voice.
- The owner playtests, then publishes.

## Order
Phase 1 → 2 → 3 → 4. Each phase: build, test in Studio Play, pictures to the owner, save, push.

## Side streets widened (2026-11-17)
- District side streets (K08-K12) road 28 -> 35 studs (+25 percent); pavement 12 -> 8.5 each side, buildings and piece footprint (54.4 studs) unchanged. Generator `alexandria_streets.py`: `RW 4.375, PW 2.125`, corner radius 2.0, 9 zebra stripes, lamp 0.5 m behind the kerb, bend RI/RO from RW. Mac Blender runs it headless from a copy of the modeling folder with the `C:<home>/...` paths remapped; GLB scaled x4 and uploaded as asset 89245829517481 (`streets_v2.glb`, git-ignored), run through `ImportCityKit` into `ServerStorage.CityKit` (old templates: `ServerStorage.CityKit_Backup_StreetWidth`).
- Studio: 320 placed pieces swapped (K08 262, K09 8, K10 33, K11 5, K12 12; each tagged `StreetV2`), 80 fillers resized, 49 parked cars +3.3 out, 27 kiosks +1.6 out, 4 tram shelters +3.5 out, 45 taxi stops +1.75 (lane centre), `TrafficService` `DISTRICT_LANE_X` 7 -> 8.75 (district and canal lanes). 18,810 downward rays over every street piece: no gaps.
- Rollback: place version before this change is the one after v265 (check version history), or copy the backup templates back and swap pieces.
- NOT done: CityMapData re-bake (do after the sea road), play tests, tram rails (left at +-7).

## Sea road widened again (2026-11-17)
- Sea road 81 -> 87 studs (+6, owner's pick; +10 would have left the city sidewalk 2.9). City sidewalk 7.9 -> 4.9, promenade 13.9 -> 10.9, tunnel opening 83.2 -> 89.2, bridge walkway usable about 3.3. Generators: `alexandria_city_kit.py` (ROAD_*, SIDE_HALF, PROM_ROAD_EDGE), `alexandria_landmarks.py` (OW 11.15, SEA 3.95, CITY 12.95), `alexandria_streets.py` K11 (CRS 1.5, zebra and diamonds moved). GLBs in `06 Attachments/alexandria/road_wide_v3/` (git-ignored) uploaded as 98958503531826 (K01, K02, K07, L11a-c), 100150663030881 (K11), 104692813544136 (L03, L04); templates re-made with `ImportCityKit` (collider numbers updated), new tunnels stored as `L03_TunnelMouthWide` / `L04_TunnelMouthEastWide`, the old canal-road L03/L04 put back. Backup of the old templates: `ServerStorage.CityKit_Backup_RoadWidth_v3`.
- `RoadSpec` updated (KERB 43.5, ASPHALT 42.3, lanes 13.3 / 22.5 / 31.8, gate 37 at 22.5, sidewalk pivot 45.95, bus stop 43.5, taxi 31 / 45.5 / 45). Booth scaled to 55 percent.
- Studio: 234 sea road pieces swapped (tag `SeaV3`), 96 joint fillers retuned, 2 bus stops +3, tunnel Floor and Stop +6 wide. All city sidewalks (66 + 12 in Stanley Cove) were sitting at pivot 40.4 (not 44.45): now set to 45.95. CityMapData re-baked (511 roads).
- Gap rays: 0 misses on road, sidewalk and promenade (the only misses are 52 studs out, beside the bridge deck).
- NOT tested: play modes by hand, bridge walkway feel, checkpoint booth look, tunnel entry at speed.

