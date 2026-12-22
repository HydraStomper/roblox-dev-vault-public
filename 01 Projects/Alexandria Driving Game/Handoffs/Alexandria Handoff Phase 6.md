---
type: project
tags: [project, handoff, alexandria]
status: active
---

# Alexandria handoff: Phase 6 slice landmarks (2026-11-12, Windows PC)

Project note: [[Alexandria Driving Game]]. Previous: [[Alexandria Handoff Phase 5]].

## Owner decisions this session
- Reference study: matches how the owner sees both games; our city may be more detailed than Bike Universe's world.
- Skip playing the reference taxi game's driving.
- Landmarks are reviewed in batches of 2 to 3 pictures.
- Delete the 22 decals from another game in `ServerStorage.Loaded` (done).
- Batch 1 (fort with causeway, tunnel mouth): "Yes to both".

## Batch 1: fort, causeway, tunnel mouths (done, in Studio)
- Builder: `06 Attachments/scripts/modeling/alexandria_landmarks.py`. It loads the helpers, colours and QA from `alexandria_city_kit.py`. Run headless (the Blender tool link was not connected): `blender -b --factory-startup --python alexandria_landmarks.py -- build render export`.
- Pieces: L01 Fort (our own take on the Citadel of Qaitbay: curtain wall, 4 round corner towers, gate between 2 towers, keep with 4 turrets, minaret; 12.7k tris), L02 Causeway (50 m, deck at promenade level), L03 TunnelMouth (arched portal, 100 studs tall, sea side short, city side long), L04 TunnelMouthEast (L03 mirrored for the east end). QA: no overlaps.
- Files: `06 Attachments/alexandria/landmarks_v1.blend`, `landmarks_v1.fbx` (L01 to L03), `landmarks_v1_east.fbx` (L04), pictures `landmark_*_2026-11-12.jpg`, `landmarks_batch1_2026-11-12.jpg`, `studio_landmarks_batch1_2026-11-12.jpg`.
- **Import: Scale Factor 4** (these files read as metres; the city kit file needed 0.01). Check File Dimensions in the import window first. The second import ignored the typed factor and came in 4x small; `Model:ScaleTo(4)` fixed it before `ImportCityKit` ran.
- `ImportCityKit` now takes `L..` ids, the new looks (fortstone, fortshade, rock, archdark, tunnelin, gatewood) and colliders for the causeway parapets.
- `BuildSeaFront` uses the models when they are in `CityKit`: causeway and fort off piece 3 (the sea wall, cap and railing of that promenade piece are removed to open the way), tunnels at both ends with the old dark floor and invisible stop wall kept, plus a stone foot under the sea side. New folder `SeaFrontSlice.Landmarks`.
- Fort colour: the planned 204,180,138 looked grey-white under Studio's sun; changed to 198,160,104 (shade 146,112,72).
- Place saved (version 122). Vault copies of `ImportCityKit` and `BuildSeaFront` match Studio (hash checked).

### Bug found and fixed
- The causeway's two parapets are one mesh, and Studio's collision closed them into a lid 3 studs above the deck, so a character could not walk along it. Parapet and cap are now decoration with an invisible box along each side. Same lesson as the kerbs: one mesh holding two separate strips needs its own colliders.

### Tested (Studio Play on the Windows PC)
- A character walked the whole causeway from the promenade to the fort door (stops 0.7 studs short, its own half depth) and back; the parapet held it at its inside face.
- The taxi at full throttle (89 studs/s) into each tunnel: stopped dead at the stop wall, upright. The east tunnel is now tested too.
- Looked at both tunnels and the fort from the road and the causeway.

### Not tested
- A phone, frame rate, two players, night lighting.
- Climbing or jumping onto the fort walls (its collision is Studio's default shape).

## Batch 2: Raml Station square, bus stop (owner: "Yes to both"; in Studio)
- Imported with Scale Factor 4 (typed, then Enter; File Dimensions then showed 473 x 83 x 64, which confirms it took). Templates L05 to L07; place saved, version 124. `studio_landmarks_batch2_2026-11-12.jpg`.
- `ImportCityKit`: L05 to L07 names, `glasspane` (55 % transparent, no shadow), a `SIGNS` table that puts white FredokaOne text on a board (L05 Sign: "RAML STATION"), station walls with Studio's default collision (a box would stand 4 studs out from the front), invisible colliders for the bus shelter (posts, panes, bench, sign pole).
- `BuildSeaFront`: station across the 20/21 joint, raised 0.6 to the square; plaza pieces on 20 and 21 with a palm toward each end; bus stops on pieces 12 and 33 (city sidewalk, front edge at local x 34.4).
- **Bug found and fixed:** the square is on the outside of the bay bend, so a wedge (about 4 studs wide at the back) opened between its two pieces right in front of the station door, and a character fell through it to the kill height. A `Plaza` filler now closes it, like the sidewalk's. Rays every 2 studs over the whole square: 0 holes.
- Tested (Studio Play): walked to the main door and a side door (stops at the face), into a bus shelter up to the bench, against the side pane; no falls. The sign text exists in the place (checked by script); `screen_capture` drew it once and missed it once.
- Not tested: sitting on the shelter bench (it is not a Seat), a phone.

### Original batch 2 notes
- Same builder, `-- batch2 export render`. L05 RamlStation (32 m two-storey front, 8-bay arcade, centre clock tower with 3 clock faces and a teal pyramid roof, navy name board for text in Studio; 3.9k tris; origin middle of the front face, front faces -y), L06 Plaza (one square paving piece per road piece, 5.9 m deep, runs 0.5 m under the station front so the bend never shows a gap), L07 BusStop (shelter with see-through panes, bench, round yellow stop sign; new look `glasspane`, which ImportCityKit must make half transparent). QA clean.
- Files: `landmarks_v2.blend`, `landmarks_v2.fbx` (exported before the review render), pictures `landmark_raml_*`, `landmark_busstop_*`, `landmarks_batch2_2026-11-12.jpg`.
- Placement plan: station at the joint between road pieces 20 and 21 (heading halfway between them), front at local x 70, so its back sits at 93, just in front of the backdrop; plazas at local x 60.2 on pieces 20 and 21; bus stops on the city sidewalk (front edge at local x 33.6, sidewalk level, turned 90 degrees) on two pieces to be picked.
- Not done: the tram stop (there are no tram tracks on our road yet; the bus stop can double as one).

## Batch 3 in Studio (owner: "Yes to all")
- Imported with Scale Factor 4 then Enter (File Dimensions 480.8 confirmed). Templates L08 to L10. Place saved, version 125. `studio_landmarks_batch3_2026-11-12.jpg`.
- `ImportCityKit`: looks `floortile`, `concrete`; signs "CORNICHE CARS" (showroom fascia) and "FUEL" (totem); showroom walls with default collision, floor and glass boxes; fuel forecourt, kiosk and totem pole boxes plus colliders for each pillar, island and pump.
- `BuildSeaFront`: showroom from piece 41 (its middle on the 41/42 joint, front at local x 48.6); fuel station on piece 44 (front at 48.4); billboards on the apartment roofs of pieces 8, 27 and 36 (local x 56.4, 62.6 up) with an `ad()` SurfaceGui: CORNICHE CARS (teal), SUNNY MANGO (yellow), PHARAOH PIZZA (red). **No placeholders are left in the slice.**
- Tested (Studio Play): showroom glass stops a walker at its face; fuel kiosk stops at its front; a walker crosses the whole forecourt under the canopy between the islands; a pump stops a walker after it steps onto the island. The ads exist on all three boards (checked by script); `screen_capture` from street level showed one blank, from roof height it drew it.
- Not tested: a phone, frame rate with the whole slice, night lighting; cars on the forecourt (no driveway yet).
- Known: the catwalk railing crosses the lower line of each ad a little; the showroom turntables are empty (cars to show come with the showroom UI).

### Original batch 3 notes
- Same builder, `-- batch3 export render`. L08 Showroom (32 m glass front with mullions, navy fascia for the name, taxi-check band, two turntables, gallery at the back; 1.4k tris; for pieces 41 and 42, front at local x 48.6), L09 FuelStation (one piece: forecourt at sidewalk level, canopy on 4 pillars, 2 pump islands, kiosk, FUEL totem; 0.8k tris), L10 Billboard (rooftop, steel legs, catwalk, lamps; the ad is a SurfaceGui). New looks `floortile`, `concrete`. QA clean.
- Words (invented): showroom "CORNICHE CARS"; totem "FUEL"; ads "CORNICHE CARS / NEW TAXIS EVERY DAY", "SUNNY MANGO / FRESH JUICE", "PHARAOH PIZZA / HOT AND FAST". Render previews use Blender text objects (REF_, not exported).
- Placement plan: billboards on apartment roofs (roof deck at 62.6 studs above the piece, board 3 m back from the facade: local x 56.4), on 3 pieces to be picked away from the landmarks.
- Open for the taxi loop: the fuel forecourt sits behind the kerb; cars need a driveway (the kerb mesh holds both sides of the road, so it needs a kerb-less road piece variant) or the pumps are used from the road.
- Files: `landmarks_v3.blend`, `landmarks_v3.fbx`, `landmark_showroom_*`, `landmark_fuel_*`, `landmark_billboard_*`, `landmarks_batch3_2026-11-12.jpg`.

## Next
- The taxi loop on the slice (see `01 Projects/Alexandria Driving Game/Handoffs/Alexandria - handoff prompt 2026-11-12 Phase 6.md`).
- Batch 3: showroom, fuel station, billboards with invented English names.
- Then the taxi loop on the slice.
