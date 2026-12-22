---
type: style
style: Stylized Fantasy Tavern
family: Hand-painted PBR
tags: [style, stylized, hand-painted, fantasy, tavern, environment, diorama]
source: Stylized Fantasy Tavern - FinalTavern.obj
status: analyzed
---

# Stylized Fantasy Tavern

![[stylized-fantasy-tavern.png]]

## Summary
A complete hand-painted fantasy tavern diorama on a grass base: red tile roof with a striped awning, timber frame, round tower with a dome, wooden porch with tables and barrels, big painted trees, rocks, bushes and a dirt path. Everything is one merged mesh using two texture atlases plus normal and AO maps.

## Source files
- `06 Attachments/packs/fantasytavern/source/FinalTavern.obj`
- `06 Attachments/packs/fantasytavern/textures/`: Exterior_01 (2048), Props (1024), Exterior_01Normal (2048), PropsNormal (1024), AmbientOcclusionMap (1024), AmbientOcclusionMap_(1) (2048)
- The pack's .mtl file was not included, so in my screenshot I assigned the textures by testing: Exterior_01 on the main material (lambert2SG), Props on the rest. Leaf cards show black because alpha is not set up. Treat the screenshot as approximate for texturing.

## How it looks
- Warm, painterly and storybook-like. Visible brush strokes, dark outlines on foliage, soft color variation.
- Saturated lime-green grass and leaves, terracotta-red roof tiles, warm wood, cool blue-grey stone.
- Chunky, slightly exaggerated shapes: fat trees, thick timber beams, round tower.

## Palette
| Texture | Colors |
|---|---|
| Exterior_01 | #E8EABB cream, #66AB0E and #6AB915 greens, #832D1F roof red-brown, #6A5429 and #4E2416 dark woods, #9F5D31 wood, #AEBF65 light green |
| Props | #BD852D gold-orange, #6BB30F green, #333635 and #2C3130 charcoal, #36423E dark green-grey, #A57327 |

## Construction (measured)
- 1 merged mesh, 10,569 vertices, 19,190 triangles.
- 6 materials; face counts: lambert2SG 6,776, lambert4SG 1,704, lambert3SG 1,185, lambert5SG 670, pasted lambert4SG3 96, initialShadingGroup 43.
- 1 UV set. Footprint about 400 x 400 units (OBJ units, likely cm), height about 196.
- Hand-painted atlases with baked AO; foliage uses alpha cards.

## Roblox adaptation notes
- 19k triangles as one mesh is acceptable for a single hero build but heavy for many copies or mobile. Split it into pieces (roof, walls, tower, props, trees) so streaming and culling work.
- Roblox imports a single mesh with a single texture set well. Combine the atlases or split by material before upload, and check current mesh and texture limits in the Creator Hub docs.
- Use AO as part of the color texture (bake in) for mobile.
- Keep foliage cards few and small; they cost overdraw.

## What to avoid
- Flat unshaded colors or photorealistic textures.
- Thin, realistic proportions. Stay chunky and painted.

## Prompt line
> Use style: **Stylized Fantasy Tavern**. Hand-painted storybook fantasy, chunky timber buildings, terracotta roof, lime-green painted foliage with dark outlines, warm woods, baked AO, two texture atlases.

## Gaps (not yet checked)
- Exact material-to-texture mapping, per-prop triangle counts, license terms.

Back to [[Style Index]]
