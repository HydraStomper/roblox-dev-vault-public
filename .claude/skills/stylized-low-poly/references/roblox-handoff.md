# Moving models and maps into Roblox

The vault note `02 Areas/Models and Building/Blender to Roblox Export.md` is the source of truth for the export routes. This file adds what is specific to this skill. `Functional Model Rules.md` sets collision and properties.

## What export writes

`export_asset(a, folder)`:

| File | For |
|---|---|
| `<Name>.fbx` | the 3D Importer. Holds the parts and, when baked, the texture |
| `<Name>_Albedo.png` | the baked texture, one per model |
| `<Name>_mesh.json` | the vault's JSON route: name, colour, v, n, f, plus uv when baked |
| `<Name>.json` | parts, size in studs, marks in studs from the base centre, texture name |

`export_map(m, folder)` does that once for each unique model, then writes `<Map>_map.json`: every copy with its position, rotation and scale, plus walls and the spawn.

## Which route

**Painted, Ink, Clean (baked):** the mesh needs its UVs and texture, so use the FBX through File > Import 3D with the settings in the vault note. Set Scale Unit = Stud, then check the size against a character. Upload is the owner's step, or ask first and then use the upload route.

**Facet (no texture):** the vault's JSON route works as written. `studio_build_meshparts.luau` builds one MeshPart per colour from `<Name>_mesh.json`, and it applies the `c^(1/1.6)` colour lift. Parts built this way may not survive saving, so upload them for anything that ships.

Set `TextureID` on each MeshPart to the uploaded `_Albedo.png`, or let the importer do it, and keep `Material = SmoothPlastic`. The light and shade are in the texture, so Studio lighting only adds to it.

## Placing a map

1. Keep one finished Model per name in `data.models` inside `ServerStorage.MeshLibrary`, its pivot at the base centre.
2. Serve the manifest on `127.0.0.1:8765` with the vault's `blender_serve_json.py`.
3. Run `scripts/studio_place_map.luau` in Edit mode, with `URL` set to your manifest.

## In game

| Model | Setup |
|---|---|
| `sword`, `staff`, `shield` | Tool with a part named `Handle`; weld the rest, Massless on. Set the grip from the `Grip` mark |
| `chest` | Lid pivots at `Hinge`; tween it. Put the prompt on a small part in front of the lock |
| `house` | Door pivots at `Hinge`. Use a simple invisible collider for the shell. The shell is solid, so an interior needs its own build |
| `tree` | Collider on the trunk only, CastShadow off on small copies |
| `island` | The top needs its own collider; decor stays non-colliding |
| `portal` | `Swirl` spins on the client. Put a touch trigger at the `Trigger` mark |
| `staff`, `crystal_tower` | The crystal floats free so it can bob and spin. Add a PointLight in the crystal colour |
| `lantern` | Add a PointLight at the `Light` mark |
| `cannon` | Wheels turn around `Axle`. Fire effects start at `Muzzle` |
| `skull` | `Jaw` can chatter |
| `coin`, `gem` | Pickups: spin on the client, keep the hitbox bigger than the mesh |
| Glow parts | Roblox has no glow from a texture alone. Use a Neon part or a light where a real glow is wanted, and only if the owner approves the new look |

## Tested and not tested

Tested on 2026-11-04 in Blender 5.1.2, on an RTX 5060:

- All 20 models built in all four looks and passed `qa_report`, 80 of 80: no bad overlaps, watertight, within budget, centred. Each sheet was reviewed by eye.
- `bake_asset` matched the live shader side by side, at 1 to 4 seconds per model.
- One FBX was read back into Blender: both parts, their UVs and the texture came through, and it measured the same as the manifest.
- Both maps built and rendered. `export_map` ran on both: the painted village baked 19 models in 49 seconds and wrote 57.5 MB, and the baked map rendered from its textures matches the live one, except that glow parts lose their light, as a texture cannot emit it.
- The signpost example in `new-assets.md` ran as written.

Not tested yet: importing into Studio, how the colours look under Roblox lighting, `studio_place_map.luau`, and any phone frame rate. Update this list when they are.
