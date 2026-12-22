---
tags: [project, alexandria, handoff]
---
# Alexandria handoff: sea road widened (2026-11-13)

Project note: [[Alexandria Driving Game]]. Follows [[Alexandria Handoff Phase 11]]. Owner: "the main (sea-front) road is too narrow".

## What changed
- Road: kerb to kerb 64.8 -> 81 studs (+25 percent), still 2 lanes per direction plus the median (4.8 studs, unchanged). Lane width 13 -> 17 studs (the median did not grow, so lanes grew about 31 percent). Kerb stripes (1 m, 0.3 m wide), line width (0.12 m) and dash length (2.5 m per 4) are unchanged; they were rebuilt, not stretched.
- The map outside the kerbs did not move. The sidewalk gave up the width (16 -> 7.9 studs) and the promenade too (22 -> 13.9). Buildings, districts, landmarks, sea wall, fort causeway: untouched.
- Meshes regenerated in Blender (`06 Attachments/scripts/modeling/`), exported as GLB (`06 Attachments/alexandria/road_wide/`), uploaded with Open Cloud (account asset ids below), turned into templates in `ServerStorage.CityKit`:
  K01 road piece, K02 promenade (slab and tiles), K07 sidewalk, K11 sea road T (5 junctions), L03 and L04 tunnel mouths (new `L03_TunnelMouthWide`, `L04_TunnelMouthEastWide`; the old L04 stays for the canal road), L11a/b/c bridge pieces.
- ONE constant: `ReplicatedStorage.Shared.RoadSpec` (kerb 40.5, lanes 12.5 / 21 / 29.6, gate width, sidewalk pivot, taxi spots, ...). TrafficService, CheckpointService, RaceService, BikeService, BikeController, TaxiService, ShopService, AdminService and the builders (BuildSeaFront, ExtendSeaFront, BuildDistrict) read it. The Blender generators still hold their own copy (`ROAD_*` in alexandria_city_kit.py); keep both in step.
- Other changes: tunnel opening 66 -> 83 studs wide (same height); bridge deck outer edge unchanged, so its walkways are 7.9 studs including the parapet (usable 6.3); checkpoint booth scaled to 70 percent (pavement is 7.9 wide) and moved to 14 studs along, clear of the bus shelter; bus shelters, palms, bend fillers moved to match; race gates centred on x 21, width 34; race and bike start spots moved with the pavement.

## Rollback
- Place version before the change: **212** (saved). Later saves: 216, 218, 221 (final).
- Old templates: `ServerStorage.CityKit_Backup_RoadWidth` (K01, K02, K07, K11, L03, L04, L11a/b/c). To reverse: copy them back into `CityKit` (same names), swap the placed pieces for clones at the same pivots, put the v1 values in RoadSpec (each has its old value in brackets), and set the Blender constants back: `ROAD_ASPHALT 7.8, ROAD_KERB_OUT 8.1, ROAD_EDGE_LINE 7.5, ROAD_DASH 4.3` (K01), `SIDE_HALF 2, PROM_ROAD_EDGE -3` (K07, K02), K11 `SX -7.8, CRS 3.0` , tunnel `OW 8.3, OH 4.6, RISE 1.8, SEA 6.8, CITY 15.8`.
- Old builder constants (v1): fillers Asphalt +-31.2, Promenade -56.4..-32.4, Sidewalk 32.4..48.4; K07 pivot 40.4; palm -37.2; bus stop 34.4; lanes 10.2 / 17 / 24; gate centre 17 width 26; taxi stop 22, passenger 38, step out 36; K01 colliders +-31.8; bridge road 32.4.
- Uploaded assets (creator user <second account id>): K01 86116961518610, K02 129781952611697, K07 133093095747324, K11 83418219550933, L03 121768852846090, L04 117309760917542, L11a 104619686561596, L11b 104335280400020, L11c 135027438960118.

## Tested (Studio, Edit and Play)
- 2,988 downward rays on every road piece (K01, K11, bridge) across 12 lane and pavement positions: no gaps.
- Play: 6 lanes (+-12.5, +-21, +-29.6) x 7 points x 83 pieces, a car-sized box (8 x 3 x 14) swept 8 studs ahead: no ground gaps and no invisible walls end to end, through all 5 junctions, the bridge and up to the tunnel stops.
- Racing mode: 7 gates built and centred on the road; bot circuits for the 3 lanes have ground under every point; a full 3-lap MEDIUM race against 3 bots driven by script (car anchored, moved along the circuit) ran to the end and removed the car.
- Checkpoint mode: booth, stop line, barrier, sign built; wave and ticket verdicts fired, no script errors.
- Bike mode: run started on x 21.5, crash ended the run; traffic cars on the road at x +-12.5 and 29.6 (Sea Road Dash lane).
- Taxi places: every TaxiConfig sea road place checked for ground and blocked pick-up, wait, step-out spots (one miss, a ray on a piece seam).
- OptimizePlace report and apply run, no change needed. Console: no game script errors (only the user's own Studio plugins, as before). `Workspace.Mode` cleared.

## NOT tested
- Real phone (FPS, touch), two players.
- Hand-driven laps, a hand-driven taxi job end to end (a script swept the road instead; a physics car test fell out of the world once, cause not found, so the sweep was used), a real checkpoint shift by hand, tram, canal road traffic.
- Bike crash result card and the podium card were not looked at on screen.
- The checkpoint booth still touches the shop awnings; its lift barrier arm (fixed art) is shorter than the new lane.
- Review pictures sent to the owner; answers to "is +25 percent right" and "median width / narrower sidewalks" are open.

## Open
- Bridge walkway usable width 6.3 studs (the parent's 8-stud floor was for the sidewalk and promenade, 7.9 and 13.9). Say if the bridge should be widened outward instead.
- Canal road tunnels still use the old 66-stud L04 (their road did not change).
