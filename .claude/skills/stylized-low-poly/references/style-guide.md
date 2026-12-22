# Style guide

What makes a model look like the owner's references. The reference images are in `06 Attachments/styles/stylized-low-poly/`; open them when judging a result. Colour is free unless the owner says otherwise. Style comes from construction.

## The seven rules

1. **Silhouette first.** A black shape of the model must name the object. Build the outline before any detail. If two views of it look like a blob, change the shape, not the paint.
2. **Exaggerate.** Top heavy, oversized heads, wide blades, huge roofs, tiny feet. The sword blade is wider than real by three times. The tree trunk flares at the root and the canopy dwarfs it. Real proportions read as dull.
3. **Thick and chunky.** Planks are as thick as they look in a toy. Nothing is thin enough to vanish on a phone. A staff that was realistic looked like a twig, and doubling it fixed it.
4. **Nothing is straight.** Boards differ in width, corners sit off true, posts lean, ridges sag, blades curve. `Asset` adds a soft wobble to the whole model, and builders add their own shape bends. Keep it gentle: broken is not the same as hand-made.
5. **Few triangles, big shapes.** 6 to 12 sides on anything round. Spend triangles on the silhouette, never on surface detail the paint can do.
6. **Shape reads light.** Light at the top, dark at the foot, dark in the creases, bright on the worn edges. The shader paints all of it, so it works with any lighting. Shadows slide toward blue-purple and lights toward warm yellow, which is why it reads as paint and not as a dark filter.
7. **One accent that glows.** Most of a model is neutral with one strong colour and often one small glowing thing: a gem, a window, a flame, a rune. It is the first thing a kid looks at.

## Looks

A look is the finish of the whole model, set once in `Asset(look=...)`. Shapes never change between looks.

| Look | Settings that define it | Use it for |
|---|---|---|
| `painted` | strong gradient, dark cavities, light worn edges, soft blotches, some grain | fantasy props, hero items, medieval worlds |
| `ink` | dark lines on every edge, bold wood grain, little gradient | wooden sets, cartoon interiors |
| `facet` | flat shading on every face, flat colours, no texture | the cheapest maps, many copies, moody dioramas |
| `clean` | smooth shading with crisp hard edges, soft gradient | toys, tools, bright casual games |

## Kinds

A kind says what a surface is made of. Pick by material, not by colour.

| Kind | Treatment |
|---|---|
| `wood` | streaky grain along `grain='X'/'Y'/'Z'`, light edges. Set the axis along the board. |
| `bark` | heavier grain, soft edges |
| `metal` | painted sheen band, diagonal gradient, bright edges. Never make it a real mirror. |
| `stone` | big blotches, worn edges |
| `cloth` | soft, nearly no edges. Use `noedge=True` on big soft shapes. |
| `leaf` | strong gradient and wide cavities. Pass `top='leaf_lime'` for the sunlit tops of the foliage reference. |
| `paint` | enamel: flat, a touch of wear |
| `gem` | facets, sheen, bright edges. Pass `top=` for a two-colour crystal. |
| `glass`, `liquid` | sheen with a crisp painted window highlight. Stay opaque: partial transparency costs overdraw on phones. |
| `glow` | emission, deep at the foot, bright at the crown, always keeps its colour |
| `bone` | warm, blotchy, soft |
| `ink` | one plain colour with no shading: keyholes, sockets, inlays |

## Colour

- Use the names in `PALETTE`, or any `#hex`. Mixing: `pal={'purple': 'teal'}` remaps a builder.
- A strong model has neutrals plus one accent. The chest is brown and steel with no accent at all, and it still works because the silhouette and the wear do the job.
- Do not push saturation everywhere. If everything shouts, nothing does.
- Big flat surfaces need calmer colours. The vault found a pure kit red glares across a whole floor.

## What goes wrong

| Symptom | Cause | Fix |
|---|---|---|
| Looks like a plain Blender primitive | no exaggeration | push proportions, curve the long lines |
| Metal looks chalky and pale | a part is thinner than the edge width, so all of it counts as edge | keep `edge_w` small; check `LOOKS` |
| Glow is white and flat | emission too strong | lower `KINDS['glow']['glow']`, keep colours saturated |
| Round thing shows hard stripes | sides meet at more than `sm_angle` | `smooth=True` on the shape, and keep `sm_angle` above 360 / sides |
| Thin crack or panel gives jagged paint | painted by face centre | cut it with `cut()` and use `recess=(colour, kind)` |
| Detail is on the far side in the sheet | the camera sees the front-left, around 250 degrees | put faces, stars and buckles on -Y |
| Roof, wall or canopy shows dark gaps | pieces too small for the surface | overlap them and colour the core the same family |
| Model looks noisy at small size | too much detail | cut it. If it does not read on a phone, it does not earn its triangles |

Do not use: realistic proportions, photo textures, fine noise, thin parts, wet gloss, or many strong colours on one model.
