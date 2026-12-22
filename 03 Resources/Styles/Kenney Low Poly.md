---
type: style
style: Kenney Low Poly
family: Flat-color / gradient low poly
tags: [style, low-poly, palette-texture, gradient, toy, kenney, cc0, food, buildings, city, furniture]
source: Kenney 3D kits (12 kits, www.kenney.nl), owner's Desktop "Assets" folder, 2026-10-28
status: analyzed
---

# Kenney Low Poly

![[kenney-low-poly.png]]
*14 models from 11 kits, each scaled to the same size (not to scale). Rendered in Blender with the vault's style-round lighting.*

## Summary
A toy-like, chunky low-poly look spread over 12 kits (1,187 models): food, furniture, buildings, city blocks and roads, factory, trains, graveyard, forest, a mini market and a prototype kit. Round parts have 6 to 12 sides, and most outer edges get one small flat chamfer. Shading is matte with no outlines. Colour comes from one small palette texture per kit. Each colour exists as a flat swatch and as a top-to-bottom ramp, so most parts are lighter at the top and darker, slightly hue-shifted, at the bottom. Greys are always lavender or blue-tinted, never neutral. Models are very light: the median is 136 triangles, and none is over 5,246.

The Furniture Kit (2018) is an older variant of the look: flat material colours, almost no chamfers, no palette texture. Everything below describes the 11 palette kits unless it names the Furniture Kit.

License: CC0 for every kit. Crediting Kenney is optional. See [[Asset Pack References]].

## Source files
- `06 Attachments/packs/kenney/<kit>/`, unpacked as shipped. `Models/` has every model as FBX, GLB and OBJ. The Furniture Kit has `Models/GLTF format/` (.glb), plus DAE, FBX, OBJ and STL, and 2D renders in `Isometric/` and `Side/`.
- Palette: `Models/<format>/Textures/colormap.png` (512 x 512, one per kit). Seven kits add recolour maps in `Models/Textures/variation-a|b|c.png`.
- `Preview.png` in each kit shows the whole kit. `Previews/` has one image per model.
- Measured from the GLB files in Blender 5.1 with the [[Pack Analysis Checklist]] report.

## How it looks
- Soft, chunky, toy-like shapes with slightly exaggerated proportions: thick buns, fat bottles, boxy buildings with deep window insets.
- Faceted but friendly: 8-sided cans and buns, 6-sided trees and bottles, small flat chamfers that catch a light edge line.
- Matte everywhere. No outlines, no gloss, no metal shine. Metal is lavender-grey paint.
- Warm, slightly pastel colours (cream, tan, salmon, orange, yellow) against cool lavender and slate greys, with green, blue, purple and pink accents.
- Every bigger surface has a gentle baked ramp: lighter at the top, darker at the bottom, often shifting hue (yellow to orange, blue to indigo, green to teal, white to lavender).
- Characters are blocky: cube heads, short limbs, mitten hands (graveyard, forest and market kits).

## Palette and texture
The `colormap.png` is 4 bands of 128 px, each split into 32 px columns. Every colour is a pair: a flat swatch, then a vertical ramp of the same colour. The flat swatches are shared across kits: 14 are in all 11 palette kits, `#4F5260` and `#CF534F` are in 10, and `#F378F0` is in 9. Ramp ends below were measured in the Food Kit colormap.

| Colour | Flat swatch | Ramp, top → bottom | Seen on (sampled faces) |
|---|---|---|---|
| White | #FFFFFF | #FFFFFF → #BDBDD5 | cups, plates (#EBEBF2-#C1C1D8) |
| Cream | #FDE4C7 | #FCE2C3 → #F4CA99 | house walls (#F6CFA2-#FADCB8) |
| Tan | #F2BF99 | #F1BD97 → #C9835B | burger bun (#EFBA94, #CD8860), skin |
| Salmon | #F1976C | #F1976C → #B06041 | (not in the sampled models) |
| Brown (wood) | #B06041 | #B06041 → #845442 | burger patty (#AB5E41-#845442), hats |
| Yellow | #FFC044 | #FFD363 → #FF932E | cheese (#FFD363), fries (#FFA33B-#FFBB4F), coin |
| Orange | #FF7E44 | #FF9B44 → #FD6C40 | (not in the sampled models) |
| Red | #CF534F | #FD6C40 → #CF534F | soda can, fries box (#E96147), ketchup, doors (#DD5B4A-#ED6345) |
| Green | #61CB8B | #61CB8B → #1B8469 | trees (#58A98A-#7ABF87), lettuce |
| Blue | #6794D9 | #6691D8 → #5756BD | windows, accents |
| Ice blue (glass) | #D0E8FF | #CAE3FD → #6794D9 | glass, lids (#B7C0E6) |
| Purple | #A878E8 | #A475E6 → #5D3AB9 | accents |
| Pink | #F378F0 (Food Kit: #EC82CF) | #FAA5E3 → #DB82D8 | sweets |
| Lavender grey | #A0A8C9 | #C3CCF5 → #777C94 | metal, carts (#7C8199-#ABB3D6), registers |
| Slate grey | #868BA1 | #868BA1 → #565C75 | stone, metal |
| Dark slate | #4F5260 | #535766 → #3B3E4A | roofs, dark trim |
| Charcoal | #38383D | #454753 → #353539 | roofs (#3C3C43), screens, tyres |

- **Kit extras:** Food Kit adds dark brown #413331 (ramp #584742 → #3E2E2D) and dark green #429874. Graveyard adds #C7595D, #676D87, #ECB37B and #E28D66. The City kits add slate blues #8E95B3, #666B80 and #515566, and peach #FAAE8A. Factory adds the violet greys #4D4D69, #5967A5 and #76769C, plus teal #61C8AF. Modular Buildings uses #DE433E as its red.
- **Direction:** the light end of the ramp is up. Face height and brightness correlate on 5 of the 6 models checked (ketchup 1.00, fries 0.79, shopping cart 0.56, tree 0.53, soda can 0.49). The house was -0.10, because its walls use one flat colour.
- **Ramp strength:** the bottom keeps 33-85% of the top's linear brightness. The median is about 0.54.
- **How faces get colour:** every object has UVs. 23-63% of faces (by kit) have their UVs squeezed into one point, which gives one flat colour. The rest stretch along part of a ramp, which gives the baked gradient.
- **Furniture Kit:** 15 flat materials, no textures, all pale. wood #F3CCA8, woodDark #D7B495, metal #DFEAEC, metalLight #F8FDFA, metalMedium #A3B6B6, metalDark #96A7A7, carpet #F9A39E, carpetDarker #CD9491, carpetBlue #A1BEF0, carpetWhite #FCFFFF, glass #DAEBE3, plant #76EAC8, lamp #FFF5CA, fur #D2B494, _defaultMat #FFFFFF.

## Shape language
- **Round parts:** 8 sides on small round props (soda can, burger, cup), 6 on cones and bottles (tree, ketchup), 12 on wide discs (dinner plate, tram). Measured on 7 models.
- **Edges:** one flat chamfer face, no rounded multi-segment bevels.
  - The chamfer's short edge is 0.028-0.07 units, about 3-7% of the model size (for example 0.038 on the 0.85-unit cash register, 0.07 on the 1-unit house). Measured on the cash register, house, pizza box and conveyor.
  - Not every edge is chamfered: the building-kit wall column has none, and the Furniture Kit cabinet has only 2 chamfer faces (0.014).
  - The chamfer angle was not measured.
- **Proportions:** chunky and short. Thick slabs, fat cylinders, deep insets for windows and doors. Details are separate small geometry (handles, buttons, window frames), not texture.
- **Silhouette first:** few parts, readable at a distance, no thin spikes except antennas and fences.

## Construction (measured)
- **Totals:** 1,187 models, 1,656 mesh objects, 297,787 triangles. Median 136 triangles per model. Only one model is over 5,000 (city building-j, 5,246) and none is over Roblox's 20k-per-mesh limit.
- **Mesh objects per model:** median 1, maximum 12 (Food Kit).
- **Materials:** one palette material per kit. Blender's importer copies it per object, so the counts show 21-202 copies per kit, all using the same `colormap.png`. The only extras are a `glass` material on 4 building-kit windows (#E1EEFF) and one in the mini market (#F1F2F6). The Furniture Kit has 334 slots over 15 flat materials and no images.
- **Animation:** 55 models carry glTF animations.
  - Doors, levers, buttons and pistons have open, close and toggle clips (building, factory, graveyard, market and prototype kits).
  - 7 characters have 32 clips each (idle, walk, sprint, jump, sit, pick-up, holding and others): 5 in Graveyard, 1 in Mini Forest, 1 in Mini Market.
  - Prototype figurines have 27 clips each. Its animals have walk, run, down and up, and its indicator lights have one clip each.

| Kit | Models | Triangles | Median per model | Heaviest model | Typical size (units, median largest side) |
|---|---|---|---|---|---|
| Building Kit | 79 | 8,326 | 72 | door-rotate-round-d 446 | 2.1 (walls 2.4 tall) |
| City Kit Commercial | 41 | 44,682 | 246 | building-j 5,246 | 1.75 |
| City Kit Roads | 95 | 17,146 | 112 | road-roundabout 1,636 | 1.0 (tiles) |
| Factory Kit | 143 | 31,113 | 196 | oopi 938 | 1.1 |
| Food Kit | 200 | 34,545 | 123 | watermelon 1,376 | 0.43 |
| Furniture Kit | 140 | 26,737 | 152 | washerDryerStacked 992 | 0.52 |
| Graveyard Kit | 91 | 27,643 | 256 | character-keeper 1,141 | 0.92 |
| Mini Forest | 22 | 6,695 | 251 | tent 847 | 1.0 |
| Mini Market | 20 | 5,973 | 288 | shelf-bags 892 | 1.0 |
| Modular Buildings | 108 | 6,950 | 40 | building-sample-tower-d 524 | 1.0 (tiles) |
| Prototype Kit | 145 | 12,568 | 64 | vehicle 860 | 1.0 (tiles) |
| Train Kit | 103 | 75,409 | 416 | train-tram-round 1,944 | 2.7 |

## Scale
Each kit has its own scale, and they do not match each other. Measured sizes in GLB units:
- burger 0.40 x 0.29 tall, fries 0.40 tall, soda can 0.35 tall, dinner plate 0.89 wide
- chair 0.47 tall, fridge 0.92 tall
- building-kit door 2.1 tall, walls 2.4 tall
- graveyard keeper character 0.86 tall
- road, modular and prototype tiles 1.0 wide

Studs per unit, derived from one reference each and not yet checked in Studio:

| Kit | Reference | Studs per unit |
|---|---|---|
| Characters | R6 avatar, 5.4 studs ([[Budgets and Scale]]) | about 6.3 |
| Furniture Kit | Cartoon Furniture fridge, 9.7 studs | about 10.5 |
| Building Kit | our 10-stud back door | about 4.8 |

Always check against a character dummy before building more.

## Roblox adaptation notes
- **Budget is no problem.** Every model is far under the per-mesh limit and in the small-prop range of [[Budgets and Scale]]. One 512 palette per kit means one texture across a whole scene.
- **Two ways in:**
  - Keep the look exactly: import the mesh with the kit's `colormap.png` as `TextureID`, using the same texture for every model of a kit.
  - Cheaper and recolourable: split the model by colour and use part `Color`. This loses the ramps.
- **Our own builds in this style:** the style-round builder (`stylekit.py`, style key `Kenney`, 10th in the round since 2026-10-28) uses:
  - 8 segments (6 for small parts) and flat shading
  - a 1-segment bevel of 12% of the part's smallest size, capped at 0.08 BU
  - roughness 0.8, no metal
  - a painted gradient of 0.4 (bottom about 0.54 of the top)
  - colours from the table above. Food uses the colours sampled on Kenney's food faces: bun #DDA079, patty #845442, cheese #FFD363, lettuce #39A378.

  The builder only darkens the gradient, so it does not copy the hue shift. The test round on 2026-10-28 rebuilt two existing Make a Burger models in all 10 styles and both passed [[Model QA Checklist]]: the Kenney burger is 2,108 triangles and the Kenney grill 2,044. These are pipeline tests, not new options to pick from.

  ![[kenney-low-poly-builder-burger.png]]
  ![[kenney-low-poly-builder-grill.png]]
- **Multi-mesh models** (up to 12 meshes): merge static pieces per [[Budgets and Scale]] and keep the moving pieces separate (doors, levers).
- **Animations:** glTF clips do not carry over to plain MeshParts. Rebuild door and lever motion in code, like the Make a Burger sliding back door. Characters would need a proper rig import (not tested).
- **Rescale every kit separately** ([[#Scale]]). Do not mix kits at their raw sizes.
- **Following the vault rule** ([[Asset Pack References]]), new assets are built to these style rules rather than copied. Because the kits are CC0, using a model directly is allowed if the owner picks that.

- **In Make a Burger (2026-10-28):** 15 Kenney models replaced the game's own (builder `models/kenney_final.py`). Each
  model becomes one part per colour family: the face's palette column, coloured by the average of what its faces
  show, or one part per material for the Furniture Kit. Each is fitted to the size of the model it replaces. Roblox
  parts show one colour each, so the ramps are flattened. Before/after:
  ![[kenney-replaced-1.png]]
  The models with no clear Kenney match are on `06 Attachments/style-round/kenney-review/` for the owner to pick from.
  Owner's picks (same day): the kit versions stay for the Patty, fridge, sink, dining set, plant, ceiling light, wall
  shelf, lamp post, bench + bin and the three roadside buildings (recoloured per building). Every other model,
  including the burger, tree and car, became the Kenney-style rebuild: the game's own model built with this note's
  palette and shapes (`final_build.py --style Kenney`). The smasher stays the game's own.

## What to avoid
- Neutral greys. Use the lavender and slate greys.
- Smooth, high-segment curves (over 12 sides), rounded multi-segment bevels, outlines, gloss or metallic shine.
- Fine surface detail painted into textures. Details are small chunky geometry.
- Gradients that run the wrong way (dark at the top) or very strong ones (bottom darker than about 0.33 of the top).
- Mixing the pale, sharp Furniture Kit next to the gradient kits without matching its colours to the palette.
- Mixing kits at their raw scale.

## Prompt line
> Use style: **Kenney Low Poly**. Chunky toy-like low poly: 8-sided round parts (6 for cones, 12 for wide discs), one small flat chamfer on outer edges, matte, no outlines. Colours come from the Kenney palette (cream, tan, salmon, orange, yellow, red, brown, green, blue, purple, pink, with lavender and slate greys instead of neutral grey). Each part is lighter at the top and darker, slightly hue-shifted, at the bottom. Details are small chunky geometry. 50-500 triangles per prop.

## Gaps (not yet checked)
- Nothing has been imported into Roblox Studio yet: not the meshes, not the colormap as `TextureID`, and not the scale factors against a dummy.
- Side counts were measured on 7 models and chamfer widths on 4 (2 more had none or almost none). The rest are read from the previews.
- The ramp end colours were measured in the Food Kit colormap only. The other kits' ramps were not sampled one by one.
- The `variation-a|b|c` recolour maps and the Furniture Kit's `Isometric/` and `Side/` renders were not reviewed.
- Rig and animation import into Roblox (characters, animals) was not tried.
- Why the Furniture Kit's base colours are so pale (Kenney's own preview shows them stronger) was not investigated.

Back to [[Style Index]]
