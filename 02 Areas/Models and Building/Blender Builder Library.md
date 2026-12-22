---
type: area
tags: [area, models, blender, code]
status: active
---

# Blender Builder Library

Where the tested Blender code lives. Read the builder closest to what you need before writing new code; reuse its helpers, QA and export steps.

## 1. Skill: `stylized-low-poly` (generic fantasy props and maps)
`.claude/skills/stylized-low-poly/` holds `SKILL.md`, `references/` and `scripts/`. It builds models and whole maps in the [[Stylized Low Poly]] style (four looks: Painted, Ink, Facet, Clean), then checks, bakes and exports for Roblox. Ready builders exist for 20 fantasy models and two maps (see [[Models and Building]]). Use it whenever the owner asks for a prop, building, tree, rock, island or map.

## 2. Project builders: `06 Attachments/scripts/modeling/` (Alexandria)
| Group | Files |
|---|---|
| Cars | `alexandria_cars.py`, `alexandria_cars_v5.py`, `alexandria_cars_v5_review.py`, `alexandria_wheels_v4.py` |
| Taxi and saloon | `alexandria_taxi_v2.py`, `alexandria_taxi_v4.py`, `alexandria_taxi_v4_export.py`, `alexandria_saloon_trims_v4.py`, `alexandria_saloon_v5_review.py`, `alexandria_saloon_v6_export.py` |
| Bikes | `alexandria_bikes.py`, `alexandria_bikes_v5.py` |
| City and streets | `alexandria_city_kit.py`, `alexandria_buildings.py`, `alexandria_streets.py`, `alexandria_street_life.py`, `alexandria_tram.py`, `alexandria_map_props_v2.py` |
| Landmarks and art | `alexandria_landmarks.py`, `alexandria_landmarks_city.py`, `alexandria_checkpoint_art.py`, `alexandria_modes_art.py` |
| Export and review | `alexandria_v5_export.py`, `alexandria_v5_lineup.py` |

Project context for these: [[Alexandria Driving Game]], [[Alexandria City Kit Export]], [[Alexandria Checkpoint Art Export]].

## 3. Studio-side and helper scripts
- The games' shared Luau modules: `06 Attachments/scripts/scripting/` ([[Script Module Library]]).
- Design simulators (economy, race, taxi): `06 Attachments/scripts/design/`.
- Store art stitching: `06 Attachments/scripts/store-art/` ([[Store Art Guide]]).
- The code graph (`graphify-out/`) indexes the Luau; run `graphify query "<question>"` before reading scripts.

## How the pieces fit
Process order: [[Asset Creation Workflow]]. Export details: [[Blender to Roblox Export]]. Checks: [[Model QA Checklist]].

Back to [[00 Home]]
