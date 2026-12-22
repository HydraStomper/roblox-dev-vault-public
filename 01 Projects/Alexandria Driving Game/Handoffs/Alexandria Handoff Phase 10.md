---
type: note
tags: [alexandria, handoff]
---

# Alexandria Handoff Phase 10

Project: [[Alexandria Driving Game]]. Before this: [[Alexandria Handoff Phase 9]].

The owner's word for this run (2026-11-13): finish the game alone, push after every step, ask nothing. New visuals are OK in the approved car look. The UI stays temporary, with no Figma. Bike mode is called **Sea Road Dash**. The game stays **unpublished**: saving to Roblox is fine, but never publish and never change the audience.

Studio place "Untitled Experience" (placeId <place id>, universe <universe id>). Scripts are mirrored in `06 Attachments/scripts/alexandria/` and hash-checked against Studio. Repo: https://github.com/HydraStomper/roblox-dev-vault (main).

## 1. Modes and settings
- **One master place, five modes.** `ReplicatedStorage.Shared.PlaceConfig` reads the Workspace attribute `Mode` (Lobby, FreeRoam, Bike, Checkpoint, Racing). A missing attribute counts as FreeRoam, which is how the development place runs. `PlaceConfig.MODULES` lists which modes each Service or Controller runs in; a module that is not listed runs everywhere. Both `Main` scripts load only the modules for this mode. `PlaceConfig.PLACES` holds the place id for each mode; the root place is the Lobby. `NAMES` holds the names shown on screen (Bike = "Sea Road Dash").
- **Shared temporary UI look.** `Shared.UIKit` has a navy panel with a yellow outline, a taxi-check stripe, FredokaOne capitals, round buttons that squash and click, a pop-in panel, and confetti. New screens use it so they all look and feel the same.
- **SETTINGS button** (top right, under the radar) opens a panel with CAMERA EFFECTS and SCREEN SHAKE ON/OFF switches. A switch changes at once and is saved on the server: the `Settings` remote goes to PlayerData, and the values come back as the player attributes `CamFX` and `Shake`. DriveCamera already turns its speed and turbo view changes off when `CamFX` is false. Anything that shakes the screen must check `Shake`.
- **PlayerData** now also keeps `settings`, `tutorial`, `bikeBest`, `raceBest`, `rank` and `shifts`, mirrored to the attributes TutorialDone, BikeBest, RaceBest, Rank and Shifts. Older profiles get the missing fields filled in when the player joins. New: `PlayerData.AddCoins(player, n)`, which never goes below 0.
- Place saved as **version 139**. Hashes: PlaceConfig 1,897 / 400777366, UIKit 7,053 / 172637135, server Main 801 / 343715721, client Main 782 / 481523783, PlayerData 6,650 / 1243972628, SettingsController 2,374 / 1652682981.

### Tested (Studio Play on the Windows PC)
- Every FreeRoam module still loads: TaxiHUD, TrickHUD, Showroom and Settings screens are all there.
- The SETTINGS button opened the panel with a mouse click. Clicking SCREEN SHAKE turned it OFF on screen, and the server's own copy of the attribute changed to false, so the remote and its handler ran. Picture `settings_panel_2026-11-13.jpg`.

### Not tested
- A setting kept across a rejoin. In Studio the store is in memory, so this needs a live server.
- Turning CAMERA EFFECTS off while driving.

## 2. Tutorial
- `TutorialController` runs in Free Roam only, the first time a player joins. It shows four short steps on a card under the goal bar: get in the taxi, hold GAS (with a pulsing yellow ring on the GAS button), go to the passenger, and drop them off. Each step ends when the player does it. A finished step gives a green tick, a sound and a pop; the end gives a fanfare, confetti and a tip about DRIFT and TURBO. SKIP is always there.
- When the tutorial is finished or skipped, the `Tutorial` remote tells PlayerData, which saves `tutorial = true` (attribute TutorialDone), so the tutorial never shows again.
- Place saved as **version 140**. Hashes: PlayerData 6,882 / 630448429, TutorialController 5,874 / 2109528300.

### Tested (Studio Play)
- The card showed STEP 1 on joining (picture `tutorial_step1_2026-11-13.jpg`).
- Sitting in the taxi moved it to step 2, with the ring on the GAS button.
- Driving with W: the passenger boarded and the card jumped to step 4.
- The taxi was moved onto the drop marker by script: the fare was paid (0 to 60), the card closed, and the server's TutorialDone became true.

### Not tested
- The "YOU DID IT!" card and confetti were not caught on screen.
- SKIP was not clicked.
- Rejoining with the tutorial already done.

## 3. Owner admin panel
- `AdminService` and `AdminController` run in every mode. Only user ids <owner user id> and <second account id> (the owner's two accounts, see section 8 "Admin ids"), or anyone playing inside Studio (`RunService:IsStudio()`), gets the attribute `IsAdmin`. The server checks the user id again on every press.
- An orange ADMIN button sits under SETTINGS and opens a panel with: +1000 COINS, COINS TO 0, RESET TUTORIAL, FILL FUEL, ALL TAXIS, MAX TURBO, NEW TAXI, GO: FORT / RAML / FAR END. The last seven are Free Roam only. Other modes add their own buttons with `AdminService.Register(id, label, fn)`.
- Any admin press sets `AdminTouched`. Bike and Racing will keep those players' scores off any best list.
- **Known issue fixed:** a taxi that falls out of the world, or loses its body, is now parked again beside its owner within 2 s (`ShopService`, which also has the new `ShopService.Respawn`).
- Place saved as **version 141**. Hashes: ShopService 7,283 / 2067790711, AdminService 5,682 / 666884229, AdminController 1,911 / 1642965311.

### Tested (Studio Play)
- The test account is the owner's id. The panel opened with all 10 buttons (picture `admin_panel_2026-11-13.jpg`).
- +1000 COINS changed coins from 0 to 1000 and showed "+1000 coins".
- GO: FAR END moved the player to the end of the slice.
- AdminTouched was set.
- A taxi dropped to y = -200 was replaced next to the player within 3 s.

### Not tested
- The other buttons were not pressed one by one.
- A non-owner account on a live server, which should see no button.

## 4. Sea Road Dash (bike mode)
- Workspace Mode "Bike". `BikeService` + `BikeController`. Traffic runs in this mode too, with 11 cars per lane and a third, slower kerb lane (x 24, 34 studs/s) so the rider has to weave.
- **Start card (before every run):** the name, a SAFETY FIRST card ("On a real bike: wear a helmet, ride slowly near people and stop at crossings."), BEST, and GO.
- **Run:** a bike (`ServerStorage.Bikes.Commuter`) appears in the lane between the middle and kerb lanes, and the rider is seated. Throttle is automatic (`DriveInput.autoGas`). The stick or A/D steers, BRAKE slows, and WHEELIE (button or Shift) lifts the front. The HUD shows points, km and best at the top middle, and speed at bottom left. "CLOSE PASS (xN) +50·N" and "WHEELIE! +n" pop up.
- **Endless road:** 20 studs into the far tunnel (in the dark), the client moves the bike to the start tunnel with the same speed. The far tunnel's Stop wall has collision off in this mode only. DriveCamera snaps across any jump over 200 studs.
- **Crash:** touching a car (`TrafficController.onTouch`), getting off, or the bike falling. It plays a bonk, a puff, stars circling the head, a soft fall, and a short shake only when Shake is on. Then the SOFT LANDING! card shows points, km, close passes, wheelie seconds, coins and NEW BEST, with GO AGAIN.
- **Server score:**
  - Distance comes from the bike's own speed along the road, capped at its top speed × 1.15.
  - Close passes are checked by TrafficService through the `TrafficService.onPass` hook.
  - Wheelie seconds come from the client and are capped at the run time.
  - Points = metres + 50 × chain per pass + 20 per wheelie second. Coins = points / 40, at most 80 a run.
  - Best is saved as bikeBest, except after an admin press (AdminTouched).
  - Admin buttons in this mode: BEST TO 0, +500 M.
- **Physics fix:** a bike on its back wheel used to slew sideways (the front had no grip). During a wheelie the turn now follows the stick gently and the side slide is damped (`VehicleSim`).
- Place saved as **version 145** (Mode attribute cleared again, so the place still runs Free Roam). Hashes:
  - BikeService 8,901 / 1094858233
  - BikeController 14,304 / 1616252577
  - VehicleSim 12,276 / 841079893
  - TrafficService 7,319 / 1735908455
  - TrafficController 7,340 / 2050078507
  - VehicleController 10,302 / 825489441
  - DriveInput 794 / 1199276714
  - DriveCamera 3,315 / 1691402263
  - PlaceConfig 1,907 / 861614903

### Tested (Studio Play with Mode = Bike, clicks on the real screen)
- The start card shows (picture `bike_start_card_2026-11-13.jpg`). GO seats the rider, and the run starts at 67 to 88 km/h with points counting.
- Holding WHEELIE lifts the bike and shows "WHEELIE! +36" (picture `bike_wheelie_2026-11-13.jpg`). After the fix, the server measured the heading at 0.0° through 2 s of wheelie.
- Runs ended by touching a car or leaving the road gave the result card with real numbers, for example 482 points, 0.27 km, 2 close passes, 3.3 s wheelie, +12 coins, NEW BEST (picture `bike_result_2026-11-13.jpg`). GO AGAIN started a new run.
- Tunnel loop: the bike was put just before the far tunnel at 90 studs/s and came out of the start tunnel at 93 to 96 studs/s. The camera was back 30 studs behind it on the next sample.

### Not tested / known
- Steering with the phone stick was not tried. The road bends through the bay, so the rider must steer (no lane-keeping help).
- The run begins right behind a car in the middle lane, so an unsteered start can end in about 2 s. The start spot may need moving.
- The stars and the shake were not caught on screen. A plugin window ("Scaler", not ours) pops up over the game view in Play on this PC.
- Frame rate on a phone with 33 traffic cars is not measured.

## 5. Checkpoint (grey box)
- Workspace Mode "Checkpoint". `CheckpointService` + `CheckpointController`. There is no other traffic in this mode.
- **Grey box on road piece 12:** a booth on the pavement, a stop line, 14 cones along the lane, and a CHECKPOINT sign. The officer starts on foot beside the stop line.
- **Cars:** they come one at a time (6 traffic models, police car left out), glide in and stop at the line. Each has a driver from the six traffic drivers.
- **Check card (left of the screen):**
  - DRIVING LICENCE with a big photo, a name, and a class icon (🚗 CAR / 🚌 BUS / 🏍 BIKE).
  - A date stamp that thumps on: green VALID TO year, or red EXPIRED year.
  - A DRIVER picture beside the photo, so kids compare the two faces.
  - The vehicle class, and what is in the boot (rubber ducks, watermelons, a hidden cat, all just for fun).
- **Verdicts:** four big buttons, each with its rule underneath.
  - WAVE ON: all good.
  - TICKET: red date.
  - TAKE LICENCE: wrong class.
  - PULL OVER: not the same face.
- **Judging:** the server makes every case (at most one thing wrong) and keeps the answer.
  - A right verdict pays +5 coins and counts toward the shift of 8 cars. A wrong one shows "It was ...", and nothing is taken.
  - A finished shift pays +40. Every 2 shifts the officer goes up a rank: CADET, OFFICER, SERGEANT, INSPECTOR, CAPTAIN, CHIEF (data: shifts, rank).
  - Half of the pulled-over cars try to sneak off: they lurch, spin round, knock a cone over, then park at the kerb ("A RUNNER! ...bonk. Pulled over!").
- Admin buttons in this mode: FINISH SHIFT, RANK UP.
- Place saved as **version 146** (Mode cleared). Hashes: CheckpointService 13,160 / 217654995, CheckpointController 9,821 / 1822119034.

### Tested (Studio Play, real clicks)
- The card showed with the right data (pictures `checkpoint_card_2026-11-13.jpg` and the earlier right-side version).
- PULL OVER on a different face: RIGHT! +5, SHIFT 1 / 8. TICKET on EXPIRED 2023: RIGHT! +5.
- WAVE ON on a BUS licence in a car: "It was TAKE LICENCE".
- FINISH SHIFT then a right WAVE ON: "SHIFT DONE! +40", shifts done 1 (picture `checkpoint_shift_done_2026-11-13.jpg`).
- The card first sat on the right, under the SETTINGS and ADMIN buttons, so it was moved to the left and checked again.

### Not tested / grey box
- The runner was not seen (it is a 50% chance).
- A rank-up message was not seen.
- Two players at once: each gets their own car, but at the same stop line.
- ~~Licence faces differ only by colour; no officer uniform~~ done, see section 9b. No sounds of its own beyond the kit's.

## 6. Racing (grey box)
- Workspace Mode "Racing". `RaceService` + `RaceController`, plus the new `UIKit.holdButton` (big round pedal buttons). Sea Road Dash still has its own copy of that button.
- **Circuit on the slice:**
  - East up the city side, a U-turn through a gap opened in the median at piece 42, then west down the sea side and a U-turn at piece 3.
  - In this mode only, the median Collider, Median and Kerb parts there are hidden with no collision, and a flat patch of road is laid in.
  - 7 yellow arches in order: GATE 1, GATE 2, TURN, GATE 4, GATE 5, TURN, START / FINISH. The next one glows green on the player's own screen.
- **8 supercars, look only:** the same Supercar model and speed, with the Paint part tinted SUNSET RED, OCEAN BLUE, LIME, GOLD, PEARL, MIDNIGHT, ORANGE or PINK.
- **Running a race:** the car is held still for a 3-2-1 countdown, then GO. The lap clock starts at the start line, and the server checks each gate in order. Laps roll on; QUIT goes back to the card.
- **Rewards:** +10 coins a lap and +20 for a new best. Best lap saved as raceBest in seconds (not after an admin press). A lap under 8 s does not count.
- Phone buttons: GAS, BRAKE, DRIFT, TURBO. Admin buttons in this mode: BEST LAP RESET, SKIP TO FINISH.
- **Streaming:** StreamingEnabled is on (radius 1024). Far gates arrive later, so the client repaints each one as it streams in. The client only reads road piece pivots, so Sea Road Dash's tunnel loop is not affected.
- Place saved as **version 148** (Mode cleared). Hashes: RaceService 10,933 / 1629644357, RaceController 7,997 / 758428811, UIKit 8,458 / 1753278563.

### Tested (Studio Play)
- The card with 8 swatches (picture `race_pick_2026-11-13.jpg`). Picking OCEAN BLUE gave a blue car.
- The countdown ran, and START / FINISH glowed green (picture `race_start_2026-11-13.jpg`).
- Driving over the line started the clock and showed GATE 1 / 7.
- The car was moved by script through every gate in order: each gate counted, LAP 0:21.68 +30 coins, and the best lap was saved.
- At the far U-turn the car drove across the median gap from the city side to the sea side (picture `race_turn_2026-11-13.jpg`).

### Not tested / grey box
- A full lap driven by hand.
- The phone buttons.
- The repaint of a gate as it streams in (added after the test, not run).
- Two players racing at once (they share the start spot).
- No opponents (practice only, as the brief says), no ghost car.

## 7. Lobby
- Workspace Mode "Lobby". `LobbyService` + `LobbyController`. Traffic runs in the lobby too.
- **Screen:** SEA ROAD RUSH / ALEXANDRIA over four big cards: FREE ROAM 🚕, SEA ROAD DASH 🏍, CHECKPOINT 👮, RACING 🏁. Each card has one line about the mode, the player's own record there (coins / bike best / rank / best lap) and a PLAY button. The cards pop in one after another.
- **Camera:** it hangs over the sea and drifts slowly along the front by Raml Station square. It must stay on the sea side, because the city side ends in the Backdrop wall and the first try (an orbit) looked straight into it.
- **PLAY:** (superseded: PLAY now uses a reserved server of the one master place, see section 8) asks the server, which teleports with `TeleportService:TeleportAsync` to `PlaceConfig.PLACES[mode]` (3 tries, then "Could not get there. Try again!").
  - In Studio it says "teleports only work in the live game, not in Studio".
  - A mode whose place id is 0 says "coming soon".
  - Coins and records travel along, because every place uses the same data store.
- Players arrive on the Raml square (LobbySpawn).
- Place saved as **version 150** (Mode cleared). Hashes: LobbyService 3,650 / 1310250646, LobbyController 6,331 / 1987651440.

### Tested (Studio Play)
- Cards, records and the camera view (picture `lobby_2026-11-13.jpg`).
- PLAY on SEA ROAD DASH showed the Studio message.
- The cards first sat under SETTINGS and ADMIN, so they were moved left. A comment edit broke one line and the client reported the parse error at once; it was fixed and tested again.

### Not tested
- A real teleport: this needs the published game and the mode places (step 8).

## 8. One place, every mode (travel), and the final checks
- **Owner approved this on 2026-11-13 ("Yes, keep it").** Decision, first made alone during the run: the plan was one copied place per mode. Instead, every mode lives in this ONE place.
  - **Why:** copies would go out of date with every update. New places only take teleports once they are published, which the owner keeps for themself. A reserved server feels the same to a player.
  - **How it works:** a public server of the root place is the **Lobby**. PLAY makes (or reuses) a reserved server of the same place, and sends the mode in the teleport data. `Main.server` reads it before loading any module (`PlaceConfig.pick`), and stores it as the Workspace attribute Mode. The client waits for that attribute.
  - Players leaving one lobby server for the same mode share one reserved server until it is full. The first player is respawned once the mode's spawn exists.
  - Giving a mode its own place later only needs its place id in `PlaceConfig.PLACES`.
- **Studio:** the Mode attribute set in Edit is used for tests. Without one, it is Free Roam. The saved place has **no Mode attribute**, so live public servers are the Lobby.
- `LobbyService` now runs in every mode. SETTINGS has **BACK TO LOBBY** outside the lobby (picture `settings_lobby_button_2026-11-13.jpg`). In Studio both directions say "teleports only work in the live game".
- **TEST HOOK** (Test* seat attributes in VehicleController) now works only inside Studio (`RunService:IsStudio()`). It was checked still working in Studio.
- **Admin ids:** <owner user id> (this PC's account) and <second account id> (the account that owns the place).
- **Load check:** every mode (Lobby, Free Roam, Sea Road Dash, Checkpoint, Racing) was started in Studio Play. Each had no script error or warning on the server or client, and the right screens appeared.
- **Script count (corrected 2026-11-13):** the vault mirror has **53** `.luau` files under `06 Attachments/scripts/alexandria/` (counted with `find`; the old "49 scripts" did not reconcile). This is a count of mirrored files only. The claim that Studio scripts match the vault copies byte for byte was made at the time; Studio-side scripts were not recounted. Place saved as **version 152**. Not published, audience not touched.

### Game Quality Checklist (`03 Resources/Game Quality Checklist`), honest state
| Item | State |
|---|---|
| 6 year old test, every screen | Yes: one line per card, big buttons, rules written under the verdict buttons |
| Every action has feedback | Yes: sound, pop or motion on every press, pass, crash, lap and verdict; sounds never auditioned by ear |
| Economy simulated | Taxi side yes (Phase 8). Bike, checkpoint and race coin rates are set by hand, not simulated |
| Daily reward, quests, index | Daily reward and quests: **built later** in Phase 11 (superseded this row). Index: **No**, not built |
| Core loop clear within 60 s | Yes in Free Roam (tutorial). Other modes start from one card |
| Fresh-account new player test | Partly: a new Studio profile each Play; no real fresh account on a live server |
| Next goal always visible | Yes: goal bar, gate glow, shift counter, points |
| No dead ends | A lost taxi is now respawned; a lost race car or bike ends the run. Not soak-tested |
| Phone, tablet, PC, console | Scale-based and phone-sized buttons; seen only on the PC in Studio's device view; console not tried |
| No clipped or overlapping UI | Two overlaps found and fixed (checkpoint card, lobby cards); the bike start under the radar is fine |
| Parts anchored, decoration non-collidable | Grey-box parts anchored; gate posts and banners non-collidable; cones collide |
| Lighting | Unchanged (ShadowMap) |
| Server authoritative, remotes validated | Yes: every remote through RemoteGuard; scores, passes, gates and verdicts on the server; bike wheelie seconds come from the client, capped at the run time |
| Data saves and loads | Yes in Studio's memory store; a real DataStore save and rejoin is **not tested** |
| No console errors at spawn | Yes in all five modes (plugin noise from other tools aside) |
| FPS on a mid-range phone | **Not measured** (Sea Road Dash has 33 traffic cars) |
| Icon, thumbnails, description | Made, for the owner to upload: [[Alexandria Store Page]] |
| Monetization | None in the game (coins only, fair) |

## Next (for the owner, then the next AI)
1. **Owner:** play it in Studio by setting the Workspace attribute Mode (Lobby / FreeRoam / Bike / Checkpoint / Racing) before Play, or leave it empty for Free Roam. Then publish when happy. Teleports between modes only work in the published game: test PLAY on every card and BACK TO LOBBY there.
2. After publishing, test with a fresh account and on a phone: saving across modes, FPS in Sea Road Dash, the phone steering stick on the bike.
3. Sea Road Dash: move the start spot so the run does not begin right behind a car; maybe gentle lane-keeping help for small kids.
4. Real art for the Checkpoint booth, the race gates, an officer uniform, and different faces on the licences (grey box now).
5. Daily reward and quests (checklist), store icon and thumbnails, Figma designs for the temporary UI.
6. Known small things: Sea Road Dash keeps its own copy of the hold button (`UIKit.holdButton` is the shared one); the "coming soon" branch in LobbyController is no longer reached.

## 9. Checkpoint and Racing art (owner: "Yes to all", 2026-11-13)
- Built by `06 Attachments/scripts/modeling/alexandria_modes_art.py` in the car look, with the same helpers and QA as the city kit. QA was clean: no overlapping parts, at most 2.1k tris a piece.
  - Batch 1: C01 Booth, C02 Cone, C03 Barrier.
  - Batch 2: R01 Gate, R04 GateWide, R02 Gantry with five start lamps, R03 TyreWall.
  - Review pictures `modes_*_2026-11-13.jpg`.
- Imported with Import 3D: Scale Factor 4, Insert Using Scene Position, Anchored (`modes_art_b1.fbx`, `modes_art_b2.fbx`). Templates are in `ServerStorage.CityKit`.
- `ImportCityKit` now takes C and R ids and the looks coneorange, barred, rubber, policeblue (neon roof lamp) and lampoff. Collision:
  - C01 booth: one box.
  - C02 cone and C03 barrier: boxes on the foot, cone body, post and head; the barrier arm does not collide.
  - Gates and gantry: separate boxes for each pillar and tyre stack, so no box spans the road.
  - R03 tyre wall: one box.
- **CheckpointService:** the booth sits on the pavement with its open front to the road, 14 cones line the lane, and the lift barrier stands just past the stop line. The arm swings up 80 degrees on every verdict and down when the next car comes.
- **RaceService:**
  - Gates 1, 2, 4 and 5 are R01 and the U-turns are R04, with words on both banner faces. Start/finish is R02, turned so its lamps face the grid, with START and FINISH beside the lamps. Two tyre walls sit on the median beside each U-turn gap.
  - **RaceController** lights the five lamps on the racer's own screen during 3-2-1 and puts them out at GO. The glowing next-gate banner goes back to its own colour afterwards (`BaseColor` attribute).
- The grey boxes are still built if a template is missing.
- Place saved as **version 155** (Mode cleared). Hashes:
  - ImportCityKit 12,909 / 1792866774
  - CheckpointService 15,494 / 908798124
  - RaceService 14,276 / 1579233734
  - RaceController 8,773 / 853338341

### Tested (Studio Play)
- Checkpoint: booth, sign, cones and barrier in place (picture `studio_checkpoint_art_2026-11-13.jpg`). A verdict lifted the arm and the car drove through (`studio_checkpoint_arm_up_2026-11-13.jpg`).
- Racing: the gantry stands over the grid, the lamps light during the countdown and go out at GO, and the banner glows green as the next gate (`studio_race_gantry_2026-11-13.jpg`). The TURN arch and tyre walls are at the far U-turn (`studio_race_turn_2026-11-13.jpg`).
- No script errors on the server or client in either mode.

### Not tested
- A full lap past every new arch by hand, and the colliders hit at speed.
- The barrier arm when a runner sneaks off.

## 9b. Checkpoint art in Studio: officer uniform and six driver faces (owner: "I like it, proceed", 2026-11-13)
- Meshes: `06 Attachments/alexandria/checkpoint_art/` (OBJ) and `checkpoint_art/glb/` (the same pieces as GLB). Studio has no tool to import a local OBJ, so each OBJ was turned into a GLB in Blender (forward -Z, up Y) and uploaded with Open Cloud as a Model, then loaded with `InsertService:LoadAsset`. Asset ids (owner's account, approved):
  - D01 123731461087778, D02 96708486186315, D03 92616677667865, D04 95345786926194, D05 93405948003918, D06 70574193193032
  - O01 Cap 122723423466005, O02 Badge 98055376892236, O03 Belt 136892703750661, O04 Vest 139557311074213
- **Scale:** 1 stud to 1 stud with no factor (hair is 1.52 studs across; the R15 head is 1.16 x 1.18 x 1.16). **Front:** a glTF import faces +Z, so each piece is turned 180 degrees about Y (ponytail ended at the back, cap peak at the front).
- **ImportCityKit** takes ids D01-D06 and O01-O04 (origin = (0, 0, 0), turned 180 degrees) and the looks hairbrown, hairblack, hairginger, hairgrey, captan (barred and glasspane were already there). Templates: `ServerStorage.CityKit.D01_Driver1` ... `O04_Vest`. The staged import folder is destroyed by the tool, so re-staging means `LoadAsset` the ids into a folder named by id again.
- **MakeTrafficDrivers** now calls `addArt`: it clones the matching D0i template's parts, welds them to the driver's `Head` (named `Art<Part>`), so the car window and the licence ViewportFrame show them. Run again (done): "6 drivers made". Hair on drivers 1-6 in order.
- **CheckpointService** `dress`: on every character, cap to `Head`, badge to `RightUpperArm`, belt to `LowerTorso`, vest to `UpperTorso` (parts named `Uniform<Part>`, welded, massless, no collision). No offsets needed nudging.
- Place saved as **version 168** (Mode cleared). Script sizes (characters): ImportCityKit 14,021, MakeTrafficDrivers 6,875, CheckpointService 16,601.

### Tested (Studio Play, Mode = Checkpoint)
- Officer shows a navy cap with a yellow band and peak, yellow vest with white stripes, black belt, and the badge on the right shoulder (`studio_checkpoint_officer_2026-11-13.jpg`).
- A driver in a car (Driver3: black afro, square glasses, facing forward) (`studio_checkpoint_driver_car_2026-11-13.jpg`).
- Two licence cards with different photo and DRIVER faces: grey tufts and moustache (`studio_checkpoint_card_driver4_2026-11-13.jpg`), brown hair and round glasses (`studio_checkpoint_card_faces_2026-11-13.jpg`).
- WAVE ON click worked and the next car came. The Output showed no errors from the game's scripts (only unrelated plugin errors: SmoothCam, _Char, and an untrusted asset warning).

### Not tested
- Drivers 2, 5 and 6 by eye (only 1, 3 and 4 were seen); the bow, ponytail and tan cap in the car window.
- Other avatars' scale (a tall or wide avatar) and layered clothing under the vest; the officer's own accessories (a test avatar's hat) sit on top of the cap.
- Phone render cost of 14 extra parts on the officer; two players at once.
- Bike and racing modes were not touched.

## 10. Getting in and out of the taxi (owner: "it doesn't work", 2026-11-13)
- **Bug 1, getting in:** the taxi's DriveSeat is a small invisible pad inside the Hull, the car's one solid box. A walking player can never touch it, so walking up to the taxi never seated anyone. Every earlier test seated the player by script (`seat:Sit`), so this was missed until now.
  - **Fix:** a **GET IN** ProximityPrompt on the seat (ShopService, `spawnTaxi`): a big button on a phone, E on a keyboard, X on a gamepad, within 16 studs, no hold.
  - The server only seats the taxi's owner, and the prompt hides while someone is in the seat.
  - TaxiController hides other players' taxi prompts on each screen.
  - The tutorial's first step now says "Walk to your yellow taxi and press GET IN!".
- **Bug 2, getting out:** F set `Humanoid.Jump`, but Roblox's control script rewrites Jump every frame, so F never worked (seen in the test: F reached the game and was handled, yet the rider stayed seated).
  - **Fix:** `VehicleController.getOut` sets `Sit = false` and switches the humanoid to Jumping. F uses it.
  - The phone HUD has a new **OUT** button (above HORN) that does the same through `DriveInput.getOut`.
  - This also fixes F in Sea Road Dash and Racing.
- Place saved as **version 157**. Hashes: ShopService 8,181 / 1701633305, TaxiController 20,769 / 1875130803, TutorialController 5,879 / 1064936016, VehicleController 10,904 / 2021718772, DriveInput 868 / 1431440380.

### Tested (Studio Play, real key presses)
- Standing 5 studs from the driver's door: E seated the player, and the prompt hid.
- F got them out: Running state, prompt back.
- E again seated them again.
- No client errors.

### Not tested
- The OUT button on a phone layout (same function as F).
- A second player trying another player's taxi.
