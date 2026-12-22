---
type: project
tags: [project, handoff, alexandria]
status: active
---

# Alexandria handoff: Phase 3 vehicles in Studio (2026-11-12, Windows PC)

Project note: [[Alexandria Driving Game]]. Previous: [[Alexandria Handoff Phase 2]]. Next: [[Alexandria Handoff Phase 4]].

## Owner decisions this session
- Next work: vehicles into Studio, then the Alexandria map.
- City models: build straight in the approved car look, owner says yes or no per model. No full all-styles round (this overrides the build prompt's style round for this game).
- Version 1 scope, placeholder name "Sea Road Rush" and the Studio place (Untitled Experience <place id>) confirmed.

## Done
- Files from the Mac session copied into the vault: project note and handoffs (01 Projects), builder scripts (`06 Attachments/scripts/modeling/alexandria_*.py`), `.blend` and `.fbx` files (`06 Attachments/alexandria/`).
- `cars_batch1.fbx` (212 meshes) and `bikes_batch1.fbx` (166 meshes) imported with Studio's Import 3D. Sizes came in right at 4.0 studs per metre with default settings.
- `ImportCars` run: 10 cars at z = -40 and 10 bikes at z = 10 on the skid pad, x from 237 to 363, all painted and rigged, each with its own config.
- New tool `ServerStorage.Tools.PosePoints`: hand points on the steering wheel or handlebar, foot pegs and a seat lean on bikes, elbow points in cars; also moves a car seat inward so a blocky avatar's arm stays inside the door.
- `VehicleService`: rider hands and feet follow those points with IKControls (made on the server, removed on exit).

## Bugs found and fixed
- **Taxi was rigged backwards** (grille at the hull's rear, driver on the passenger side, so it drove tail-first). Turned 180 degrees and re-rigged. Any model rigged by hand must face -Z first; `ImportCars` does this by itself.
- **Parking sim on an anchored hull made NaN forces** (an anchored body reports endless mass). The error repeated every frame and stopped all other cars from parking; two cars vanished in that session. `VehicleSim.step` now returns early for an anchored hull or a zero time step and drops NaN; `VehicleService` wraps each parking step in pcall and removes dead entries.
- Bikes waited the full 8 seconds to park (the check wanted 3 wheels on the ground). Now 2 for bikes.
- Minibus seat floated 0.7 stud above its cushion, buggy seat sat 0.6 below: both moved.
- Placeholder `Workspace.TestBike` removed.

## Tested (Studio play on the PC, driver seated by script, input through the TEST HOOK attributes)
- All 21 vehicles: accelerate 3 s, swerve, brake to a stop. All stayed upright, zero sideways drift on the straight, rest speed 0. Speeds after 3 s: scooters 55, taxi 77, City Hatch 69, Minibus 57, Supercar 136, Sport 1000 146.
- After the fixes: taxi, Sport 1000, Desert 4x4, Pickup and Classic Scooter again, with a handbrake turn (cars) or a wheelie (bikes: 18 and 30 degrees). Front of the vehicle leads, parked by the server in about 0.5 s, IK removed on exit, 21 vehicles still present, no errors in the log.
- Head room: Supercar (lowest roof) leaves 1.2 studs above a standard head.
- Looked at every vehicle in Studio with a blocky R15 dummy seated (`studio_cars_2026-11-12.jpg`, `studio_bikes_2026-11-12.jpg`).

## Not tested
- Real keyboard, touch and gamepad input; a phone; frame rate; two players; what other players see (wheel spin and bike lean are still local to the driver).
- Slopes for bikes, collisions with traffic, sound (none yet).
- Hands on the bars with small avatars: the owner's avatar ends 0.9 to 1.3 studs short on bikes (0.1 to 0.2 in cars, which is fine).
- The Sport Coupe driver sits low and is hard to see through the glass.
- Feet hang about 1 stud above the pegs (avatar legs are short for bikes at this scale).
- Whether the meshes load for other accounts: they were uploaded by the Studio user on this PC (id <owner user id>), the place belongs to user <second account id>.
- An NPC driver gets no physics (the car drops on its belly): traffic needs its own mover.

## State of the place
- NOT saved after this session's changes unless the owner saved. Code still lives only in the place.
- `Workspace.DriveTestLog` values only exist in play sessions.

## Waiting on the owner
1. Yes or no on the map plan (`06 Attachments/alexandria/map_plan_v1_2026-11-12.jpg`).
2. Then the first four city models in the car look (road piece, promenade with sea wall, apartment block, lamp with palm and bench), shown for a yes or no before anything is placed.

## Routes learned
- Open Cloud upload through the Studio tool is refused until the owner adds the folder under Assistant Settings > MCP Permissions. Import 3D driven by computer use works: Home > Import, type the path, Import. About 60 s per 200 meshes.
- Blender's tool link was not connected in this session. Blender 5.1 is installed at `C:\Program Files\Blender Foundation\Blender 5.1` and can run the builder scripts from the command line.
- New avatars use AnimationConstraint, so a joint's C0 cannot be set. To lean a rider, tilt the seat.
- A WeldConstraint only takes a new offset when the part is moved with `Position`, or with `CFrame` while the weld is disabled.

## Next
1. City kit (after the owner's yes), grey-box sea-front slice from the kit, map edge with tunnels.
2. Taxi loop: passengers, fares, fuel, turbo, camera, phone buttons, sounds.
3. Wheels and lean visible to other players. Remove the TEST HOOK before launch. Copy the Luau modules into the vault.
