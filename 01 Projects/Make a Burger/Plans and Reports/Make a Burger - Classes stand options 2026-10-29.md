---
type: note
tags: [make-a-burger, models, lobby, style-round]
status: done
---

> **Owner picked C, the capsule machine (2026-10-29).** It is built and uploaded (13 meshes, ids in `06 Attachments/models-final/upload_cs/mesh_ids.json`), standing in the lobby, and tested: E at the stand opens the Classes screen. See [[Make a Burger]] log.

# Make a Burger: Classes stand options (2026-10-29)

Owner: "make a stand for the Classes UI, not only just a HUD button". Project: [[Make a Burger]].
- Process: [[Style Selection Round]], with the style already set (Kenney Low Poly since 2026-10-28), so these are three shapes in that one style.
- No Kenney kit has a kiosk, so each one is a Kenney-style build in Blender.
- All three pass the [[Model QA Checklist]] (no undeclared overlaps, centred, named, 1,500-2,500 triangles).
- The man beside each one is a Kenney character 5 studs tall, for scale.
- Nothing is uploaded yet.

![[06 Attachments/style-round/classes-stand/r5_classes-options.png]]
![[06 Attachments/style-round/classes-stand/r5_classes-options-34.png]]

| Option | What it is | Size (studs) |
|---|---|---|
| **A. Class wheel** | A carnival spin wheel in the five rarity colours (grey, green, blue, purple, gold), bulbs round the rim, a pointer, and a CLASSES sign. The wheel can turn slowly in the game. | 10 wide, 5 deep, 13 tall |
| **B. Chef hat kiosk** | A round red counter on four posts under a giant chef's hat, with a CLASSES sign on the front. | 13 wide, 13 deep, 15 tall |
| **C. Capsule machine** | A giant gumball machine: red cabinet, CLASSES sign, crank and chute, and a see-through dome full of capsules in the rarity colours. | 8 wide, 7 deep, 13 tall |

**My view:**
- A says "spin for a class" the most clearly for kids.
- C is the most fun to look at.
- B's hat top reads a little like a mushroom at this low polygon count; if you pick B, I'll shape the puffs more.

## How it works in the game
- **Where:** the lobby plaza's right side, facing the walk, opposite the "Fastest win" board (x 34, z -6).
- **How you use it:** walk up and press E (or tap). The Classes screen opens, just like the HUD button. The HUD button stays.
- **The sign:** "CLASSES" comes from a SurfaceGui in the game's UI style.

## Owner: what to answer
- A, B or C, and any changes.
- After the pick I upload its meshes (your OK covers that), place it, wire the prompt, and test it in the lobby.

Files: `models/r5_classes.py` (the builds), `models/options_round.py` (the sheet). QA report: `06 Attachments/style-round/classes-stand/qa/r5_classes_report.json`.
