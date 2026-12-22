---
type: project
tags: [project, handoff, alexandria]
status: active
---

# Alexandria handoff: Phase 2 driving core and car batch 1 (2026-11-12)

Project note: [[Alexandria Driving Game]]. Previous: [[Alexandria Handoff Phase 1]].

## Owner decisions this session
- Trial 2 taxi look approved. Then: 10 cars for now (not 30), plus a dune buggy, 10 bikes, a road system, good acceleration and a handbrake drift.
- Cars must fit the driver comfortably: scale raised from 3.6 to **4.0 studs per metre**. Speeds stay in studs per second (no longer equal to km/h).

## In the Studio place (Untitled Experience <place id>)
- `Workspace.Taxi_ClassicSaloon`: imported FBX, scaled to 4.0, painted and rigged. Head room 0.9 stud (measured with a seated R15).
- `Workspace.TestTrack`: grey-box loop, two 600-stud straights (44 wide, striped kerbs, lane lines, pavements), disc curves radius 150, a 200x200 skid pad. 377 parts. Not the Alexandria map.
- `ReplicatedStorage.Shared.VehicleConfig` and `VehicleSim` (raycast arcade car: springs as VectorForces, grip limit per wheel, rear/front/all drive, handbrake, drift assist, smoke, self-righting).
- `ServerScriptService.Main` + `Services.VehicleService` (parks empty cars, gives physics to the driver, driver weighs nothing, speed cap).
- `StarterPlayerScripts.Main` + `Controllers.VehicleController` (input, Space/ButtonX handbrake, F/ButtonY exit, TEST HOOK attributes on the seat).
- `ServerStorage.Tools.VehicleRigger` and `ImportCars` (edit-time tools). Code lives only in the place, not in the vault yet.

## Measured (Studio play, driver seated by script, inputs through the test hook)
- 3.6-scale taxi: 0-100 in 5.1 s, top about 107; brake 106 to 0 in 96 studs; rest speed 0; straight-line drift 0 over 300 studs; steady corner at 80 with 2 degrees of slide; stays upright.
- Handbrake tap 0.5 s at 93: slide to about 50 degrees, speed held 60 to 70, catches with countersteer, exits at 74 and rising. Holding handbrake and steer: handbrake turn to a stop.
- After the 4.0 resize: seated, upright, 91 after 4 s, wheels on the road. Drift not re-measured at this size.

## Not tested
Real keyboard, gamepad and touch input; a phone; frame rate; two players; wheels seen by other players (wheel pose is local to the driver); engine and skid sound (none yet); fuel and turbo (not built); screenshots in Studio.

## Car batch 1 (Blender, `06 Attachments/scripts/modeling/alexandria_cars.py`)
`cars_batch1.blend`, `cars_batch1.fbx` (212 meshes, 1.9 MB, scale 4.0), renders `cars_row*.jpg` in `06 Attachments/alexandria/`. One mesh per colour per car; taxi band, stripe and roof sign are separate `Livery*` parts.

| ID | Name | Tris | Drive | Seat (x, up, z) |
|---|---|---|---|---|
| C02 | City Hatch | 7,370 | front | -1.44, 1.42, -0.2 |
| C03 | Family Wagon | 8,108 | rear | -1.52, 1.38, -0.72 |
| C04 | Modern Saloon | 7,520 | rear | -1.52, 0.98, -0.54 |
| C05 | Desert 4x4 | 8,156 | all | -1.56, 2.5, -0.72 |
| C06 | Pickup | 6,858 | rear | -1.56, 1.82, -0.66 |
| C07 | Minibus | 7,750 | rear | -1.2, 2.94, -5.26 |
| C08 | Sport Coupe | 6,818 | rear | -1.52, 0.74, 1.05 |
| C09 | Supercar | 6,654 | rear | -1.6, 0.64, 0.42 |
| C10 | Patrol Car | 7,124 | rear | -1.52, 0.98, -0.54 |
| C11 | Dune Buggy | 5,389 | rear | -1.12, 3.4, 0.6 |

QA: no vertex more than 4 mm inside another part, except Minibus chrome 6 mm into the body and Supercar plate 5 mm into the trim. Looked at front and rear sheets. Not checked: each car up close, interiors, Studio.

## Next
1. Owner imports `cars_batch1.fbx` (File > Import 3D, Import Only as a Model, Scale Unit Stud). Then run `ImportCars` with the table above; every car uses config ClassicSaloon until per-class configs exist (buggy seat height 3.4 is a formula cap: set about 1.2).
2. Per-class VehicleConfig entries (front, all-wheel drive, top speeds), then drive each car.
3. 10 bikes: not started. Needs a bike builder and a two-wheel sim (lean, wheelie).
4. Fuel, turbo, camera, phone buttons, sounds.
5. Remove TEST HOOK before launch. Copy the Luau modules into the vault.

## Bikes and two-wheel physics (2026-11-12, later)
- Owner liked car batch 1. Asked for more detailed, more accurate bikes; pass 2 done.
- `06 Attachments/scripts/modeling/alexandria_bikes.py` (reuses the helpers at the top of `alexandria_cars.py`): 10 bikes, 3,900 to 5,300 triangles, `bikes_batch1.blend` and `bikes_batch1.fbx` (166 meshes, scale 4.0), renders `bikes_row*.jpg`. Pass 2 added spoked wheels, brake discs, sprocket and chain, engine fins and case covers, shaped tanks, seats, fairings, mirrors, indicators, plates, mufflers. No overlap QA on bikes (frame tubes pass through tanks by design). Cruiser and Adventure were not seen whole in the renders.
- Parts named `Steer*` turn with the handlebar. Wheels are `TyreF/RimF`, `TyreR/RimR`.

| ID | Name | Config | Seat (x, up, z) |
|---|---|---|---|
| B01 | Classic Scooter | Scooter | 0, 3.28, 1.24 |
| B02 | Delivery Scooter | Scooter | 0, 3.36, 1.0 |
| B03 | Commuter | Commuter | 0, 3.44, 0.6 |
| B04 | Street Naked | StreetNaked | 0, 3.52, 0.52 |
| B05 | Cruiser | Cruiser | 0, 2.88, 0.76 |
| B06 | Dirt 125 | Dirt125 | 0, 3.68, 0.52 |
| B07 | Dirt 450 | Dirt450 | 0, 4.0, 0.68 |
| B08 | Sport 600 | Sport600 | 0, 3.52, 0.52 |
| B09 | Sport 1000 | Sport1000 | 0, 3.6, 0.56 |
| B10 | Adventure | Adventure | 0, 3.84, 0.72 |

- Studio: `VehicleSim` now handles any wheel count. Bikes: an upright invisible Hull does the physics (AlignOrientation, primary axis only), the visible bike hangs off `Chassis` and leans through the `Lean` weld; `Steer` weld turns the fork. Wheelie on LeftShift / ButtonR1. `VehicleConfig` has an entry per car and bike class. `VehicleRigger` rigs bikes when the model has `TyreF`. `ImportCars` accepts `B..` ids.
- Measured on a placeholder bike (`Workspace.TestBike`, plain parts, config Dirt450): 0-100 in 3.0 s, straight with no drift, leans to 40 degrees in a full-lock turn, wheelie at 37 degrees with the body height steady, brake 105 to 0 in 77 studs, never fell over. Full lock at 95 makes the tyres slide and grip in turns (twitchy). A held handbrake spun it round; grip and spin cap were then raised and NOT re-tested.
- Not tested: the real bike models in Studio, rider pose on a bike, slopes (balance assumes flat ground), real input, phone.

## What is left, by difficulty
- Hard (done): car physics, drift, bike physics, car and bike generators.
- Medium (Sonnet): import and rig the two FBX files, fuel, turbo, camera, phone buttons, sounds, wheels visible to other players, taxi fare loop, traffic, Alexandria map kit and layout.
- Mechanical (Haiku): copying modules into the vault, notes, renames.
