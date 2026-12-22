# Building maps

A map is one walkable ground mesh plus copies of props. Copies share their mesh, as Roblox copies share a MeshId, so a hundred trees cost one tree in memory. Read the vault's `Level and Scene Assembly.md` and `Level Building Checklist.md` first.

## Ready maps

| Call | What it is | Edge |
|---|---|---|
| `village_map(look, seed, size=56, cells=64, border='cliffs')` | closed valley: road from a dark tunnel to a plaza, homes round it, a pond, a tower, a portal at the far end | cliffs all round. `border='buildings'` adds houses shoulder to shoulder |
| `sky_islands_map(look, seed)` | five islands joined by rope bridges, loot on the way, a portal on the last | the drop. The game needs a fall respawn |

The default village measured 9,038 ground triangles and about 121,000 prop triangles across 112 copies of 18 models. Sizes are in Blender units, so 56 units is about 146 studs across. Change `seed` for a new layout of nature; the plan stays the same. Export with `export_map(m, folder)` inside `later()`; the painted village took 49 seconds.

## Design order

1. **Decide the player's path first:** where they spawn, what they see first, second and third, and the goal at the end. Kids follow a road and a bright thing in the distance.
2. **Write the height function:** flat where people walk, hills between, cliffs at the edge.
3. **Paint the ground** by what is under each face: roads, plaza, sand, rock.
4. **Place the story pieces by hand** with `put`: the goal, the landmark, the homes.
5. **Line the paths** with `line_of`.
6. **Scatter nature last** with `scatter`, so it fills what is left. It never stands on a path.
7. **Set the edge:** invisible walls on every side, plus a spawn point.
8. **Render, walk it with your eyes, and fix.** Check the view from the ground too, not only from above.

## Building blocks

```python
m = GameMap('Forest', look='painted', seed=3)
m.area = ((-30, 30), (-30, 30))                    # where scatter may look

a = Asset('Map_Ground_3', 'painted', 'terrain', 3, wonk=0.0)
a.add('Ground', ground_mesh(80, 64, height, 3), 'grass', 'leaf', noedge=True, top='leaf_lime', smooth=False,
      paint=[(lambda c: dpath(c.x, c.y) < 1.5, 'dirt', 'stone')])
a.finish(recentre=False)
m.set_ground(a)                                    # lets put() find the ground height

m.put('statue', 0, 2, rz=180, s=1.0, r=3.4)        # r keeps scatter away from it
x, y = 10, 4
m.put('house', x, y, m.face(x, y, 0, 2), seed=2)   # m.face turns its door to the plaza
m.line_of('lantern', road, 5.2, 2.3, 1.2)          # every 5.2 units, 2.3 to the side
m.scatter('tree', 40, lambda x, y: dpath(x, y) > 2.2, gap=2.2, s=(1.2, 2.0), kind='pine', seed=2)
m.spawn = (0, -20, m.z(0, -20) + 0.2)
m.walls = [(0, -38, 38, 0.5), (0, 38, 38, 0.5), (-38, 0, 0.5, 38), (38, 0, 0.5, 38)]
```

Keyword arguments on `put` and `scatter` go to the builder, and each different set makes its own model: `seed=3` and `seed=4` give two tree shapes. Use a few variants, not dozens.

`poly_dist(path)` returns a distance function for a road. `spline` makes a soft road from a few points. Make the road two cells wider than the player; kids on phones steer badly.

## Owner rules for closed maps

- The player never sees past the edge. Cliffs or buildings run all the way round. Buildings stand shoulder to shoulder with fronts facing in and a solid backdrop behind them.
- A road that leaves goes into a short dark tunnel: `tunnel_gate`, with its front turned into the map. Spawn and despawn traffic behind its black wall.
- Invisible walls on every edge.
- Props never block a path or an interaction point.
- Scale check: a character is about 2.08 Blender units tall. Doors, bridges and gaps must feel right for it. House doors are about 7 studs tall at scale 1.

## Budget

Keep the whole map under the vault's targets and judge it on the low-end phone, not in Studio. Roblox's example target is under 1,000 draw calls and 1,000,000 triangles for a scene on a test device.

- Reuse models. `m.stats()` shows totals.
- Keep each ground mesh under 20,000 triangles. `cells=64` gives about 8,000. For a bigger map, make several grounds side by side.
- `facet` is the lightest look for a map. It uses flat colours and no textures.
- Turn on StreamingEnabled for anything large, and test it.

## Check a map

```python
ns['later'](lambda: ns['map_view'](m, path, pitch=40, yaw=205))
```

`pitch` 0 looks straight down and 90 is level with the ground. Try two yaw angles, since cliffs hide what is behind them. For sky islands use a pitch near 66 so the undersides show.
