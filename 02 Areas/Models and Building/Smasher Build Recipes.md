---
type: note
tags: [models, smasher, recipes, styles]
status: active
---

# Smasher Build Recipes

Burger smasher: a flat disc with two tapered plates standing on it and a handle across the top. Reference: ![[ref-burger-smasher.png]]

## Anatomy (all styles)
| Part | Shape |
|---|---|
| Disc | thin flat disc (or style shape), thickness `T` |
| Plates (2) | trapezoid, wide at bottom (`bw`), narrow at top (`tw`), height `H`, thickness `th`, extruded along x. A half-polygon notch at the top (radius `hr * 1.04`) holds the handle |
| Handle | cylinder along x, length `2*px + th` so it ends flush with the outer plate faces |
| Placement | plates sit at disc top with z offset `T - 0.002` (tiny seat). All parts centered on the disc center |

Helpers used: `plate_mesh(x, bw, tw, H, th, hr, n)`, `handle_mesh(length, rad, n, z, y)`, `disc_bm`, `annulus_bm`.

## Per style
| Style | Base shape | Shading | Details |
|---|---|---|---|
| Low Poly Hex Island | 6 segments | flat, no bevel | cool blue-grey |
| Cartoon Furniture | 24 segments, T 0.2, th 0.18, hr 0.22 | flat, bevel 0.05 | wood handle |
| Stylized Painted Magic Ring | round | smooth, bevel 0.02 | gold annulus rim and gold handle |
| Stylized Painted Crystal | 8 segments | flat, bevel 0.03 | violet to cyan gradient from world Z |
| Stylized Fantasy Tavern | 28 segments | smooth | dark solidify outline, backface-culled |
| Low Poly Medieval Tavern | 10 segments | flat | dark iron, wood handle |
| Low Poly Kitchen | 36 segments | flat | metallic, 4 screws on the plates |
| Voxel Pixel Items | 159 unique cubes in 5 materials | cubes | disc layer, plates, handle all voxel |
| Glossy Soft 3D | 48 segments | smooth, bevel 0.05 with 4 segments | roughness 0.5, clear coat 0.1 (soft, not wet) |

Voxel note: the disc grid is odd-count, plates are half a voxel off the disc grid when centered. Acceptable.

## Verified results
- BVH overlap test: only the intended disc-plate contacts. Handle vs plate overlaps = 0 for all nine.
- Top view: handle centered on the disc for all nine.
- Studio build: 9 models, 4 to 8 parts each. See [[Blender to Roblox Export]].
- Showcase: ![[burger-smashers-all-styles.png]]

Related: [[Asset Creation Workflow]], [[Model QA Checklist]], [[Style Index]]
