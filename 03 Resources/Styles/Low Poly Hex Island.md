---
type: style
style: Low Poly Hex Island
tags: [style, low-poly, hex, strategy]
source: Free Low Poly Game Assets - GameLevel_present.blend
status: analyzed
---

# Low Poly Hex Island

![[low-poly-hex-island.png]]

## Summary
A bright, chunky low-poly world built on hexagonal tiles: a small village with houses, towers, crossbows, a cannon, a bridge, farms, pine trees and bushes, sitting on stacked hex platforms over water. Everything shares one gradient-palette texture, so the whole scene reads as one coherent toy-like diorama.

## Source files
- Blender scene: `06 Attachments/low-poly-game-assets/source/GameLevel_present.blend`
- Textures: `06 Attachments/low-poly-game-assets/textures/GradientPallete.png` (2048x2048), `Hex.png` (1000x875)

## How it looks
- Saturated, cheerful colors. Orange cliffs, lime-green foliage, bright blue water, blue-outlined hex pattern on the ground plane.
- Chunky, toy-like proportions with beveled edges.
- Elevated terrain made from hex prisms at different heights, trees and buildings on top, water in the gaps.
- Lit by a single Sun light with a bright blue/white world color.

## Palette and texture
- All models use ONE material, `lpb_gradient`, mapped to one 2048x2048 gradient palette image. Colors come from UV placement on that palette, not from separate textures.
- Ground plane uses a separate material (`hex.001`) with the hex pattern texture.
- Exact hex values were not sampled yet (see Gaps).

## Shape language
- Hexagonal ground tiles (12 vertices, 8 faces, 20 triangles each).
- Rounded and beveled building forms, small decorative details (crossbow, fan, cannon).
- Trees are stacked tiers (pine) or round blobs, bushes are small cube-based clusters.

## Construction (measured)
Triangles per object type:
| Object | Triangles | Approx size (units) |
|---|---|---|
| Hex platform tile | 20 | 2.2 x 2.54, height 1-6 |
| Pine tree (4 variants) | 80, 220, 312, 500 | 0.45-0.95 wide, 0.46-1.5 tall |
| Round tree | 856 | 1.18 x 1.16 x 1.6 |
| Bush cube | 680 | 0.45 x 0.45 x 0.36 |
| House | 1,184 | about 0.8-0.94 wide, 1 tall |
| Farm house / smith | 2,424-2,514 | about 1.04 x 1.2 |
| Water house | 3,150 | 1.04 x 1.16 x 1.29 |
| Tower | 2,718-3,828 | about 0.7-0.8 wide, 1.1 tall |
| Town hall (th) | 5,478 | 1.57 x 1.45 x 2.11 |
| Bridge | 4,728 | 3.21 x 1.02 x 0.38 |
| Crossbow | 898 | 1.03 x 1.16 x 0.58 |
| Cannon | 620 | 0.4 x 0.8 x 0.4 |

- Whole scene: about 95,000 triangles, mostly from reused objects.
- Reuse is heavy: the same tower, crossbow, tree and bush are duplicated many times.
- Collections: Bridge, Buildings (BeerHouse, Cannon, CrossBow, Farm, GoldTower, House, Smith, Th, WaterHouse), Foliage (Bush, Tree, tree2), Plantforms, stairs, lights_camera.
- Unit scale 1; one building is about 1 unit wide.

## Roblox adaptation notes
- Buildings at 1k-5k triangles are heavy if many are placed on mobile. Reduce towers and the town hall, and keep hex tiles and trees as-is.
- Use one shared texture or flat colors to keep memory low.
- Build the hex grid with a script (one tile mesh, cloned), set tiles Anchored and non-collidable where decorative.
- Convert palette colors to part colors or a SurfaceAppearance with a small palette texture.

## What to avoid
- Mixing in realistic textures or thin, detailed props.
- Dull or desaturated colors.
- Non-hex ground if the hex look is wanted.

## Prompt line
> Use style: **Low Poly Hex Island**. Hex tile terrain, chunky beveled low-poly props, one shared gradient palette, saturated colors (orange, lime, bright blue), toy-like proportions.

## Gaps (not yet checked)
- Exact palette hex values, UV layout, and bevel sizes.
- Animation, if any (a fan exists, no animation was checked).
- License terms of the source pack. Verify before using assets in a published game.

Back to [[Style Index]]
