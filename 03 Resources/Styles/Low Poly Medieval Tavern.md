---
type: style
style: Low Poly Medieval Tavern
family: Flat-color low poly
tags: [style, low-poly, medieval, tavern, interior, diorama, flat-color]
source: Low Poly Medieval Tavern - medievalPUB.fbx
status: analyzed
---

# Low Poly Medieval Tavern

![[low-poly-medieval-tavern.png]]

## Summary
A cutaway medieval tavern interior diorama: blue-grey stone walls with timber framing, an arched stained-glass window, a hanging candle chandelier on a chain, a stone fireplace with a deer-head trophy, barrels stacked in a corner, long benches and tables, an animal-hide rug, crates and small props, on a pale plank floor. It is a single merged mesh with flat material colors and no textures.

## Source files
- `06 Attachments/packs/medtavern/source/medievalPUB.fbx`

## How it looks
- Faceted, slightly rough low poly, with visible hand-modeled irregularity in the stone walls.
- Muted, cool-warm contrast: slate stone against warm wood and a pale floor.
- Small accent colors: gold, teal, pink and stained-glass blue/orange.
- Flat shading from material colors only, so the lighting and shadows carry the mood.

## Palette (material base colors)
Slate stone #67687D; woods #AC7C5D, #86533D, #49271B, #463631, #302723; off-white #ECE9E7; pink #F6A8A8; tan #ECC7AF; gold #FFC42C; teal #124451; darks #141D28, #08090B, #0F0909, #0D0A09, #13141F, #1E1A21.

## Construction (measured)
- 1 object (`Box235`), 41,299 vertices, 61,269 triangles.
- 22 materials (flat colors), no image textures. 1 UV set.
- Size about 34 x 29 x 36 units.
- Contents seen: stone walls, timber beams, arched window, chandelier, fireplace, deer trophy, barrels, tables and benches, rug, crates, props, plank floor.

## Roblox adaptation notes
- 61k triangles as one mesh is too heavy for Roblox mobile. Split into props (barrel, bench, table, chandelier, crate) and reuse them; keep walls and floor simple.
- Flat colors map well to Roblox part Color. Many of the props can be rebuilt as simple MeshParts with one color each.
- Stone wall roughness can be done with a normal map or a few extra facets rather than extra geometry.
- Replicate the mood with Lighting: warm PointLights, dark ambient, low saturation.

## What to avoid
- Bright saturated colors for the structure. Keep the architecture muted and the accents sparse.
- Smooth, cartoony shapes; keep the faceted, irregular stone feel.

## Prompt line
> Use style: **Low Poly Medieval Tavern**. Faceted low poly interior, slate-blue stone walls, warm timber, pale plank floor, flat material colors with no textures, sparse gold and teal accents.

## Gaps (not yet checked)
- Per-prop triangle counts (merged mesh), license terms.

Back to [[Style Index]]
