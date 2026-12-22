---
type: style
style: Voxel Pixel Items
family: Voxel and pixel
tags: [style, voxel, pixel, minecraft, blockbench, props, horror]
source: FNAF Minecraft Items Pack - FNAFITEMPACK2.gltf
status: analyzed
---

# Voxel Pixel Items

![[voxel-pixel-items.png]]

## Summary
A pack of small office and electronics props (battery, bulb, calendar, clock, antenna, plant, a boxy printer or fax-style machine, screens, posters) in a Minecraft-like voxel and pixel-art style. Made in Blockbench from simple cuboids with a tiny 256 x 256 pixel texture.

## Source files
- `06 Attachments/packs/fnaf/source/FNAFITEMPACK2.gltf` (exported by Blockbench 5.0.5)
- `06 Attachments/packs/fnaf/textures/gltf_embedded_0.png` (256 x 256)

## How it looks
- Everything is built from boxes. Details are drawn as pixels on the texture, not modeled.
- Muted greys, browns and off-whites, with a few small color accents (green plant, orange parts, red and blue buttons).
- Crisp pixels: the texture uses nearest ("Closest") filtering so pixels stay sharp.

## Palette (sampled from the 256 x 256 texture)
#5E646A (grey), #7B6C62 (brown-grey), #614143 (maroon), #AAC6D5 (pale blue), #ECE9DF (off-white), #888B88 (mid grey), #1F1D21 (near black), #37702F (plant green).

## Construction (measured)
- 35 mesh objects, 1,054 triangles total, all cuboids (nodes named `cuboid`, plus named items: Battery, bulb, CALENDAR, Clock, antena, 1, 3, ...).
- 26 items grouped under one `Items` parent, laid out in a row.
- 1 material, 1 texture atlas (256 x 256), roughness 1, metallic 0. Interpolation: Closest.
- Whole set size about 5.9 x 1.4 x 1.9 units (items about 0.3-1.2 each).
- No animation.

## Roblox adaptation notes
- Roblox Parts can reproduce this directly with Block parts and flat colors, no meshes needed.
- To keep the pixel look from a texture, use a small texture on a MeshPart (SurfaceAppearance) and check how Roblox filters it. Test in Studio.
- Very cheap: ideal for mobile, retro, horror-office and Minecraft-style games.
- Keep a consistent pixel density: the same texture size per item scale.

## What to avoid
- Smooth shapes, bevels, or high-resolution painted textures.
- Mixing in realistic metal and glass.

## Prompt line
> Use style: **Voxel Pixel Items**. Props built from simple cuboids, details as pixel art on a 256 x 256 nearest-filtered texture, muted greys and browns with small accents, about 30 triangles per item.

## Gaps (not yet checked)
- Exact list of item names, per-item sizes, license terms.

Back to [[Style Index]]
