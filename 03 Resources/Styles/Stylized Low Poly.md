---
type: style
style: Stylized Low Poly
family: Hand-painted and flat-color low poly
tags: [style, stylized, low-poly, hand-painted, fantasy, blender, skill]
source: Owner's reference images, 2026-11-04
status: analyzed
---

# Stylized Low Poly

![[stylized-low-poly-painted.png]]

## Summary
Chunky, hand-made fantasy models with few triangles, a strong silhouette and bold colour. One family with four looks, chosen per model: **Painted**, **Ink**, **Facet** and **Clean**. Built by code in Blender with the `stylized-low-poly` skill, which also builds whole maps.

## Source files
- References: the owner's nine reference images are not included in the public vault (their sources are unknown). Use the search terms in [[Style Reference Links]].
- Skill and builders: `.claude/skills/stylized-low-poly/`

## How it looks
| Look | Reads as | References |
|---|---|---|
| Painted | soft gradient, dark creases, light worn edges | ![[ref-chest-painted.jpg\|180]] |
| Ink | carved cartoon wood, dark lines, bold grain | ![[ref-furniture-ink.jpg\|180]] |
| Facet | hard flat facets, flat colour, no texture | ![[ref-diorama-facet.jpg\|180]] |
| Clean | smooth toy-like colour, thin light edge | ![[ref-tools-clean.jpg\|180]] |

![[stylized-low-poly-ink.png]]
![[stylized-low-poly-facet.png]]
![[stylized-low-poly-clean.png]]

## Palette and texture
Colour is free. A model is neutrals plus one accent, often with one small glow. Shadows slide toward blue-purple and lights toward warm yellow. The skill keeps named colours in `PALETTE`.

Painted, Ink and Clean bake into one texture per model. Facet uses flat colours and no texture, so it is the cheapest.

## Shape language
Silhouette first, exaggerated proportions, thick parts, nothing straight, 6 to 12 sides on round things. The full rules are in the skill's `references/style-guide.md`.

## Construction (measured)
- 20 tested models, 46 to 12,062 triangles. Most props are 400 to 2,300, and every model is inside its [[Budgets and Scale]] category.
- Texture by size: 512 under 7 studs, 1024 under 16 studs, 2048 above.
- Pieces that never move are merged into one part. Only moving parts stay separate (Lid, Door, Jaw, WheelL).
- Village map: 130,096 triangles from 112 copies of 18 models, plus a 9,038 triangle ground.

## Scale
1 Blender unit = 2.6 studs. Doors on the Fantasy House are about 7 studs tall.

## Roblox adaptation notes
- Baked looks: FBX through the 3D Importer ([[Blender to Roblox Export]]). The light and shade live in the texture.
- Facet: the JSON route works as it is.
- Glow needs a Neon part or a light in game. Add those only with the owner's OK ([[Models and Building]]).

## What to avoid
Realistic proportions, photo textures, fine noise, thin parts, wet gloss, many strong colours on one model.

## Prompt line
> Use style: **Stylized Low Poly**, look **Painted**. Build it with the stylized-low-poly skill: chunky silhouette, one accent colour, inside its triangle budget.

## Gaps (not yet checked)
- Import into Studio, colour under Roblox lighting, and phone frame rate.
- License terms of the reference images. They are style references only; none of their art is reused.

Back to [[Style Index]]
