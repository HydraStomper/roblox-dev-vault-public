---
type: note
tags: [models, styles, packs, analysis]
status: active
---

# Pack Analysis Checklist

What to measure and write down whenever the owner sends a new asset pack, so every style note has the same fields. The result is a style note (template: `05 Templates/Style`) and a row in [[Style Index]]. New styles then join [[Style Selection Round]] automatically.

## 1. Get the files in
1. Unzip into `06 Attachments/packs/<name>/` (`source/` for models, `textures/` for images).
2. Open the model in Blender (or Studio for Roblox places). Render or screenshot a clear preview into `06 Attachments/styles/`.
3. Check the license and note it (or note that it is unknown).

## 2. Measure (Blender)
Run this on the imported objects. It was run on 42 objects and returned counts correctly.

```python
import bpy, mathutils
def pack_report(objs=None):
    dg = bpy.context.evaluated_depsgraph_get()
    objs = objs or [o for o in bpy.context.scene.objects if o.type == 'MESH']
    tris = 0; per = []; mats = set(); imgs = set(); uv = 0
    mn = mathutils.Vector((1e18,)*3); mx = mathutils.Vector((-1e18,)*3)
    for o in objs:
        eo = o.evaluated_get(dg); me = eo.to_mesh()
        t = sum(len(p.vertices) - 2 for p in me.polygons); tris += t; per.append((o.name, t))
        if me.uv_layers: uv += 1
        for ms in o.material_slots:
            if ms.material:
                mats.add(ms.material.name)
                if ms.material.use_nodes:
                    for n in ms.material.node_tree.nodes:
                        if n.type == 'TEX_IMAGE' and n.image: imgs.add(n.image.name)
        for c in o.bound_box:
            w = o.matrix_world @ mathutils.Vector(c)
            mn = mathutils.Vector((min(mn[i], w[i]) for i in range(3))); mx = mathutils.Vector((max(mx[i], w[i]) for i in range(3)))
        eo.to_mesh_clear()
    per.sort(key=lambda x: -x[1])
    return {'objects': len(objs), 'triangles': tris, 'materials': len(mats), 'images': sorted(imgs), 'objects_with_uvs': uv,
            'size': [round(mx[i]-mn[i],3) for i in range(3)], 'heaviest': per[:5],
            'animated': any(o.animation_data for o in objs)}
print(pack_report())
```

Write down: object count, total triangles, heaviest objects, materials, images and sizes, how many objects have UVs, overall size, animation yes or no.

## 3. Read the style
Answer each question in words, from the preview and the numbers:
- **Family:** flat-color low poly, hand-painted, voxel and pixel, cartoon part-based, glossy, or a new family (add it to the index).
- **Shapes:** silhouette, curve vs facet, bevels, proportions (chunky? slim?).
- **Shading:** flat or smooth; outlines; gloss level.
- **Color:** the palette (get base colors from the materials, or sample the texture), how many accent colors, gradients or flat.
- **Materials and textures:** none, shared palette, pixel atlas, painted atlas, full PBR; texture sizes.
- **Construction:** how many parts per object, which parts are separate, how pieces connect, how details are made (geometry vs texture).
- **Scale:** object sizes and units (FBX often uses cm; convert to studs, see [[Budgets and Scale]]).
- **Quality notes:** what is over-modeled for Roblox, what would not import (over 20k triangles per mesh, [[Budgets and Scale]]).

## 4. Write the note
Use the template sections: Summary, Source files, How it looks, Palette and texture, Shape language, Construction (measured), Scale, Roblox adaptation notes, What to avoid, Prompt line, Gaps. Fill every section; put anything unknown under **Gaps** instead of guessing.

## 5. Update the vault
1. Add a row to [[Style Index]] (family, type, measured triangles, textures, note link) and pick genres under "Quick picks".
2. Add the pack to [[Asset Pack References]].
3. Add a per-style row to [[Smasher Build Recipes]] only if the example prop was rebuilt in the new style, and add the new style to future [[Style Selection Round]] layouts.
4. If the pack teaches a new technique or rule, add it to [[Modeling Rules and Techniques]] (or the right area note).

## 6. Double-check
- [ ] All numbers came from the measurement, not from memory.
- [ ] Preview image is saved and embedded in the note.
- [ ] Prompt line works as a standalone instruction.
- [ ] Gaps list is honest.

Related: [[Models and Building]], [[Asset Pack References]]
