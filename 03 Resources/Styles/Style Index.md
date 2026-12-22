---
type: moc
tags: [style, index]
---

# Style Index

Every asset pack I have analyzed is listed here by style name and grouped into style families. When starting a game, name the style (for example: *"use style: Low Poly Hex Island"*) and Claude reads that note for the full spec.

## Style families
| Family | What it means |
|---|---|
| Flat-color low poly | Color from flat materials or part colors, no textures. Cheapest to build and easiest to recolor. |
| Hand-painted | Color, shading and highlights painted into textures (gradient, atlas, or PBR). Warm, storybook look. |
| Voxel and pixel | Cuboids with pixel-art textures, Minecraft-like. |
| Cartoon part-based | Few MeshParts per item with flat part colors, built for Roblox. |

## All styles
| Style | Family | Type | Tris (measured) | Textures | Note |
|---|---|---|---|---|---|
| Cartoon Furniture | Cartoon part-based | Furniture set, interiors | 2-9 parts per item (no tri count) | None | [[Cartoon Furniture]] |
| Low Poly Hex Island | Flat-color / gradient low poly | Hex-tile strategy world | about 95k scene, props 20-5.5k | 1 shared gradient palette | [[Low Poly Hex Island]] |
| Low Poly Medieval Tavern | Flat-color low poly | Interior diorama | 61k (one mesh) | None, 22 materials | [[Low Poly Medieval Tavern]] |
| Low Poly Kitchen | Flat-color low poly | Interior diorama | 677k (795 objects) | None, about 110 materials | [[Low Poly Kitchen]] |
| Stylized Painted Crystal | Hand-painted | Single prop | 790 | 1 painted gradient (2048) | [[Stylized Painted Crystal]] |
| Stylized Painted Magic Ring | Hand-painted | Hero prop | 2,112 | Full PBR, 4096 | [[Stylized Painted Magic Ring]] |
| Stylized Fantasy Tavern | Hand-painted | Building and environment | 19k (one mesh) | 2 atlases + normal + AO | [[Stylized Fantasy Tavern]] |
| Glossy Soft 3D | Hand-painted | Hero props, food, icons | about 136k subdivided (bake to 2-5k) | Vertex colors or small gradient | [[Glossy Soft 3D]] |
| Voxel Pixel Items | Voxel and pixel | Small props | 1,054 for 35 cuboids | 256 pixel atlas | [[Voxel Pixel Items]] |
| Kenney Low Poly | Flat-color / gradient low poly | 12-kit library: food, furniture, buildings, city, factory, trains, nature, characters | 1,187 models, median 136 per model, max 5,246 | 1 shared 512 palette per kit (flat swatch + ramp pairs) | [[Kenney Low Poly]] |
| Stylized Low Poly | Hand-painted and flat-color low poly | Fantasy props, buildings, whole maps, four looks, built by the `stylized-low-poly` skill | 46 to 12,062 per model | 1 baked texture per model, none for the Facet look | [[Stylized Low Poly]] |

## Quick picks by genre
- Cozy homes, hangouts, roleplay: [[Cartoon Furniture]], [[Low Poly Kitchen]]
- Medieval and fantasy: [[Stylized Low Poly]], [[Stylized Fantasy Tavern]], [[Low Poly Medieval Tavern]], [[Stylized Painted Magic Ring]], [[Stylized Painted Crystal]]
- Strategy, city builder, tower defense: [[Low Poly Hex Island]], [[Kenney Low Poly]]
- Food, icons, hero props: [[Glossy Soft 3D]], [[Kenney Low Poly]] (Food Kit)
- Tycoon, factory, trains, obby and prototype maps: [[Kenney Low Poly]]
- Retro, horror office, Minecraft-like: [[Voxel Pixel Items]]
- Lowest performance cost: [[Voxel Pixel Items]], [[Cartoon Furniture]], [[Stylized Painted Crystal]], [[Kenney Low Poly]]

## Build guides
- [[Style Selection Round]]: when making a game, every model is laid out in all the styles above and the owner picks one per model
- [[Asset Creation Workflow]], [[Model QA Checklist]], [[Blender to Roblox Export]]
- [[Blender Builder Library]] (tested code)
- [[Style Reference Links]] (more references per style)
- [[Smasher Build Recipes]] (one prop in all nine styles)
- [[Asset Pack References]] and [[Food and Prop References]]

## How each style note is written
Each note uses the same sections (see `05 Templates/Style`): summary, source files, how it looks, palette, shape language, construction (measured), adaptation notes for Roblox, what to avoid, prompt line, gaps. Add new packs by sending them to Claude, who will create the note and add a row above.

## Prompt line for a new game
> Use style: **<style name>** from the vault. Follow its palette, shape language, construction and budgets exactly.

Back to [[00 Home]]
