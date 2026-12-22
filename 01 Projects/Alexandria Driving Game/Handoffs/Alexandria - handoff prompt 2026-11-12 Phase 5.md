---
type: note
tags: [handoff, alexandria, prompt]
status: active
---

# Alexandria driving game: handoff prompt, after Phase 5 (2026-11-12)

Paste everything below into a new AI session that has the Roblox Dev Vault open and Roblox Studio connected (Blender too if possible; Figma is not needed yet). It replaces [[Alexandria - handoff prompt 2026-11-12]].

---

## Your job

Continue building a Roblox game for me. Several AI sessions have worked on it before you; you pick up where the last one stopped. Do these in order before you change anything:

1. **Connect to the game's GitHub repo and get the newest files** (steps below). Other sessions, on my Mac and on this PC, push to it too.
2. Read this whole prompt, then the files it names.
3. Check that Roblox Studio matches what is written here.
4. Ask me all your questions together, before you build.

## Step 1: link to the repo (do this first, every session)

The game's files live in the GitHub repo **https://github.com/HydraStomper/roblox-dev-vault** (branch `main`). It is shared between my PC, my Mac and a friend.

- **On the Windows PC** the vault folder `C:\Users\PC\Documents\Roblox Dev Vault` is already a clone of it (its own `.git` folder, remote `origin`). Do NOT use the older repo whose root is `C:\Users\PC` (my home folder): it tracks the files at the wrong path and shows about 2,000 of them as deleted. Leave it alone.
- **On another machine:** clone the repo, or if a vault folder already exists, run `git init`, `git remote add origin https://github.com/HydraStomper/roblox-dev-vault.git`, `git fetch origin`, `git reset --mixed origin/main`. That last step only moves git's pointer and never touches the files.
- At the start of every session run, in the vault folder: `git fetch origin`, then `git log HEAD..origin/main --oneline` (new work from others), then `git status --short`. Bring in new commits with `git pull` when the working tree allows it; if the same note changed on both sides, compare them and keep everything from both rather than picking one.
- The vault holds many files the repo does not (other games, most Area notes). That is expected: commit **only the Alexandria files** you touched or made, by explicit path. Never `git add -A` or `git add .`, and never commit a deletion of a file you did not mean to delete.
- `.gitignore` drops `*.png`, `*.obj`, `*.blend` and `*.fbx` except `06 Attachments/alexandria/*.blend` and `*.fbx`. Keep pictures as `.jpg`.
- Commit and push at the end of each step I approve, so my other machines can continue. Push only after I've said yes to the work.
- The git identity is already set on this PC. `gh` is not logged in; plain `git push` worked on 2026-11-12.

## The game in one minute

- **What:** an open-city driving game set in Alexandria, Egypt. Placeholder name: **Sea Road Rush**.
- **Core loop:** drive a yellow taxi along the sea-front road, pick up passengers (dots on a minimap), drop them at a marked place, earn coins, buy better cars.
- **Four modes:** Free Roam (taxi job, the main mode); bike mode (endless traffic run, needs its own English name); Checkpoint (officer on foot checks licences); Racing (street circuits, 8 look-only supercars with the same speed).
- **Design source:** the browser game at https://alextaxigame.com/ (design only: take no content, names, models or text from it).
- **Look source:** the Roblox game Bike Universe: smooth, semi-realistic vehicles ridden by normal Roblox avatars.
- **Audience:** kids of all ages. A 6 year old must understand every screen without help.
- **Everything is in English.** No Arabic anywhere. No real brands, no real people. Real Alexandria landmarks are fine (Corniche, Citadel of Qaitbay, Stanley Bridge, Montaza, Raml Station, Sidi Gaber, Smouha); shops and billboards get invented English names.

The full brief is `06 Attachments/Alexandria Driving Game Build Prompt.pdf` (8 pages; a text copy is `01 Projects/Alexandria Driving Game/Design/Alexandria Driving Game Build Prompt.md`). It is my word and wins over the vault, except for the newer decisions below.

## Read these, in this order

1. `CLAUDE.md` and `00 Home.md` (the vault's rules overrule your habits).
2. The brief (above).
3. `01 Projects/Alexandria Driving Game/Alexandria Driving Game.md` (design document, decisions, log).
4. `01 Projects/Alexandria Driving Game/Handoffs/Alexandria Handoff Phase 5.md` (newest state), then Phase 4 and Phase 3 for how the city kit, breakables and vehicles work. Phases 0 to 2 are history.
5. The vault Area notes for what you are about to build (Models and Building: Model QA Checklist, Blender to Roblox Export, Category Recipes; plus Game Feel, UI, Scripting, Performance as needed).

## Rules that apply to everything

- **Models are the quality bar.** Right proportions, no gaps, no floating or overlapping parts, wheels on the ground. Fewer perfect models beat many rough ones.
- **Confirm new visuals first.** Show me pictures and get a yes before adding any new visible thing to the world or the screen. I remove things I did not confirm.
- **Map edge:** players never see past the edge. Buildings shoulder to shoulder with a backdrop wall behind; roads leave through dark tunnels; the sea side is open water to the horizon.
- **Code:** plain ModuleScripts, strict typed Luau, no frameworks, server-authoritative (the client predicts for feel, the server confirms). Reuse the vault library in `06 Attachments/scripts/scripting/`.
- **Defaults:** ShadowMap lighting, a low-end phone at 30 FPS or better, phone first.
- **Game feel:** every action gets a visual, a sound and a motion in the same pass as the feature. A settings toggle for screen shake and camera effects is still to be built.
- **Monetization:** fair, never pay-to-win, no paid random items, no purchase prompt unless the player tapped a shop button. No rewards for following social accounts, no adverts.
- **Kid-safe:** no smoking, nobody is ever hurt, pedestrians always jump clear, fines are small and never below zero, running out of fuel is a short free tow.
- **Honesty:** test what you build and tell me what was tested, on which device, and what was not. Never claim an untested result.
- **I review on my phone,** often away from the PC: send small JPEGs and short numbered questions without being asked.
- **Leave alone:** my game "Loot The Luggage". Do not reuse art from my other games (Make a Burger, Shear the Sheep, Fire Game), even as a stand-in.
- **UI:** designed in Figma first (1920x1080, round shapes), every frame approved before anything goes into Studio. Menu look: dark navy panels, yellow outline and headings, chunky white capitals, taxi-check stripes.

## Owner decisions already made (do not ask again)

1. "Sea Road Rush" is a placeholder name.
2. A lobby place plus one place per mode, teleporting between them.
3. Version 1: lobby, Free Roam taxi loop polished, bike mode polished, Checkpoint and Racing as grey-box versions.
4. All vehicles and city models use the approved smooth "car look" (yellow taxi, black roof and arch flares, check band with a teal sea stripe, teal roof sign). No all-styles Style Selection Round for this game; each new model is shown to me for a yes or no.
5. Scale: 4.0 studs per metre. Speeds are in studs per second.
6. All kid-safe changes in the brief stay. The second bike-mode road is Stanley Bridge (a later update).
7. Map plan draft 1 (`06 Attachments/alexandria/map_plan_v1_2026-11-12.jpg`) is approved.
8. Cars and bikes in Studio are approved; rider reach on bikes and the low Sport Coupe seat get fixed with bike mode.
9. City kit approved (yes to all): road piece, promenade with sea wall, apartment block, twin-headed lamp, palm, bench, plus the sidewalk piece.
10. Street furniture breaks "as the brief describes": lamp posts and benches tip over in a puff of dust and come back later (built and tested). Palms stay solid.
11. Save the Studio place after each tested step, and keep a copy of every script in the vault.
12. **"Yes, make landmarks"**: the next step is the slice's landmark models (below).

## Where things are

**Roblox Studio place:** "Untitled Experience", placeId <place id>, universe <universe id>. Owned by user <second account id>; the PC's Studio account (<owner user id>) is a collaborator. Last saved as version 118. This is the test place, not yet the Free Roam place.

**In the place:**
- `Workspace`: `Taxi_ClassicSaloon`, 10 cars (row at z = -40) and 10 bikes (row at z = 10), `TestTrack`, `CityKitPreview` (Phase 4 test street at x = -400, safe to delete once I'm happy with the slice), and **`SeaFrontSlice`**, the grey-box of the fort-to-showroom stretch at z = -2000, x = -1450 to 1370 (tunnels just beyond each end).
- `ServerStorage.CityKit`: the 7 approved pieces as templates (`K01_RoadPiece` ... `K07_Sidewalk`), each with an invisible `Root` at its origin, so `PivotTo(cf)` places it.
- `ServerStorage.Tools`: `VehicleRigger`, `ImportCars`, `PosePoints`, `ImportCityKit`, `BuildSeaFront` (rebuilds the slice: `require(game.ServerStorage.Tools.BuildSeaFront:Clone())(Vector3.new(-1450, 0, -2000))`).
- Code: `ReplicatedStorage.Shared` (`VehicleConfig`, `VehicleSim`, `Remotes`, `SoundKit`, `SoundIds`, `VFXKit`), `ServerScriptService` (`Main`, `Services.VehicleService`, `Services.BreakableService`, `Lib.RemoteGuard`), `StarterPlayerScripts` (`Main`, `Controllers.VehicleController`, `Controllers.BreakableController`).
- `ServerStorage.Loaded`: 22 decals from another game's menu, not ours. Left alone; ask me.

**In the vault (and the repo):**
- Notes: `01 Projects/Alexandria Driving Game/Alexandria Driving Game.md`, `Alexandria Handoff Phase 0` to `Phase 5`, `Alexandria City Kit Export.md` (the Mac's OBJ export).
- Code copy: `06 Attachments/scripts/alexandria/` mirrors every script in the place. Copy again after every code change.
- Blender builders: `06 Attachments/scripts/modeling/alexandria_taxi_v2.py`, `alexandria_cars.py`, `alexandria_bikes.py`, `alexandria_city_kit.py` (shared helpers, colours, QA check, review renders).
- Models: `06 Attachments/alexandria/` (`taxi_v2`, `cars_batch1`, `bikes_batch1`, `city_kit_v1` as `.blend` and `.fbx`; `city_kit/` holds the Mac's OBJ material files).
- Pictures: `06 Attachments/alexandria/*.jpg` (map plan, vehicles in Studio, city kit, `slice_greybox_*`).
- Reference study (my private page): https://claude.ai/artifact/AwjHTv1Ad7MENFmhRLYJc8

## Routes that work (lessons already paid for)

- **Blender to Studio:** export FBX from Blender 5.1 with default settings, import with Studio's Import 3D (driven by computer use: Home > Import, type the path, Enter). **Set Scale Factor to 0.01** (the file reads as centimetres), turn on Insert Using Scene Position and Anchored. Blender (x, y, z) arrives as Roblox (-x, z, y). Put a small marker cube named `<ID>_Origin__ref` at each piece's origin before export; `ImportCityKit` turns markers into pivots.
- Colours: Blender linear colour to Studio is `c^(1/1.6)`; big flat surfaces need hand-picked calmer colours.
- `CollisionFidelity` cannot be set from a script; add invisible box colliders instead.
- Collision groups `Vehicle` and `Breakable` don't collide; wheel rays use the `Vehicle` group.
- Never step `VehicleSim` on an anchored hull (endless mass makes NaN). A model rigged by hand must face -Z first.
- Studio's assistant cannot reach localhost; put code in by setting `Source` directly. Studio's tool link sometimes times out for a minute; wait and retry.
- `open_application "Roblox Studio"` opens a second empty Studio: close it.
- The in-app browser only runs 3D pages while its pane is on screen; when I'm on my phone it is hidden. Claude in Chrome was not connected.
- The `TestThrottle`/`TestSteer`/`TestHandbrake`/`TestWheelie` seat attributes drive cars in tests (TEST HOOK in `VehicleController`; remove before launch). They cannot follow a curve.

## What was tested, and what was not

**Tested** (Studio Play on the Windows PC, driver seated by script):
- All 21 vehicles drive, brake, drift or wheelie; server parking works.
- City kit sizes, colours and collision; the taxi drives on kit roads with no bump at joins.
- Lamp posts and benches knock over at speed, the taxi drives through, they come back after 25 s; the client repairs a piece left hidden.
- The slice: no holes in any lane, the promenade or the sidewalk (rays every 4 studs, steps under 0.05 studs); the taxi stops at the west tunnel's end wall at 90 studs/s.

**Not tested:** a phone, frame rate, real keyboard, touch or gamepad input, two players, what other players see of wheels and bike lean, driving round the slice's bends, the east tunnel's end wall, sounds (nobody has listened to them), whether meshes load for other accounts, night lighting.

## Known problems to fix

1. TEST HOOK attributes in `VehicleController`: remove before launch.
2. Wheel spin and bike lean show only on the driver's screen.
3. NPC traffic needs its own simple mover (the player sim gives an NPC car no physics).
4. Small avatars' hands and feet fall short on bikes; the Sport Coupe driver sits low.
5. No sound on vehicles, no fuel, turbo, camera work or phone buttons yet.
6. The Raml Station square in the slice shows bare backdrop wall until its models exist; buildings on the bends meet at a slight angle.
7. The vault has no avatar specification note yet (the brief asks for one before people are modelled).
8. The reference taxi game's driving was never played (browser hidden). Ask me whether to do it.

## Where the last session stopped

- **Phase 5 done:** reference study page sent; grey-box of the fort-to-showroom slice built, tested and saved; all Alexandria work committed and pushed to the repo.
- **Waiting on me:** answers to the three questions on the reference study page, and whether the slice layout looks right (I said "Yes, make landmarks", so the layout is accepted).
- **Next, in order:**
  1. **Landmark models for the slice**, in the car look, built in Blender with a builder script like `alexandria_city_kit.py`, QA-checked, shown to me as phone pictures next to a Roblox figure, one at a time, for a yes or no: the fort (Citadel of Qaitbay) on its causeway; the Raml Station square (station front, clock tower, tram stop); the showroom; the fuel station; the tunnel mouth; a bus stop; billboards with invented English names. After each yes, import (FBX, scale 0.01) and replace its `Placeholder_*` block in `SeaFrontSlice` (extend `BuildSeaFront`).
  2. The taxi loop on the slice: passengers as minimap dots, pick up and drop off, fare and payout, fuel and the free tow, turbo, chase and driver's-eye cameras, big phone buttons, sounds, drift and close-pass combo.
  3. Economy re-run with real fare numbers (first purchase in 10 to 30 seconds), then the showroom with stat bars and three taxis.
  4. Saving, tutorial, HUD and menus (Figma first), the owner-only admin panel, bike mode, the lobby, Checkpoint and Racing grey boxes, then the vertical slice review with me.

Ask me to confirm before building past the vertical slice.

## What I want back at each step

- Small JPEGs on my phone and short numbered questions.
- What was tested, on which device, and what was not.
- A new handoff note in `01 Projects` (Phase 6, ...) and the project note's log kept up to date.
- Your work committed and pushed to the repo, Alexandria files only.
