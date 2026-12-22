---
type: note
tags: [models, rules, styles, techniques]
status: active
---

# Modeling Rules and Techniques

General rules for building any model in a vault style. Not tied to one object. For the process order see [[Asset Creation Workflow]]; for the checks see [[Model QA Checklist]]; for Studio see [[Blender to Roblox Export]].

## 1. Style comes from construction, not color
- A reference sets the **silhouette, shape language, shading and material look**. Color is free unless the owner says otherwise.
- Pick the style first ([[Style Index]]), then follow its note: segment counts, shading, bevel, material type, budget.

## 2. Rules per style family
| Family | Shapes | Shading | Bevel / smoothing | Material | Budget |
|---|---|---|---|---|---|
| Flat-color low poly | few segments (6 to 12 around a circle), hard facets | flat | none or tiny | flat colors, no textures | lowest |
| Hand-painted | medium segments (24 to 48), simple forms | smooth | small bevel (0.02 to 0.05) | painted gradient, soft light, optional dark outline | low to mid |
| Voxel and pixel | cuboids on one grid | flat | none | pixel palette, one material per color group | cubes per part, merge by material |
| Cartoon part-based | chunky simple parts, 2 to 9 per item | flat | bevel about 0.05 | flat part colors | few parts |
| Glossy Soft 3D | puffy, rounded, exaggerated, no hard edges | smooth | bevel with several segments, then subdivide | low roughness only where small, soft clear coat | hero props only |

## 3. Shape techniques
- **Profile then extrude** for anything with a flat cross-section (plates, blades, handles with flat sides). Draw the outline as a polygon, extrude along one axis.
- **Cylinder along an axis** for round bars. Length is set from the parts it connects to.
- **Annulus (ring)** for rims and trim. Keep it a separate part.
- **Notch for contact.** Where one part passes through another, cut the notch into the receiving part instead of letting them intersect.
- **Bevel then subdivide** for the glossy style. Bevel with 3 to 4 segments for a soft edge without losing form.
- **Solidify outline.** Duplicate the shell, push it outward, flip normals, cull backfaces, dark material. Gives a painted outline.
- **Gradient by world axis** (for example color from low Z to high Z) for painted gradients without textures.
- **Voxel from a grid.** Generate cubes on one grid, give each cube its own position, merge cubes by material. Keep layers on the same grid where possible.
- **Organic parts** (meat, bread, sauce, produce): break the silhouette. Use rough or lumpy low-frequency forms, uneven rims, flowing blobs for liquids, visible internal structure for slices. A plain circle or sphere reads as wrong.

## 4. Part and contact rules
- One object per part, split by material, named clearly.
- Parts **never** overlap or clip. They may touch only where the design says so (a tiny 0.002 seat is fine).
- Every part of an asset shares one origin and is **centered** on the asset center. Verify numerically, never by eye alone.
- Keep parts **separable** so they can be moved, exploded or animated.
- No hand offsets to fix a camera illusion.

## 5. Material and gloss rules
- Soft, not wet. Large hard surfaces: roughness about 0.5, clear coat about 0.1. Only small hero parts get stronger shine.
- Matte for raw or rough things (meat, wood, stone).
- Use raw linear color values when exporting to Roblox. Studio lighting washes colors out.

## 6. Scale, naming, budgets
- Unique prefix per asset set. Never reuse names across scenes.
- Use one scale (Blender unit x 2.6 = studs for these props).
- Budgets: whole hero asset about 7k triangles for Studio export, single parts about 1 to 2k. Turn subdivision off before export.

## 7. Showcase and review
- Ortho camera at about 55 degrees, centered, margin around the group, labels under each model, models spaced so they never overlap.
- Review from at least three views (two sides and top). Fix and repeat until [[Model QA Checklist]] passes for every model.

## 8. Roblox
- Other categories: [[Category Recipes]]. Parts-only building: [[Studio-Native Building]]. Assembling levels: [[Level and Scene Assembly]].
- Function, collision and interaction: [[Functional Model Rules]]. Limits and scale: [[Budgets and Scale]]. Color and textures: [[Texturing and Color Workflow]].
- Meshes over unions. Anchor static parts. Set a pivot. See [[Models and Building]].
- Editable-mesh parts built from a JSON export may not survive saving. Export FBX or GLB for permanent assets ([[Blender to Roblox Export]]).
