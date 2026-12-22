---
type: note
tags: [models, studio, parts, building]
status: active
---

# Studio-Native Building

Building a model directly from Parts in Studio, without Blender. Good for blockouts, simple props, and styles made of chunky shapes ([[Cartoon Furniture]], flat-color low poly). Use Blender and meshes for anything with curves, many copies, or hero detail ([[Asset Creation Workflow]]).

## When to use Parts instead of meshes
| Use Parts | Use meshes |
|---|---|
| Blockouts and prototypes | Final hero props |
| Boxy or cylindrical objects (walls, crates, shelves, machines) | Organic or curved shapes |
| Things players will resize in-game | Anything copied hundreds of times (shared MeshId) |
| Quick color experiments | Soft bevels and smooth silhouettes |

Roblox's own rule stays: meshes over unions for final assets ([[Models and Building]]). Unions are fine for prototyping, but they are heavy and can be unreliable.

## Rules for part-built models
1. **Chunky shapes.** Few, bold parts. No tiny parts that cannot be seen from play distance.
2. **Flat colors and `SmoothPlastic`.** Use the style's palette ([[Texturing and Color Workflow]]). No textures unless the style needs them.
3. **Soft edges without meshes.** Use cylinders and balls for rounded corners, and a slightly smaller part inset on top of a larger one for a "bevel" look. Wedges and corner wedges for slopes and roofs.
4. **No overlaps or z-fighting.** Never leave two parts sharing a face. Offset or size them so faces do not coincide (a gap of 0.02 to 0.05 studs, or a part fully inside another and hidden).
5. **Merge when you can.** Many parts cost draw calls. Join static pieces that share a material into one mesh later, or reduce the part count.
6. **Group and name.** One `Model` per object, a clear name per part, `PrimaryPart` or pivot set ([[Functional Model Rules]]).
7. **Anchor and set collision** by model type ([[Functional Model Rules]]).
8. **Build on a grid.** Use Studio's snapping (move and rotate increments) so parts line up and repeat cleanly.
9. **Check scale** with a character dummy ([[Budgets and Scale]]).

## Making it from code
A small helper makes consistent parts quickly. This sketch has not been run in this vault yet; test it before relying on it.

```lua
local function part(parent, name, size, cframe, color, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then p.Shape = shape end -- Enum.PartType.Cylinder / Ball
	p.Parent = parent
	return p
end
```

Rules for code builders: create all parts inside one Model, parent the Model last, build large sets in chunks with `task.wait()` so Studio does not freeze, and name every part.

## Moving to a mesh later
When a part-built model needs to be final: export it or rebuild it in Blender with [[Blender Builder Library]], then import with the 3D Importer ([[Blender to Roblox Export]]). Keep the part-built version as the reference for size and pivot.

Related: [[Modeling Rules and Techniques]], [[Category Recipes]], [[Budgets and Scale]]
