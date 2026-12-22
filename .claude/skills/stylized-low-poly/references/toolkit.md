# Toolkit reference

Everything is in `scripts/`: `slp_core.py` (shapes, materials, QA, render, bake, export), `slp_assets.py` (builders), `slp_maps.py` (maps). Read the source when a signature matters; each function has a one-line docstring.

## Ready builders

`ns['ASSETS'][key](look, seed, pal)`. Sizes are in studs at the default scale. A Roblox character is about 5.4 studs tall.

| Key | Model | Category | Tris | Size, studs (w, d, h) | Separate parts | Marks |
|---|---|---|---|---|---|---|
| `sword` | Medieval Sword | hero | 3,422 | 3.1, 0.9, 5.9 | Blade, Guard, Grip | Grip |
| `potion` | Fantasy Potion | small | 674 | 3.0, 3.3, 3.7 | Bottle, Cork | |
| `chest` | Treasure Chest | furniture | 2,256 | 4.3, 3.2, 3.2 | Body, Lid | Hinge |
| `barrel` | Wooden Barrel | small | 1,484 | 2.8, 2.9, 3.2 | Barrel | |
| `staff` | Magic Staff | hero | 772 | 2.4, 2.1, 6.9 | Staff, Head, Crystal | Grip, Crystal |
| `gem` | Crystal Gem | small | 46 | 3.4, 3.4, 2.8 | Gem | |
| `statue` | Temple Statue | hero | 1,848 | 11, 11, 15.9 | Statue, Orb | Orb |
| `shield` | Medieval Shield | hero | 1,356 | 3.9, 1.3, 4.7 | Shield, Handle | Grip |
| `mushroom` | Cartoon Mushroom | small | 820 | 4.6, 4.7, 4.8 | Mushroom | |
| `house` | Fantasy House | building | 12,062 | 19, 17.2, 26.1 | House, Door, Roof | Hinge, Doorstep |
| `lantern` | Vintage Lantern | small | 424 | 2.7, 2.4, 4.4 | Lantern | Light |
| `coin` | Treasure Coin | small | 376 | 3.2, 0.9, 3.1 | Coin | Centre |
| `wizard_hat` | Wizard Hat | small | 896 | 5.6, 5.7, 4.9 | Hat | |
| `skull` | Skull | small | 1,342 | 3.8, 4.7, 4.4 | Skull, Jaw | Jaw |
| `tree` | Stylized Tree | nature | 678 | 10, 9.6, 9 | Trunk, Canopy | |
| `island` | Floating Island | terrain | 4,778 | 18.7, 15, 14.3 | Island, Decor | Top |
| `cannon` | Medieval Cannon | furniture | 1,900 | 8, 4.5, 4 | Barrel, Carriage, WheelL, WheelR | Muzzle, Axle |
| `book` | Magic Book | small | 1,020 | 3.4, 3.5, 1.1 | Book | |
| `crystal_tower` | Crystal Tower | building | 1,714 | 17.5, 17.8, 26.6 | Tower, Crystal | Door, Crystal |
| `portal` | Fantasy Portal | building | 2,052 | 13.8, 6.3, 12.4 | Portal, Swirl | Trigger |

Map pieces: `boulder`, `bush`, `tunnel_gate`, `bridge(L=, W=, sag=, rise=)`.

Extra options: `tree(kind='pine', H=3.0)`, `island(R=3.0)`. Scale a whole model with `Asset(..., scale=2.0)` inside its builder, or with `s=` when placing it on a map.

## Asset

```python
a = Asset(name, look='painted', category='hero', seed=1, wonk=1.0, pal=None, scale=1.0)
a.add(part, bm, color, kind, smooth=None, grain='Z', noedge=False, paint=None, top=None, recess=None)
a.touch('A', 'B')       # declare a designed contact
a.mark('Grip', point)   # a named point for the game
a.finish()              # builds everything; returns a
a.tris(); a.size(); a.place(x, y)
```

`smooth=None` follows the look, True or False forces it, and `facet` is always flat. `wonk=0` keeps vertices exact: terrain uses it.

## Render and QA

| Call | Does |
|---|---|
| `qa_report(a)` | dict with `ok`, `tris`, `budget`, `overlaps`, `open_edges`, `off_centre`, `bad_names`, `size_studs` |
| `sheet(assets, path, cols, cell, samples, pitch, yaw, names)` | labelled review grid, every model framed from its bounds |
| `three_views(a, path)` | side, other side, top |
| `stage(bg, samples, res, floor)` | the studio lights and world |
| `camera_fit(objs_or_pts, pitch, yaw, margin)` | orthographic camera framed on real bounds. Pitch 0 looks straight down |
| `render(path)` | render to PNG |
| `later(fn)` | run after the MCP call returns |
| `bake_asset(a, size=None)` | one texture for the model |
| `export_asset(a, folder)` | FBX, PNG, mesh JSON and manifest |

## Colours

Names in `PALETTE`. Woods: `wood`, `wood_light`, `wood_dark`, `wood_red`, `wood_pale`, `bark`, `bark_dark`. Metals: `iron`, `iron_dark`, `steel`, `silver`, `gold`, `gold_dark`, `bronze`, `copper`. Stone and earth: `stone`, `stone_dark`, `stone_warm`, `sand`, `dirt`, `bone`, `clay`, `plaster`. Plants: `grass`, `grass_dark`, `leaf`, `leaf_lime`, `moss`, `autumn`, `blossom`. Paint: `red`, `red_dark`, `orange`, `yellow`, `green`, `teal`, `blue`, `blue_dark`, `purple`, `purple_dark`, `pink`, `white`, `cream`, `black`, `leather`, `parchment`. Glow: `glow_blue`, `glow_purple`, `glow_gold`, `glow_green`, `glow_pink`, `flame`, `water`. Any `#hex` also works.

## Units

1 Blender unit = 2.6 studs (vault convention). Z up. Roblox axes on export: (x, z, -y).
