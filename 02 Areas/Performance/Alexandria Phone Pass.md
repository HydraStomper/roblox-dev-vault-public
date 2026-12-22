---
type: area
tags: [area, performance, alexandria]
status: active
---

# Alexandria Phone Pass

Part of [[Performance]] (target: low-end phone at 30+ FPS). Project: [[Alexandria Driving Game]], tested in [[Alexandria Handoff Phase 11]]. Rules for models: [[Models and Building]].

**Frame rate on a real phone was NOT measured.** Everything below is part counts and properties read in Studio. Studio has no triangle or draw-call counter the tool could read (`Stats.TriangleCount` is not readable; only instance and primitive counts are).

## The tool
`ServerStorage.Tools.OptimizePlace` (ModuleScript, vault copy `06 Attachments/scripts/alexandria/ServerStorage/Tools/OptimizePlace.luau`).
- `report()` dry run: counts and lists what it would change, grouped by reason, plus unanchored parts and meshes with Default collision.
- `apply()` does it. Idempotent (second run changes 0). Writes the summary to the ServerStorage attribute `OptimizePlaceSummary` (the last run wins, so a second run that changes nothing overwrites it with "parts changed 0").
- `measure()` read-only counts.
- It only sets `CastShadow`, `CanCollide`, `CanQuery`, `CanTouch`. It never deletes, moves, anchors or reparents.

### After a map import
Run in the Studio command bar (Edit mode), then save:
```lua
local OP = require(game.ServerStorage.Tools.OptimizePlace)
print(OP.report())   -- check first
OP.apply()
```
Mark anything that must stay exactly as built with the attribute `Keep` or `NoOptimize` (on the part or any parent model).

## Rules (decor only)
| Rule | Why |
|---|---|
| Never touched: names Collider, Median, Kerb, Asphalt, Sidewalk, Promenade, SeaWall, Sea, Stop, Road, Floor, Slab, Wall(s), Deck, Cap, Railing and the other ground and wall names in `PROTECTED_NAMES` | road surface, kerb, median, ground, sea walls, tunnel stop walls, building walls (names from `BuildSeaFront` and `ImportCityKit`'s SOLID list; `RaceService` toggles Collider/Median/Kerb) |
| Never touched: anything under a model tagged Vehicle or Breakable, a model with a Humanoid, parts with attribute BaseCollide (BreakableService), Keep, NoOptimize, Terrain, spawns, seats | cars, characters, breakables |
| Only Workspace is scanned | templates in ServerStorage and ReplicatedStorage are not touched; clones in Workspace are |
| CastShadow off: invisible parts, largest side under 3 studs, flat non-colliding parts (thinnest side under 0.3 studs: lines, tiles, soil, shutters, panels) | shadows from them cannot be seen |
| CanCollide off only for a mesh fully inside a sibling `Collider` box (0.25 stud slack) | the box keeps the shape. Found 0 such meshes on the current slice. |
| CanQuery and CanTouch off on non-colliding decor | found 0 left to change (ImportCityKit already sets them) |
| Meshes that collide with Default or precise fidelity are only listed | shape may be deliberate (ImportCityKit comment on L05_Walls) |
| Unanchored parts outside vehicles and characters are only listed | the tool never anchors |

Phone lighting: `PhoneLightingController` (client, all modes, in `PlaceConfig.MODULES`). On touch without a keyboard, or graphics quality level 1 to 5, or CAMERA EFFECTS off in settings: DepthOfField and SunRays off, Bloom at 60% of its Studio value. Otherwise restored. Event driven, no per-frame work.

## Measured, Studio Edit, Workspace (2026-11-13)
| | Before | After |
|---|---|---|
| Parts | 2,951 | 2,951 |
| MeshParts | 1,785 | 1,785 |
| Anchored | 2,919 | 2,919 |
| CanCollide | 1,264 | 1,264 |
| CanQuery | 1,289 | 1,289 |
| CanTouch | 37 | 37 |
| CastShadow | 2,024 | 1,474 (visible ones 2,019 to 1,471) |
| Distinct MeshIds | 177 | 177 |
| Materials / textures | 8 / 1 | 8 / 1 |
| ParticleEmitters / lights | 2 / 0 | 2 / 0 |

Changes: 550 parts, all CastShadow off (531 flat, 17 small, 2 invisible Stop walls). Collision did not change on purpose: the city kit already gave decor no collision and Box fidelity, so there was little to win there. Studio instance count 11,517 and primitives 4,802 (edit mode, unchanged).

Not changed, listed by `report()`: 6 colliding meshes with Default fidelity (tunnel mouths Plinth, Frame, Bands), 32 unanchored parts (the preview taxi prop in `CityKitPreview`).

## Play checks after apply (Studio)
Taxi drove the sea road about 1,150 studs and never fell (lowest height 2.1); it stopped against an obstacle at x 1156; from x 1300 it stopped at the east tunnel stop wall (x 1373, wall at 1382). One Sea Road Dash run and one Racing run through the start/finish gate worked. See [[Alexandria Handoff Phase 11]] for what was not tested.

## Triangle check, 2026-11-13 (place version 204)
Exact triangles per mesh read in Studio with `AssetService:CreateEditableMeshAsync(Content.fromUri(meshId))` and `#em:GetFaces()` (about 0.8 s a mesh, run in 50 s chunks; one execute_luau call times out after about 60 s but keeps running). Cached in the ServerStorage attribute `TriCache`. Results and the sea-front swap (4.08M to 3.12M triangles in the Workspace, worst streamed spot 1.48M to 1.11M): [[Alexandria Handoff Phase 11]], section "Phone speed check".
