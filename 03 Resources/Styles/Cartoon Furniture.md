---
type: style
style: Cartoon Furniture
tags: [style, cartoon, furniture, interior]
source: DevReq Furniture Pack - Roblox Studio place
status: analyzed
---

# Cartoon Furniture

(The reference image is not included in the public vault: its source is unknown.)

## Summary
A lightweight, cartoony furniture set built from very few MeshParts per item, using flat part colors and no textures. It covers bathroom, plants, bedroom, kitchen and living room items arranged on pink floor tiles.

## Source
Roblox Studio place "Furniture Pack", folder `Workspace > DevReq's Furniture Pack`. 50 models in 5 folders (Bathroom, Plants, Kids/Adult Bedroom, Kitchen, LivingRoom) plus a READ ME script.

## How it looks
- Soft, rounded, chunky shapes with flat shading.
- Warm wood browns with white, grey and black accents, and a few bright pops (red, pink, blue, green).
- Items look friendly and simple, with little surface detail.

## Palette (most used part colors)
| Hex | Parts |
|---|---|
| #A05F35 (wood brown) | 32 |
| #111111 (near black) | 29 |
| #635F62 (grey) | 21 |
| #CC8E69 (light tan) | 15 |
| #FF5959 (red) | 13 |
| #DFDFDE (off white) | 9 |
| #CDCDCD (light grey) | 8 |
| #5B9A4C (plant green) | 8 |
| #AB764B (wood) | 7 |
| #0989CF (blue) | 5 |
| #DA8541 (orange) | 4 |
| #B0673A (dark wood) | 3 |
| #282628, #0D69AC, #FF66CC | 2 each |

## Construction (measured)
- 190 parts total. 174 MeshParts, 16 plain Parts, 0 unions.
- 2 to 9 parts per item. Typical: sofa 2-3 parts, plant 3, bed 5-7, chair 2.
- Part counts: Toilet 2, Laundry machine 7, Sink counter 7, Fridge 5, Closet 7, Kids double bed 7, Gaming chair 9, TV 2, Lamp 2.
- Materials: Plastic 176, Carpet 10, Neon 4 (screens/lights).
- No textures: `TextureID` empty, no SurfaceAppearance. Color comes from part color.
- Parts are Anchored. RenderFidelity Precise, CollisionFidelity Default.
- Small extras: 5 SurfaceGuis with TextLabels (screens/posters), 6 Texture instances.

## Scale (studs, X x Y x Z)
| Item | Size |
|---|---|
| Fridge | 3.6 x 9.7 x 4.8 |
| Closet | 2.5 x 9.6 x 6.0 |
| Sofa | 6.5 x 6.0 x 12.8 |
| Double bed | 12.3 x 5.4 x 8.8 |
| Kids double bed | 9.6 x 7.5 x 5.5 |
| Dining table | 4.5 x 3.8 x 7.4 |
| Chair | about 3 x 3 x 3 (seat height) to 5-6 tall with back |
| Lamp | 3.6 x 11.4 x 3.6 |
| TV | 1.4-1.6 x 4-6 x 6.5-9.9 |
| Toilet | 3.6 x 4.4 x 2.1 |
| Kitchen carpet | 12.9 x 0.2 x 18.1 |
| Plants | 3-7 wide, 4-10 tall |

## Roblox adaptation notes
- Excellent for mobile: tiny part and memory budget.
- Keep new items to 2-8 parts, one mesh per major piece, flat colors from the palette above.
- Add detail with color, not with extra geometry.
- Mark purely decorative parts CanCollide false, CanQuery false, CanTouch false (to check per item).

## What to avoid
- Realistic textures, PBR maps, high-poly detail.
- Many tiny parts per item.
- Colors far outside the palette family (warm woods plus neutrals plus a few accents).

## Prompt line
> Use style: **Cartoon Furniture**. Chunky rounded cartoony props, 2-8 MeshParts each, flat part colors from the warm-wood and neutral palette, Plastic material, no textures.

## Gaps (not yet checked)
- Exact triangle counts per mesh (blocked from Studio scripts).
- Lighting settings (Studio blocked reading them).
- Collision flags on each part, and the contents of the READ ME script.
- License terms of the pack. Verify before using it in a published game.

Back to [[Style Index]]
