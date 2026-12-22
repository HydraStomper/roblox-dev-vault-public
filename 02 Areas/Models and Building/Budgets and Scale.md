---
type: area
tags: [area, models, performance, budgets, scale]
status: active
---

# Budgets and Scale

One page for every number a model must respect. Each row names the note it comes from; if you measure something new, update the source note and this page together.

## Official limits (hard)
| Limit | Value | Source |
|---|---|---|
| Triangles per mesh | 20,000 (over this a mesh does not import) | [[Blender to Roblox Export]], [[Category Recipes]], [[Pack Analysis Checklist]] |
| Mesh size | no side over 2048 studs (split big terrain pieces) | [[Hand-Painted Toy Look]] |
| Texture size | up to 4096 x 4096 | [[Texturing and Color Workflow]] |
| Bone influences | max 4 per vertex, root joint at the origin | [[Category Recipes]] |
| Mesh quality | watertight, no zero-thickness meshes | [[Category Recipes]] |

## Device targets (whole game)
From [[Performance]]: 30+ FPS on a low-end phone; draw calls under about 1,000; triangles on screen under about 1,000,000; scripts under about 5 ms per frame.

## Working targets (our own, softer)
| Item | Target | Source |
|---|---|---|
| Whole hero asset for Studio export | about 7k triangles (19k was too heavy) | [[Modeling Rules and Techniques]], [[Blender to Roblox Export]] |
| Single part of an asset | about 1 to 2k triangles | [[Modeling Rules and Techniques]] |
| Vehicle body | 1,500 to 5,000 triangles, wheels reused (a working target, not measured) | [[Category Recipes]] |
| Modular building piece | one kit on one grid, each mesh under 20,000 | [[Category Recipes]] |
| Texture size by object | 256 for about 5 studs, 512 for about 10, 1024 for about 20 | [[Texturing and Color Workflow]] |
| Draw calls | one shared palette texture per prop set means one draw call | [[Texturing and Color Workflow]] |
| Subdivision | off before export | [[Modeling Rules and Techniques]] |

Measured sizes of real packs (triangles, textures, materials) are in [[Style Index]]. Measured Alexandria triangle counts are in [[Alexandria Phone Pass]] (Studio cannot read a triangle counter, so exact counts were read with `EditableMesh`).

## Scale
- General unit: 1 stud is about 0.28 m. Pick one unit, stick to it, and use a reference character ([[Models and Building]]).
- Alexandria (cars and a real-size street): **4 studs per metre**. An avatar is then only about 1.4 m, so shrink storeys and doors a little (ground floor 3.6 m, doors 2.25 m = 9 studs) and keep the street itself at real scale ([[Model QA Checklist]]).
- Thin raised details (lane lines, inlaid tiles): lift at least 0.06 stud (1.5 cm at 4 studs per metre) or they flicker in the distance ([[Model QA Checklist]]).
- Importing from Blender: the FBX importer read the file in centimetres (100 times too big); Scale Factor 0.01 fixed it ([[Blender to Roblox Export]]).
- Reusing a building of the same family: clone the approved meshes and use `Model:ScaleTo` instead of a new model round ([[Functional Model Rules]]).

Back to [[00 Home]]
