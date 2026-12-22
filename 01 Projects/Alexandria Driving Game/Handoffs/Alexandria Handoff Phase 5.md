---
type: project
tags: [project, handoff, alexandria]
status: active
---

# Alexandria handoff: Phase 5 reference study and the first sea-front slice (2026-11-12, Windows PC)

Project note: [[Alexandria Driving Game]]. Previous: [[Alexandria Handoff Phase 4]].

## Owner decisions this session
- Breakables "as the brief describes for everything" (lamp posts and benches knock over; done in Phase 4).
- Start Phase 5: reference study first, then the slice.
- "Yes, make landmarks": the slice layout is accepted and the landmark models come next.
- Make a handoff prompt for the next AI that links it to the repo, and update the repo.

## 1. Reference study (done, waiting for the owner's answers)
- Summary page sent to the owner: https://claude.ai/artifact/AwjHTv1Ad7MENFmhRLYJc8 (private Artifact). It holds no reference-game pictures (copyright); only our own Studio picture. Per the vault rule, no reference-game analysis is saved in the vault beyond these lines.
- Reference taxi game, played as a guest in the in-app browser: the menus, setup screen and Garage match the brief, and its update log has nothing new since the brief. Things it has that we leave out: a sign-up box before play, a 5,000 in-game money reward for following its social accounts, real sponsor adverts on a long loading screen, real car brands, a graphics picker.
- **Not played: the driving.** The browser pane was hidden (the session was not open in a window on the PC), so the game's 3D view never finished loading. Claude in Chrome was not connected.
- Bike Universe, from its store page and gameplay video thumbnails (the game itself was not joined): blocky avatars on real-sized, detailed, glossy bikes; a simple world (plain asphalt, white dashes, concrete barriers, flat grass, simple trees); bright sun, soft shadows, light haze.
- Questions to the owner: does the summary match how they see both games; is it OK that our buildings are more detailed than Bike Universe's world; should the driving be played later from the PC.

## 2. Grey-box of the fort-to-showroom slice (done)
- New tool `ServerStorage.Tools.BuildSeaFront` (vault copy in `06 Attachments/scripts/alexandria/ServerStorage/Tools/`) builds `Workspace.SeaFrontSlice` from the approved `CityKit`: run `require(game.ServerStorage.Tools.BuildSeaFront:Clone())(Vector3.new(-1450, 0, -2000))`. It rebuilds from scratch each run.
- Layout (map plan draft 1): road west to east along +X at z = -2000, sea to the north (-Z). 45 road pieces, 2,880 studs: 5 straight (fort), 8 bending inland 3 degrees per piece, 16 bending back, 8 bending out again (the bay; the road dips 211 studs inland), 8 straight (showroom, fuel). Per piece: road, promenade with sea wall, sidewalk, apartment block, backdrop wall (100 tall) behind, a palm; lamps on every other piece, benches on the others.
- Bends: fillers at each joint close the wedge gaps (asphalt, promenade, sea wall, sidewalk, facade); every other piece sits 0.02 studs higher so overlapping flat surfaces never flicker.
- Map edge: apartment blocks and the backdrop wall to the south; a dark tunnel mouth at each end with an invisible stop wall 12 studs inside; sea tiles (2048 studs each) to the horizon.
- Grey placeholders (`Placeholder_*`) wait for approved models: fort and causeway, Raml Station square and clock tower, showroom, fuel station forecourt and canopy, both tunnel mouths.
- The slice sits far from the test track. The baseplate is visible only from the air, never from the street.

### Tested (Studio on the Windows PC)
- Rays down every 4 studs along the whole slice: no holes in the 4 lanes, promenade or sidewalk (748 samples each); the surface never steps more than 0.05 studs at a bend.
- Play: the taxi drove west at full throttle (90 studs/s) into the west tunnel and stopped dead at the stop wall, upright. The street streamed in around the player 2,000 studs from spawn.
- Looked at from the driver's seat (west straight, the bay bend), the promenade, the Raml square and the east tunnel: pictures `slice_greybox_*_2026-11-12.jpg`.

### Not tested
- Driving round the bends (the TEST HOOK cannot steer along a curve), a phone, frame rate with the whole slice loaded, two players.
- The east tunnel's stop wall (built the same way as the west one).

### Known gaps
- The Raml Station square shows the plain backdrop wall behind it until the station building and clock tower models exist.
- Where buildings meet on a bend, their back corners overlap a few studs (hidden behind the backdrop) and their fronts meet at a slight angle.
- The inland road to Smouha from Raml Station (map plan) is not built yet.
- `Workspace.CityKitPreview` (the Phase 4 test street) still exists; delete it when the owner is happy with the slice.

## Repo
- All Alexandria work (notes, code copy, builders, models, pictures, both handoff prompts) committed to https://github.com/HydraStomper/roblox-dev-vault from the vault folder, which is its own clone. The GitHub-only files the Mac had pushed (OBJ material files, `Alexandria City Kit Export.md`, earlier renders) were brought into the vault first, so nothing was deleted.
- The next session's prompt: `01 Projects/Alexandria Driving Game/Handoffs/Alexandria - handoff prompt 2026-11-12 Phase 5.md`.

## Next
1. The owner's answers to the reference study questions, and a yes or no on the slice pictures.
2. New models for the slice, each shown as pictures for a yes or no, in the approved car look: fort (Citadel of Qaitbay) with causeway, Raml Station square (station front, clock tower, tram stop), showroom, fuel station, tunnel mouth, bus stop, billboards with invented English names. Replace each `Placeholder_*` once approved.
3. Then the taxi loop on this slice: passengers as minimap dots, pick up and drop off, fare and payout, fuel and the free tow, turbo, chase and driver's-eye cameras, big phone buttons, sounds.
