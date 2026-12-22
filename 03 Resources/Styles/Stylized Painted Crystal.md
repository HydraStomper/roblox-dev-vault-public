---
type: style
style: Stylized Painted Crystal
family: Hand-painted gradient
tags: [style, stylized, hand-painted, crystal, prop, fantasy]
source: Stylized Crystal - crystal_17_2.fbx
status: analyzed
---

# Stylized Painted Crystal

![[stylized-painted-crystal.png]]

## Summary
A faceted crystal cluster with a painted vertical gradient: red-orange at the top fading through purple to deep blue at the base, with pink highlight facets. One tiny mesh, one texture, very cheap.

## Source files
- `06 Attachments/packs/crystal/source/crystal_17_2.fbx`
- `06 Attachments/packs/crystal/textures/crystal_17_2.png` (2048 x 2048)

## How it looks
- Flat, angular facets (no smoothing between planes), with the color painted across the facets as a gradient.
- Light-catching facets are brighter pink or lilac, shadow facets deep blue.
- A glowing, magical feel without any emissive map.

## Palette (sampled from the texture)
#0C0069, #0C005E, #2400A3 (deep blue), #51008B, #220060 (purple), #BC00A4 (magenta), #A653D1 (lilac). The top of the model shifts to red-orange (about #E85A4F in the render).

## Construction (measured)
- 1 mesh, 442 vertices, 790 triangles.
- 1 material, 1 UV set (`map1`), smooth-flagged but faceted by geometry.
- Size about 0.87 x 0.88 x 0.63 Blender units.
- Single 2048 x 2048 painted texture. No normal, roughness or metal maps.
- No animation.

## Roblox adaptation notes
- Excellent for mobile. Reduce the texture to 512 or 1024; a gradient does not need more.
- Add a PointLight or Neon part for glow, a subtle ParticleEmitter for sparkle.
- Recolor by swapping the gradient texture, or by changing the part Color (limited).
- Use clusters of different scale and rotation for variety. Reuse the same MeshId.

## What to avoid
- Rounded or smooth crystals, realistic transparent glass, noisy textures.

## Prompt line
> Use style: **Stylized Painted Crystal**. Faceted low-poly crystal cluster, painted vertical gradient from red-orange to purple to deep blue, about 800 triangles, one texture.

## Gaps (not yet checked)
- License terms.

Back to [[Style Index]]
