---
type: note
tags: [handoff, alexandria, prompt]
status: active
---

# Alexandria driving game: handoff prompt (2026-11-12)

Paste everything below into a new AI session that has the Roblox Dev Vault open and Roblox Studio connected (Blender and Figma if possible).

---

## Your job

Continue building a Roblox game for me. Another AI started it and a second one carried it on; you pick up where they stopped. Read this whole prompt first, then the files it names, then check that Roblox Studio matches what is written here before you change anything. Ask me all your questions together, before you build.

## The game in one minute

- **What:** an open-city driving game set in Alexandria, Egypt. Placeholder name: **Sea Road Rush**.
- **Core loop:** drive a yellow taxi along the sea-front road, pick up passengers (dots on a minimap), drop them at a marked place, earn coins, buy better cars.
- **Four modes:**
  1. **Free Roam** (taxi job, the main mode).
  2. **Bike mode** (endless traffic run on a motorbike: weave, wheelie, close passes; a crash is a soft tumble with a "Go again" button).
  3. **Checkpoint** (officer on foot checks licences: wave on, ticket, take licence, "pull over").
  4. **Racing** (street circuits, 8 look-only supercars with the same speed).
- **Design source:** the browser game at https://alextaxigame.com/ (design only: take no content, names, models or text from it).
- **Look source:** the Roblox game Bike Universe (https://www.roblox.com/games/98628861455414/Bike-Universe): smooth, semi-realistic vehicles ridden by normal Roblox avatars.
- **Audience:** kids of all ages. A 6 year old must understand every screen without help.
- **Everything is in English.** No Arabic anywhere. No real brands, no real people. Real Alexandria landmarks are fine (Corniche, Citadel of Qaitbay, Stanley Bridge, Montaza, Raml Station, Sidi Gaber, Smouha); shops and billboards get invented English names.

The full brief is the PDF `06 Attachments/Alexandria Driving Game Build Prompt.pdf`. It is the owner's word and wins over the vault where they disagree, except for the newer owner decisions listed below.

## Read these first, in this order

1. `CLAUDE.md` and `00 Home.md` in the vault (the vault's rules overrule your habits).
2. `06 Attachments/Alexandria Driving Game Build Prompt.pdf` (the full brief, 8 pages).
3. `01 Projects/Alexandria Driving Game/Alexandria Driving Game.md` (the game design document, assumptions and log).
4. `01 Projects/Alexandria Driving Game/Handoffs/Alexandria Handoff Phase 3.md` (newest state; Phases 0 to 2 give the history).
5. The vault Area notes for whatever you are about to build (Game Design, Models and Building, UI, Scripting, Performance, and so on).

## Rules that apply to everything

- **Models are the quality bar.** Right proportions, no gaps, no floating or overlapping parts, wheels on the ground. Fewer perfect models beat many rough ones.
- **Confirm new visuals first.** Show me options (pictures) before adding any new visible thing to the world or the screen. I remove things I did not confirm.
- **Map edge:** players never see past the edge. Buildings shoulder to shoulder with a backdrop wall behind; roads leave through dark tunnels; the sea side is open water to the horizon.
- **Code:** plain ModuleScripts, strict typed Luau, no frameworks, server-authoritative (the client predicts for feel, the server confirms).
- **Defaults:** ShadowMap lighting, a low-end phone at 30 FPS or better, phone first.
- **Game feel:** every action gets a visual, a sound and a motion in the same pass as the feature. Add a settings toggle for screen shake and camera effects.
- **Monetization:** fair, never pay-to-win, no paid random items, no purchase prompt unless the player tapped a shop button.
- **Kid-safe:** no smoking, nobody is ever hurt, pedestrians always jump clear, fines are small and never go below zero, running out of fuel is a short free tow.
- **Honesty:** test what you build and tell me what was tested, on which device, and what was not. Never claim an untested result.
- **I review on my phone:** send small JPEGs and short numbered questions without being asked.
- **Leave alone:** my game "Loot The Luggage". Do not reuse art from my other games (Make a Burger, Shear the Sheep, Fire Game), even as a stand-in.
- **UI:** designed in Figma first (1920x1080, round shapes), every frame shown to me and approved before anything goes into Studio. Menu look: dark navy panels, yellow outline and headings, chunky white capitals, taxi-check stripes.

## Owner decisions already made (do not ask again)

1. Name: "Sea Road Rush" is a placeholder for now.
2. Structure: a lobby place plus one place per mode, teleporting between them.
3. Version 1 scope: lobby, Free Roam taxi loop polished, bike mode polished, Checkpoint and Racing as simple grey-box versions.
4. Vehicle look: the smooth semi-realistic look of the approved taxi (yellow body, black roof and arch flares, check band with a teal "sea stripe", teal roof sign). I liked the 10 cars and the 10 bikes in this look.
5. **City models:** build them straight in that same car look and show me each one for a yes or no. Do NOT run the full all-styles Style Selection Round for this game (this overrides the PDF and the vault note).
6. Scale: 4.0 studs per metre for vehicles. Speeds are in studs per second.
7. All kid-safe changes in the PDF stay.
8. The second bike-mode road is Stanley Bridge (a later update).
9. Work order I asked for: vehicles into Studio (done), then the Alexandria map.

## Where things are

**Roblox Studio place:** "Untitled Experience", placeId <place id>, universe <universe id>. It is owned by user <second account id>; the Windows PC's Studio account (<owner user id>) is a collaborator. All game code lives only inside this place, not in the vault yet.

**Vault files:**
- Notes: `01 Projects/Alexandria Driving Game/Alexandria Driving Game.md`, `01 Projects/Alexandria Driving Game/Handoffs/Alexandria Handoff Phase 0.md` to `Phase 3.md`.
- Models: `06 Attachments/alexandria/` holds `taxi_v2`, `cars_batch1`, `bikes_batch1` as `.blend` and `.fbx`.
- Blender builder scripts: `06 Attachments/scripts/modeling/alexandria_taxi_v2.py`, `alexandria_cars.py`, `alexandria_bikes.py` (Python with bmesh; the cars file holds the shared helpers and every car's measurements).
- Pictures: `06 Attachments/alexandria/studio_cars_2026-11-12.jpg`, `studio_bikes_2026-11-12.jpg`, `map_plan_v1_2026-11-12.jpg`.

## What exists in Studio

**Workspace**
- `Taxi_ClassicSaloon`: the starter taxi, at about (161, 2.4, 250).
- Ten cars parked in a row at z = -40, x from 237 to 363 in steps of 14: `CityHatch`, `FamilyWagon`, `ModernSaloon`, `Desert4x4`, `Pickup`, `Minibus`, `SportCoupe`, `Supercar`, `PatrolCar`, `DuneBuggy`.
- Ten bikes in a row at z = 10, same x values: `ClassicScooter`, `DeliveryScooter`, `Commuter`, `StreetNaked`, `Cruiser`, `Dirt125`, `Dirt450`, `Sport600`, `Sport1000`, `Adventure`.
- `TestTrack`: a grey-box loop. Two 600-stud straights at x = 150 and x = 450 (44 wide, striped kerbs), two half-disc curves at z = -300 and z = 300, and a 200 x 200 skid pad at (300, 0, 0). Road surface is at y = 0.3. This is a test track, NOT the Alexandria map.

**Code**
- `ReplicatedStorage.Shared.VehicleConfig`: every driving number, one entry per car and bike class.
- `ReplicatedStorage.Shared.VehicleSim`: arcade raycast vehicle. One ray per wheel, spring forces through VectorForces, a grip limit per wheel, rear/front/all-wheel drive, handbrake drift with a drift assist, smoke, self-righting. Handles any wheel count. Bikes: an upright invisible `Hull` does the physics; the visible bike hangs off `Chassis` and leans through the `Lean` weld; the `Steer` weld turns the fork; wheelie pitches the bike.
- `ServerScriptService.Main` + `Services.VehicleService`: parks empty vehicles, gives physics ownership to the driver, makes the driver massless, caps speed, and points the rider's hands and feet at the vehicle's grip points with IKControls.
- `StarterPlayerScripts.Main` + `Controllers.VehicleController`: reads input and runs the sim while the local player is seated. Space / ButtonX = handbrake, F / ButtonY = exit, LeftShift / ButtonR1 = wheelie on bikes.
- `ServerStorage.Tools` (edit-time tools, run from the command bar):
  - `VehicleRigger(model, { config, seat })`: turns a model into a drivable vehicle. The model must face -Z and stand on its wheels.
  - `ImportCars(source, table, origin)`: splits a flat FBX import into one model per vehicle, turns it to face -Z, rigs and parks it.
  - `PosePoints(model)`: adds `GripL`/`GripR` (steering wheel or handlebar), `ElbowL`/`ElbowR` (cars), `PegL`/`PegR` and a forward seat lean (bikes), and moves a car seat inward so a blocky avatar's arm stays inside the door. Run it after the rigger.

**How a vehicle is put together:** visible mesh parts named by role (`Paint`, `Glass`, `TyreFL`, `RimFL`, and so on, each with a `Look` attribute for its colour), an invisible `Hull` (the PrimaryPart, anchored while parked), a `DriveSeat` (VehicleSeat), wheel welds named `WheelFL` etc. on the hull, a `Config` attribute naming its VehicleConfig entry, and the CollectionService tag `Vehicle`.

## What was tested, and what was not

**Tested** (Studio play on a Windows PC, driver seated by script, input sent through test attributes):
- All 21 vehicles accelerate, swerve and brake; all stayed upright with no sideways drift on the straight.
- Handbrake turn on cars, wheelie on bikes (18 to 30 degrees), server parking in about half a second, rider IK removed on exit, no errors in the log.
- Every vehicle looked at in Studio with a blocky R15 dummy seated.

**Not tested:**
- Real keyboard, touch and gamepad input. A phone. Frame rate. Two players.
- What other players see: wheel spin, suspension and bike lean are posed only on the driver's client.
- Slopes for bikes (balance assumes flat ground), collisions with traffic.
- Whether the meshes load for accounts other than the uploader's.

## Known problems to fix

1. **TEST HOOK:** `VehicleController` reads `TestThrottle`, `TestSteer`, `TestHandbrake`, `TestWheelie` attributes on the seat. Remove before launch.
2. Wheels and bike lean are not visible to other players.
3. An NPC driver gets no physics (the car drops onto its belly), so traffic needs its own simple mover, not the player sim.
4. On bikes, small avatars' hands stop about 1 stud short of the bars and feet hang about 1 stud above the pegs.
5. The Sport Coupe driver sits low and is hard to see through the glass.
6. No sound, fuel, turbo, camera work or phone buttons yet.
7. The game code is not copied into the vault. Copy the Luau modules out early so they are not lost.
8. The vault has no avatar specification note; the PDF asks for one in Models and Building before people are modelled.

## Lessons already paid for

- A model rigged by hand must face -Z first. The taxi was once rigged backwards and drove tail-first.
- Never step `VehicleSim` on an anchored hull: an anchored body reports endless mass and every force becomes NaN. The guard is in place; keep it.
- New avatars use AnimationConstraint, so a joint's C0 cannot be set. To lean a rider, tilt the seat.
- A WeldConstraint only takes a new offset when the part is moved with `Position`, or with `CFrame` while the weld is disabled.
- Getting FBX into Studio: Studio's Import 3D with default settings kept the 4.0 scale that is baked into the files. Uploading files through Open Cloud needs the owner to approve the folder in Assistant Settings > MCP Permissions first.
- Studio's assistant cannot reach localhost over HTTP. Put code in by setting script sources directly.
- Blender 5.1 is installed on the Windows PC and can run the builder scripts from the command line if the Blender tool link is not connected.
- Studio screenshots in Play draw the client view; pass a camera position and a look-at point. The owner's own avatar is small and black, so use a plain R15 dummy to judge scale and pose.

## Where I stopped

I sent the owner a draft map plan (`06 Attachments/alexandria/map_plan_v1_2026-11-12.jpg`) and asked for a yes. **No answer yet.** No city model exists. Three questions are still open with the owner:
1. Is the draft map plan right to build from?
2. Do the cars and bikes look right in Studio, including rider size and pose?
3. Should the reference game be played through fully before the city models, or after? (So far only its menu and Bike Universe's store page were looked at. The PDF asks for a first-hand study of both, with a picture summary shown to the owner.)

**The draft map plan:** one sea-front road about 7,000 studs long, real Alexandria order from west to east: 1 the fort (Citadel of Qaitbay) on a causeway, 2 Raml Station square (trams, clock tower), 3 showroom and fuel station, 4 Sidi Gaber (main station, flyover), 5 Smouha avenues inland (mall, sports club), 6 Stanley Bridge, 7 the palace gardens gate (Montaza). Sea to the north, a border row of apartment blocks to the south, dark tunnels at both ends. Build first: a polished slice from the fort to the showroom.

## What to do next, in order

1. **Check and ask.** Open Studio, confirm the place matches this prompt, then ask me the three open questions plus your own, all together.
2. **First four city models** in the car look, built in Blender, each shown to me for a yes or no before anything is placed:
   - A: sea-front road piece (4 lanes, middle strip, black-and-yellow striped kerbs).
   - B: tiled promenade with stone sea wall and railing.
   - C: apartment block with balconies, shutters and a shop with an awning below.
   - D: twin-headed street lamp, palm tree, bench.
   Run the vault's Model QA Checklist on each and check them in Studio next to a character.
3. **Grey-box the sea-front slice** from the approved kit: road, promenade, building border, tunnels at the ends, StreamingEnabled. Then the remaining slice models: fort, showroom, fuel station, tunnel mouth, bus and tram stops, billboards.
4. **Taxi loop on that slice:** passengers as minimap dots, pick up and drop off, fare and payout, fuel and stations (free tow when dry), turbo, chase and driver's-eye cameras, big phone buttons, sounds, drift and close-pass combo.
5. **Economy:** re-run the simulation with real fare numbers (first purchase reachable in 10 to 30 seconds), then the showroom with stat bars and three taxis for version 1.
6. **Saving, tutorial, HUD and menus:** vault data module; a short playable tutorial; Figma frames approved before import.
7. **Owner admin panel:** owner-only, the server checks the user id, phone-sized button, no leaderboard credit.
8. **Bike mode** (needs its own English name): endless sea road, traffic, wheelies, close passes, soft crash, safety card before the run.
9. **Lobby place** with the four mode cards and teleports. **Checkpoint and Racing** as grey boxes.
10. **Vertical slice review** with me, then the rest of the map, content, polish, the vault's Game Quality Checklist, and launch.

Ask me to confirm before building past the vertical slice.

## What I want back at each step

- Small JPEGs on my phone and short numbered questions.
- What was tested, on which device, and what was not.
- The project note and a new handoff note in `01 Projects` kept up to date, so the next session can start from them.
