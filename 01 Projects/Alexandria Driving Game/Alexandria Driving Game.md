---
type: project
tags: [project, driving, alexandria]
status: draft
---

# Alexandria Driving Game (working title)

Source: `Alexandria Driving Game Build Prompt.pdf` (owner, wins over vault on conflicts). Design reference: browser game Alexandria Taxi (design only, no content). Look reference: Roblox "Bike Universe". Everything English. Never touch "Loot The Luggage"; no art from Make a Burger, Shear the Sheep, Fire Game.

## Goal
Open-city driving game in Alexandria, Egypt: four modes (Free Roam, bike mode, Checkpoint, Racing) as a lobby plus one place per mode. Models are the quality bar: fewer, perfect.

## Game Brief
| Field | Answer |
|---|---|
| Working title | Sea Road Rush (placeholder, owner pick 2026-11-12) |
| Pitch | Players drive a taxi along the sea front to pick up passengers so they can earn money for better cars. |
| Genre | Open-city driving (taxi job), plus endless bike run, police checkpoint, street racing |
| Setting | Real Alexandria (Corniche, Citadel of Qaitbay, Stanley Bridge, Montaza, Raml Station and trams, Sidi Gaber, Smouha); invented shops, malls, billboards |
| Audience | Kids of all ages ([[Kids Audience Rules]]) |
| Platform | Phone first (low-end at 30+ FPS), then tablet, PC, console |
| Players | Solo or together (Roblox servers, friends, private servers), 20 in Free Roam |
| Pillars | 1. Driving feels great (weight, drift, turbo). 2. Always one clear next job. 3. A city that looks finished and real. |
| Monetization | Fair, never pay-to-win, no paid random items; racing and leaderboards level for all; purchase prompt only after a shop tap |

## Core loop (Free Roam, taxi)
Action -> Reward -> Spend -> Stronger -> Repeat

| Step | What happens | Player sees/hears |
|---|---|---|
| Action | Drive to a passenger dot, stop beside them, drive to the marked destination | Minimap dot, beam, door sound, meter ticking |
| Reward | Fare plus trick combo (drift, air time, close pass) | Coin pop flying to HUD, count-up, rising pitch |
| Spend | Next taxi, fuel tank, paint | Showroom turntable, stat bars |
| Stronger | Faster, grippier, tougher car; more seats | Visible new car and stat bars |
| Repeat with | Longer fares, more passengers, new roads | New goal bar always shown |

- Every 30 s: pick up or drop a passenger, one trick combo.
- Every 5 min: a new car or upgrade is in reach.
- Every 30 min / days: all cars, leaderboard rank, daily reward, quests.
- Why fun: the feeling of weaving and drifting a taxi along a sunny sea road for money.

Other modes, simplest loop each:
- **Bike mode (working name Sea Road Dash):** endless traffic run, weave, wheelie, close passes, crash ends run (soft tumble, "Go again").
- **Checkpoint (working name Pull Over Patrol):** on foot at a lane, check licence (photo, date, class), verdict: Wave on / Ticket / Take licence / Pull over. 6-minute shift with a quota.
- **Racing (working name Street Circuits):** 4 circuits, 8 look-only supercars (same speed), 2 to 4 racers, practice vs clock.

## Goal and progression
Final goal: own every taxi, top every weekly board, fill the city index.

| # | Name | Unlocked by | New thing |
|---|---|---|---|
| 1 | Free taxi + sea front | start | pick up, drop off, turbo |
| 2 | Fuel stations | first 3 fares | fuel gauge (free tow if dry) |
| 3 | Second taxi | first purchase (~17 s of earnings) | stat bars, showroom |
| 4 | Tricks | after car 2 | drift/air/close-pass combo |
| 5 | Bike mode | menu card, free | scooter, wheelies |

Pace: vault default, fast early (first purchase 10 to 30 s), gentle later.

## Systems
**Currencies:** coins (fares, tricks, runs; one currency across taxi side). Bike mode gears are a later update (version 1 bike mods use coins or paint only; see Assumptions).

**Upgrades / cars:** built: 3 taxis in 3 classes (Classics: Classic Saloon, free; Saloons: Modern Saloon, 450; Sport: Sport Coupe, 1,200) with six stat bars, see `TaxiConfig.luau`. Planned: 8 taxis in 4 classes (Classics, Saloons, SUV and 4x4, Sport) (speed, acceleration, handling, brakes, toughness, seats). Prices are our own (see economy), not the reference's.

**Special systems:**
- [x] Quests (one main, up to 3 small), forgiving daily reward. - [x] Weekly light leaderboards with own rank (built and Studio-tested with the in-memory store; live DataStore not yet run, see [[Alexandria Handoff Phase 11]]). City index later.
- [ ] Rebirth: no.
- [x] Co-op: shared city, online events later (rich passenger, wedding procession).

## Economy numbers (simulated)
Tool: `06 Attachments/scripts/design/economy_sim.py`. Car ladder, 8 steps, base 100 coins, cost growth 1.7, income 6/s growing 1.45 per step: first purchase after 17 s, car 8 after 4.1 min of idle-optimal play, 0 of 8 levels outside the target band. Run for tuning only; real prices come from a second run with fare data from the grey box. Not yet playtested. First ten minutes of each mode: pending the grey box.

## World and models (Style Selection Round list)
Round runs on four representative models only (settled): starter taxi, apartment block with balconies and shutters, sea wall with railing and tiled promenade piece, driver character. The chosen look carries to the rest.

Full model list:
- Vehicles: starter taxi + 7 more across 4 classes, 2 motorcycles, minibus, patrol car, 8 race supercars, bike-mode bikes (scooter to sport), traffic cars, tuk-tuk, double-decker bus, tram.
- City: apartment blocks, shop fronts with awnings, sea wall and railing, tiled promenade, striped kerbs, road pieces, lamp posts, palms, benches, billboards, bus and tram stops, fuel station, showroom, fort, bridge with towers, palace gardens gate, main station with clock tower, flyover, tunnel mouth, checkpoint booth, cones, barriers.
- People: drivers, riders, officer uniform, passengers, pedestrians (read Roblox avatar docs first and add to [[Models and Building]]).
- Props: licence card, ticket pad, fuel pump, search finds, race gantry, checkpoint flags, pickups.

Map edge: buildings shoulder to shoulder with a backdrop wall, roads leave through dark tunnels, sea side open water to the horizon. Map layout is a later phase.

## Art direction
Low-to-mid poly, lightly realistic, flat-shaded. Look target Bike Universe (to be studied first-hand and added to [[Style Index]] as a style before the round). Menu look: dark navy panels, yellow outline and headings, chunky white capitals, taxi-check stripes. Taxi colours yellow and black. No real brands, badges, or model names; invented names ("Classic Saloon", "Seven-Seater Wagon").

## Feel and polish
Moments that must feel amazing: turbo kick (FOV + flame + sound), drift (smoke, tyre sound), fare payout, car purchase, bike wheelie, lamp post break in dust puff, bike crash tumble. Settings toggle for shake and camera effects.

## Controls
Phone: big stick or tilt option plus pedals, handbrake, turbo, horn; camera stays close at speed. PC: keyboard. Console: gamepad. Chase and driver's-eye cameras.

## Monetization
Fair only. Free for everyone: all modes, fuel, first taxi and bike, leaderboards.

## Scope (see Assumptions: version 1 suggestion awaiting owner confirm)
- Must have (v1): lobby; Free Roam taxi loop polished; bike mode polished; Checkpoint and Racing as grey box.
- Later: motorcycle/minibus/police roles, online events, full city map key, radio, 43 mods, 12 riders, ride together, second bike road, 4 racing circuits finished.
- Will NOT have: Arabic anywhere, smoking, real brands, accounts/room keys, graphics picker, outside music, follow-for-reward, ragdoll, crashes with injury.

## Kid-safe changes (from prompt)
Driver waves and hops in (no smoking). Checkpoint cartoon-soft (rubber ducks, hidden cat, watermelons). "Pull over" instead of arrest; runners get a bump and comic spin. Pedestrians always jump clear. Fines small and never below zero; no fuel = short free tow. Bike crash = soft tumble with stars. Licence check: big photo, green or red date stamp, class icon. Safety card kept before bike mode.

## Style choices
| Model | Chosen style | Notes |
|---|---|---|
| Starter taxi | Own look, approved 2026-11-12 (trial 2) | Smooth semi-realistic classic saloon after the owner's Bike Universe references: yellow body, black roof and arch flares, teal sea stripe and roof sign. Trial 1 (flat-colour low poly) rejected. Treat as the taxi's look unless the owner says otherwise |
| Cars (10) and bikes (10) | Same own look as the taxi, owner liked batch 1 | In Studio since 2026-11-12 |
| City models (all) | Car look, owner decision 2026-11-12 | Built straight in this look, shown one by one for a yes or no. Conflict with the build prompt (full style round): the owner's newer answer wins |
| Road piece, promenade + sea wall, apartment block, lamp, palm, bench, sidewalk | Car look, **owner approved 2026-11-12** (yes to A, B, C, D) | `alexandria_city_kit.py`, pictures `city_kit_v1_*.jpg`. See [[Alexandria Handoff Phase 4]] |
| Driver character | pending | |

## Milestones
- [x] Phase 0: read, project note, questions (this note)
- [x] Phase 1 built: one-taxi trial (Blender -> Studio, driven); owner approval pending
- [ ] Phase 2: driving core on a grey-box strip (physics, fuel, turbo, camera, phone controls)
- [ ] Economy simulated with real fare data ([[Economy and Balancing]])
- [ ] Grey box of all four modes
- [ ] Style selection (four models) and Figma UI approved
- [ ] Vertical slice (polished sea-front stretch, taxi loop)
- [ ] Map layout phase
- [ ] Content, polish, [[Game Quality Checklist]], launch

## Assumptions (gaps I filled)
| Gap | Decision | Reason |
|---|---|---|
| Game and mode names | Working names above; owner picks | Prompt asks for 3 to 4 options |
| Phase 1 taxi style | Flat-colour low poly trial car, not final | Style round is settled for four models only; trial tests pipeline and driving |
| Trial car vs "nothing built final before pick" | Trial is disposable, no final assets | Keeps the rule intact |
| Bike mode currency | Coins only in v1; gears later | Single currency across taxi side, smaller scope |
| Taxi count in v1 | 3 taxis (free, two paid) | Enough to test showroom and stat bars |
| Free Roam roles in v1 | Taxi only | Settled v1 scope |
| Tutorial | Short playable tutorial replaces key list; no cutscene in v1 | Vault onboarding rules |
| Leaderboards | Weekly, light, own rank | Vault retention rules, prompt |
| Roblox places | Lobby plus one place per mode, teleport between | Settled |
| Reference game play-through | Deferred to the style/study phase | Not part of Phases 0 to 2 |
| Remaining vault notes (UI, Scripting, Data, Networking, Performance, Audio, VFX, Monetization, Publishing, Figma import) | Read when their phase starts | Keeps usage lean on Pro |
| Blender transfer route | Vault's HTTP-server route needs sockets, blocked in restricted mode; test FBX or alternatives in Phase 1 | Restricted mode confirmed |
| Figma | Not connected this session (needs authorising); only needed at the UI gate | Prompt expects it connected |

## Owner answers (2026-11-12)
- Name: Sea Road Rush placeholder.
- Reference game may be used in my own way; bike road 2 = Stanley Bridge (later update).
- Kid-safe changes: keep all, build in now.
- Blender to Studio route: whatever is best (my call).
- Trial car style and four style-round models: OK as proposed ("for tests").
- Figma ignored for now; v1 scope and UI style not contradicted, treated as confirmed.
- Studio place not explicitly confirmed; trial car goes in the open Untitled Experience in Edit mode, removable.

## Open questions
None blocking Phase 1.

## Links
Relevant areas: [[Game Design]], [[Models and Building]], [[02 Areas/UI/UI]], [[Scripting]], [[Performance]], [[Monetization]]. Template: [[Project Template]]. Studio place: Untitled Experience (placeId <place id>), to confirm.

## Log
- 2026-11-12 Phase 0: read build prompt, Game Design area, Models and Building core notes, Style Index, UI Style Index, templates. Studio (1 instance) and Blender (3 default objects) both answered a read-only call. Blender execute_python is on and restricted.
- 2026-11-12 Phase 1: taxi built in Blender (25 parts, 996 tris), QA numeric pass, imported to Studio via OBJ + inline editable meshes, driven with R15 seated. See [[Alexandria Handoff Phase 1]].
- 2026-11-12 Trial 2 taxi built in Blender (8,452 tris, script in 06 Attachments/scripts/modeling). Not yet in Studio. See [[Alexandria Handoff Phase 1]].
- 2026-11-12 Owner approved the trial 2 taxi look ("i like it"). FBX exported to `06 Attachments/alexandria/taxi_v2.fbx` (3.6 studs per metre baked in); owner imports with File > Import 3D.
- 2026-11-12 Phase 2: driving core, drift and grey-box track built and measured; car batch 1 (9 cars + dune buggy) generated; scale now 4.0 studs per metre. See [[Alexandria Handoff Phase 2]].
- 2026-11-12 Bikes (10) built and exported; two-wheel physics added and measured on a placeholder. See [[Alexandria Handoff Phase 2]].
- 2026-11-12 Phase 3 (Windows PC): 10 cars and 10 bikes imported, rigged and drive-tested; taxi turned the right way round; parking bug fixed; rider hands and feet follow the wheel, bars and pegs. Owner: city models go straight into the car look with a yes or no each (no all-styles round). Map plan draft 1 sent. See [[Alexandria Handoff Phase 3]].
- 2026-11-12 Phase 4: owner said yes to map plan draft 1, vehicles fine (rider fixes later), reference study after the city models, save the place and copy code to the vault. Code copied to `06 Attachments/scripts/alexandria/`. First city kit (7 pieces) built in Blender in the car look and sent for a yes or no. See [[Alexandria Handoff Phase 4]].
- 2026-11-12 evening: approved city kit imported to Studio (FBX, scale factor 0.01), split into `ServerStorage.CityKit` templates by the new `ImportCityKit` tool, coloured, given collision, checked on a test street at x = -400 with R15 figures, and drive-tested with the taxi. Place saved (version 115). Vault folder made its own git repo on the shared GitHub remote; nothing pushed. See [[Alexandria Handoff Phase 4]].
- 2026-11-12 night: lamp posts and benches knock over when hit (bonk, tip-over, dust, pop, back after 25 s); cars pass through instead of stopping dead. Client predicts, server confirms. Drive-tested in Studio Play; sounds not auditioned. Place saved.
- 2026-11-12 Phase 6 start: owner answers: reference study matches, more city detail than Bike Universe is fine; skip playing the reference driving; landmarks reviewed in batches of 2 to 3; another game's 22 decals deleted from ServerStorage. Batch 1 built by `alexandria_landmarks.py` (fort L01 12.7k tris, causeway L02, tunnel mouth L03; QA clean) and sent as `landmarks_batch1_2026-11-12.jpg`. Owner: "Yes to both". Imported, placed in the slice by `BuildSeaFront`, walk and drive tested, place saved (version 122). Batch 2 (Raml Station square with clock tower, bus stops): owner "Yes to both", in the slice, walk tested, a fall-through gap in the square fixed, place saved (version 124). Batch 3 (showroom CORNICHE CARS, fuel station, 3 rooftop billboards): owner "Yes to all", in the slice, walk tested, place saved (version 125). The fort-to-showroom slice has no placeholders left. See [[Alexandria Handoff Phase 6]].
- 2026-11-13 Phase 7: first playable taxi loop on the slice (passengers as Roblox avatars, pick-up, ride, fare, coins, fuel with free tow and pumps, turbo, chase and inside cameras, engine/skid/horn/door sounds, temporary HUD with arrow and radar, big phone buttons). Fuel decided by playtest: drive over the kerb onto the forecourt, no driveway model. Script tested, place saved (version 128); owner picked marker A ("A, commit it"); sounds still to be heard.
- 2026-11-13 Phase 8: economy simulated on the real slice (`alexandria_taxi_sim.py`: 44 s and about 91 coins a job, speed alone barely raises income). Owner chose fare bonus per taxi, a short first ride plus 5 turbo levels, taxis Classic (free) / Modern 450 (x1.5) / Sport 1,200 (x2.2), temporary showroom UI. Built server side: saving (PlayerData on DataService), ShopService (buy, drive, turbo, own taxi per player, spawn on the Raml square), taxi templates; the showroom client UI is not built yet. Owner said stop. See [[Alexandria Handoff Phase 8]]. See [[Alexandria Handoff Phase 7]].
- 2026-11-13 Phase 9: temporary showroom UI (`ShopController`): TAXIS button, turning taxi on a platform, stats, fare bonus, BUY / DRIVE / NEED n MORE, turbo card, feedback on every press. Tested in Studio Play with mouse clicks: turbo 1-3, buy Modern Saloon, drive it, fare x1.5 offered (99 for a plain 66). HUD coin counter fixed. Place saved (version 132). Pushed on the owner's yes. Test cars and bikes moved out of the world to `ServerStorage.TestVehicles` on the owner's word. See [[Alexandria Handoff Phase 9]].
- 2026-11-13 drift combo: server-checked (TrickService on the car's own velocity, shared DriftScore rules), x1 to x3, 2 coins a second at x1, cap 30 a combo; meter with rising sound and payout fly-to-coins (TrickController). Tested on the skid pad: x3 combo shown +8, server paid +8. Place saved (version 134). Pushed on the owner's yes. See [[Alexandria Handoff Phase 9]].
- 2026-11-13 traffic: 12 approved cars on a server-time timetable in the lanes beside the median (no positions sent), queue behind a stopped taxi instead of hitting it, soft side bump; CLOSE PASS +3 x chain checked by the server. Parked taxi moved to the kerb lane. Tested in Studio Play: pass paid +3, queue and catch-up work. Place saved (version 136). Pushed on the owner's yes. See [[Alexandria Handoff Phase 9]].
- 2026-11-13 traffic drivers: every traffic car has a driver in the passengers' look (light figure, no legs, arms to the wheel, face), clearer traffic glass (0.75). Tested: 12 of 12 seated exactly while moving, no errors. Place saved (version 137). Pushed on the owner's yes. See [[Alexandria Handoff Phase 9]].
- 2026-11-13 Phase 10 (autonomous run, owner away): one master place with a Mode attribute (PlaceConfig), shared temporary UI kit, SETTINGS panel with camera effects and screen shake saved per player. Tested in Studio Play; place saved (version 139). See [[Alexandria Handoff Phase 10]].
- 2026-11-13 tutorial: four do-it steps on the first join (get in, GAS, passenger, drop off) with a ring on the button, tick, confetti, SKIP; saved as done. Tested in Studio Play; place saved (version 140).
- 2026-11-13 owner admin panel (server-checked id, every mode, buttons per mode, AdminTouched keeps scores off best lists); lost taxis now come back. Tested in Studio Play; place saved (version 141).
- 2026-11-13 Sea Road Dash (bike mode): safety card, automatic throttle, weave through 3 lanes of traffic, wheelies, server-checked close passes, endless road through the tunnels, soft crash with stars, result card and GO AGAIN, saved best. Wheelie slewing fixed in VehicleSim. Tested in Studio Play; place saved (version 145).
- 2026-11-13 Checkpoint grey box: officer on foot, one car at a time, licence card (photo vs driver, green/red date stamp, class icon), WAVE ON / TICKET / TAKE LICENCE / PULL OVER judged by the server, shift of 8, ranks, comic runner. Tested in Studio Play; place saved (version 146).
- 2026-11-13 Racing grey box: practice circuit on the slice (U-turns through median gaps), 7 gates checked by the server, lap clock, 8 look-only supercars, best lap saved. Tested in Studio Play; place saved (version 148).
- 2026-11-13 Lobby: four big mode cards with the player's records, PLAY teleports to each mode's place (Studio says it cannot), camera drifting over the sea front. Tested in Studio Play; place saved (version 150).
- 2026-11-13 travel and final checks: all modes in one place (public server = Lobby, reserved servers per mode with the mode in the teleport data), BACK TO LOBBY in Settings, test hook Studio-only, admin ids both owner accounts; all five modes load clean; 49 scripts match the vault; quality checklist answered in the handoff. Place saved (version 152), not published. Autonomous run finished. See [[Alexandria Handoff Phase 10]].
- 2026-11-13 Owner: "Yes, keep it" to all modes in one place with a private server per mode (no copied places).
- 2026-11-13 Checkpoint and Racing art (owner: "Yes to all"): booth, cones, lift barrier with a swinging arm; race gates, wide U-turn gate, start gantry with countdown lamps, tyre walls. In the game, tested in Studio Play; place saved (version 155).
- 2026-11-13 Fixed getting in and out of the taxi: GET IN prompt (walking in could never reach the seat inside the car body) and a working F / OUT button (Humanoid.Jump was overwritten every frame). Tested with real key presses; place saved (version 157).
- 2026-11-12 Phase 5: reference study sent as a private summary page (driving not played: browser hidden); grey-box of the fort-to-showroom slice built from the approved kit by `BuildSeaFront` (45 pieces, bay bend, tunnels, sea), surface and tunnel stop tested, place saved (version 118). See [[Alexandria Handoff Phase 5]].
- 2026-11-12 City kit exported as OBJ (FBX exporter broken in the Mac's Blender 5.3), centred per piece: [[Alexandria City Kit Export]].
- 2026-11-12 Reference study (Mac, in-app browser, guest, Free Roam taxi, solo, low graphics): menu, role and setup screens, opening cutscene with Skip, and the HUD match the brief. Differences: it runs on WebGPU with Havok physics (43 traffic cars, 34 pedestrians on low); loading screen shows a sponsor ad; a promo offers money for following social accounts (we do not); a billboard shows a politician (we do not). Not studied yet: Bike Universe, the other modes in play, controls beyond the key list.
- 2026-11-13 Sea Road Dash fix: a run now starts on the road piece with the most clear lane ahead (checked against the live traffic), and a soft lane-keeping pull steers an idle bike back to the lane centre (off while wheelieing, no score change). Tested in Studio Play, unsteered and nudged. See [[Alexandria Handoff Phase 11]].
- 2026-11-13 Checkpoint art in Studio: officer cap, vest, belt and shoulder badge on the player, and six distinct driver faces (hair, glasses, caps) on the traffic drivers, so cars and licence photos show them. OBJ to GLB, Open Cloud upload, `LoadAsset`; place saved (version 168). Tested in Play, drivers 2, 5, 6 not seen by eye. See [[Alexandria Handoff Phase 10]] section 9b and [[Alexandria Checkpoint Art Export]].
- 2026-11-13 Daily gift and quests: forgiving daily coin gift (one per UTC day, streak only drops by one, never to 0) on the lobby and Free Roam; Free Roam quest tracker with one main quest (deliver 3, 6, 10) and three small daily ones (close passes, drift combos, chain), server-tracked, paid on claim with a celebration. Admin RESET DAILY and SKIP DAY. Tested in Studio Play with real clicks; place saved (version 172). See [[Alexandria Handoff Phase 11]].
- 2026-11-13 Store presentation assets: icon 512 and four 1920x1080 thumbnails (Free Roam, Sea Road Dash, Checkpoint, Racing) from real Studio views, plus description, tags and four name options. Nothing uploaded; place unchanged. See [[Alexandria Store Page]] and [[Alexandria Handoff Phase 11]].
- 2026-11-13 Notes corrected (doc check against code): store page paint removed (no paint purchase in code; Sea Road Dash described as an endless run, not a race; description recounted); leaderboards unticked (none in code); taxi count stated as 3 built, 8 planned; Phase 10 admin ids, PLAY teleport pointer, daily reward row and script count (53 mirrored files) corrected. See [[Alexandria Store Page]] and [[Alexandria Handoff Phase 10]].
- 2026-11-13 Client-trust fixes: Sea Road Dash pays wheelie seconds only up to half the seconds the server saw the bike moving (and 25 s a run); Racing laps are checked on the server (teleports, gate distance and speed) and an impossible lap gives no coins and no best, with "Lap not counted, try again!". Tested in Studio Play; place saved (version 177). See [[Alexandria Handoff Phase 11]].
- 2026-11-13 Weekly leaderboards: LeaderboardService and LeaderboardController (Free Roam fare coins, Sea Road Dash best run, Racing best lap; UTC week key, top 10 plus own rank, admin-touched players excluded). Studio-tested in memory mode; place version 181. See [[Alexandria Handoff Phase 11]].
- 2026-11-13 Phone pass: reusable `OptimizePlace` tool (report, apply, measure) switched CastShadow off on 550 decor parts (shadow casters 2,024 to 1,474; collision untouched) and `PhoneLightingController` turns off depth of field and sun rays and lowers bloom on touch devices or low graphics quality. Studio-tested by driving the sea road, a bike run and a race gate; real phone FPS not measured; place version 183. See [[Alexandria Phone Pass]] and [[Alexandria Handoff Phase 11]].
- 2026-11-13 Map step 4 begins: the sea road runs on east with Stanley Bridge (12 pieces over a cove with a beach) and 8 more city pieces; the east tunnel moved to the new end. New tool ExtendSeaFront. Taxi, traffic and the Sea Road Dash loop tested over it in Studio Play; place saved (version 184). Street kit built, waits for a yes. See [[Alexandria Handoff Phase 11]].
- 2026-11-13 Street kit (K08 street, K09 crossroads, K10 T-junction, K11 sea road T, K12 bend), owner "Yes to all": imported, ImportCityKit taught, templates made and collision checked; place saved (version 186). Districts next. See [[Alexandria Handoff Phase 11]].
- 2026-11-13 District C (owner "Yes, build it"): a 3 x 3 street grid behind the sea road from the new street kit, joined at piece 47 by a sea road T; 69 buildings with the mosque and church, 8 named taxi stops that taxi jobs now use for drop-offs and pickups. New tools BuildDistrict and CityPaints. Drive and taxi jobs tested in Studio Play; traffic in the district and phone FPS not yet; place saved (version 189). See [[Alexandria Handoff Phase 11]].
- 2026-11-13 Traffic in District C: cars now drive both ways round the district's outer streets (2 lanes, 8 cars), built by TrafficService from the district's junctions. Checked on the road all the way round in Studio Play; inner streets have no traffic yet; place saved (version 190). See [[Alexandria Handoff Phase 11]].
- 2026-11-13 District B (Downtown / Raml): 12 junctions and 119 buildings behind the bay, entered from sea road piece 4, with 10 taxi stops and its own ring of traffic. BuildDistrict now builds any district from a config; outer T-junctions get a facing building (C rebuilt with them). Phone pass run on both districts. Drive, roads and traffic checked in Studio; place saved (version 192). See [[Alexandria Handoff Phase 11]].
- 2026-11-13 District D (Sidi Gaber / Smouha): 12 junctions and 105 buildings behind Stanley Cove, entered from sea road piece 64, with 10 taxi stops and a ring of traffic. Fixed mosque/church overlapping a shop row in every district (specials now sit mid-stretch; C and B rebuilt). Roads, overlaps, drive and traffic checked in Studio; place saved (version 194). See [[Alexandria Handoff Phase 11]].
- 2026-11-13 District E (San Stefano / Montaza): sea road extended east by 18 pieces with the tunnel moved to the new end, then a 3 x 3 district of 77 buildings and 8 taxi stops entered from piece 74. All four planned districts are now built. Roads, traffic, a drive in and a Sea Road Dash start checked in Studio; place saved (version 195). See [[Alexandria Handoff Phase 11]].
- 2026-11-13 Districts joined by the canal road (owner picked it over short link streets): a 5,260-stud inland road behind all four districts with a parapet, a canal and buildings, tunnels at both ends, 4 taxi stops and its own traffic; each district has an exit street to it. New tool BuildCanalRoad. Overlaps, roads, exits, traffic and drives checked in Studio; place now 23k parts, phone FPS not measured; place saved (version 197). See [[Alexandria Handoff Phase 11]].
- 2026-11-13 Racing vs bots: 3 computer racers (EASY/MEDIUM/HARD) on a server-timed path (`Shared.RaceBots`), 3 laps, position box, podium card with prize and RACE AGAIN, weekly win boards per level in the leaderboard (6 tabs). Prizes EASY 40/25/15, MEDIUM 90/55/30, HARD 160/100/55, 4th 10 everywhere, first win per level per UTC day +50 percent; MEDIUM and HARD raised from 70/45/25 and 120/75/40 after the economy sim (best case HARD about 86 percent of the taxi's 118 a minute). Studio-tested; place version 200. See [[Alexandria Handoff Phase 11]].
- 2026-11-13 Phone speed check (owner's pick): exact triangles read per mesh; the sea road's 74 old K03 apartments (16k triangles each, all alike) replaced by 121 varied building-kit copies (54 old flats, 67 shop rows) with the new tool SeaFrontBuildings. Workspace 4.08M to 3.12M triangles; worst road spot within the streaming radius 1.48M to 1.11M, average 0.79M; 30 of 251 spots still over 1M. Next: a lighter palm (needs the owner's yes), park the old test street. Real phone FPS not measured; place saved (version 204). See [[Alexandria Handoff Phase 11]].
- 2026-11-13 All four open items done (owner: "do all those now"): Raml Centre district and tram avenue joining the sea road to the canal road, 10 approved landmarks placed, tram rails and stops, full-screen city map (MAP / G), old test street parked. Tram car built by Fable, waiting for a yes. Place saved (version 210). See [[Alexandria Handoff Phase 11]].
- 2026-11-13 Sea road widened 25 percent (owner: too narrow): kerb to kerb 64.8 to 81 studs, 2 lanes each way plus the same median; sidewalk 16 to 7.9 and promenade 22 to 13.9 studs, the rest of the map did not move. K01, K02, K07, K11, tunnel mouths and the 12 bridge pieces regenerated in Blender and uploaded; one constant `Shared.RoadSpec` now feeds traffic, race gates, checkpoint, bike, taxi and the builders. Old templates kept in `ServerStorage.CityKit_Backup_RoadWidth`, rollback place version 212. Ground and obstacle sweep, race with bots, checkpoint, bike run checked in Studio; phone, two players, hand-driven laps not; place saved (version 221). See [[Alexandria Handoff Road Widening]].
