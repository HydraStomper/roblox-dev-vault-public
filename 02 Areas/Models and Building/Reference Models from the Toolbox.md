---
type: note
tags: [models, reference, toolbox, detail]
status: active
---

# Reference Models from the Toolbox

The owner's tip (2026-10-25): before building a scene or prop, look at Creator Store (Toolbox) models in a similar style to see how good ones get their detail. Only study them: never ship a free model in a game.

## Method (tested in Make a Burger)
1. **Search** the Creator Store for the style and the thing: "low poly gas station", "low poly billboard", "cartoon parking lot". Free models only (`search_asset`, scope `creator_store`, price `free`). Skip real brand names (Wawa, Chevron, BP) and anything that copies a real company.
2. **Insert into ServerStorage**, never the workspace: scripts in ServerStorage cannot run. Put them in a folder such as `ServerStorage.StyleRefs`.
3. **Strip every script at once.** Free models often hide scripts: 3 of the 4 we tried had them (2, 3 and 6 scripts).
4. **Measure** each one: part count, MeshParts, unions, wedges, materials, how many colours, size in studs.
5. **Look**: clone onto a stage far from the game (for example x 3000), anchor it, take screenshots from a player's height and from above.
6. **Write down the techniques** (below), then **delete** the references and the stage. Build our own version with our own parts or meshes.

## What makes the good ones look detailed
Measured: a plain gas station was 25 parts (24 unions) and looked flat; a detailed one was 288 parts (12 meshes, 8 unions, 4 wedges) with the same footprint.
- **Two-colour trim bands**: a thin band slightly bigger than the body along every top edge (red over yellow on a canopy fascia). Cheap, and it reads from far away.
- **Bevels**: wedges or corner wedges on slab edges and corners, so nothing is a raw box.
- **Raised curbs between surfaces**: grass, asphalt and pavement each sit at a slightly different height, with a light curb strip between them. Clean edges make a scene look finished.
- **Collars and caps**: posts and columns get a wider ring at the bottom and top; pump tops are cylinders.
- **Small props in clusters**: bins, hoses, screens, number plates, lamps. A few near where players look, not spread everywhere.
- **Few colours**: 8 to 12 per scene, with one bright accent repeated.
- **Proportions**: thin and wide for canopies and roofs, chunky for things you touch (pumps, buttons).

## Budget
A detailed prop can be 100 to 300 parts. Keep the whole outside of a level under about 1,000 parts, and reuse the same prop (the same MeshId or a cloned model) instead of making new ones ([[Budgets and Scale]]).

Related: [[Models and Building]], [[Level and Scene Assembly]], [[Asset Pack References]], [[Style Selection Round]]
