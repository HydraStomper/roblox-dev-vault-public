---
type: project
tags: [project, handoff, alexandria]
status: active
---

# Alexandria handoff: Phase 4 city kit, first four models (2026-11-12, Windows PC)

Project note: [[Alexandria Driving Game]]. Previous: [[Alexandria Handoff Phase 3]]. Next: [[Alexandria Handoff Phase 5]]. Export state on the Mac: [[Alexandria City Kit Export]].

## Owner answers this session
1. Map plan draft 1: **yes, build from it**.
2. Cars and bikes in Studio: **fine**. Rider reach on bikes and the Sport Coupe seat are fixed later, with bike mode.
3. Reference study (play the taxi browser game, study Bike Universe, picture summary): **after the four city models**, before the taxi loop.
4. Saving: **yes** to saving the Studio place after each tested step and to keeping a copy of every script in the vault.

## Checked first
- Studio place <place id> matched the handoff prompt: 21 tagged vehicles at the listed spots, `TestTrack`, the 9 scripts, StreamingEnabled on. It had no unsaved changes.
- The build prompt PDF was read as text only (no PDF picture tool on this PC; text pulled out with Blender's Python).

## Done
- **Code copied into the vault:** `06 Attachments/scripts/alexandria/` mirrors the place (ReplicatedStorage/Shared, ServerScriptService, ServerStorage/Tools, StarterPlayerScripts). 9 files, copied by hand from the script sources on 2026-11-12. Copy again after every code change.
- **City kit builder:** `06 Attachments/scripts/modeling/alexandria_city_kit.py` (run in Blender, then `build_all()`; `street()` and `shot()` make the review pictures). Scene saved as `06 Attachments/alexandria/city_kit_v1.blend`.
- **Seven pieces built in the car look** (smooth shading, clean bevels, flat part colours), 4.0 studs per metre, one mesh per part and colour, named `<ID>_<Part>__<look>`:

| ID | Piece | Size in studs | Triangles | Biggest mesh |
|---|---|---|---|---|
| K01 | Road piece: 4 lanes, median, black-and-yellow kerbs | 64.8 x 64 | 2,984 | 1,408 |
| K02 | Promenade: tiled pavement, stone sea wall, teal railing | 24.6 x 64, wall 17 deep | 4,088 | 1,580 |
| K03 | Apartment block: shop, awning, 4 floors, balconies, shutters | 64 x 46 x 73 tall | 15,952 | 6,720 |
| K04 | Twin-headed street lamp | 32 tall | 1,120 | 904 |
| K05 | Palm tree in a planter | 32 tall | 6,168 | 4,332 |
| K06 | Bench | 7.2 long | 548 | 468 |
| K07 | Sidewalk (the promenade's pavement without the wall, for the city side) | 16 x 64 | 612 | 600 |

- Road, promenade and sidewalk are 64 studs long and tile end to end (kerb stripes, lane dashes and tile pattern continue across the join). The apartment block is 64 studs wide, so one block stands behind one road piece.
- Pictures sent to the owner: `06 Attachments/alexandria/city_kit_v1_*.jpg` (street, driver's view, A road, B promenade, C apartment, D lamp/palm/bench).

## Tested
- Blender only. Numeric check on every piece: no vertex of any part more than 4 mm inside another part, every mesh closed (no open edges), names carry the set prefix, every mesh under 20,000 triangles.
- Looked at each piece and the assembled street next to a 5.5-stud block figure and the approved taxi.

## Not tested
- Nothing is in Studio yet (owner's rule: no new visible thing before a yes). So not checked: import, colours under Studio lighting, collision, a real avatar next to them, frame rate, a phone.
- The Model QA Checklist's three-view contact sheet was not made; views were the street, the driver's view and one close view per piece.

## Decisions I made (say if you want them changed)
- Buildings are a little under real size (ground floor 3.6 m, doors 9 studs) so doors do not dwarf an avatar while still fitting the cars.
- The shop sign board is blank navy with a yellow border; the invented English shop name goes on in Studio as text.
- Railing and shutters use the taxi's teal; awning uses the taxi yellow with white.
- K07 Sidewalk was added because the city side of the road needs pavement too.

## Owner's verdict (2026-11-12)
**Yes to all four:** A road, B promenade and sea wall, C apartment block, D lamp, palm and bench, as shown in `city_kit_v1_*.jpg`.

## In Studio (2026-11-12 evening, place saved as version 115)
- **Git:** the vault folder is now its own repo on `github.com/HydraStomper/roblox-dev-vault` (the old repo rooted at `C:\Users\PC` was left alone). Nothing committed or pushed from this PC yet. The Mac session pushed OBJ copies of the kit plus [[Alexandria City Kit Export]]; this PC used its own FBX instead.
- **Import:** `06 Attachments/alexandria/city_kit_v1.fbx` (all 7 pieces plus an `<ID>_Origin__ref` marker cube each) through Import 3D with **Scale Factor 0.01** (the file is read as centimetres: 25,281 studs wide without it), Insert Using Scene Position on, Anchored on, Upload to Roblox on. 44 meshes now belong to the owner's account. Blender (x, y, z) arrives as Roblox (-x, z, y).
- **Templates:** new tool `ServerStorage.Tools.ImportCityKit` (vault copy in `06 Attachments/scripts/alexandria/ServerStorage/Tools/`) split it into `ServerStorage.CityKit.K01_RoadPiece` to `K07_Sidewalk`. Each has an invisible `Root` at the piece origin (PrimaryPart), so `PivotTo(cf)` stands it on `cf`. Parts are coloured from their look name (`c^(1/1.6)`, the taxi palette rule). Big flat surfaces have hand-picked colours because the formula washed them out: wall 226/201/158, paving 184/164/130, tile 178/100/72, stone 178/162/136, cap 214/202/180.
- **Collision:** only road, median, sidewalk and promenade slabs, sea wall, cap, railing, building walls and stair head, planter and bench collide; everything else is decoration (no collide, query or touch). Invisible boxes for the outer kerbs, the median with its kerbs, the lamp post and the palm trunk. Setting `CollisionFidelity` from a script was refused silently, so meshes keep Default.
- **Preview:** `Workspace.CityKitPreview` (check only, safe to delete) at x = -400: 3 road pieces with promenade, sidewalk, apartment blocks, lamps, palms, benches, a still copy of the taxi (`Vehicle` tag removed) and two grey R15 figures. Pictures: `studio_citykit_*_2026-11-12.jpg`.

### Tested in Studio (Windows PC)
- Sizes after import: 252.8 studs across the whole kit, bench 7.2 long, lamp 32 tall, apartment 64 x 73 x 46.
- Rays straight down land on asphalt at y 0.3 and kerbs, median, sidewalk and promenade at 0.9; a sideways ray hits the outer kerb and the sea wall.
- Play, driver seated by script, TEST HOOK input: the taxi pulled 0 to 57 studs/s in 2 s on the kit road, level body, no bump crossing the join between two road pieces. Steering hard right at speed it hit the median lamp post and stopped dead. Braking then reversing worked.

### Not tested
- A phone, frame rate, real input, two players, night lighting, what the sea side looks like with water (the preview has no sea yet), whether the meshes load for other accounts.
- The Output log after the drive test was flooded by another plugin's UI dump and cut off, so script errors could not be ruled out.
- Studio's tool link timed out twice after the save; the last pictures are from before the paving was darkened.

### Found in the place, not mine
`ServerStorage.Loaded` holds 22 decals named like another game's menu ("Choose a Gamemode", "Ranked", "1v1", "Casual"). Left alone; owner to say whether it belongs here.

## Breakable street furniture (owner: "as the brief describes", 2026-11-12)
- Lamp posts and benches carry the CollectionService tag `Breakable` (on the `CityKit` templates, so every placed copy breaks). Palms stay solid: the brief names lamp posts and street furniture, not trees.
- **Feel:** a soft cartoon "Bonk", the piece tips 85 degrees over 0.45 s the way the car was going (it speeds up like a real fall), sand-coloured dust at the base and where it lands, a "Pop", a 0.25 s fade-out. It stands up again after 25 s, only when no vehicle or person is within 6 studs, with a puff and a 0.4 s fade-in. No fine, no score yet. No screen shake yet (the settings toggle does not exist yet).
- **How:** `Controllers.BreakableController` (client) spots the hit with a box just ahead of the driver's hull and plays it at once, then fires `Remotes.BreakHit`. `Services.BreakableService` (server) checks it (the player's own vehicle, moving at least 2 studs/s, within reach, at most 8 claims per second), then sets `Broken`/`FallDir` attributes so every client plays it, and makes the piece passable. Collision groups `Vehicle` and `Breakable` don't collide, so cars never stop dead, while people on foot still bump into posts and benches. `VehicleSim`'s wheel rays use the `Vehicle` group, so wheels never climb onto a bench.
- **Self-repair:** every 2 s the client makes sure any piece the server says is standing is visible. Added after a test showed pieces still invisible on the client after the server had put them back. Later reads showed them visible, so it was most likely a measuring delay, but the check stays.
- New in the place: vault library modules `ReplicatedStorage.Shared.Remotes`, `SoundKit`, `SoundIds`, `VFXKit` and `ServerScriptService.Lib.RemoteGuard` (copies of `06 Attachments/scripts/scripting/`). `Remotes.Init` is called by `BreakableService.Init`. When a second service needs remotes, move that call into `Main` with the full list of names.

### Tested (Studio Play on the Windows PC, driver seated by script, TEST HOOK input)
- Lamp: broken at 38 to 44 studs/s, the taxi kept accelerating through it (70 to 90 studs/s just after). Bench on the promenade: broken at 29 studs/s and driven through.
- On the driver's screen: tilt 0 to 85 degrees in about 0.45 s, dust at the start and at landing, fade to invisible; it came back 25 s after the hit with the puff and fade-in. The server put the collider back.
- A lamp hidden by hand on the client came back by itself in 1.7 s.
- No errors from our scripts in the client or server log.

### Not tested
- Whether the Bonk and Pop sounds are loud enough and sound right (the AI cannot listen).
- A second player watching someone else's hit, a phone, frame rate with many breaks at once.
- Bikes hitting furniture (the hull is narrower, so the detection box is smaller).

## Next
Phase 5, "the first slice of the sea front":
1. Reference study (owner agreed: after the city models, before the taxi loop): play the reference taxi browser game and study Bike Universe's store page and footage, then send the owner a picture summary. Design only; no reference-game notes saved in the vault beyond the project note.
2. Grey-box the fort-to-showroom slice of map plan draft 1 from the approved kit: the sea-front road with its curve round the bay, promenade, apartment border with a backdrop wall, dark tunnels at both ends, open sea to the horizon, StreamingEnabled. Delete `Workspace.CityKitPreview` once the slice exists.
3. New slice models, each shown as pictures for a yes or no before placing: fort (Citadel of Qaitbay) on its causeway, Raml Station square with clock tower and tram stop, showroom, fuel station, tunnel mouth, bus stop, billboards with invented English names.
4. Then the taxi loop on that slice (passengers, fares, fuel, turbo, cameras, phone buttons, sounds). Still open from Phase 3: wheels and lean for other players, TEST HOOK removal, traffic mover. Still open from Phase 3: wheels and lean for other players, TEST HOOK removal, traffic mover.
