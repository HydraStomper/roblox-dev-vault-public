---
type: note
tags: [models, roblox, export, blender, studio]
status: active
---

# Blender to Roblox Export

Method for getting a Blender asset into Studio. It writes the mesh from Blender into Studio without FBX import or uploads.

## Steps
1. **Prepare in Blender.** Subsurf levels to 0 for export. Triangulate. Skip helper objects (outline shells, lights, labels).
2. **Split by material.** One MeshPart per object per material. Color goes on the part (`Part.Color`), not on vertex colors. Brighten each Blender color before use (see **Colors** below).
3. **Convert coordinates.** Blender (x, y, z) to Roblox (x, z, -y), multiplied by a scale (2.6 studs per Blender unit). Center the asset on the base center (disc center) so the origin is the same for every part.
4. **Write JSON** to `%TEMP%\burger_export\<name>.json`: per part `name`, `color` (raw linear RGB), `v`, `n`, `f`.
5. **Serve** with a small HTTP server on `127.0.0.1:8765`. Start it from Blender with a thread (`socketserver.TCPServer` plus `SimpleHTTPRequestHandler`), and shut it down when done.
6. **Build in Studio** with `execute_luau` (Edit mode): `HttpService:GetAsync` the JSON, then for each part:
   - `AssetService:CreateEditableMesh()`, `AddVertex` for every vertex, `AddTriangle` for every face.
   - `AssetService:CreateMeshPartAsync(Content.fromObject(em))`.
   - `Anchored = true`, `Color = ...` (brightened, see **Colors**), `Material = SmoothPlastic`.
7. **Position.** Set every part of one asset to **the same Position** (the asset origin). The mesh origin is the Blender origin, so the parts assemble correctly. Do NOT place by bounding-box center. That scatters the parts.
8. **Chunk the work.** One style or asset per call, `task.wait()` between them, to avoid freezing Studio.
9. **Verify** with a viewport capture from a raised camera.

## Making it permanent (do this for anything that ships)
Editable-mesh parts built from JSON have no uploaded mesh asset, so they may not survive saving or publishing. Use one of these:

**A. FBX through the 3D Importer (official route, from Roblox docs)**
1. Blender: Scene > Units > Unit System = None, rotation in degrees.
2. File > Export > FBX (or glTF 2.0). Include: Limit to Selected Objects. Transform: Forward = Z Forward, Up = Y Up. FBX only: Apply Scalings = FBX Unit Scale. Path Mode = Copy with Embed Textures if you have textures. Armature: turn off Add Leaf Bones. Bake Animation off unless exporting animation.
3. Studio: File > Import 3D (3D Importer). General: enable Import Only as a Model to group several parts, enable Upload to Roblox to get asset IDs, set Creator (yourself or the group). Enable Insert Using Scene Position. Transform: World Forward = Front, World Up = Top. Geometry: Scale Unit = Stud.
4. Check scale and pivot in Studio. The MeshIds are now permanent and reusable.
- **Tested 2026-11-12 (Alexandria city kit, Blender 5.1 FBX exporter defaults):** Import 3D read the file as centimetres, 100 times too big (File Dimensions showed 25,281 studs for a 253-stud kit). Setting **Scale Factor 0.01** fixed it. Blender (x, y, z) arrived as Roblox (-x, z, y). Put a small marker mesh at each piece's origin before export; after import, its position gives the piece's pivot.
- `CollisionFidelity` could not be set from an `execute_luau` script (no error, no change). Mark only walkable or blocking parts as collidable and add invisible box colliders where a mesh's own shape would be wrong (a kerb mesh holding both road edges).

**B. Upload from the existing editable mesh (tested 2026-10-25, Make a Burger: 123 meshes)**
`AssetService:CreateAssetAsync(editableMesh, Enum.AssetType.Mesh, { CreatorId = ..., CreatorType = ..., Name = ..., Description = ... })` returns `Enum.CreateAssetResult.Success` plus the new asset ID, with no dialog, in about 2-3 seconds per mesh. It works from `execute_luau` in the Edit DataModel.
- Then `AssetService:CreateMeshPartAsync(Content.fromAssetId(id))` gives a permanent MeshPart right away. Its Size is the mesh's bounding box, so center each mesh on its box before upload and store the offset for placing it.
- Upload identical meshes once (hash the centered vertices) and reuse the ID.
- Work in batches of 8. The `execute_luau` call times out after about a minute; a batch of 15 once hung, and Studio closed both open places (Make a Burger, 2026-10-26).
- Write every returned ID to a file at once. A lost ID means a duplicate upload.
- Keep one MeshPart template per mesh in `ServerStorage.MeshLibrary` with the id in an `AssetId` attribute. After a crash, read the ids back from the templates in the reopened place before uploading again.
- Another place that needs the same models (a lobby) rebuilds its templates from the stored ids only, with uploading switched off. It never uploads.
- Then assemble each model with an invisible Root at its base centre as the pivot, so `PivotTo(cf)` stands it on `cf`.
- Uploads are permanent assets on the owner's account: ask first.

**C. Textured and vertex-coloured uploads (tested 2026-11-05, Shear the Sheep)**
- Use the same `CreateAssetAsync` route, with `AddUV` / `SetFaceUVs` and `AddColor` / `SetFaceColors`. UVs and vertex colours both survive the upload.
- In a group-owned place, set `CreatorType = Enum.AssetCreatorType.Group` and the group id, or the assets will not load there.
- `MeshPart.TextureID` shows texture x vertex colour. `Part.Color` then does nothing, and texture alpha is ignored.
- Vertex colours alone: `Part.Color` multiplies over them. Set it to white for true colours.
- A tint on a texture needs `SurfaceAppearance`: `ColorMap` plus `Color`. One wool texture can then take any colour.
- Swappable skins at runtime: keep the part on `TextureID`, and hold a SurfaceAppearance on a grey copy of its texture in ReplicatedStorage. A server script clones it onto the part and sets `Color`. It overrides `TextureID`, and destroying it brings the plain texture back. Tested on live tools and wagons, 2026-11-05. See [[Hand-Painted Toy Look]].
- Images: `AssetService:CreateEditableImage`, `WritePixelsBuffer`, then `CreateAssetAsync(img, Enum.AssetType.Image, ...)`. Serve raw RGBA from Blender: `HttpService:GetAsync` returns binary safely, 4 MB per 1024 texture included.
- A background loop that uploads one item at a time with a short wait was stable over 100+ uploads at about 3 seconds each. Post every id back to a file at once.
- Build the upload list from what current models use. A list merged across test runs re-uploads stale meshes.

## Official limits (Roblox mesh specifications)
- Individual meshes cannot exceed **20,000 triangles**.
- Geometry must be watertight, no zero-thickness meshes, quads where possible.
- Our own working budget is lower: about 7k triangles for a whole hero asset, 1 to 2k per part ([[Modeling Rules and Techniques]]).

## Colors
Blender stores colors as linear values; Roblox reads `Color3` as sRGB. The two extremes both look wrong in a real play test:
- **Raw linear values look too dark.** Mid tones come out burnt or muddy: buns looked burnt and raw meat looked maroon (Make a Burger, 2026-10-25).
- **Full gamma correction (`c^(1/2.2)`) looks washed out** under Studio's bright lighting.
- **Use `c^(1/1.6)` per channel.** A side-by-side test in game picked it: golden buns and fresh red meat, still bright and saturated, and closest to the Blender renders the owner picked from. Examples: `(0.745, 0.323, 0.068)` becomes `(0.83, 0.49, 0.19)`; `(0.479, 0.032, 0.042)` becomes `(0.63, 0.12, 0.14)`.
- **Big flat surfaces still need calmer, hand-picked colors.** A floor or counter front in a pure kit red or orange glares across the whole screen. Make a Burger uses `RGB(214, 72, 64)` for the floor red and `RGB(240, 168, 60)` for the counter front.
- **Glass:** the `Glass` material with partial transparency reads as nearly opaque. Use SmoothPlastic at about 0.8 transparency where players must see through, such as a customer in a car.
- Always judge colors in a live play test, not in Blender or in the Edit viewport.

## Gotchas
- Budget: about 7k triangles for a whole hero asset worked; 19k was too heavy.
- Exploded view: store each part's assembled position in an attribute `AssembledPosition`.
- Backface outlines and world-axis gradients are lost. Bake into a texture if needed.
- HTTP requests must be enabled in the place for `GetAsync`.
- **Persistence:** editable-mesh parts have no uploaded mesh asset. They may be lost when the place is saved or published. For a permanent asset, export FBX/GLB and import through the 3D Importer, or upload the mesh.

Code: [[Blender Builder Library]]. Related: [[Modeling Rules and Techniques]], [[Modeling Pipeline]], [[Asset Creation Workflow]], [[Performance]]
