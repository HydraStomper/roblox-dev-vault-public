---
tags: [roblox, assets, importing]
---
# Importing Assets into Roblox

How to get the textures, models, icons and rigs from `13 Assets` (or anywhere else) into Roblox Studio.

## Before you upload anything
- Everything you upload is checked by Roblox moderation. Uploads can take a few minutes to show up.
- Only upload assets you have the right to use. Everything in this vault's `13 Assets` folder is CC0 (free for anything). See [[Credits and Licenses]].
- Studio menus move between versions. If a button isn't where this note says, search for it in Studio or check the Creator Docs.

## Images and icons
**Uploading**
- Easiest: open the **Asset Manager**, then use **Bulk Import** (or drag files in) to upload many PNGs at once. Each becomes an image with an `rbxassetid://` id.
- Then set `ImageLabel.Image` / `ImageButton.Image` to that id.

**Icons in this vault**
- `Icons/Keyboard Keys` and `Icons/Ranks` come as PNG and SVG. Upload the **PNG**. Use the `_4x` version when there is one so it stays sharp on big screens.
- Keep icons square and set `ScaleType` to `Fit` so they don't stretch. See [[UI Scale and Anchor Points]].
- Show key icons only to keyboard players and controller icons only to controller players. See [[Console and Controller UI]].

## Textures (Poly Haven)
Each folder in `Poly Haven/Textures` has up to four maps:

| File ends in | Goes into |
|---|---|
| `_color_1k.jpg` | `ColorMap` |
| `_normal_1k.jpg` | `NormalMap` (OpenGL-style, which is what Roblox uses) |
| `_roughness_1k.jpg` | `RoughnessMap` |
| `_metalness_1k.jpg` | `MetalnessMap` (only some textures have one) |

**On one MeshPart:** add a `SurfaceAppearance` inside the MeshPart and set the four maps. SurfaceAppearance only works on MeshParts.

**On lots of parts (floors, walls, terrain):** make a `MaterialVariant` inside `MaterialService`:
1. Set `BaseMaterial` (for example `Slate` for a stone texture).
2. Set the same four maps.
3. Set `StudsPerTile` so the pattern is the right size (try 8 to 16 to start).
4. Set the part's `Material` to the base material and `MaterialVariant` to your variant's name.

1k textures are enough for Roblox. Bigger files take more memory on phones. See [[Performance and Streaming]].

## Models (Poly Haven glTF)
Each folder in `Poly Haven/Models` has a `.gltf` file, a `.bin` file and a `textures` folder. Keep them together.
1. In Studio, open the **3D Importer** (Import 3D) and pick the `.gltf` file.
2. Check the preview and the warnings, then import.
3. If the import fails or the textures are missing: open the model in Blender (File > Import > glTF), then export as `.fbx` and import that instead.
4. Scale it to your game. Check it against a character, not the grid.

These models are realistic scans and props. For a cartoony Roblox style, simplify them in Blender or use low-poly kits instead. See [[Importing Models]].

## Kenney kits (low-poly)
- Each kit has `Models/FBX format` and `Models/GLB format` (Nature Kit: `GLTF format`). Import the `.glb` (or `.fbx`) with the 3D Importer. The colors come from one small `colormap.png` texture inside the `Textures` folder, so keep it next to the models.
- Look at `Preview.png` and the `Previews` folder to find the piece you want before importing.
- Kenney models are small. Scale them up to fit your characters after import.

## Sounds (Kenney)
- The sound packs are `.ogg` files. Upload them through the **Asset Manager** or the Creator Hub like images; Roblox accepts `.ogg` and `.mp3`. Audio uploads are moderated and have limits, so check the Creator Docs for the current rules.
- Put the id in a `Sound` object's `SoundId`. See [[Sound Effects and Music]].

## Skies (HDRIs)
- The `.hdr` files are 360° skies for **Blender renders and thumbnails**. They make lighting in renders look real.
- A Roblox `Sky` object needs **six square images** (one per side of a cube). Roblox does not take a `.hdr` directly.
- To use one in-game, convert it to six cube faces with an HDRI-to-cubemap tool or in Blender, upload the six images, and set `SkyboxBk`, `SkyboxDn`, `SkyboxFt`, `SkyboxLf`, `SkyboxRt` and `SkyboxUp`.
- Lighting and atmosphere settings: [[Lighting]] and [[Lighting Presets]].

## Rigs (Deep Dives/Rigs)
- The rigs come as `.blend` (open in Blender), `.fbx` and `.glb`.
- Import the `.fbx` through the 3D Importer as a rig. Make animations for it in the Animation Editor: see [[Animation Editor Basics]] and [[Rigs R6 vs R15]].

## Blender Asset Scripts
- `07 Maps and Building/Deep Dives/Blender Asset Scripts` has Python scripts that **build models inside Blender**.
- They only run if you open them in Blender's **Scripting** tab and press Run. Nothing runs by itself.
- Read a script before you run it. That's a good habit with any script from the internet.

## Toolbox / Creator Store models
- Free models can hide scripts, including ones that give other people control of your game.
- After inserting one, search inside it for `Script`, `LocalScript` and `ModuleScript`. Delete any you didn't expect. See [[Common Exploits and Fixes]].

## Related
- [[Assets Index]]
- [[Importing Models]]
- [[Credits and Licenses]]
- [[Lighting Presets]]
- [[Performance and Streaming]]
