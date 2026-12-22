---
type: note
tags: [alexandria, handoff]
---

# Alexandria (Sea Road Rush): handoff prompt, 2026-11-13, after the canal road

Paste everything below the line into the next AI session.

---

You are continuing work on **Sea Road Rush**, an Alexandria driving game for kids on Roblox. Pick up exactly where the last session stopped. Read before doing anything:

1. `CLAUDE.md` and `00 Home.md` in the vault (`C:\Users\PC\Documents\Roblox Dev Vault`), plus the Area notes they point to.
2. `01 Projects/Alexandria Driving Game/Handoffs/Alexandria Handoff Phase 11.md`: the full log of this phase. Read it to the end; the last sections are the newest.
3. `01 Projects/Alexandria Driving Game/Alexandria Driving Game.md`: the project page and its dated log.
4. `01 Projects/Alexandria Driving Game/Reviews/Alexandria - reference comparison and plan 2026-11-13.md` and the map plan picture `06 Attachments/alexandria/map_plan_v2_2026-11-13.jpg`.
5. `01 Projects/Alexandria Driving Game/Reviews/Alexandria - playtest gaps 2026-11-13.md`: known gaps still open.

## Where things are
- **Vault:** its own git repo, https://github.com/HydraStomper/roblox-dev-vault, branch `main`. Push after each step.
- **Studio place:** "Untitled Experience", placeId <place id>, universe <universe id>. **Saved version 197.** The Studio id changes after reconnects, so get it with `list_roblox_studios`.
- **One place holds every mode.** The Workspace attribute `Mode` picks it. It is set to **"Racing"** in Edit, put there by someone else in Team Create. If you clear it for a Free Roam test, put "Racing" back before saving.
- **Unpublished.** Never publish or change the audience; the owner said "Leave unpublished".

## Done this session (all saved, committed and pushed)
**Sea road** extended east twice:
- Stanley Bridge and Stanley Cove (pieces 46-65).
- Pieces 66-83 for District E. The east tunnel now ends at x 3802.

**Street kit:** K08 Street2, K09 Cross2, K10 Tee2, K11 SeaTee, K12 Corner2, imported into `ServerStorage.CityKit`. The owner approved it.

**Four districts**, built by `ServerStorage/Tools/BuildDistrict.luau`. Each is one entry in its `DISTRICTS` table, and the sea road piece where you enter is now a K11 SeaTee.

| District | Entered from piece | Grid | Taxi stops | Special building |
|---|---|---|---|---|
| C Shatby | 47 | 3 x 3 | 8 | mosque, church |
| B Downtown / Raml | 4 | 4 x 3 , behind the bay | 10 | church |
| D Sidi Gaber / Smouha | 64 | 4 x 3, behind Stanley Cove | 10 | mosque |
| E San Stefano / Montaza | 74 | 3 x 3 | 8 | church |

- Every district has a ring of traffic round its outer streets.
- Every district has an exit street from its back row to the canal road.

**Canal road**, built by `ServerStorage/Tools/BuildCanalRoad.luau`:
- 1,120 studs inland, 5,260 studs long, a tunnel at each end.
- North side: buildings facing the road. South side: a stone parapet, the canal, a quay walk, buildings facing the canal.
- A T-junction at each district's exit, 4 taxi stops, two traffic lanes.

**Service changes:**
- `TrafficService`: district rings come from each folder's `RingCorners` attribute; canal lanes come from `CanalRoad`'s `WestEnd`/`EastEnd`; no district or canal lanes in Bike mode.
- `TaxiService`: reads the `TaxiStops` in every `District_*` folder and in `CanalRoad`, for 40 stops in all.

**Phone pass:** `OptimizePlace.apply()` was run on everything new. The Workspace is now **23,227 parts** and 12,991 shadow casters.

## Rebuild commands (Studio command bar)
- `require(game.ServerStorage.Tools.BuildDistrict:Clone())("B")`, and the same for "C", "D", "E". Each run rebuilds that district with its fixed seed.
- `require(game.ServerStorage.Tools.BuildCanalRoad:Clone())()`. Run it after the districts, because it reads their `CanalExit` attributes.
- `require(game.ServerStorage.Tools.ExtendSeaFront:Clone())(n)` adds n straight city pieces and moves the east tunnel.
- `require(game.ServerStorage.Tools.OptimizePlace:Clone()).apply(folder)` after any rebuild.

## Next, in the owner's likely order (ask which they want)
1. **Phone speed check.** This is the main risk now: 23k parts, frame rate never measured.
   - Measure with Studio's Device Simulator or `OptimizePlace.measure()`. Ask the owner to try it on a real low-end phone.
   - If it is under 30 FPS, cut first:
     - the canal road's far-bank buildings (about half of its 6,850 parts);
     - then the duplicated building detail (optional parts in `CityPaints.OPTIONAL`);
     - then check streaming (radius 1024).
2. **Tram road** (teal on the map plan): from Raml Square through the city to the east, with tram stops.
3. **Landmarks** in batches of 2 or 3, each shown to the owner first: big square and statue (B), main railway station (B), stadium (C), Sidi Gaber station and flyover (D), mall and sports club (D), tower hotel and palace gardens gate (E), memorial and park.
4. **Full-screen map** with every place name (about 60).
5. **Not yet tested:**
   - a full loop with turns, sea road → district → canal road → next district;
   - taxi rides to stops in B, D, E and on the canal road;
   - a real Sea Road Dash run to the moved east tunnel.
6. **Playtest-gap list:** road edges, bike soft-lock, Racing reset.

## Rules (from the owner; follow them exactly)
**Game rules**
- Kid-safe, English only, no real brands. Shops, hotels and malls get invented English names. Real Alexandria places and districts are fine.
- Plain strict-typed Luau ModuleScripts, server-authoritative, no frameworks.
- Phone first, 30+ FPS on a low-end phone.
- Every action needs a sound, a visual and a motion.

**Working rules**
- **Show new visuals to the owner and get a yes before adding them.** New models go through the vault's style round in Blender, not part-built. Use only approved kits.
- Report honestly what was and was not tested.
- The owner reviews on their phone: send pictures with SendUserFile (status proactive), small JPEGs, short numbered questions.
- Never touch "Loot The Luggage". Never show one game's art for another.

**Git**
- Commit only explicit Alexandria paths. Never `git add -A`; there are unrelated deletions and Shear the Sheep files in the working tree.
- Never use the old repo at `C:\Users\PC`.
- Write the commit message to a new file in the scratchpad each time.
- Push with `GIT_TERMINAL_PROMPT=0 GCM_INTERACTIVE=never git push -q origin main`.
- End messages with the Co-Authored-By trailer.

**Script sync**
- Every Studio script has a copy in `06 Attachments/scripts/alexandria/` (same tree: ServerStorage/Tools, ServerScriptService/Services, ReplicatedStorage/Shared, StarterPlayerScripts/Controllers).
- Edit the vault file, apply the same change to `script.Source` in Studio through `execute_luau`, then hash-check both. Hash: `(h*31 + byte) % 2147483647` over the source with line endings normalised to LF.
- Check Studio's hash before patching. When patching with find-and-replace, assert each old string is found exactly once.
- `execute_luau` cannot reach localhost, so paste source inline.

**Tools**
- Python: `"/c/Program Files/Blender Foundation/Blender 5.1/5.1/python/bin/python.exe" -I`.
- Blender: `"/c/Program Files/Blender Foundation/Blender 5.1/blender.exe" -b --python X -- args`.

## Geometry facts that save time
- All district entry pieces sit at world z -2000, facing +X world. A district frame comes from its entry piece:
  - u = inland = +Z world;
  - v = west = -X world;
  - local -Z is the driving direction, local +X the city side.
- From piece 47's frame: u = z + 2000, v = 1466 - x. The canal road is at u 1120 (world z -880).
- Street kit templates sit 0.2 studs below their pivot, so place them +0.2.
- Road half width is 14, lanes are ±7, pavement back edge is 27.2.
- K12 bends turn on radius 38. Their Asphalt uses box collision, so rays over a bend's inner corner read as road.
- Building fronts go on the pavement's back edge, facing the street. The mosque (93 deep) and church (106 deep) must stand mid-stretch.
- Check overlaps with `GetPartsInPart` over every part of every building, not only parts named "Walls"; the church has none.
- Play tests:
  - Drive with the seat attributes `TestThrottle`, `TestSteer` and `TestHandbrake`. Seat the player's taxi from `workspace.PlayerTaxis` with `seat:Sit(hum)`.
  - Studio MCP drops its connection in long Play sessions, so keep loops short.
  - The "Scaler" plugin pops up in Play; ignore it.
