---
type: note
tags: [models, level, scene, assembly]
status: active
---

# Level and Scene Assembly

Putting finished models together into a level, a room or a showcase. The short checklist is in [[Level Building Checklist]]; this note says how.

## 1. Plan before placing
- Start from the blockout that playtesting approved. Replace blockout parts with final models one area at a time, not all at once.
- Decide the grid (for example every 4 studs) and the module sizes of walls, floors and corridors. Everything snaps to it ([[Studio-Native Building]]).
- Decide the player's path and the focal points (what they should see first, second, third).

## 2. Placement rules
- **Modular first.** Build the space from the kit pieces ([[Category Recipes]]), then add props.
- **Scale check.** Put a character dummy in every new area ([[Budgets and Scale]]). Doors, steps, jumps and reach should feel right for the avatar.
- **No overlaps and no gaps.** Pieces meet on the grid. Hide seams with trim or props, not by overlapping surfaces.
- **Spacing.** Leave clear walking space around interactables. Props should not block paths or interact points.
- **Repetition with variation.** Reuse the same meshes with different rotation, scale or color, instead of making many unique ones.
- **Readable hierarchy.** Large shapes first, medium props next, small details last, with the strongest color on what matters.

## 3. Style consistency
- Use the chosen style for each model ([[Style Selection Round]]) and keep the same palette logic across the scene (a few neutrals plus one accent).
- Do not mix families by accident (for example a flat-color prop next to a hand-painted hero prop) unless the owner picked it that way.

## 4. Functional pass ([[Functional Model Rules]])
- Decorative parts: no collision, no touch, no query. Anchored.
- Interactables have their interaction points and work for every copy.
- Spawn points and checkpoints sit on safe ground, facing the right way.
- Invisible collision where complex meshes would snag the player.

## 5. Lighting and atmosphere
- Set lighting, atmosphere and color grading for the whole scene ([[VFX and Lighting]]), then judge every model's color under it ([[Texturing and Color Workflow]]).
- Add light fixtures where players walk; check dark corners.

## 6. Performance pass
- Check draw calls and triangles in the stats overlay in a busy view ([[Budgets and Scale]]).
- Turn on instance streaming for large places and test it.
- Merge static parts, reuse meshes, remove hidden geometry.

## 7. Test pass
1. Walk the whole path as a new player.
2. Test on a phone.
3. Try to break it: jump on props, push into corners, use things twice.
4. Fix, then repeat.

## 8. Reusing final models in a second place (a lobby, a hub)
Tried in Make a Burger's lobby, 2026-10-25.
- **Do not upload again.** Mesh ids from the first upload work in every place of the same owner. Rebuild the templates from the stored ids (`AssetService:CreateMeshPartAsync` with the id), then assemble the models as before ([[Blender to Roblox Export]]).
- **Scale a room kit up as a backdrop.** The restaurant kit at 2.5x became a giant open shop behind the play area. Mirror the one side wall to close the other side. Drop the kit's floor and let the plaza floor run through, lowering the counter onto it.
- **Tiling a patterned floor mesh:** check the pattern repeats evenly before tiling. A quick check: make one copy with precise collision and raycast a grid onto it. An even count of squares (4 x 4 here) tiles with no seams.
- **Giant food statues** on plinths beside the spawn read instantly for kids. Spin and bob them on the client only, streamed as one piece (Atomic), so the server copy never moves.
- **Vehicles and big props:** visual meshes off for collision, one invisible box blocker each from the model's bounding box.
- **Keep the play pieces untouched.** Dressing must not move or rename anything the scripts use (pads, zones, signs). Put it in its own model that a script can rebuild.

## 9. Showcase layout (for choosing styles)
- Put each model in a grid, one row per model type, one column per style, label under each, spacing wider than the widest model.
- Use an orthographic camera at about 55 degrees, centered on the group, and check that nothing is cropped ([[Style Selection Round]], [[Smasher Build Recipes]]).

Related: [[Models and Building]], [[Level Building Checklist]], [[Game Quality Checklist]]
