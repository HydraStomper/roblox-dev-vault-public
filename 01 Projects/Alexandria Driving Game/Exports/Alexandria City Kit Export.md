---
type: project
tags: [project, alexandria, city-kit, export]
status: active
---

# Alexandria city kit v1: OBJ export (2026-11-12)

Project note: [[Alexandria Driving Game]]. Follows [[Alexandria Handoff Phase 4]] (owner said yes to all seven pieces; its Next step 1 is this export). The pieces are the `K01` to `K07` collections of `city_kit_v1.blend` (the `REF` figure is left out). The sizes and triangle counts here match the Phase 4 table.

## Files
`06 Attachments/alexandria/city_kit/K0x_Name.obj` and `.mtl`, one pair per piece. Source: `city_kit_v1.blend` (Desktop, 396 KB).

## Export settings
- FBX export failed in Blender 5.3 (`ImportError: export_fbx_bin`, the exporter files are missing from the install), so OBJ was used: `wm.obj_export`, triangulated, scale 4.0 baked in (studs), forward -Z, up Y, materials on.
- Each piece is centred on its own x/y footprint. Ground (z = 0 in Blender) is unchanged, so pieces still match each other in height. K01 and K07 sit 0.2 m below ground; K02's wall goes 3 m below.

## Pieces (studs, width x height x depth)
| Piece | Parts | Tris | Size |
|---|---|---|---|
| K01 RoadPiece | 5 | 2,984 | 64.8 x 1.4 x 64.0 |
| K02 Promenade | 5 | 4,088 | 24.6 x 17.3 x 64.0 |
| K03 Apartment | 17 | 15,952 | 64.0 x 72.7 x 46.4 |
| K04 Lamp | 2 | 1,120 | 14.8 x 31.9 x 1.9 |
| K05 Palm | 4 | 6,168 | 23.8 x 31.6 x 24.2 |
| K06 Bench | 2 | 548 | 7.2 x 3.5 x 2.6 |
| K07 Sidewalk | 2 | 612 | 16.0 x 1.5 x 64.0 |

## Import (owner)
File > Import 3D, pick the seven `.obj` files, Import Only as a Model, Scale Unit Stud. Check the bench and lamp against an R15 character.

## Tested
Bounds, scale and triangulation of the written OBJ files.

## Not tested
Material colours and the `.mtl` files in Studio, the Stud scale on import, how the pieces look (no renders), tiling of K01 and K07 side by side, the Phase 4 requirements.
