---
type: note
tags: [models]
status: draft
---

# Modeling Pipeline

1. **Blockout** in Studio with plain parts (check scale and flow).
2. **Model** in Blender (or similar). Keep clean topology and sensible UVs.
3. **Export** as FBX/GLB. Apply transforms, correct orientation, single material where possible.
4. **Import** with the Asset Manager / 3D Importer. Verify scale, pivot, collision.
5. **Texture** with SurfaceAppearance (ColorMap, NormalMap, RoughnessMap, MetalnessMap).
6. **Test** in-game on mobile and check memory/triangle counts.
7. **Version.** Save source `.blend` files outside Roblox with a naming scheme `Asset_v001`.

For building props in a vault style and exporting to Studio without FBX, see [[Asset Creation Workflow]] and [[Blender to Roblox Export]].

Related: [[Models and Building]], [[Performance]]
