---
type: project
tags: [project, handoff, alexandria]
status: active
---

# Alexandria handoff: Phase 7 the taxi loop, first playable (2026-11-12 to 11-13, Windows PC)

Project note: [[Alexandria Driving Game]]. Previous: [[Alexandria Handoff Phase 6]].

## Owner decisions this session
- Passengers are normal Roblox avatars (R15, varied clothes colours), not modelled people.
- A plain temporary HUD is fine while the loop is built and tested; the Figma HUD replaces it after approval.
- Fuel: "this game mode is a city, playtest and decide". Playtest result: the taxi rolls over the kerb onto the fuel forecourt at city speed (body rises under a stud, tilts at most 5 degrees, stays upright), like any city driveway. So no driveway model: drive in, stop by the pumps.
- Marker style: options A (yellow ring + bouncing down arrow), B (teal light beam), C (TAXI! sign) for the pick-up and D (taxi-check ring + yellow beam) for the drop-off were sent (`taxi_marker_options_2026-11-12.jpg`). Owner 2026-11-13: **"A, commit it"**. A is final; D stays (not objected to).

## Built (all in the place, saved as version 128; vault copies hash-checked)
- `ReplicatedStorage.Shared.TaxiConfig`: every number (fare 20 + 0.06 per stud of straight distance, pick-up radius 30 at under 14 studs/s, drop-off radius 20, tank 9,000 studs, low fuel 20 %, tow fill 30 %, fill 40 %/s for 20 coins a tank, turbo x1.8 force and x1.3 top speed), and 8 drop-off places named after slice landmarks (The Fort, Bus Stop, Sea View, Raml Station, Sunny Mango, Palm Walk, Pharaoh Pizza, Corniche Cars).
- `ServerScriptService.Services.TaxiService`: one job per driver of a four-wheeled car. A passenger (waving) waits on a random sidewalk or promenade spot 250 to 1,100 studs away; stop close and slow and they walk over and sit in the front passenger seat (welded to the hull, sit animation); a drop-off place at least 600 studs away is set; stop in its ring and they step out on the kerb side, wave, walk off and fade; the fare goes into `leaderstats.Coins`; the next passenger appears 1.5 s later. Waiting passengers hop aside from fast cars, and cars pass through people (collision group `Pedestrian`). Fuel drains with distance on the server; an empty tank cuts power, and once the car stops a short free tow puts it on the fuel forecourt with 30 %. Standing still on the forecourt fills the tank (coins never go below 0). The horn plays on the server so everyone hears it. Coins are in memory only (no saving yet).
- `BuildSeaFront` now tags each road piece with `Index` (TaxiService finds spots by piece number).
- `Remotes.Init` adds missing remotes to an existing folder, so each service calls it with its own names (the old "only if the folder is missing" check in BreakableService would have dropped the taxi remotes).
- `VehicleSim`: `boost` / `topBoost` inputs (turbo).
- `StarterPlayerScripts.Controllers.DriveInput` (shared state), `DriveCamera` (close chase camera that pulls in a little at speed, the view widens with speed and kicks out on turbo; `V` / CAM button for the driver's eyes; player attribute `CamFX` = false turns kicks off), `VehicleController` (turbo on Shift / R1 with meter, flames and swoosh; engine loop pitch by speed; skid sound while drifting; horn H / L1; fuel cut-off; reads the on-screen buttons), `TaxiController` (temporary HUD: one goal line with arrow and distance in metres, radar with the goal dot, coins with count-up, fare tag, km/h, fuel bar flashing when low, turbo bar, big GAS BRAKE DRIFT TURBO HORN CAM buttons on touch screens, key hints on keyboards; world markers; payout pop, coin ticks, confetti; tow curtain).
- Sounds (Creator Store, all load, **none auditioned**): engine 116815666457202, skid 112851268328371, horn 9114402335, car door 121381393291287, turbo = kit swoosh 133820081532712 (Roblox's built-in `rbxasset://sounds/swoosh.wav` is refused as "not approved").

## Tested (Studio Play on the Windows PC, driver seated by script, TEST HOOK attributes)
- A passenger appears, waves, the HUD reads "Pick up the passenger 216 m" with arrow and radar dot.
- Stopping 16 studs away: the passenger walks over and sits in the mirrored front seat; HUD "Drive to The Fort 330 m", FARE 99.
- Stopping in the Fort's ring: paid 99 coins, "+99" pop, the next passenger waits.
- Fuel: empty at full speed after 3.8 s, coasted, towed to the forecourt 6 s later with 30 %; standing on the forecourt filled 30 % to 100 % in under 3 s for 14 coins.
- Turbo: 93 studs/s after 2 s from a standstill against 56 without; car stays flat; flames show.
- All the sounds above load (IsLoaded true).

## Not tested
- Real keyboard, touch and gamepad input (the TEST HOOK drives); the on-screen buttons have not been pressed; the driver's-eye camera has not been looked at; drifting into the turbo refill.
- A phone, frame rate, two players (other players see the passenger sit in the car, not tested).
- Nobody has listened to any sound.
- Boarding looked quick (the passenger walks 16 studs/s and was seated within a second).
- Out-of-fuel coasting from full speed takes about 5 s before the tow; may feel long for small kids.

## Next
1. Owner: listen to the sounds in a play test.
2. Close-pass combo needs traffic; drift combo (coins for long drifts) can come now.
3. Economy simulation with real fares (first purchase in 10 to 30 seconds), then the showroom with stat bars and three taxis; saving (DataService).
4. HUD in Figma, approved, replacing the temporary one. Then the tutorial, admin panel, bike mode, lobby, Checkpoint and Racing grey boxes.
5. Remove the TEST HOOK attributes (TestThrottle, TestSteer, TestHandbrake, TestWheelie, TestTurbo) before launch.
