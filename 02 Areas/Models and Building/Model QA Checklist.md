---
type: note
tags: [models, qa, blender]
status: active
---

# Model QA Checklist

Run on every asset set before showing or exporting. Repeat until all pass.

## Visual (contact sheet, 3 views per model)
- [ ] Side view A, side view B, and top view all rendered.
- [ ] No part visibly passes through another part.
- [ ] Top view: every part is centered on the base.
- [ ] Gloss looks soft, not wet.
- [ ] The silhouette matches the reference shape.
- [ ] Nothing is cropped in the overview render, labels do not overlap.

## Numeric (run in Blender)
- [ ] **Overlap test.** Build a `BVHTree` per part from the evaluated mesh, then test every pair with `overlap()`. The only pairs allowed to touch are the intended contacts (a part seated on its base). Everything else must be 0.
- [ ] **Centering test.** For each part compute the bounding-box center (world x, y). All parts of one asset must match the base center within 0.01.
- [ ] **Name test.** Every object name starts with the set prefix. No `.001` surprises.
- [ ] **Budget.** Triangles per asset are within the style note's budget.

## Typical bugs and fixes
| Bug | Cause | Fix |
|---|---|---|
| A bar pokes through its supports | bar longer than the gap between supports | size the bar from the supports, flush with their outer faces |
| Part looks off-center from above | parts were offset by hand | remove the offset, verify with bbox centers |
| A part jumps to the wrong object | name clash between a mesh and a light | rename with distinct names |
| Scene objects of another set change | edited objects by shared name | unique prefix per set |
| Parts overlap in the showcase | models spaced too close | space groups apart, check from above |
| Overview render cropped | wrong camera framing | ortho camera, compute bounds, leave margin |
| A ring (bezel, band, sleeve) clips the cylinder inside it, only in low-segment styles | the ring's flat inner faces sit at `ri * cos(pi/n)`, inside the cylinder's corners | inner radius = `r_cylinder / cos(pi/n) + gap` for that style's segment count `n` (found on 6-segment Hex and 10-segment Medieval, Make a Burger 2026-10-25) |
| A curved handle scrapes the sleeve it passes through | the arc drops away from the sleeve's straight axis | shorten the sleeve or widen its hole by the arc's drop over the sleeve length |
| Voxel style: thin parts (paper, stripes, logos, funnel walls) vanish or scatter | a cell is kept only when its centre is inside the part | for thin parts and shells, also keep cells the surface passes through; keep solid parts centre-only or neighbours merge into one block |
| A model reads badly in the overview (a gun seen down its barrel, an arm bending toward the camera) | its long axis or bend points at the 55 degree camera | orient the model so its profile faces the camera; the silhouette stays the same in every style |
| Magic Ring edge scuffs whiten whole faces of box parts | wear painted per vertex spreads across faces whose vertices are all corners | give the bevel faces their own pale material (Bevel modifier `material` slot) so only real edges lighten |
| A lumpy or jittered mass (tree canopy, hedge, bush) looks off-centre from above | lobes and noise added more on one side shift its bounding box | place the lobes symmetrically, then re-centre the finished mass on its intended centre (Make a Burger tree, 2026-10-26) |
| The overlap test fails where parts are designed to sit flush (a storey band against the roof, awning flaps against their neighbours) | designed flush contacts count as overlaps | declare them as intended contacts in the builder (`touches`); do not move the parts apart just to pass |
| A chain link overlaps the link two along | links alternate 90 degrees, so link i and link i+2 are parallel, and the pitch was less than half a link's length | make 2 x pitch longer than the link's outer length; then only neighbours touch, and those are declared. Make a Burger station sign: ring inner radius 0.055, outer 0.08, wire 0.02, pitch 0.095 |
| Awning scallops self-intersect | the scallop radius is larger than half the flap width or than the flap depth | cap it: radius = min(half the flap width, 0.6 x the flap depth) |
| A downpipe passes through a storey band or cornice | the pipe is flush with the wall, but the band sticks out from it | stand the pipe off the wall by the band's depth (or break the band around it) |
| A door handle clips the door's glass | the handle sits over the glazed area | put hardware on the solid frame or panel, outside the glass |
| Voxel style: a thin beam (W-beam guard rail, rail, trim) vanishes | the part fills too much of its bounding box to count as a "shell", so only cells whose centre is inside are kept | treat a part as a shell when its solid volume is under 0.4 x its bounding box (0.3 missed the W-beam), so it also keeps the cells its surface passes through |
| Too many triangles from many tiny parts (chain links, rivets, bolts) | the bevel multiplies every small part; fewer segments can even add triangles, because more edges pass the bevel's 30 degree angle limit | no bevel on tiny repeated parts (`bevel=False`): the station sign went from 6,492 to 2,772 triangles (budget 6,000) |
| Long thin streaks across the ground in a Workbench review render | paper-thin raised parts (lane lines, inlaid tiles, 1 to 2 cm) break the shadow volumes; it is the render, not the model | switch shadows off for those objects only (`ob.display.show_shadows = False`); check every mesh is closed first (Alexandria city kit, 2026-11-12) |
| Raised lines or tiles flicker against the surface below at a distance | the gap is too small for the depth buffer | raise them at least 0.06 stud (1.5 cm at 4 studs per metre) |
| A repeated street piece is heavy for what it shows | every kerb block had a 2-segment bevel | 1-segment bevel on small repeated blocks: the road piece went from 7,080 to 2,984 triangles |
| Real-size doors and shop fronts dwarf the avatar in a car game | vehicles need real scale (4 studs per metre) but an avatar is only about 1.4 m at that scale | keep the street at real scale and shrink storeys and doors a little (ground floor 3.6 m, doors 2.25 m = 9 studs) |

See also: [[Asset Creation Workflow]], [[Modeling Rules and Techniques]]. Example of the overlap problem: ![[issue-overlap-example.png]]

See also: [[Visual Quality Bar]] (self-score and look-and-fix loop before showing any model) and [[Taste Log]].
