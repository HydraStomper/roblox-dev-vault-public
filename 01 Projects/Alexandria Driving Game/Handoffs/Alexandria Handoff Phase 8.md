---
type: project
tags: [project, handoff, alexandria]
status: active
---

# Alexandria handoff: Phase 8 economy, saving and the shop (server side) (2026-11-13, Windows PC)

Project note: [[Alexandria Driving Game]]. Previous: [[Alexandria Handoff Phase 7]].

## Owner decisions this session
- Pick-up marker **A** (yellow ring + bouncing down arrow) is final; drop-off ring D stays. The Phase 7 taxi loop was committed and pushed on the owner's "A, commit it".
- Next work: "Economy and showroom".
- Faster taxis barely earn more (see the sim), so **each taxi has a visible fare bonus** (FARES x1.5, x2.2) on top of being faster.
- **First purchase in 10 to 30 s**: a short first ride (passenger 80 to 220 studs ahead, ride 250 to 600 studs, fixed fare 60) plus a **Turbo upgrade line** (5 levels). Taxis are the big goals.
- Version 1 taxis: **Classic Saloon (free) -> Modern Saloon -> Sport Coupe**, all in the yellow body / black roof taxi paint.
- **Showroom UI: a plain temporary look is OK** now; the Figma design replaces it after approval (same as the HUD).
- The owner then said **stop** and asked for this handoff.

## Economy (simulated, not yet playtested)
- `06 Attachments/scripts/design/alexandria_taxi_sim.py`: Monte Carlo over 20,000 jobs on the real 45-piece road (piece centres from Studio), TaxiConfig rules, average speed 60 % of top speed, U-turns, stop/board times, fuel cost.
- Result: a job takes about 44 s and pays about 91 (56 to 172). Coins a minute by top speed: Minibus 104, Classic 118, Modern 128, Sport Coupe 143, Supercar 162. Stops and boarding dominate, so speed alone is a weak upgrade.
- Ladder chosen (greedy cheapest-first play): Turbo 1 (50) at 0.3 min, Turbo 2 (90) 1.0, Turbo 3 (150) 2.3, **Modern Saloon 450 at about 6 min** (4.9 fares), Turbo 4 (250) 7.4, Turbo 5 (400) 9.5, **Sport Coupe 1,200 at about 16 min** (8.8 fares with the Modern). Inside the vault's 3 to 10 actions per early goal. Turbo level L: drain x(1 - 0.1 L), refill x(1 + 0.25 L).

## Built (in the place, saved as version 130)
- `ReplicatedStorage.Shared.TaxiConfig`: `TAXIS` (id, name, class, price, fare bonus, config, six showroom stats 0..1), `TaxiConfig.taxi(id)`, `TURBO_PRICES`, `TURBO_LAST_PER_LEVEL`, `TURBO_REFILL_PER_LEVEL`, `FIRST_FARE`, `FIRST_PICKUP`, `FIRST_RIDE`.
- `ServerStorage.Taxis`: clean templates `ClassicSaloon`, `ModernSaloon`, `SportCoupe` (Modern and Sport repainted: Paint = taxi yellow, Roof = black; hull anchored, pivot at the origin, tag Vehicle).
- `ReplicatedStorage.TaxiModels`: display copies (mesh parts only, anchored, no tags) for the showroom's ViewportFrame.
- `ServerScriptService.Lib.DataService`: the vault's tested module, unchanged.
- `ServerScriptService.Services.PlayerData`: profile per player (`coins`, `taxis` set, `taxi`, `turbo`, `firstRide`, `firstJoin`), session-locked saving, autosave 60 s, save on leave and BindToClose, kick on a failed load. Coins live in `leaderstats.Coins` (copied into the profile on change). Mirrors `Taxis` (comma list), `Taxi`, `TurboLevel` and `DataLoaded` on player attributes. Studio uses an in-memory store (API access off); a live server uses DataStore `SeaRoadPlayers_v1`. API: `Get`, `Coins`, `Spend`, `Set`, `GiveTaxi`.
- `ServerScriptService.Services.ShopService`: remote `Shop` with `{ action = "buy", id }`, `{ action = "drive", id }`, `{ action = "turbo" }`, replies `{ type = "Result", ok, action/why }`. One taxi per player in `Workspace.PlayerTaxis`, cloned from the template, attributes Owner, FareBonus, Fuel, Config, parked on the city lane of the road piece nearest the player (piece 22 when far away); only the owner can sit in it ("drive" also seats them). New `SquareSpawn` on the Raml Station square; the old test `SpawnLocation` is disabled at run time. On join, once data is loaded, the player's taxi is parked beside them.
- `TaxiService`: no longer makes leaderstats (PlayerData does); waits for `DataLoaded`; fares x the taxi's `FareBonus`; the first job is the short first ride (fixed 60) and clears `firstRide` when paid; resets a job whose taxi was destroyed (player chose another taxi).
- `VehicleController`: turbo meter uses the player's `TurboLevel`.

## Tested (Studio Play on the Windows PC, version 130, before the stop)
- No errors on server or client. Data loaded (`Taxis = ClassicSaloon`, `Taxi = ClassicSaloon`, `TurboLevel = 0`, coins 0). The player spawned on the Raml square; their own Classic taxi was parked on the road beside them; sitting in it gave the short first-ride passenger 174 studs away.

## NOT done or NOT tested
- **The showroom client UI does not exist yet** (`StarterPlayerScripts.Controllers.ShopController`): a TAXIS button, a panel with a ViewportFrame showing `ReplicatedStorage.TaxiModels[id]` turning (drag to spin), name, class, "FARES x1.5", six stat bars, price, BUY / DRIVE / "need N more", arrows to browse the three taxis, and a TURBO card (level n/5, next price, UPGRADE). Temporary look, same style as the TaxiController HUD. Purchases need feedback (sound, pop, confetti).
- Buying, driving another taxi, turbo upgrades and the seat lock have not been run. The first ride has not been driven to its drop-off. Saving across sessions not tested (Studio memory store resets each Play; the live DataStore never touched).
- The workspace test cars (Taxi_ClassicSaloon and the rows) are still drivable and still give jobs with fare bonus 1; consider removing or locking them once the shop UI exists.
- Studio disconnected right after saving, so the vault copies of `TaxiConfig` and `VehicleController` were not hash-checked against Studio (they were edited with the same changes; TaxiService, PlayerData, ShopService were copied word for word, DataService is the vault file). Check them first next session.
- Still open from Phase 7: nobody has listened to the sounds; real input and phones untested; TEST HOOK attributes still in `VehicleController`.
