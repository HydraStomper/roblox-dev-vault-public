---
type: project
tags: [project, handoff, alexandria]
status: active
---

# Alexandria handoff: Phase 9 the showroom (temporary look) (2026-11-13, Windows PC)

Project note: [[Alexandria Driving Game]]. Previous: [[Alexandria Handoff Phase 8]].

## Checked first
- The vault folder was level with GitHub (`e73e548`, nothing new either way). Only untracked Alexandria files: three Blender backups `landmarks_v1..v3.blend1` (ignored by `.gitignore`).
- Studio place matched the Phase 8 prompt. The two scripts Phase 8 could not hash-check, `TaxiConfig` and `VehicleController`, are identical in Studio and the vault (3,708 bytes / 1046214783 and 10,228 bytes / 1667775266).

## Built
- `StarterPlayerScripts.Controllers.ShopController` (temporary look, same style as the HUD; owner OK'd a plain look until the Figma design):
  - A yellow **TAXIS** button under the coins opens and closes the panel.
  - Panel: navy with a yellow outline and a taxi-check stripe, title SHOWROOM, your coins, a red X.
  - The taxi turns slowly on a round platform (dark disc, yellow rim) in a ViewportFrame; drag to spin it, auto-spin comes back 2 s after letting go.
  - Name, class, FARES xN badge (teal when above x1), six stat bars from `TaxiConfig.TAXIS[i].stats`, price with a coin (OWNED / FREE when owned or free).
  - One big button: **BUY** (green), **DRIVE** (yellow), **DRIVING** (grey, the taxi parked for you now), **NEED n MORE** (grey, shakes and buzzes when pressed).
  - `<` `>` browse the three taxis (they wrap around), "n / 3".
  - TURBO card: "TURBO n/5", five pips (orange when bought), UPGRADE price / NEED n / MAX.
  - Feedback: every press squashes and clicks; buy = Purchase sound, "NEW TAXI!" pop and confetti; turbo = Upgrade sound, "TURBO n!" pop and confetti; DRIVE closes the panel with a pop; a refusal shows a short reason.
  - It starts on the taxi you are driving. "Which taxi is out" comes from `Workspace.PlayerTaxis.<name>_Taxi`'s `Config` attribute, because buying sets the `Taxi` attribute before the new car is spawned.
- `TaxiController`: the payout pop now starts invisible, so the HUD coin counter follows spending (and test coin grants) before the first fare. Before, it stayed at 0 until the first payout.
- Place saved as **version 132**. Vault copies match Studio by hash (ShopController 20,129 bytes / 336162854, TaxiController 19,942 bytes / 586869902).

## Tested (Studio Play on the Windows PC, mouse clicks through the Studio input tool, test coins given by script)
- Opened by clicking TAXIS. No errors on client or server.
- Turbo upgrades through UPGRADE: 2,000 -> 1,950 -> 1,860 -> 1,710 coins for levels 1, 2, 3 (50, 90, 150); pips and the next price update.
- Browsing both ways, including wrap-around to the Sport Coupe; NEED 500 MORE with 700 coins.
- BUY Modern Saloon: 1,710 -> 1,260 coins, `Taxis = ClassicSaloon,ModernSaloon`, "NEW TAXI!" and confetti, button turns to DRIVE.
- DRIVE: panel closes, the Modern Saloon replaces the old taxi (`FareBonus` 1.5) and the player is seated in it; a pick-up job arrives.
- Fares (car moved between stops by script): first ride to Sea View paid the fixed 60; the next job (Bus Stop, 765 studs straight) offered 99 = 1.5 x the plain 66.
- Layout fixes looked at after the change: the whole car on the platform, TURBO text clear of the pips.
- Pictures: `06 Attachments/alexandria/showroom_temp_*_2026-11-13.jpg`.

## Not tested
- A phone or touch input (drag to spin on touch, button sizes), a gamepad, real driving to the stops (the car was moved by script), two players (the seat lock against another player), saving across sessions, sounds (nobody has listened).
- Studio input tool: its click `y` is the GUI's own coordinate (`AbsolutePosition`), 58 px above the screenshot's; read positions by script before clicking.

## Waiting on the owner
1. ~~Yes or no on the temporary showroom~~: owner said "Yes, push it"; pushed as `5af6e77` on 2026-11-13.
2. ~~What to do with the workspace test cars~~: owner said "Yes, remove them". All 21 (`Taxi_ClassicSaloon`, 10 cars, 10 bikes) moved to `ServerStorage.TestVehicles` (kept, not deleted: the bikes are for bike mode). Play check after the move: no errors on server or client, the player's own taxi spawns, seats them, drives (56 studs/s after 2 s) and gets a job; no other vehicle is left in the world. Place saved as version 133.
3. Commit and push: not done yet; the prompt says to push after the owner approves.

## Drift combo (owner: "Yes, drift combo", 2026-11-13)
- **Rules** in `ReplicatedStorage.Shared.DriftScore`, numbers in `TaxiConfig.DRIFT`: a drift is sliding at least 12 degrees off the way the car points (up to 100) at 18 studs/s or more. Drifts less than 1 s apart join one combo; every 1 s of drifting raises the multiplier (x1, x2, x3); 2 coins a second at x1; at most 30 coins a combo; under 1 s pays nothing. The first guess (25 studs/s, 14 degrees, 1.5 s steps, 1.5 a second) never reached x2 in Studio because a taxi slows below 25 while sliding, so it was loosened once. Tune again by a real playtest.
- **Server** `ServerScriptService.Services.TrickService`: 20 times a second it runs the rules on each driven taxi's velocity as the server sees it; when a combo ends (or the driver gets out) it adds the coins to `leaderstats.Coins` and sends `{ type = "DriftPaid", coins, total }` on the new `Trick` remote. The client never sends a score.
- **Client** `StarterPlayerScripts.Controllers.TrickController` (temporary HUD look): runs the same rules on its own car so the meter reacts at once. A navy pill rises bottom middle after 0.3 s of drifting: DRIFT, the multiplier, the coins so far, a bar to the next step; each step pops the meter, recolours it (teal, orange, pink) and plays a rising coin sound; the server's payout pops and flies to the coin counter with a coin sound. A camera kick was left out: the drive camera smooths the field of view every frame, so an added kick would stack up.
- Place saved as **version 134**; vault copies match Studio by hash (TaxiConfig 4,369 / 131721743, DriftScore 2,466 / 459609382, TrickService 2,694 / 463197361, TrickController 7,111 / 1421285673).

### Tested (Studio Play on the Windows PC, taxi on the TestTrack skid pad, TEST HOOK input)
- First numbers: a 1.4 s drift showed the meter and was paid +2 by the server (coins 0 -> 2); a slide under 1 s showed the meter and paid nothing.
- Final numbers: about 3 s of drifting with handbrake taps went x1 -> x2 -> x3 on screen, counted +8, and the server paid exactly +8 (0 -> 8). No errors on server or client. Picture `drift_combo_x2_2026-11-13.jpg`.

### Not tested
- Real keyboard, touch (the DRIFT button) or gamepad drifting; a phone; the sound (nobody has listened); drifting on the slice's road (tested on the open skid pad); how much drifting adds to income over a session (the economy sim does not include it).

## Traffic and the close pass (owner: "Yes, traffic next", 2026-11-13)
- **Cars:** `ReplicatedStorage.TrafficModels` holds display-only copies of seven approved cars in their own colours (City Hatch, Family Wagon, Modern Saloon, Desert 4x4, Pickup, Minibus, Patrol Car), made by the new edit-time tool `ServerStorage.Tools.MakeTrafficModels` from `ServerStorage.TestVehicles`. Taxi livery dropped; about 21 mesh parts each, welded to an invisible anchored `Root` on the road under the car (move `Root`, the car follows). Attributes `HalfW`, `HalfL`.
- **Lanes:** the two lanes beside the median: east on the city side (x = +10.2, 48 studs/s), west on the sea side (x = -10.2, 52 studs/s), six cars each. The kerb lanes (x = +-24) stay free for stopping at the kerb and overtaking; `ShopService` now parks your taxi in the city kerb lane (x = 24, was 14, which sat in the traffic lane). Each lane runs from 26 studs inside one tunnel to 26 studs inside the other (2,931 studs); the jump back happens in the dark.
- **Timetable:** `ReplicatedStorage.Shared.Traffic` turns server time into each car's place. `ServerScriptService.Services.TrafficService` builds the lanes from the slice's road pieces and publishes them with the car list as attributes of `ReplicatedStorage.TrafficData`; `StarterPlayerScripts.Controllers.TrafficController` draws its own copies in a client-only `Workspace.Traffic` and moves them every frame. No positions are sent over the network. Cars more than 900 studs from the camera are hidden.
- **Kid-safe:** a traffic car never runs into your taxi. It slows and waits 5 studs behind it when you are in its lane ahead (cars behind queue up), never jumps backwards, and catches up with its timetable at +35 % speed once you move. Out of sight it snaps back onto the timetable. Driving into the side of a car: bonk, puff, a sideways nudge and 30 % off your speed.
- **Close pass** (TrafficService): passing a traffic car side by side with 0 to 9 studs of clear air at 30 studs/s or more pays 3 coins x the chain (passes less than 4 s apart, up to x3); touching it pays nothing. The server checks it against the timetable, so it cannot be faked. The client pops "CLOSE PASS +n" (with "x2", "x3") in the chain colour with a rising coin sound and flies it to the coins (`TrickController`).
- Place saved as **version 136**. Vault copies match Studio by hash (Traffic 3,184 / 115221111, TrafficService 6,684 / 1792323604, TrafficController 6,388 / 1057562750, TrickController 7,610 / 650827275, ShopService 6,633 / 1616990618, MakeTrafficModels 3,116 / 1711506632).

### Tested (Studio Play on the Windows PC, taxi placed and driven by script)
- First run caught a parse error in `Traffic.load` (an optional return pair is not valid Luau); fixed before anything else ran.
- 12 cars on two 2,931-stud lanes, no client or server warnings. The server's timetable put car #1 within 0.83 studs of where the client drew it at the same moment (one frame at 48 studs/s).
- Close pass: the taxi overtook a City Hatch in the kerb lane at 104 studs/s, 14 studs to the side: the server paid CLOSE PASS +3 (0 -> 3) and the client received it.
- Queue: with the taxi stopped in a traffic lane, the car stopped 22 studs centre to centre behind it (5 studs of clear road) and waited 6 s; after the taxi moved to the kerb lane it drove on and caught up; once out of sight it was back on its timetable (0.7 studs off).
- Picture `traffic_slice_2026-11-13.jpg`.

### Not tested / known issues
- The side bump (driving into a car) was not run on its own; a rear-end bump on a stopped taxi was too weak before the queue was added, and is now avoided by the queue.
- Close-pass chains (x2, x3), a phone, frame rate with 12 cars plus the slice, two players (each client holds traffic back only for its own taxi, so another player may see a car pass through a stopped taxi).
- No drivers in the traffic cars yet (the brief wants one at every wheel); wheels do not turn; no indicators or lane changes.
- A taxi that falls out of the world is not brought back, and VehicleService then logs "vehicle has no PrimaryPart" (seen only after a test put the taxi past the end of the road).

## Drivers in traffic cars (owner: "Drivers in traffic", 2026-11-13)
- New edit-time tool `ServerStorage.Tools.MakeTrafficDrivers` (run after `MakeTrafficModels`) makes six drivers in `ReplicatedStorage.TrafficDrivers` in the passengers' look: plain R15 avatars with the passengers' skin and shirt colours (TaxiService palette) and the standard Roblox face (`rbxasset://textures/face.png`; a description made in Edit mode leaves the head blank). Only seen through the windows, so each is light: no legs, arms swung 70 degrees forward to the wheel, 9 visible parts welded to an invisible HumanoidRootPart, no Humanoid, no animation.
- It stores on every traffic car where its driver sits (attribute `DriverAt`, from the rigged car's `DriveSeat`, root 1.55 above the seat top as passengers sit) and makes the traffic cars' glass clearer (transparency 0.75, was 0.5; the vault's export note says about 0.8 where people must be seen inside). The player's taxis keep their glass.
- `TrafficController` welds one driver into each traffic car (the six take turns), so the driver moves with the car.
- Place saved as **version 137**. Vault copies match Studio by hash (TrafficController 7,107 / 204303500, MakeTrafficDrivers 5,831 / 1620908467).

### Tested (Studio on the Windows PC)
- Edit: City Hatch, Pickup and Minibus with drivers looked at from the front, the side and close up: the driver sits on the driver's side behind the wheel, face visible; no driver part sticks out of the car's box, heads are about 1 stud under the roof.
- Play: 12 of 12 traffic cars have a driver; in moving cars every driver is exactly at its seat (0.00 studs off). No client or server warnings.
- Pictures `traffic_driver_front_2026-11-13.jpg`, `traffic_driver_side_2026-11-13.jpg` (Edit mode, same models as in traffic). A picture of a moving car with its driver was tried in Play but missed the car.

### Not tested
- How the drivers look at speed from the chase camera, on a phone, at night; drivers look straight ahead and do not turn.

## Next
0. ~~The owner's yes on traffic~~: "Yes, push it"; pushed 2026-11-13.
1. ~~The owner's yes on the drivers~~: "Yes, push it"; pushed 2026-11-13.
2. From the Phase 8 list: Figma designs for HUD and showroom, settings toggle (shake, camera effects), tutorial, owner-only admin panel, bike mode, lobby, Checkpoint and Racing grey boxes, vertical slice review. Remove the TEST HOOK seat attributes before launch.
