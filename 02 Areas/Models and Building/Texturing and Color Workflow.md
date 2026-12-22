---
type: note
tags: [models, texturing, color, baking, materials]
status: active
---

# Texturing and Color Workflow

## 1. Pick the color method by style
| Method | Use for | Cost | Styles in the vault |
|---|---|---|---|
| Part `Color` (one flat color per part) | flat-color low poly, cartoon part-based, anything split by material | cheapest, built-in materials | Low Poly Kitchen/Tavern/Hex, Cartoon Furniture, our JSON exports |
| Vertex colors | smooth color variation on one mesh with no texture | cheap, needs a pipeline that keeps them | Glossy Soft 3D (burger path) |
| One shared palette or gradient texture | many props sharing one material, painted gradients | one texture, one draw call | Hex Island (shared gradient palette), Crystal (painted gradient), Kenney Low Poly (flat + ramp pairs) |
| Pixel atlas (small, crisp) | voxel and pixel | tiny texture | Voxel Pixel Items |
| PBR set (SurfaceAppearance) | hero props that need metal, roughness, normals | heaviest | Magic Ring (full PBR at 4096), Fantasy Tavern (atlases + normal + AO) |

Decide this before modeling, since it sets how the UVs and materials are built.

## 2. Roblox texture facts
- Textures up to 4096 x 4096. Suggested size: 256 for about 5 studs, 512 for about 10, 1024 for about 20.
- PBR maps: albedo (RGB), normal (RGB, OpenGL, tangent space), roughness, metalness, emissive mask (single-channel grayscale).
- **One UV set per mesh**, all UVs inside 0 to 1. Overlapping UVs are allowed (useful for palettes and repeated parts).
- One material per mesh. Split a model by material or put all colors in one texture.
- Apply with `TextureID`, or a `SurfaceAppearance` child, or a `MaterialVariant`.

## 3. Shared palette workflow (best for many low-poly props)
1. Make one small palette image (for example 64 x 64) with the style's colors and gradients.
2. For each part, unwrap and move its UV island onto the color it needs. Faces can be tiny and overlap.
3. Export all props with this one texture. One material, one draw call across the set.
4. To recolor a prop, move its UVs onto a different swatch.
5. For soft baked gradients without extra geometry, use the Kenney layout ([[Kenney Low Poly]]): every colour gets two columns, a flat swatch and a vertical ramp of the same hue. The ramp is light at the top and darker at the bottom, with a slight hue shift, and the bottom keeps about 0.54 of the top's brightness. Squeeze a face's UVs into one point for a flat colour, or stretch them up the ramp (top of the part to the light end) for a gradient. One 512 x 512 image holds 3 to 4 bands of 16 columns.

## 4. Baking high detail to low poly (standard workflow, not run in this vault yet)
1. Keep the high-detail model (subdivision on) and a low-poly copy with clean UVs.
2. In Cycles: select high then low (active), enable "Selected to Active", bake Diffuse color and Normal (and AO if used).
3. Apply the baked maps to the low-poly copy and check it against the high model in the same lighting.
4. Export the low-poly mesh and use the maps in a SurfaceAppearance.
5. Use this only for hero props. Flat styles do not need it.

## 5. Getting color to look right in Studio (what we found)
- Studio lighting is bright and washes colors out. Light pastel colors turned almost white.
- Using the **raw linear** Base Color values from Blender (no gamma conversion) looked correct in Studio for our builds. Gamma-corrected colors looked pale.
- Do not trust a Blender render for final color. Check the model in Studio under the game's actual lighting.
- If it still looks washed out: darken the value and increase saturation slightly, or adjust the place's lighting, not each model.

## 6. Gloss and material feel in Studio
- Start with `SmoothPlastic` and the part Color. Add shine only where the style needs it.
- For PBR, use roughness maps instead of faking gloss with colors.
- Soft, not wet: in Blender, roughness about 0.5 and clear coat about 0.1 on large surfaces ([[Modeling Rules and Techniques]]). The look in Studio comes from the material and lighting, not the Blender clear coat, so check there.

## 7. What does not survive export (current JSON path)
- Gradients driven by world coordinates, outline shells (backface-culled solidify), clear coat and subsurface are lost. Bake gradients to vertex colors or a palette texture. Rebuild outlines as a separate dark part, or use a texture.

Related: [[Budgets and Scale]], [[Blender to Roblox Export]], [[Modeling Rules and Techniques]], [[Style Index]]
