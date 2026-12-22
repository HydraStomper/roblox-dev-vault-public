---
type: note
tags: [handoff, alexandria, prompt]
status: active
---

# Alexandria driving game: handoff prompt, after Phase 8 (2026-11-13)

Paste everything below into a new AI session that has the Roblox Dev Vault open and Roblox Studio connected (Blender if possible; Figma is needed for the HUD and showroom designs). It replaces [[Alexandria - handoff prompt 2026-11-12 Phase 6]].

---

## Your job

Continue building a Roblox game for me. Several AI sessions have worked on it; you pick up where the last one stopped (it was in the middle of the showroom). Do these in order before you change anything:

1. **Connect to the game's GitHub repo and get the newest files** (below).
2. Read this whole prompt, then the files it names.
3. Check that Roblox Studio matches what is written here (and check the two script copies flagged under "Where the last session stopped").
4. Ask me only the questions that change what you build, all together, then carry on.

## Step 1: the repo (do this first, every session)

The game's files live in **https://github.com/HydraStomper/roblox-dev-vault** (branch `main`), shared between my PC, my Mac and a friend.

- **On the Windows PC** the vault folder `C:\Users\PC\Documents\Roblox Dev Vault` is already a clone (its own `.git`, remote `origin`). Do NOT use the older repo rooted at `C:\Users\PC` (my home folder); leave it alone.
- **On another machine:** clone the repo, or in an existing vault folder run `git init`, `git remote add origin https://github.com/HydraStomper/roblox-dev-vault.git`, `git fetch origin`, `git reset --mixed origin/main` (moves git's pointer only, never touches files).
- Every session start, in the vault folder: `git fetch origin`, `git log HEAD..origin/main --oneline`, `git status --short`. Pull new commits; if a note changed on both sides, keep everything from both.
- The vault has many files the repo does not track (other games, most Area notes). **Commit only the Alexandria files you touched, by explicit path.** Never `git add -A` / `git add .`; never commit a deletion you did not mean. My unsaved Shear the Sheep and Game Design changes sit in the working tree: leave them out.
- `.gitignore` drops `*.png`, `*.obj`, `*.blend`, `*.fbx` except `06 Attachments/alexandria/*.blend` and `*.fbx`. Keep pictures as `.jpg`.
- Commit and push after each step I approve. The git identity is set on the PC; plain `git push` works.

## The game in one minute

- **What:** an open-city driving game in Alexandria, Egypt. Placeholder name **Sea Road Rush**.
- **Core loop:** drive a yellow taxi along the sea front, pick up passengers, drop them at landmarks, earn coins, buy better taxis.
- **Four modes:** Free Roam (taxi job, the main one), bike mode (endless traffic run, needs its own English name), Checkpoint (officer checks licences), Racing (8 look-only supercars, same speed).
- **Design source:** https://alextaxigame.com/ (design only, no content). **Look source:** the Roblox game Bike Universe.
- **Audience:** kids of all ages; a 6 year old must understand every screen.
- **English only, no real brands or people.** Real Alexandria landmarks are fine; shops and ads have invented English names.

The brief: `06 Attachments/Alexandria Driving Game Build Prompt.pdf` (text copy `01 Projects/Alexandria Driving Game/Design/Alexandria Driving Game Build Prompt.md`). It is my word and wins over the vault, except for the newer decisions below.

## Read these, in this order

1. `CLAUDE.md` and `00 Home.md`.
2. The brief.
3. `01 Projects/Alexandria Driving Game/Alexandria Driving Game.md` (design document, decisions, log).
4. `01 Projects/Alexandria Driving Game/Handoffs/Alexandria Handoff Phase 8.md` (newest), then Phase 7 (taxi loop), Phase 6 (landmarks), Phase 5 (slice), Phase 4 (city kit, breakables), Phase 3 (vehicles).
5. Area notes for what you build next: Game Feel, Kids Audience Rules, Economy and Balancing, UI notes (UI Creation Workflow, Layout, Scaling and Anchor rules, Animation Standards), Data and Saving, Networking and Security.

## Rules that apply to everything

- **Models are the quality bar.** Right proportions, no gaps or overlaps, wheels on the ground.
- **Confirm new visuals first.** Show me pictures and get a yes before adding anything new to the world or the screen.
- **Map edge:** never see past it (buildings, backdrop wall, dark tunnels, open sea).
- **Code:** plain ModuleScripts, strict typed Luau, no frameworks, server-authoritative. Reuse the vault library (`06 Attachments/scripts/scripting/`). Luau gotchas met here: a line starting with `(` needs a `;` on the line before; an `if` expression has no `end`; in `execute_luau` a `"\n"` inside a JSON string becomes a real newline and breaks the Lua string.
- **Defaults:** ShadowMap lighting, low-end phone at 30 FPS or better, phone first.
- **Game feel:** every action gets a visual, a sound and a motion, in the same pass. A settings toggle for shake and camera effects is still to be built (player attribute `CamFX` = false already turns the camera kicks off).
- **Monetization:** fair, never pay-to-win, no paid random items, no purchase prompt unless a shop button was tapped, no rewards for following social accounts, no adverts.
- **Kid-safe:** no smoking, nobody is hurt, pedestrians jump clear, small fines never below zero, a free short tow when out of fuel.
- **Honesty:** test what you build; say what was tested, on which device, and what was not.
- **I review on my phone:** send small JPEGs and short numbered questions without being asked.
- **Leave alone:** "Loot The Luggage"; no art from Make a Burger, Shear the Sheep or Fire Game.
- **UI:** final UI is designed in Figma (1920x1080, round shapes) and approved before import. Menu look: dark navy panels, yellow outline and headings, chunky white capitals, taxi-check stripes.
- **I may be using the PC:** if another app keeps coming to the front, ask before taking the screen (Studio's Import 3D needs about a minute of mouse and keyboard).

## Owner decisions already made (do not ask again)

1. "Sea Road Rush" is a placeholder. Lobby place plus one place per mode.
2. Version 1: lobby, Free Roam taxi loop polished, bike mode polished, Checkpoint and Racing as grey boxes.
3. All models use the approved smooth "car look"; each new model is shown to me as pictures (batches of 2 or 3) for a yes or no. No all-styles style round for this game.
4. Scale 4.0 studs per metre; speeds in studs per second (HUD shows km/h = studs/s x 0.9).
5. All kid-safe changes in the brief stay. Second bike road: Stanley Bridge (later).
6. Map plan draft 1, all vehicles, the city kit and all ten slice landmarks are approved and built. Breakables (lamps, benches) as built.
7. Reference study matches my view; our city may be more detailed than Bike Universe. Do not play the reference game.
8. Passengers are normal Roblox avatars (varied clothes). **Pick-up marker A** (yellow ring + bouncing down arrow) and drop-off ring D are final.
9. Fuel: drive over the kerb onto the forecourt (decided by playtest; no driveway model).
10. A plain **temporary HUD and temporary showroom UI** are OK until their Figma designs are approved.
11. Economy: **each taxi has a visible fare bonus**; **short first ride (fixed 60) + 5 Turbo upgrade levels** (50, 90, 150, 250, 400) for quick first buys; **taxis Classic Saloon (free, x1) -> Modern Saloon (450, x1.5) -> Sport Coupe (1,200, x2.2)**, all in yellow body / black roof taxi paint.
12. Save the Studio place after each tested step and keep a copy of every script in the vault.

## Where things are

**Studio place:** "Untitled Experience", placeId <place id>, universe <universe id> (owner user <second account id>; the PC's Studio account <owner user id> is a collaborator). **Last saved as version 130.** Other Studio windows may be open (Shear the Sheep, In Game): pick this one by name with `list_roblox_studios`. Studio's tool link sometimes drops for a minute: wait and call `list_roblox_studios` again.

**In the place:**
- `Workspace.SeaFrontSlice`: the fort-to-showroom stretch (z = -2000, x = -1450 to 1370), 45 road pieces each tagged with attribute `Index`, every landmark in place. Rebuild: `require(game.ServerStorage.Tools.BuildSeaFront:Clone())(Vector3.new(-1450, 0, -2000))`.
- `Workspace`: test vehicles (Taxi_ClassicSaloon, 10 cars, 10 bikes), `TestTrack`, `CityKitPreview` (deletable), the disabled old `SpawnLocation`. At run time: `TaxiPeople`, `TaxiMarkers` (client), `PlayerTaxis`, `SquareSpawn`.
- `ServerStorage.CityKit` (K01..K07 kit, L01..L10 landmarks), `ServerStorage.Taxis` (taxi templates), `ServerStorage.Tools` (VehicleRigger, ImportCars, PosePoints, ImportCityKit, BuildSeaFront).
- `ReplicatedStorage.Shared`: VehicleConfig, VehicleSim, Remotes, SoundKit, SoundIds, VFXKit, **TaxiConfig**. `ReplicatedStorage.TaxiModels` (showroom display copies).
- `ServerScriptService`: `Main`, `Lib` (RemoteGuard, **DataService**), `Services` (VehicleService, BreakableService, **TaxiService**, **PlayerData**, **ShopService**).
- `StarterPlayerScripts`: `Main`, `Controllers` (VehicleController, BreakableController, **DriveInput**, **DriveCamera**, **TaxiController**).

**In the vault (and the repo):**
- Notes: `01 Projects/Alexandria Driving Game/Alexandria Driving Game.md`, `Alexandria Handoff Phase 0` to `Phase 8`, `Alexandria City Kit Export.md`.
- Code copy: `06 Attachments/scripts/alexandria/` mirrors every script. Copy again after every change and compare a hash (`(h*31 + byte) % 2147483647` over the source; Studio side by `execute_luau`).
- Blender builders: `06 Attachments/scripts/modeling/alexandria_*.py` (`alexandria_landmarks.py` holds L01..L10; run headless: `blender -b --factory-startup --python alexandria_landmarks.py -- batch2 export render`).
- Economy: `06 Attachments/scripts/design/alexandria_taxi_sim.py`.
- Models and pictures: `06 Attachments/alexandria/`.

## How the game works now (Phases 7 and 8)

- **Join:** data loads (PlayerData), you spawn on the Raml Station square, your own taxi is parked on the road beside you. Only you can drive it.
- **Taxi job (TaxiService):** the first job is a short ride paying 60 (enough for Turbo 1). After that a passenger waits 250 to 1,100 studs away; stop within 30 studs below 14 studs/s; they walk over and sit in the front passenger seat; drive to one of 8 named places at least 600 studs away; stop in the ring; fare = (20 + 0.06 x straight distance) x the taxi's fare bonus. Waiting passengers hop aside from fast cars; cars pass through people.
- **Fuel:** drains with distance (9,000 studs a tank); an empty tank cuts power and, once stopped, a free tow puts you on the fuel forecourt with 30 %; stand still there to fill (20 coins a full tank, never below 0).
- **Turbo:** Shift / R1 / TURBO button, a meter that drains and refills (faster while drifting, more with turbo levels), x1.8 force and x1.3 top speed, flames, swoosh, view kick.
- **Camera:** close chase camera; V / CAM button for the driver's eyes.
- **Temporary HUD (TaxiController):** goal line with arrow and metres, radar, coins with count-up, fare tag, km/h, fuel and turbo bars, big buttons on touch screens, key hints on keyboards, payout pop and confetti, tow curtain.
- **Shop server (ShopService):** remote `Shop`: buy a taxi, drive an owned taxi (respawns it beside you and seats you), buy the next turbo level.
- **Saving (PlayerData):** coins, owned taxis, chosen taxi, turbo level, first-ride flag; Studio uses memory (resets each Play).
- **Sounds** (all load; **nobody has listened**): engine 116815666457202, skid 112851268328371, horn 9114402335, door 121381393291287, turbo 133820081532712.

## Lessons already paid for

- Blender to Studio: Import 3D with Insert Using Scene Position and Anchored; read File Dimensions; the city kit file needs Scale Factor 0.01, the landmark files 4. Type the factor and press **Enter**, then check File Dimensions changed. `Model:ScaleTo` fixes a wrong import before `ImportCityKit`. Blender (x, y, z) arrives as Roblox (-x, z, y).
- `open_application "Roblox Studio"` opens an extra empty window; bring the right window forward with `SetForegroundWindow` from PowerShell instead.
- One mesh holding two separate pieces gets a joined collision shape: make it decoration and add `COLLIDERS` boxes (`ImportCityKit`).
- Wide things on the outside of a bend open a wedge gap at the joint: add a `filler` in `BuildSeaFront` and check with downward rays every 2 studs.
- `screen_capture` sometimes skips SurfaceGui text: check by script.
- Never step `VehicleSim` on an anchored hull. Roblox's built-in `rbxasset://sounds/swoosh.wav` is refused as "not approved".
- Moving a driven car from the server: set network owner nil, `PivotTo`, zero velocity, then give ownership back.

## Where the last session stopped

- **Phase 8 in progress, I said stop.** Server side of the economy and shop is built and the place is saved (version 130). Play check: no errors, data loads, spawn on the square, own taxi parked, first-ride passenger 174 studs away.
- **Check first:** Studio disconnected right after the save, so the vault copies of `ReplicatedStorage/Shared/TaxiConfig.luau` and `StarterPlayerScripts/Controllers/VehicleController.luau` were not hash-checked against Studio. Compare them; if they differ, copy Studio's source over the vault file.
- **Next, in order:**
  1. **Showroom client UI** (`StarterPlayerScripts.Controllers.ShopController`, temporary look): a TAXIS button on the HUD; a panel with a ViewportFrame showing `ReplicatedStorage.TaxiModels[id]` turning (drag to spin), name, class, "FARES x1.5", six stat bars from `TaxiConfig.TAXIS[i].stats`, price, BUY / DRIVE / "need N more" (grey), arrows to browse the three taxis; a TURBO card (level n/5, next price, UPGRADE). Feedback on every press and purchase (sound, pop, confetti). Read the player attributes `Taxis`, `Taxi`, `TurboLevel` and `leaderstats.Coins`; send `{ action = ... }` on the `Shop` remote; show the `Result` reply. Show me pictures before calling it done.
  2. Test the whole path in Play: first ride to its drop-off, buy Turbo 1, earn and buy the Modern Saloon, DRIVE it (fare bonus x1.5 shows on the next fare), seat lock against another player if possible.
  3. Decide what happens to the workspace test cars (they still give jobs at bonus 1).
  4. Then: drift combo (coins for long drifts), traffic and close-pass combo, Figma designs for HUD and showroom (approved before import), settings toggle (shake and camera effects), tutorial, owner-only admin panel (server checks my user id, phone-sized button, no leaderboard credit), bike mode, lobby, Checkpoint and Racing grey boxes, vertical slice review with me.
  5. Remove the TEST HOOK seat attributes (`TestThrottle`, `TestSteer`, `TestHandbrake`, `TestWheelie`, `TestTurbo` in `VehicleController`) before launch.

Ask me to confirm before building past the vertical slice.

## What I want back at each step

- Small JPEGs on my phone and short numbered questions.
- What was tested, on which device, and what was not.
- A new handoff note in `01 Projects` (Phase 9, ...) and the project note's log kept up to date.
- Your work committed and pushed to the repo, Alexandria files only.
