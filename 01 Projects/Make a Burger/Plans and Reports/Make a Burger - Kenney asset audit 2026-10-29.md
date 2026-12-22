---
type: note
tags: [make-a-burger, models, audit]
status: waiting-for-owner
---

# Make a Burger: Kenney asset audit (2026-10-29)

Request point 27 of the owner's overhaul. Project: [[Make a Burger]]. Kits: [[Asset Pack References]] (the 12 Kenney kits in `06 Attachments/packs/kenney`), style: [[Kenney Low Poly]].

The vault has no `Kennys Assets` note; this audit used the kits folder and the models' own source tags in both Studio places. **Nothing was replaced.** Every change below waits for the owner's yes, and new meshes mean permanent uploads.

## Short answer
The 2026-10-28 Kenney pass (the owner's picks) already covers almost everything a player sees. What is not Kenney yet are flat surfaces built from plain parts: roads, ground, the map-edge tunnels and a few kitchen details. Three swaps are worth asking about; the rest should stay.

## Already Kenney (no change)
| Area | Models | How |
|---|---|---|
| Kitchen and dining | Fridge, Sink, DiningSet (x3), Plant (x2), CeilingLight (x8), WallShelf | Kenney kit models, the owner's picks of 2026-10-28 |
| Outside | LampPost (x9 in the match, also in the lobby), BenchBin (x2) | Kenney kit |
| Buildings around the map | CornerStore (x10), DinerShop (x10), Garage (x7) | Kenney kit, recoloured building by building (owner's ask) |
| Food | Patty | Kenney kit |
| Cars | Customer car (and its parked copies) | Kenney kit car with a driver seat |
| Store item | Mega Smasher (Starter Pack) | Kenney food-kit meat tenderizer |
| Story cutscene | 18-piece counter set (stove, hood, fridge, sinks, cabinets, microwave, coffee, soda, fries, burgers, screen, lamp, doorway, bar, box, pot) | Kenney kit, the owner picked "B: Counter" |

## Kenney-style rebuilds (no change)
Made in Blender in the Kenney look because no kit model fits the gameplay shape. All approved in the 2026-10-28 review:
- Stations: grill, wrap table, smasher station, bin, sell counter, restock button, end and start trays, station signs and tag signs
- Machines: conveyor, Auto Smasher, Auto Grill, Auto Wrap; buy pads
- Food in hand: meat, burger, wrapped burger, bucket
- Vehicles: delivery truck
- Restaurant: walls, floors, counters, emblem and sign (the restaurant kit), drive-thru and canopy, back door, storefronts, wall trim, roof sign, clock posters
- Outside: trees (x19), guard rails (x12), billboards, fuel canopy and sign, fences, hedges
- Lobby (221 of its parts): party pads, spawn pad, statue plinths, menu boards, shop front, the giant burgers

The station's burger smasher stays as it is (owner, 2026-10-28).

## Could become Kenney: owner's call
| # | What is there now | Kenney option | What would change | My view |
|---|---|---|---|---|
| 1 | Highway: road, edge lines and lane dashes (91 plain parts) | City Kit Roads `road-straight`. Preview: ![[06 Attachments/packs/kenney/city-kit-roads/Previews/road-straight.png\|120]] | **Done 2026-10-29 (owner: "Yes, road tiles").** Two rows of 2-lane tiles with a median and white dashes, plus a `road-crossroad` tile per row where the drive-thru lane crosses. Uploaded 10 meshes (not the 30-40 estimated: each run is one stretched tile). Traffic moved into the tiles' lanes. Screenshots: ![[06 Attachments/models-final/upload_kr/highway-tiles.jpg\|200]] | Done |
| 2 | Map-edge tunnels where the road leaves the map, and the backdrop wall (63 plain parts together; the tunnels are dark inside) | No Kenney tunnel exists. A Kenney-style tunnel mouth built in Blender, shown in the vault's style round first | Rounded concrete mouth and header in Kenney colours. The dark inside stays, so you still cannot see past the edge. | Optional, small. |
| 3 | Kitchen floor mat (a flat part) | Furniture Kit `rugDoormat` / `rugRectangle`. Preview: ![[06 Attachments/packs/kenney/furniture-kit/Isometric/rugRectangle_NE.png\|120]] | A real rug model with a rim. | Optional, tiny. |

## Keep as plain parts
- Ground, grass, sidewalks, curbs, the parking lot (asphalt, bay lines, arrows), the dock walk, the lobby plaza and its borders. They are flat; Kenney's `tile-low` would only add triangles that low-end phones pay for.
- Kitchen ceiling, wall tile bands, the vent, the hatch shutter (it animates).
- Gameplay helpers: the grill's slot markers, click boxes, pads' trigger parts.

## Clean-up (no visible change)
- `ReplicatedStorage.Assets.Vacuum` and `ServerStorage.ModelAssets.Vacuum` belong to the Vacuum upgrade, which was removed on 2026-10-26. They are unused and could be deleted. Asking first.

## Owner: what to answer
- ~~1 (road tiles)~~ done. Yes / no for 2 (tunnel mouths), 3 (rug).
- Delete the unused Vacuum models: yes / no.
