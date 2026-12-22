---
type: note
tags: [shear-the-sheep, plan]
---

# Shear the Sheep: dev products and game passes (2026-11-09)

Related: [[Shear the Sheep]], [[Shear the Sheep Lobby Redesign]]. Prices are in Robux. Every id in `game/shared/Config.luau` is still 0: create each one in Creator Hub and send me the ids. Until then Studio grants them free for testing and the live game shows "Coming soon".

## Game passes (8)
| Pass | Price | What it does |
|---|---|---|
| VIP | 99 | VIP Corner, VIP Helm and a gold VIP name tag |
| 2X Coins | 199 | Every sale pays double |
| Super Reach | 129 | Shear from further away |
| Big Basket Forever | 149 | Start every run with a Wool Sack |
| Electric Clipper Forever | 249 | Start every run with the Electric Clipper |
| Cloud Tractor | 449 | A faster tractor that carries 2,000 wool |
| 2X Luck (new) | 149 | Rare classes come twice as often |
| Extra Class Slot (new) | 99 | Keep a second class in its own slot |

## Dev products (6)
| Product | Price | What it does |
|---|---|---|
| Coin Boost | 25 | Double coins for 15 minutes |
| Shear Boost | 25 | Double cutting power for 15 minutes |
| Lucky Spin x1 (new) | 49 | 1 free class spin with 5x luck for Rare or better |
| Lucky Spin x5 (new) | 199 | 5 Lucky Spins |
| Lucky Spin x10 (new) | 349 | 10 Lucky Spins |
| Revive (new) | 9 | Knocked out by rams: get back up and keep your run |

## Store pictures (2026-11-09)
512x512 PNGs, one per pass and product, in `06 Attachments/shear-the-sheep/ui/store-icons/upload/` (overview: `overview.jpg`). Made like the +1 Pickaxe Swing icons: two Figma AI sheets (draft "Shear the Sheep UI", nodes 2:2 and 2:3), cut locally, then laid on a sunburst background with the badge (2X, x1, x5, x10) inside the circle Roblox crops pass pictures to. See-through icons for in-game use are in `store-icons/icons/`. Unused alternates on the sheets: knight helmet, wool ball, sheep face, coin barrel, two hats, three-leaf clover. Rebuild: `split.ps1`, then `node build.js cut` and `node build.js compose`.

## Removed
- The 5 Robux cosmetic packs: cosmetics are now bought with gems in the Cosmetic Shop.
