# Making a new asset

Builders are short recipes. Copy the closest one in `scripts/slp_assets.py`, and add new ones to that file and to `ASSETS` so they stay for next time.

## The pattern

```python
def signpost(look='painted', seed=1, pal=None):
    a = Asset('Sign_Post', look, 'small', seed, pal=pal)
    rnd = random.Random(seed)
    # the post: a slightly bent sweep, thick
    path = spline([(0, 0, 0), (0.04, 0, 0.8), (-0.02, 0, 1.7)], 2)
    a.add('Post', sweep(path, 0.1, 6), 'bark', 'bark')
    # the board: one chunky plank with an arrow outline
    board = plate([(-0.7, -0.2), (0.5, -0.2), (0.8, 0), (0.5, 0.2), (-0.7, 0.2)], 0.09, 0.012, 'Y')
    a.add('Post', xf(board, (0, -0.1, 1.35), (0, 3, 0)), 'wood_light', 'wood', grain='X')
    a.mark('Prompt', (0, -0.3, 1.35))        # where the game shows its interaction prompt
    return a.finish()
```

## Steps

1. **Choose a category.** It sets the triangle budget: `small` 1,500, `nature` 2,500, `furniture` 4,000, `hero` 5,000, `building` and `terrain` 20,000 per mesh.
2. **Draw the silhouette.** Find the one or two helpers that make the biggest shapes. Render it now with only those shapes, in `clean`, and check it reads before adding anything.
3. **Split into parts by behaviour.** Pieces that never move stay in one part, even across colours: adding to the same part name merges them. Only what moves or interacts is its own part: `Lid`, `Door`, `Jaw`, `WheelL`, `Swirl`. Scripts find parts by name, so keep names plain and stable, with no underscores.
4. **Add secondary shapes,** then small accents: rivets, gems, stitches. Stop when it reads. More detail is rarely better here.
5. **Put the front on -Y** and stand the model on z = 0. `finish()` centres it. A hero item with a grip stands point up with its grip marked.
6. **Mark what the game needs** with `a.mark(name, point)`: `Grip`, `Hinge`, `Muzzle`, `Spawn`. Marks go to the manifest in studs.
7. **Declare contacts.** If two parts are meant to touch, say so with `a.touch('Lid', 'Body')`. An undeclared overlap fails QA, and that failure is useful: fix the shape instead of declaring your way past it.
8. **Run `qa_report`, look at `three_views`, rebuild** until both are right.

## Which helper for which shape

| Shape | Helper |
|---|---|
| Round, turned on a lathe: bottle, barrel core, mushroom, hat brim | `lathe(profile, seg)`, add `ripple` for flutes or a wavy brim |
| Bent tube: trunk, branch, staff, hat cone, handle | `sweep(path, radii, seg)` with a `spline` path |
| Flat cut-out with thickness: shield, coin star, door, emblem | `plate(outline, thick, chamfer, axis)` |
| Blade with an edge band | `blade(outline, spine_t, edge_t, bevel_w)` returns the edge and the core |
| Long straight solid with a profile: lid strap, gable | `prism(outline, z0, z1, axis)` |
| Any stack of cross-sections: skull parts, roof shell | `loft(rings)` |
| Chunky block, tapered, chamfered | `box(sx, sy, sz, loc, taper, chamfer)` |
| Board with uneven corners, cut stone | `plank`, `stone_block` |
| Boulder | `rock(r, seed)`: big planar facets |
| Foliage, cloud, moss | `blob(r, sub, lumps, seed)` |
| Crystal shard | `crystal(r, h, sides)` |
| Hoop on a round body | `band_on(radius_at, z0, z1, thick, seg)` with the body's own `seg` |
| Ring | `torus`, or `tube_ring` for a flat band |
| Boards cut from a shape | `clip_x(outline, x0, x1)` per board |
| Curved face | `bow(bm, k)` |
| Real recess | `cut(bm, cutter)` and `add(..., recess=('black', 'ink'))` |
| Timber between two points | `beam(p0, p1, w)` |
| Star, rune, emblem | `star_outline(r1, r0, n)` |
| Curls on a flat panel | `filigree(x, z, s, flip)` |

Move any shape with `xf(bm, loc, rot_degrees, scale)`.

## Contact rules that save time

- A ring around a body must use the same `seg` and `phase`, or its flat inner faces cut the body's corners.
- Grooves between boards come from real gaps over a dark core part, with `noedge=True` on the core. They read better than painted lines.
- For a model with many tiny repeats, skip chamfers on the small pieces: chamfers multiply triangles.
- Anything that spins or bobs in game floats free of the rest, with its pivot marked: staff crystal, tower crystal.
- `paint=[(test, colour, kind)]` recolours single faces: liquid levels, grass caps, rock layers. Add a ring to the profile where the colour must change, so the line is clean.

## Add it to the owner's list

When the owner approves a new builder, add it to `ASSETS` and to the table in [toolkit.md](toolkit.md). Put any new lesson into the vault's Models and Building notes.
