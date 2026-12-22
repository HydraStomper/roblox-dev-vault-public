---
type: style
style: Low Poly Kitchen
family: Flat-color low poly
tags: [style, low-poly, kitchen, interior, diorama, flat-color, orange]
source: Low Poly Kitchen With Surprise - mini scenario.fbx
status: analyzed
---

# Low Poly Kitchen

![[low-poly-kitchen.png]]

## Summary
A cozy low-poly kitchen diorama with an orange theme: orange-checked floor, white cabinets with a cooker hood and oven, a dining table with a red-and-white checked cloth, crates of oranges, wooden chairs, hanging lamps, plants, a wall clock, shelf with plates, post-its and household items. All colors come from about 110 flat materials. No textures.

## Source files
- `06 Attachments/packs/kitchen/source/mini scenario.fbx`
- My screenshot hides the outer wall shell (object `Plane.002`) so the interior is visible. The wall is part of the pack.

## How it looks
- Clean, rounded-edged low poly with soft white surfaces and warm wood.
- Strong orange accent repeated everywhere (floor, crates, fruit, details) against neutral white and grey.
- Playful details: sticky notes, labels, fruit, bottles, utensils.

## Palette (selected material base colors)
Orange #FF3D00, #FF6D0D, #FFA40D; cream-yellow #FFE786; woods #B8672B, #8B431E, #7A4A19, #4F281B; whites and greys #CCCCCC, #CCC4BE, #8A8A8A; dark metal #282627, #292929; wall slate #444C63; glass #33687A; leaf greens #12AB04, #4ECC3E; red #CC0A06; tablecloth #CC2D18.

## Construction (measured)
- 795 mesh objects, 677,076 triangles in total.
- About 110 flat-color materials, no image textures, no UVs on most objects.
- The heaviest items are small repeated props: orange-fruit and leaf pieces at about 13k triangles each, plant pieces 7k, tablecloth 34k.
- Room about 793 x 794 x 472 units (FBX units, likely cm). Individual props are small (0.1-60 units).
- No animation. Material names are Italian (casa, muri, pavimento, tovaglia, cucina, ...).

## Roblox adaptation notes
- The total triangle count is far too high for Roblox. The style is usable, but each prop needs to be rebuilt much lighter (hundreds of triangles, not thousands).
- Orange fruit and leaves in particular are over-modeled; use simple low-poly spheres and cards.
- Flat color materials translate directly to part Color. Keep the same palette and the single strong accent color per room.
- Keep large surfaces (walls, cabinets, floor) as simple parts. Add the floor pattern with a small repeating texture or a few colored tiles.

## What to avoid
- Realistic textures or noisy detail. Keep clean flat colors.
- Too many accent colors. One strong accent plus neutrals.

## Prompt line
> Use style: **Low Poly Kitchen**. Cozy clean low poly interior, flat material colors only, white cabinets and warm wood with one strong orange accent, playful small props, no textures.

## Gaps (not yet checked)
- Per-prop triangle counts after cleanup, license terms.

Back to [[Style Index]]
