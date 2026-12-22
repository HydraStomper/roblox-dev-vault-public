---
type: project
tags: [project, alexandria, checkpoint, art, export]
status: active
---

# Alexandria Checkpoint art: officer set and six driver faces (2026-11-13, Mac)

Project note: [[Alexandria Driving Game]]. From [[Alexandria Handoff Phase 10]] (Not tested / grey box, Next item 4). **Owner approved ('I like it, proceed'); imported into Studio 2026-11-13, see [[Alexandria Handoff Phase 10]] section 9b.**

## Files
- Builder: `06 Attachments/scripts/modeling/alexandria_checkpoint_art.py` (run: Blender -b --python it -- render export). Source: `06 Attachments/alexandria/checkpoint_art_b1.blend`.
- OBJ and MTL, one pair per piece: `06 Attachments/alexandria/checkpoint_art/`. Blender 5.3 `wm.obj_export`, 4.0 studs per metre baked in, forward -Z, up Y, triangulated.
- Review pictures: `checkpoint_officer_front|back_2026-11-13.jpg`, `checkpoint_drivers_front|side_2026-11-13.jpg`.

## Pieces (every part shares one origin = an avatar body part; Blender +y is the avatar's front)
| Piece | Origin | Parts | Tris |
|---|---|---|---|
| O01 Cap | head centre | Crown navy, Band yellow, Peak black, Star white | 988 |
| O02 Badge | right upper arm centre, patch on +x | Border yellow, Patch navy, Star white | 252 |
| O03 Belt | lower torso centre | Strap black, Buckle yellow, Pouch navy, PouchFlap yellow | 372 |
| O04 Vest | upper torso centre | Vest yellow, Stripes white, Pocket navy | 588 |
| D01 Driver1 | head centre | brown hair with quiff, round glasses + lenses | 1,516 |
| D02 Driver2 | head centre | black bob with fringe, red bow | 1,056 |
| D03 Driver3 | head centre | black afro, square glasses + lenses | 888 |
| D04 Driver4 | head centre | grey side tufts, white moustache, grey beard | 1,132 |
| D05 Driver5 | head centre | ginger hair, ponytail, red tie, sunglasses | 1,124 |
| D06 Driver6 | head centre | tan flat cap, black curly moustache, sideburns | 1,356 |

D01 to D06 match traffic drivers 1 to 6 in `MakeTrafficDrivers` (skin and shirt by index: light/green, mid/white, brown/blue, dark/purple, light/red, mid/orange). The art is hair and face-wear only, the skin and shirt colours stay with the drivers. Left-right symmetric, so the badge can go on either shoulder (turn it 180 degrees).

## Studio plan (later session, after the yes)
- Import each OBJ with Import 3D (Scale Unit Stud). Cap, hair and glasses: weld to the driver's `Head` (or use an Accessory with the head attachment). Vest to `UpperTorso`, belt to `LowerTorso`, badge to the arm. Officer parts go on the player's character in `CheckpointController` / `CheckpointService`; drivers' parts go into the `TrafficDrivers` templates so the licence photo (ViewportFrame) and the car show them.
- Looks to map: `hairbrown, hairblack, hairginger, hairgrey, captan, barred, glasspane` (new), plus the car-kit looks `signnavy, kerbyellow, kerbblack, trim, iron, wood/wooddark`. `glasspane` is half see-through.

## Tested (numbers, Blender 5.3 headless)
- Every mesh closed (no open edges) with outward normals; at most 1.5k tris a part (max 864); names `<ID>_<Part>__<look>`, no `.001` copies.
- No part is more than 4 mm inside another part of the same piece (the car-look overlap check).
- Hair, caps and glasses sit no more than 4 mm into a 0.3 m round head stand-in.
- Review renders looked right.

## Not tested
- The OBJ files were not imported, so the scale, the front direction (Blender +y should become Roblox -Z), the Kd colours and the attach offsets are not checked in Studio.
- The head stand-in is my guess at the R15 head (0.3 m cylinder). Real heads may need a small nudge.
- How the pieces look on the real R15 rig, in the car windows, or in the licence ViewportFrame.
- Not checked against other avatars (animations, layered clothing).
