---
type: project
tags: [project, handoff, alexandria]
status: active
---

# Alexandria handoff: Phase 1 car trial (2026-11-12)

Project note: [[Alexandria Driving Game]]. Previous: [[Alexandria Handoff Phase 0]]. Images: `06 Attachments/alexandria/taxi_*`.

## Built
- One taxi in Blender: 25 parts, 996 triangles, 1 m = 3.6 studs (car 15.5 long, 6.5 wide, 6.7 high with sign). Separate wheels and hubs centred on the hub, glass, lights, driver seat plus passenger and rear seats, steering wheel, check band.
- Studio: `Workspace.TaxiTrial` at about (60, 0, 140) in the open Untitled Experience. Invisible Hull, four ball wheels, front steering servos, rear motors, `VehicleSeat`, `Controller` script. Not saved or published.

## Tested
- Blender: no part penetrates another (shell-shrink BVH test, 0.98), parts centred, names prefixed, 996 tris. Three views looked at.
- Studio play test, driver seated by script: seated, wheels touch ground (within 0.01 stud) at rest and moving, straight run at 55 studs/s drifts about 1 stud per 90, D turns right, no roll, stays upright, head clears roof after raising the cabin 0.16 m.

## Not tested
- Real keyboard/touch input (key presses did not reach the seat; throttle was driven by a test attribute hook in `Controller`, marked TEST HOOK).
- Any in-Studio screenshot (`screen_capture` timed out every time), so colours under Studio lighting and mesh winding are unseen. Phone FPS, phone controls, braking (car coasts), reverse, collisions with traffic.
- Colour check; Blender renders only.

## Findings for later phases
- Blender restricted mode: no bmesh, os or sockets. Works: `from_pydata`, `mathutils`, BVH, `wm.obj_export`, FBX/OBJ export. Render tool only writes under your home folder.
- Studio HTTP allowlist blocks localhost, so mesh data goes in inline through `execute_luau` (compact boxes plus raw verts; 10 KB for the whole car).
- Place has a live-edit collaborator ("another account joined live editing session"). Confirm the place before more building.
- Builder script lives only in the conversation; rewrite into `06 Attachments/scripts/modeling/` if the taxi is approved.
- Editable meshes are not permanent: uploading needs the owner's OK (permanent assets on the account).

## Waiting
Owner approves or rejects the taxi. Then Phase 2 (driving core) only on a go.

## Trial 2 (2026-11-12, after owner rejected the boxy look)
- Owner's references: Bike Universe bikes and quad (realistic proportions, smooth shading, detailed parts). Wants a detailed car that is distinctly ours, not over-realistic.
- Built by `06 Attachments/scripts/modeling/alexandria_taxi_v2.py` (Blender unrestricted mode, bmesh): 31 objects, 8,452 triangles, 4.52 m long, 1.70 m high. Saved as `06 Attachments/alexandria/taxi_v2.blend`; renders `taxi2_*.jpg`.
- Identity: yellow body, black roof and arch flares, check band with a teal "sea stripe" under it, teal roof sign, twin round headlights.
- QA: no vertex of any part sits more than 4 mm inside another part (ray-parity test), wheels on the ground, parts centred. Checks vertices only, so an edge passing through a face without a vertex inside would be missed.
- Not done: Studio import, driving test, driver head clearance in Studio (roof underside is about 1.50 m; a seated R15 at a lowered seat needs about 1.42 m, by calculation only), colours under Studio lighting.
- Import route to decide: FBX through File > Import 3D by the owner (cheap), or inline mesh data through tool calls (costly at this size).

## Trial 2 approved (2026-11-12)
- Owner: "i like it". Look recorded under Style choices in [[Alexandria Driving Game]].
- Exported `06 Attachments/alexandria/taxi_v2.fbx` from Blender 5.3: 31 meshes, triangulated, scale 3.6 baked in (1 unit = 1 stud intended), forward -Z, up Y. Size and facing not yet checked in Studio.
- Next: owner imports with File > Import 3D; then check size (about 16.3 long, 6.1 high, 7.5 wide with mirrors), fix names (drop `TX2_`), colours, rig and drive test. The trial 1 rig recipe (invisible hull, ball wheels, front steering servos with weighted knuckles, rear motors) worked and can be reused.
- Old `Workspace.TaxiTrial` (trial 1) may still be in the place; remove it once trial 2 drives.
