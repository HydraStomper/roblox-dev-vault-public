---
name: stylized-low-poly
description: Build stylized low poly game models and whole maps in Blender through the Blender MCP, in the owner's reference style (chunky hand-made shapes in Painted, Ink, Facet or Clean looks), then check, bake and export them for Roblox. Use this whenever the owner asks for a 3D model, prop, item, weapon, tool, building, tree, rock, terrain, island, level or map for a game, or says low poly, stylized, hand painted, Blender, asset or model, even if they only name the object ("make me a treasure chest", "I need a forest map", "add a cannon"). Ready builders exist for sword, potion, chest, barrel, staff, gem, statue, shield, mushroom, house, lantern, coin, wizard hat, skull, tree, floating island, cannon, book, crystal tower and portal, plus village and sky island maps.
---

# Stylized Low Poly

Makes game-ready models and maps in Blender in one style family: chunky, hand-made shapes with a few triangles, a strong silhouette and bold colour. Everything is built by code through the Blender MCP, so a model can be rebuilt in another look or colour in seconds.

This vault's audience is kids of all ages on low-end phones, so every model reads at a glance and stays light.

## Before you build

1. Read the vault notes that apply: `02 Areas/Models and Building/Modeling Rules and Techniques.md`, `Model QA Checklist.md`, `Functional Model Rules.md`. They set the standards this skill follows.
2. Read [references/style-guide.md](references/style-guide.md) before any new shape. It holds the style rules. The owner's reference images are in `06 Attachments/styles/stylized-low-poly/`; open them when judging a result.
3. Never touch the owner's game "Loot The Luggage".

## Load the toolkit

Blender must be open with the MCP add-on. This machine has no system Python, so all Python runs inside Blender through `execute_blender_code`.

```python
import bpy, os
ROOT = r"C:\Users\PC\Documents\Roblox Dev Vault\.claude\skills\stylized-low-poly\scripts"
ns = {}
for f in ('slp_core', 'slp_assets', 'slp_maps'):
    exec(open(os.path.join(ROOT, f + '.py'), encoding='utf-8').read(), ns)
bpy.app.driver_namespace['slp'] = ns      # survives between MCP calls
```

Later calls start with `ns = bpy.app.driver_namespace['slp']`. Reload after editing a script. `result` must be a dict or the call reports an error.

Check first what is open with `get_objects_summary`. If the scene holds the owner's work, work in a new file. `clear_scene()` deletes everything in the scene, so use it only on a blank file. Rebuilding an asset replaces only that asset's own collection.

## The workflow

**1. List what is needed.** One line per model: what it is and what it does in the game. For a game, this is the model list from the Game Creation Process.

**2. Let the owner pick the look.** Style belongs to the owner. Build each model in all four looks, then show one labelled sheet per look, or per model when there are few:

```python
assets = [ns['ASSETS'][k]('painted') for k in ('chest', 'barrel')]
ns['later'](lambda: ns['sheet'](assets, r"C:\...\sheet.png", cols=5))
```

| Look | Reads as | Matches the references |
|---|---|---|
| `painted` | hand-painted, soft gradient, worn light edges | sword, camp set, painted chest |
| `ink` | carved cartoon wood, dark lines, bold grain | wooden furniture set |
| `facet` | hard flat facets, flat colour, no texture | vegetables, dark diorama |
| `clean` | smooth toy-like colour, thin light edge | tools, foliage, big prop set |

These four looks stand in for the vault's full Style Selection Round when the owner has asked for this style, because the family is already chosen. If the request names no style, or the game already uses other vault styles, ask whether to use this family or run the full round. Mixing is allowed: one look's shapes with another palette through `pal=`. Do not start final builds until the picks are in, and record them in the project note under "Style choices".

**3. Build.** Every builder has the same shape:

```python
a = ns['ASSETS']['chest']('painted', seed=2, pal={'iron': 'gold'})
```

`seed` changes the hand-made wobble so copies do not look stamped. `pal` swaps colours and keeps the shapes. For something not in the list, write a new builder: see [references/new-assets.md](references/new-assets.md).

**4. Check, fix, repeat.** Never show a model that has not passed.

```python
q = ns['qa_report'](a)      # q['ok'] must be True
```

It tests part overlaps, watertight meshes, triangle budget, centring and names. Then look at it: render `ns['three_views'](a, path)` and open the image with Read. The numbers cannot tell you a sword looks wrong. Fix the builder, not the mesh, then rebuild, so the fix lasts. Compare to the reference images, and ask whether a kid would name the object in one second.

**5. Show the owner** the labelled sheet with what passed and what was not tested. Save it into `06 Attachments/` as well.

**6. Bake and export.** Only after the pick:

```python
ns['later'](lambda: (ns['bake_asset'](a), ns['export_asset'](a, r"C:\...\export")))
```

`bake_asset` paints the whole look into one texture, sized from the model. A baked model looks the same as the live one, so judge the look first. `facet` skips the bake: it exports flat colours, one mesh per colour. Then follow [references/roblox-handoff.md](references/roblox-handoff.md). Uploads are permanent assets on the owner's account, so ask first.

## Maps

```python
m = ns['village_map']('painted', seed=2)       # closed valley: tunnel road, plaza, homes, portal
m = ns['sky_islands_map']('facet', seed=1)     # open sky: islands, rope bridges, loot
ns['later'](lambda: ns['map_view'](m, r"C:\...\map.png"))
```

Each prop is built once and every copy shares its mesh, as Roblox copies share a MeshId. For a new map layout, read [references/maps.md](references/maps.md). Keep the owner's standing map rule: on a closed map the player never sees past the edge, and roads leave through dark tunnels.

## Blender MCP behaviour

- **The first render with these materials can take several minutes** while the graphics card compiles its shader. The MCP call times out and Blender stops responding, but it is working. After that a model renders in about 3 seconds. Do not retry; wait for the file.
- **Wrap anything long in `ns['later'](fn)`.** The call returns at once and the work runs after. Blender stays busy, so wait for the output file on disk with PowerShell instead of calling Blender. Errors land in `bpy.app.driver_namespace['slp_error']`.
- `sheet` renders each model in its own cell, framed from its real bounds, so nothing crops and a coin can sit beside a tower.

## Be honest in reports

Say what was checked and how. Passing `qa_report` means the mesh is sound, not that it looks good; say you looked at it. Blender colours are not Roblox colours: Studio lighting changes them, so the final judgement is a play test on the game's lighting. See the tested and untested list in [references/roblox-handoff.md](references/roblox-handoff.md).

## Reference files

| File | Read it when |
|---|---|
| [references/style-guide.md](references/style-guide.md) | Before any new shape, or when a model looks off |
| [references/new-assets.md](references/new-assets.md) | The object has no builder yet |
| [references/toolkit.md](references/toolkit.md) | You need a shape helper, material kind or colour name |
| [references/maps.md](references/maps.md) | Designing a map layout |
| [references/roblox-handoff.md](references/roblox-handoff.md) | Moving models or maps into Studio |
