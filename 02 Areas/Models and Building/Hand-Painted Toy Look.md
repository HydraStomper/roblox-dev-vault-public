---
type: note
tags: [models, style, painted, kenney, textures]
status: active
---

# Hand-Painted Toy Look

Built for [[Shear the Sheep]] on 2026-11-05 from two owner references: a hand-painted sheep and the [[Kenney Low Poly]] kits. It is the Stylized Low Poly skill's Painted look, tuned, plus Kenney's colour and shapes. Use it when the owner wants a bright kids' game with real texture.

## What each reference gives
| From | Take |
|---|---|
| Hand-painted reference | baked texture, soft form shading, warm creases, big expressive faces |
| Kenney kits | palette, hue-shifted shading, chunky proportions, clean colour blocks |

## Settings
- Look: `grad 0.62, cavity 0.60, edge 0.70, blotch 0.16, grain 0.24`. Painted's blotch and grain are too noisy at phone size; these keep wood reading as wood with no mottling.
- Palette: Kenney's table in [[Kenney Low Poly]]. Greys are always lavender. Wood is warm orange, not brown.
- Shadows shift hue: yellow falls to orange, blue to indigo, green to teal, white to lavender. Keep 0.62 of the brightness.

## Shape rules that made the difference
- **Fewer, fatter pieces.** 200 small shingles read as noise. 5 rows of 7 thick chamfered tiles read as a roof. The same goes for wall boards and stones.
- **One flat chamfer on outer edges**, so a light edge catches the eye.
- **Deep windows:** a fat frame standing proud of the wall, with the glass set far back.
- **Fat posts with capped tops** instead of thin posts.
- **Rocks are flat-topped hex columns** with a pale top, not boulders.
- **Vehicles are stubby:** short wheelbase, big wheels, tall cab.
- **Characters have a big blocky head**, small body, mitten hands.
- Metal is matte lavender paint.

## Wool and other tufted surfaces
- Wool is a dedicated material: lit from the mesh's own +Z, with a ramp from warm peach creases to a bright cream crown. Because +Z points out of the sheep, every tuft reads as a puff at any angle.
- Puff shape: an icosphere pushed out by 5 to 8 soft lobes, cut flat under the skin line.
- Too much stretch turns a puff into a spike. Cap wool height at 1.25 x the tuft radius, and let tufts overlap by 1.5 x their cluster radius.
- Spread tufts with k-means over surface samples, so the count is exact and coverage is even.
- Pickups and piles use the lighter icosphere (`sub=2`) with low bumps. High-poly clusters of 4,000 triangles left faces in sub-pixel UV islands, which showed as odd triangles.

## Textures and phones
- Atlas sets: trees, nature, fences and outfits each share one texture, so a pasture costs a few images.
- Sheep: one 512 texture per type. Build at design size, bake, then scale up, so a giant keeps the same painted detail.
- Far LODs and ground use vertex colours. Ground multiplies one tiled paint texture over them.
- Fill unbaked black pixels with the texture's average colour.
- Upload and render facts: see [[Blender to Roblox Export]].

## Colour skins on a baked model
A tint multiplies, so blue over orange wood turns mud. Keep the light and drop the colour instead: make one grey copy of the model's texture (luminance over its 97th percentile, to the power 0.75, lifted to 0.30 to 1.0). Tint that copy and it shows the true colour, with shading and grain intact. One image per model gives any number of colours. Details in [[Blender to Roblox Export]] and `sts_vip.py` (`paint_maps`).

## Hats on a head
Hats are built front on -Y, which lands on +Z in the mesh, and a head looks along -Z. Turn the accessory's attachment 180 degrees or the hat sits backwards. Keep the head's axis at the mesh origin and save the box centre: a brim or bill moves the box, so the attachment needs that offset. Give a paid hat a shape no earned hat has, or it reads as a reward someone skipped.

## Clean colour edges on low poly ground
Per-face colour steps across the grid wherever a road or stream crosses it. Move the grid points near the band's edge onto the edge before building faces, then pick each face's colour from its centre. The boundary now runs along real mesh edges, with no extra triangles or parts. Used in `sts_world.py` (`build_grid`) and the lobby yard (`lobby_snap`).

## Closing a horizon from a high spot
Rim hills that block the view from low ground fail from a summit. A far ring of peaks in vertex colour costs under 1,000 triangles. Split it into pieces: a mesh may not pass 2048 studs on any side.

Related: [[Models and Building]], [[Modeling Rules and Techniques]], [[Texturing and Color Workflow]], [[Kenney Low Poly]]
