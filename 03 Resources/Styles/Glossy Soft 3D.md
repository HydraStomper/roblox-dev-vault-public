---
type: style
style: Glossy Soft 3D
family: Hand-painted
tags: [style, glossy, soft, stylized, hero-prop]
source: user reference image (burger render) plus a matching burger built in Blender
status: draft
---

# Glossy Soft 3D

## Summary
Smooth, puffy, toy-like 3D with a clear-coat shine, saturated warm colors and soft gradients. Looks like a premium Blender product render. Best for hero props, food, icons and thumbnails.

## Source files
- Reference: ![[glossy-soft-3d-reference.png]]
- Matching build: ![[glossy-soft-burger.png]] and `06 Attachments/burgers/burger_glossy_soft.blend`

## How it looks
- Rounded, pillowy forms with no hard edges (bevel then subdivide).
- Exaggerated simple shapes: thick tomato discs, one ruffled lettuce sheet, chunky oval seeds, cheese draped like soft clay.
- Saturated color with gradients (bun goes light orange to deep red-brown toward the top).
- Glossy highlights on cheese, tomato, lettuce and bun (clear coat, low roughness).
- Rim light and a key light on a near-black background.

## Palette (sRGB approx)
- Bun: light #FF8A1F to dark #8A1A08 (vertical gradient)
- Cheese #FF8C0D, tomato #E60D05, lettuce #6BBF1F, patty #381708, seeds #EDD69E

## Construction (measured on the Blender build)
- 41 objects, about 136k tris with subdivision level 2 (render quality).
- Each part is a separate smooth-shaded mesh: dome, ruffled grid, beveled cylinder, draped grid, solidify then subdivide.
- Principled BSDF: roughness 0.2-0.45, clear coat 0.35-0.9, light subsurface on cheese, tomato, lettuce.

## Tomato slice and raw meatball (built in this style)
- Tomato slice: dark red skin disc, thin pale-red wall disc, 6 raised red chambers with a few pale yellow seeds each, small pale core. Reads as a tomato, not a plain circle. About 7k tris subdivided; bake for Roblox.
- Raw meatball: rounded puck with flattened top and bottom, lumpy low-frequency form (1,280 tris), matte deep red with small irregular pale fat flecks and mild bump. No gloss.
- Images: ![[glossy-soft-tomato-slice.png]] ![[glossy-soft-meatball.png]]

## Gloss rule
- Soft, not wet: roughness about 0.5 and clear coat about 0.1 on large hard parts (the smasher). Keep the stronger clear coat only for small hero food parts (cheese, tomato).

## Other builds in this style
- McDonald's-style hamburger: domed golden bun, thin dark patty, sauces as flowing blobs and ribbons, pickle, onion bits. ![[glossy-soft-hamburger.png]]
- Smasher (disc, notched plates, handle): see [[Smasher Build Recipes]].
- References and notes: [[Food and Prop References]]. Workflow: [[Asset Creation Workflow]].

## Roblox adaptation notes
- Bake or decimate each hero asset to about 2-5k tris; seeds can be a normal map or a few merged meshes.
- Keep color in vertex colors or one small gradient texture; use SmoothPlastic or SurfaceAppearance with low roughness for the shine.
- Do not use for large environments; the poly cost is too high.

## What to avoid
- Hard edges, flat shading, realistic texture noise, dull matte surfaces.

## Prompt line
> Use style: **Glossy Soft 3D** from the vault. Smooth rounded forms, clear-coat gloss, saturated warm gradients, simple exaggerated shapes.

## Gaps
- Only one reference image; no pack to measure. Budgets above come from my own build, not the original.
