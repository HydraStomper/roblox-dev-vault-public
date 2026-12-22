---
type: note
tags: [make-a-burger, models, restaurant, style-round]
status: done
---

> **Owner picked C, the cloth table (2026-10-30).** The table and chair were uploaded (3 meshes, ids in `06 Attachments/models-final/upload_kt/mesh_ids.json`). All three dining places now have a cloth table with four chairs facing it. Indoor customers sit on them and get their burger on the cloth; tested in Studio.
>
> ![[06 Attachments/style-round/restaurant-tables/cloth-tables-in-game.jpg]]

# Make a Burger: restaurant table options (2026-10-30)

Owner: "the restaurant tables and chairs face the wrong direction and look bad. Make/use better table and chair models appropriate for the restaurant." Project: [[Make a Burger]].

**Why they face the wrong way:** the dining sets were built on 2026-10-28 from the Kenney Furniture Kit. The converter turned the wrong side's chairs, so every chair faces away from its table.

**The options** are all Kenney Furniture Kit pieces (the owner's kit, Kenney style), at the game's size, with every seat facing the table. The man beside each set is 5 studs tall, for scale.

![[06 Attachments/style-round/restaurant-tables/table-options.png]]
![[06 Attachments/style-round/restaurant-tables/table-options-34.png]]

| Option | Pieces | Look |
|---|---|---|
| **A. Diner booth** | table + a sofa on each side | a classic burger-diner booth |
| **B. Round café** | round table + two cushioned chairs | light and small, more floor space |
| **C. Cloth table** | table with a cloth + four rounded chairs | four seats, a bit more formal |

**How it works in the game:**
- There are three tables along the dining room's south wall, as now.
- Indoor customers sit on one seat of a free table, facing it.
- After your pick, I'll match how high they sit to the chosen seats.

## Owner: what to answer
- A, B or C.
- After the pick, I build it from the Kenney kit and swap the three tables. The kit meshes need a small upload, which your OK covers.

File: `models/table_options.py`.
