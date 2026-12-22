---
type: note
tags: [ui, icons, vectors]
status: active
---

# UI Icons (Vectors)

## Rule
All UI icons come from the owner's **Vectors** folder, which holds every kind of icon the UI should need. **Never make a new icon** unless:
1. the icon needed is **not** in Vectors, or
2. the owner asks for one.

## Using icons
1. Search the icon index (below) by name and by synonyms first (for example "coin", "money", "cash"). Look at the icon files to be sure none fits.
2. Use the file as is. Do not redraw, recolor or restyle it unless the UI style note says to (for example tinting a monochrome icon).
3. Keep the icon's proportions (`UIAspectRatioConstraint`, see [[UI Scaling and Anchor Rules]]).

## When an icon is missing
- Make the new icon in the **same style as the rest of Vectors**: same outline weight, corner rounding, level of detail, perspective, color treatment, canvas size and padding. Look at several neighbours first.
- Tell the owner in the review step ([[UI Creation Workflow]]): which icons were new and why.
- Save the new icon into the vault next to the others (`06 Attachments/ui-icons/new/`) and add it to the index so it is found next time.

## Where the files go
- Original set: `06 Attachments/ui-icons/vectors/` (the owner attaches the folder; add it here as it arrives).
- Icons added by the AI: `06 Attachments/ui-icons/new/`.
- Previews of the whole set: `06 Attachments/ui-icons/` contact sheets, embedded below once made.

## Icon index
No icons have been added yet. When the Vectors folder is attached: list every file with its name, a tag line (what it shows, synonyms) and its style notes (size, colors, outline). Group by type (currency, tools, arrows, status, social, shop...).

| Icon | File | Tags | Notes |
|---|---|---|---|
| RawMeat | `06 Attachments/ui-icons/new/flat/RawMeat.svg` | meat, beef, raw, food | Added for Make a Burger. Flat, gvstr style: navy outline `#1b1a3a`, 11 px at 256 |
| Patty | `.../new/flat/Patty.svg` | patty, smashed meat, food | Same style |
| WrappedBurger | `.../new/flat/WrappedBurger.svg` | wrapped, packet, order, food | Same style |
| Smasher | `.../new/flat/Smasher.svg` | smasher, press, tool | Same style |
| Grill | `.../new/flat/Grill.svg` | grill, cook, kitchen | Same style |
| Conveyor | `.../new/flat/Conveyor.svg` | conveyor, belt, machine | Same style |
| AutoSmasher | `.../new/flat/AutoSmasher.svg` | auto, press, machine | Same style |
| AutoGrill | `.../new/flat/AutoGrill.svg` | robot arm, auto, machine | Same style |
| AutoWrap | `.../new/flat/AutoWrap.svg` | auto, wrap, machine | Same style |
| Truck | `.../new/flat/Truck.svg` | truck, delivery, restock, vehicle | Same style |
| Bucket | `.../new/flat/Bucket.svg` | bucket, collect, tool | Same style |
| Vacuum | `.../new/flat/Vacuum.svg` | vacuum, collect, tool | Same style |
| Shear the Sheep items (34) | `06 Attachments/ui-icons/new/shear-the-sheep/` | tools, baskets, sacks, wagons, class hats, wool ball, sheep by mutation | Rendered from the game's models with the Studs pack's navy outline and stud grid, because Vectors has no shears, wagons or sheep |

## Getting icons into Studio
Icons become image assets in Studio. The upload route is confirmed the first time icons are imported (upload and store tools exist in the Studio connection). Record the working route and the image IDs here after that.

Related: [[UI Creation Workflow]], [[02 Areas/UI/UI]], [[UI Style Guide]]


## Index
Full list of every pack and icon name: [[UI Icon Index]].
