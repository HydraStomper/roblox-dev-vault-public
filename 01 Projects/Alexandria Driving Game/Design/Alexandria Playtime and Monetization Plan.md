---
type: project
tags: [project, alexandria, retention, monetization]
status: in-progress
---
# Alexandria: playtime and monetization plan (2026-11-17)

Project: [[Alexandria Driving Game]]. Standards: [[Monetization]], [[Retention Systems]], [[Kids Audience Rules]], [[Purchase Handling]].
Road widening runs in another session ([[Alexandria Handoff Road Widening]]); map, landmarks, building variation and the level system belong to the Fable account. None of the work below touches them.

## What the game has now (Studio, place v265)
- Free Roam taxi loop, fuel, turbo 0..5, tricks (drift, close pass), tutorial, city map, travel, GPS.
- Showroom: 7 vehicles for coins (3 cars up to 1,200, 4 bikes up to 1,800). Turbo levels 50..400.
- Daily gift (20..80 coins, forgiving streak), quests (Free Roam only: 1 main, 3 small), weekly boards (coins, bike, race, wins).
- Modes: Sea Road Dash, Checkpoint, Racing (4 circuits). Lobby. Up to 60 players a server.
- **No Robux products at all** (no MarketplaceService anywhere), no badges, no music, no cosmetics, no friend features.

## Gaps that cut playtime (biggest first)
1. **Progression ends in about 30 minutes.** A ride pays about 170; the most expensive item is 1,800. After that there is nothing to buy. 14 more vehicles are already modelled and rigged in `ServerStorage.TestVehicles` but not for sale (CityHatch, FamilyWagon, Pickup, Desert4x4, Minibus, DuneBuggy, Supercar, Sport1000, DeliveryScooter, StreetNaked, Adventure, Dirt125, Dirt450; PatrolCar stays police only).
2. **No coin sink after the cars.** No paint, no cosmetics, no upgrades per car.
3. **Quests and badges only in Free Roam, and no badges.** Bike, Racing and Checkpoint have no goals beyond a best score.
4. **Nothing social.** No invite button, no reward for playing with friends. Friends make the longest sessions and bring new players (CCU).
5. **No music or radio.** Long drives are silent apart from engine and effects.
6. **Daily gift is too small** to matter once prices grow.

## Gamepasses and products (fair, never pay-to-win)
Every pass gives convenience or looks. Racing and boards stay level: a pass never changes speed, grip or a race result. Prompts only after the player taps the store.

| Product | Type | Price (Robux) | What it gives |
|---|---|---|---|
| 2x Coins | Pass | 199 | Double coins from fares, tricks, runs and shifts (not from quests, daily or coin packs) |
| Gold VIP Taxi | Pass | 349 | A gold-and-black Classic Saloon look with a VIP roof sign; same stats as the Sport Coupe |
| Paint Studio | Pass | 149 | Metallic, chrome and neon paints, plus underglow, on every owned vehicle |
| Turbo Flames | Pass | 79 | Turbo flame colours (blue, green, purple, rainbow) |
| Big Tank | Pass | 49 | Fuel lasts twice as long |
| Coin packs | Dev products | 25 / 99 / 299 | About 10 min / 45 min / 2.5 h of taxi earnings (sized after the new ladder) |
| Private servers | Dashboard | owner sets | Play with friends only (owner turns on in Creator Hub) |

## Shared contract between sessions
- `MonetizationService` sets a player attribute `Pass_<Key>` = true for each owned pass, after the profile loads and right after a purchase. Keys: `Coins2x`, `GoldTaxi`, `PaintStudio`, `TurboFlames`, `BigTank`. Every other system only reads these attributes.
- `PlayerData.AddCoins` applies the coin multiplier: x2 if `Pass_Coins2x` for earned coins, times the attribute `FriendBonus` (number, default 1) set by the social service.
- Product and pass ids live in one module `Shared.StoreConfig` (made by the monetization session).

## Work split (one owner per script; everything else read-only)
| Session | Owns | Done when |
|---|---|---|
| Garage ladder | TaxiConfig, ShopService, ShopController, DailyService numbers, `ServerStorage.Taxis` / `Bikes` | 20 vehicles for sale in a ladder to ~60k coins from `economy_sim.py`; Gold VIP taxi shown when `Pass_GoldTaxi`; daily gift scaled; Studio-tested |
| Store and passes | new MonetizationService, StoreController, `Shared.StoreConfig`, PlayerData (attributes, AddCoins multiplier, purchase log) | 5 passes and 3 coin packs created and working, receipts granted once, store tab opens from a HUD button |
| Goals and friends | QuestService, QuestController, TaxiService, new BadgeService, new SocialService | Quests in all four modes, 8-10 badges, invite button, friend bonus, rare passenger events, Big Tank read in fuel |
| Paint and radio | new PaintService, PaintController, RadioController | Paint shop with free colours for coins and Paint Studio colours for the pass, turbo flame colours, car radio with Roblox-licensed music |

## Studio etiquette (one Studio, several sessions)
- Before Play, `get_studio_state`; if another session is playing, wait. Stop Play as soon as the test is done.
- Edit only your own scripts; change shared scripts with targeted edits, never a whole-source overwrite.
- Do not publish. Save with `save_place` after your step works. `git pull --rebase`, commit only your own files, push.

## Result: store and passes (2026-11-17, place v283)
- **Created on Roblox** (Open Cloud, universe <universe id>, all for sale, taxi-style icons from `06 Attachments/alexandria/store_icons/make_icons.py`): passes 2x Coins 2092484565 (199), Gold VIP Taxi 2093852537 (349), Paint Studio 2093744559 (149), Turbo Flames 2094374536 (79), Big Tank 2093906520 (49); coin packs Coin Pile 3732692597 (25 R$, 1,500), Coin Bag 3732692612 (99 R$, 7,000), Coin Chest 3732692631 (299 R$, 25,000). **Coin amounts are placeholders** until the garage ladder lands; change `coins`/`text` in `Shared.StoreConfig` and the product descriptions.
- **Code**: `Shared.StoreConfig` (ids, prices, icons), `Services.MonetizationService` (only ProcessReceipt owner; `Pass_<Key>` on load and after purchase; packs granted once per PurchaseId, saved before PurchaseGranted; "Store" remote only opens prompts for known ids; Studio-only `ServerStorage.MonetizationTest` hook), `Controllers.StoreController` (STORE button after 60 s, PASSES/COINS tabs, OWNED tick, confetti + fanfare on a grant; every mode incl. Lobby), both in `PlaceConfig.MODULES`.
- **PlayerData**: `AddCoins(player, n, kind)` with kind `"earned"` (x2 with `Pass_Coins2x`, times `FriendBonus`) or `"bonus"` (as is); returns `(total, added)`. New `PlayerData.Save`, profile fields `receipts` (cap 200) and `passes` (passes bought in game, so a rejoin never waits on Roblox's cache). Earned: taxi fare, drift, bike run, checkpoint verdict and shift, race finish and lap. Bonus: daily, quests, admin, coin packs. The weekly coins board still counts the base fare, so passes give no board advantage. Fare, drift and the mode messages show the real (doubled) amount.
- **Studio test (Lobby, Play)**: the owner account owns every pass as the creator, so all five `Pass_` attributes came on at load via `UserOwnsGamePassAsync` (OWNED shown on every card). Through the test hook: earned 100 -> +200 with 2x, bonus 100 -> +100, earned with FriendBonus 1.5 -> +300, a spend is never multiplied; the same receipt twice -> PurchaseGranted both times, coins +1,500 once; "rejoin" (clear attributes and cache, apply as on load) restores the passes. No Output errors from these scripts.
- **Not tested**: a real Robux purchase prompt with a non-owner account (the owner already owns the passes; use a test account or Studio test purchase), a fare driven in Free Roam with the pass (covered by the AddCoins test), phone layout. Passes bought then refunded stay on (kept in `passes`).

## Result: garage ladder (2026-11-17, place v285)
- **Showroom**: 20 vehicles for coins plus the Gold VIP Taxi. The 13 rigged copies from `ServerStorage.TestVehicles` were cloned into `ServerStorage.Taxis` (CityHatch, FamilyWagon, Pickup, DuneBuggy, Desert4x4, Minibus, Supercar) and `ServerStorage.Bikes` (DeliveryScooter, Dirt125, StreetNaked, Dirt450, Adventure, Sport1000). Display copies (parts only, anchored, no `Vehicle` tag) are in `ReplicatedStorage.TaxiModels`. PatrolCar stays police only; TestVehicles is untouched.
- **Prices** (`Shared.TaxiConfig`; 170 coins a ride x fare, about one ride a minute, from `economy_sim.py` plus a ladder check). The 2026-11-15 prices are kept.
  - Cars: Classic 0 (x1), City Hatch 250 (x1.25), Modern 450 (x1.5), Family Wagon 800 (x1.8), Sport Coupe 1,200 (x2.2), Pickup 2,800 (x2.6), Dune Buggy 6,000 (x3), Desert 4x4 12,000 (x3.5), Minibus 25,000 (x4.2), Supercar 60,000 (x5). Waits 1.5, 2, 3, 4, 7.5, 14, 24, 42, 84 min; about 3 h to the top.
  - Bikes: Scooter 200 (x1.2), Delivery Scooter 350 (x1.35), Dirt 125 450 (x1.45), Moto 600 (x1.6), Cruiser 1,000 (x2), Street Bike 1,400 (x2.3), Sport Bike 1,800 (x2.6), Dirt 450 6,000 (x3.2), Adventure 18,000 (x4), Sport 1000 55,000 (x5). About 2.5 h to the top on its own.
  - The work and off-road vehicles (Pickup, Buggy, 4x4, Minibus, Dirt 450, Adventure) are slower than the Sport Coupe / Sport Bike in `VehicleConfig`; their higher fare, toughness and seats pay for them. Raise their topSpeed in `VehicleConfig` if kids feel they are worse.
- **Gold VIP Taxi**: `ServerStorage.Taxis.GoldTaxi`, a Classic Saloon in black with a gold roof, checks, trim and rims, and a gold "VIP" roof sign (SurfaceGui). It drives and pays like the Sport Coupe (config SportCoupe, x2.2). TaxiConfig entry `pass = "GoldTaxi"`: owned only while `Pass_GoldTaxi` is true. It is never sold for coins (ShopService rejects buy), and a saved Gold taxi falls back to the Classic without the pass.
- **Showroom UI** (`ShopController`): CARS / BIKES tabs, a scrolling list (name + price / OWNED / DRIVING / "🔒 VIP PASS"), arrows move within the tab, TAXIS and BIKES HUD buttons open their tab. The Gold taxi shows "🔒 VIP PASS" with no prompt ("Get the VIP PASS in the store!") and unlocks live when the attribute changes.
- **Daily gift**: 100, 200 ... 700 coins over 7 days (`DailyService` numbers only).
- **Fixes on the way**: DRIVING now uses a `TaxiId` attribute on the parked taxi (the Scooter never showed DRIVING because its config name differs). Switching taxis while seated no longer throws "VehicleSim: vehicle has no PrimaryPart" (old taxi is unparented, destroyed 1 s later).
- **Studio test (Free Roam, Play)**: bought and drove Supercar, City Hatch, Sport 1000 and Delivery Scooter via the Shop remote (each about 200 studs in 3 s, upright). Gold taxi drive refused with `Pass_GoldTaxi` false and the list showed the lock; it went OWNED / DRIVE live after setting the attribute true from the server. List scrolls (mouse wheel), tabs switch. No Output errors from game scripts (only plugin errors and an untrusted sound asset 920587237).
- **Coin packs resized** (`Shared.StoreConfig` `coins` and `text`, place v292): Coin Pile 5,000, Coin Bag 22,000, Coin Chest 75,000 (about 10 min / 45 min / 2.5 h at a mid-ladder x3 fare, about 510 coins a minute). Roblox product descriptions updated to match ("5,000 coins." / "22,000 coins." / "75,000 coins.", Open Cloud, owner OK 2026-11-17); names, prices and on-sale unchanged. The update call needs an image, so the same icon PNGs were re-sent (new icon asset ids 139022938111096 / 105728973759884 / 134932284474179, same pictures; `StoreConfig` icons still point to the old ids, which still work).
- **Not tested**: a real phone screen (layout checked only at the Studio window size), a fare driven with a new vehicle, and the VIP sign's text in the 3D world (the edit-mode capture does not render SurfaceGuis).

## Result: goals and friends (2026-11-17, place v295)
- **Quests** (`Services.QuestService`, `Controllers.QuestController`, now in Free Roam, Sea Road Dash, Racing and Checkpoint via `PlaceConfig.MODULES`). Always one MAIN goal (3, 6, 10, then 10 again; extra progress carries over) plus 3 daily quests, renewed at UTC midnight, all server-decided.
  - Free Roam draws 3 of 12 a day (seeded per player and day): deliver 5 / 10, drop 2 riders in town (district stops), earn 400 from fares, pass 5 cars close, chain 2 close passes, drift 3 combos, earn 40 drift coins, fill up at the pumps, travel with the map, drive a special rider, drive 2000 metres. MAIN: deliveries.
  - Bike: MAIN runs; score 400, pass 8 cars close, score 1000. Racing: MAIN laps; finish 2 races, top 3, win. Checkpoint: MAIN right calls; 8 right calls, catch 2 bad drivers (right PULL OVER), finish a shift.
  - Rewards are multiplied by the fare multiplier of the best vehicle owned (TaxiConfig ladder, rounded to 5) and paid as `"bonus"` coins (2x pass does not double them).
  - Turbo-time quest skipped: turbo runs only on the client, so the server cannot check it fairly.
  - Hooks: `onEvent(player, kind, value)` on TaxiService, TravelService, BikeService (`run`, points), RaceService (`lap`, `race` place) and CheckpointService (`right`, `catch`, `shift`); QuestService sets them and forwards every event to BadgeService. Save shape `quests = { day, mm[mode] = { t, n }, sm[mode] = { ids, p, c } }`; old `tier`/`main` become the Free Roam main goal.
  - Tracker moved right of the TAXIS/BIKES buttons (they covered it); in Checkpoint it sits on the right (the case card fills the left).
- **Badges** (`Services.BadgeService`): 10 badges, awarded once with a pcall'd `AwardBadge`, saved in `badges = { fares, got }`. **Ids are 0**: Open Cloud has no badge-create endpoint (404), so they need making by hand. Until then they are skipped and awarded later once ids are set.
  - Creator Hub > Alexandria > Engagement > Badges > Create a Badge (512x512 round icon, friendly name and one line each), then paste each id into `IDS` in BadgeService: FirstFare "First Fare" (first passenger), Fares100 "Taxi Pro" (100 passengers), NewCar "New Wheels" (a second vehicle), AllCars "Full Garage" (every vehicle), BikeRun "Sea Road Star" (a bike run of 1000 points), RaceWin "Winner!" (win a race), TopRank "Top Officer" (Checkpoint rank 6), Friend "Better Together" (play with a friend), Streak7 "7-Day Streak" (daily gift streak 7), Special "VIP Driver" (drive a special passenger). Roblox gives a few free badges a day per experience; more cost Robux, so make them over several days.
- **Friends** (`Services.SocialService`, `Controllers.SocialController`, every mode): `FriendBonus` = 1.2 while a Roblox friend is in the same server (IsFriendsWith, cached per pair, rechecked on join and leave), else 1; PlayerData.AddCoins applies it to earned coins. Pink "FRIEND BONUS +20%" chip under the coins. INVITE button (right column, under MAP) in Free Roam and Lobby opens Roblox's invite screen.
- **Taxi** (`Services.TaxiService`, `Controllers.TaxiController`): about 1 fare in 12 (not the first ride) is a special passenger: TOURIST (orange shirt, a map in hand, x2), JUST MARRIED (all white, x2.5), VIP (black suit, x3), with a sign and sparkles over the head. The fare card shows "VIP 282", and arrival gets an extra fanfare and confetti. Fuel drains half as fast with `Pass_BigTank`.
- **Studio test (Play, each mode)**: Free Roam: events moved MAIN 3/3 and the small quests; claims paid +60 and +30 once (a second claim was ignored). A forced VIP appeared with sign and suit; the scripted ride paid fare 282 (x3; +564 with the 2x pass). Big Tank fuel use over 300 studs 0.0334 -> 0.0167 (exactly half). FriendBonus 1.2 showed the chip; earned 100 -> +120, bonus 100 -> +100. INVITE shown. Bike: a real run counted toward MAIN; a 1200 score filled both score quests. Racing: laps / race places filled the right quests, claims +40 / +40. Checkpoint: a real TICKET verdict moved "8 right calls" 5 -> 6, shift claim +40. No Output errors from game scripts (only Studio plugins and the untrusted sound 920587237).
- **Studio test hook**: `ServerStorage.QuestTest:Invoke(player, "record" | "rare" | "friends" | "data", ...)`, made only in Studio.
- **Not tested**: two real friends in one server (the pair logic has a self-check; the bonus was forced), the invite prompt itself (Studio has no real invite screen), a rare passenger arriving naturally, TOURIST and WEDDING looks (only VIP was seen), a real race win, and a phone screen.

## Result: paint and radio (2026-11-17, place v300)
- **Paint shop** (`Services.PaintService`, `Controllers.PaintController`, `Shared.PaintConfig`): pink PAINT button (left, above DAILY GIFT) in Free Roam opens PAINT SHOP for the vehicle being driven. Tap a colour, then the big button: BUY (12 coin colours, base 150..600 times the vehicle's fare multiplier, rounded to 10: Classic 150..600, Sport Coupe 330..1,320, Supercar / Sport 1000 750..3,000; bought once per vehicle, then free to switch back; place v301, tested: Pink on the Classic cost 600), PAINT IT, ON NOW, FACTORY (the model's own look). Paint goes on the server copy in `Workspace.PlayerTaxis`, so everyone sees it; body panels only (`Body`, `Paint`, `SteerPaint`, `Mirrors`, `Pillars`, plus a `Roof` the same colour as the body). Glass, tyres, rims, trim and a black roof stay.
- **Paint Studio** (`Pass_PaintStudio`): Gold, Silver (metal), Chrome (reflective), Neon Pink/Green/Blue, free on every vehicle, plus UNDERGLOW: one PointLight under the hull (no shadows), in the paint colour. Shown LOCKED / "PAINT STUDIO PASS" until the attribute is true; it unlocks live, and losing the pass puts the factory look back.
- **Turbo flames** (`Pass_TurboFlames`): FIRE, BLUE, GREEN, PURPLE, RAINBOW in the same panel. `VehicleController` gets the colour from `PaintConfig.flame(player:GetAttribute("Flame"))` (one-line edit); `Flame` is "Fire" without the pass.
- **Radio** (`Controllers.RadioController`, Free Roam, Bike, Checkpoint, Racing): RADIO button next to the dash, only while seated in a vehicle. Tap: CHILL -> UPBEAT -> OFF. Music only while driving, Music group at 0.25, crossfade; it dips to half under coin, purchase and fanfare sounds. Tracks are Roblox-licensed APM Music (creator APMOfficial) in `Shared.SoundIds`: RadioChill 9046862941 "Sunset Chill (Bed Version)", RadioUpbeat 9044717069 "Higher Ground (b)". **Owner: listen once and swap if they don't fit.**
- **PlayerData (store session's file, targeted edit)**: profile field `paints = { [vehicleId] = { on, have, glow }, flame }`; settings `radio` (true) and `radioUp` (false), mirrored as attributes `Radio`, `RadioUp` through the existing Settings remote. PaintService mirrors `Paints` (JSON) and `Flame`.
- **Studio test (Free Roam, Play)**: bought Red with 1000 coins -> 800, body, mirrors and pillars red, roof/glass/tyres unchanged; the taxi respawned (hull removed) came back red. Without passes: Neon Pink, flame and underglow refused ("pass"); after setting both `Pass_` attributes from a server script: Neon Pink went on (Neon), 1 underglow light, Rainbow flame (6-colour emitter) on the seated taxi. Radio: CHILL played (loaded), UPBEAT switched track, OFF stopped it; the server got `Radio=false RadioUp=true`. No Output errors from these scripts (only the Studio character plugin and untrusted sound 920587237).
- **Not tested**: a real rejoin (Studio uses an in-memory store; paint uses the same profile save as taxis), a phone screen (checked at the 762x542 Studio window: PAINT narrowed to clear the quest tracker), how the tracks sound, and the panel's look.

## Round 2 design: keep players, bring friends, grow CCU (2026-11-17)
Sources: LihFolk notes [Discovery and the Algorithm], [From CTR to CCU], [Retention and Return Hooks], [Friend Invites Referrals and Experience Invites], [Experience Notifications and Return Prompts] (KAMELVAUL, local only). Our rules win: kids of all ages, never pay-to-win, no paid random items, no pressure.

### What Roblox ranks on, and what it means here
average CCU = sessions per day x minutes per session / 1,440. Recommendations rank on per-player averages from organic players: play-through rate (thumbnail), **bounce under 60 s and 61-180 s**, **play days** (day 1, days 2-7, days 8-28), **playtime up to 60 min a day**, **co-play days** (joins, invites, private servers), spend days. So: no slow start, a 45-60 min session, a reason to come back each day, and things that are better with friends. Small, repeat purchases count more than one big one.

### Biggest risks in the game as it is
1. **New players land in a lobby, pick a card, then sit through a teleport.** That is a menu and a loading screen inside the first 60 s, the exact bounce window. Fix: public servers run Free Roam; a new player is driving their taxi within 10 s; the other modes are entered from Free Roam (a mode button and/or a portal at Raml Station).
2. **Modes run in reserved servers.** Roblox's normal "Join" usually cannot follow a friend into a reserved server (check), so friends split up, and co-play days (a ranking signal) are lost. Fix: party travel (one TeleportAsync with the whole group of friends), and Free Roam on public servers where Join works.
3. **No measurement.** Without a funnel we cannot see where kids leave. Fix: AnalyticsService funnel steps (joined, seated, first pickup, first fare, first buy, 5 / 15 / 30 min, second mode) and economy events.

### Keep playing (session to 45-60 min)
- **Playtime gifts**: a gift bar on the HUD, 6 gifts over 30 min (coins, a paint chip, a short boost). Free, kind, pulls a session past the 30 min mark.
- **Rush hour** server event every ~12 min for 2 min: all fares x2, a banner and music sting. Everyone in the server sees it at once (shared moment, reason to stay "one more").
- **Taxi fleet** (accumulation hook): every owned vehicle you are not driving earns a little while you are away, capped at 8 h, collected on join with a big count-up. Ties straight into the 20-car ladder: more cars, more fleet income.
- **City sticker book** (collection): stickers for every special passenger, every district delivered to, every vehicle owned, every mode's first win. Milestones give paints and coins. Reads landmarks only; does not build any (map belongs to the Fable account).
- **Per-car upgrades**: engine / grip / nitro levels per vehicle (Free Roam only; Racing keeps its equal cars), a deeper coin sink.

### Come back tomorrow (play days)
- On leave / pause: "Tomorrow: 300 coins + new quests" preview card; fleet timer "full in 8 h".
- **Weekly goal**: 7 quest stars in a week give a weekly paint or horn (forgiving, no reset shame).
- **Notifications**: opt-in prompt only after the fleet is first set up ("Tell me when my fleet is full?"); one personal notification a day at most (13+ only, needs 100 visits). Update announcements every update (reach under-13s too).
- **Update rhythm**: small update every 2-3 weeks (a new car or paint set, a new special passenger), a bigger one every 2-3 months (a circuit, a city event).

### Recommend it (friends and sharing)
- **Two-sided referral**: the invited friend gets a welcome gift (Friend Yellow paint); the inviter gets a cosmetic (horn, then a flag on the roof) once the friend has played 10 min. Capped; set the Referral Rewards banner in Creator Hub to match.
- **Convoy fares**: the wedding couple's procession: friends who drive behind the bride's car to the hall all get paid and honk together. A co-op job only possible with others.
- **Race your friends**: a party starts a private race on any circuit together.
- **Photo mode** at landmarks (CaptureService): a clean screenshot with the player's car, shareable through Roblox's capture sharing. Kids share cool cars.
- Show off: painted and Gold cars are seen by everyone; a short "Nice car!" emote/horn reaction.

### Monetization round 2 (spend days, still fair)
| Item | Type | Robux | Why |
|---|---|---|---|
| Starter Pack (one time) | Dev product + flag | 49 | 10,000 coins + Starter Stripes paint + green turbo flame; the cheap first purchase |
| Rush Boost 15 min | Dev product | 19 | x2 fares for 15 min (stacks with the pass); small repeat buy |
| Fleet Manager | Pass | 129 | Fleet cap 8 h -> 24 h; convenience only |
| Gift a pass | Dev products | same prices | Buy any pass for a friend in the server |
| Private servers | Dashboard | 0-25 / month | Cheap or free: more co-play days |
| Premium perk | Free | - | +10% coins for Roblox Premium players (Premium payouts reward their playtime) |
Every card shows the free way too ("or earn it: day 7 gift"). No popups, no countdown offers.

### Store page and discovery (owner)
Title with a search word ("Taxi" or "Car"); icon and 3-5 thumbnails showing a real taxi on the sea road; test two thumbnails with Roblox's thumbnail experiments; plain description; private servers on.

### Proposed work split (round 2)
| Session | Owns |
|---|---|
| First minute and travel | PlaceConfig / Main / LobbyService: public servers = Free Roam, mode menu in Free Roam, party travel, analytics funnel |
| Keep playing | playtime gifts, rush hour, taxi fleet, sticker book, tomorrow card, weekly goal, notification opt-in |
| Friends and sharing | referral, convoy fares, race-your-friends, photo mode |
| Store round 2 | starter pack, Rush Boost, Fleet Manager, gifting, Premium perk |
Per-car upgrades wait until the fleet and sticker book are in (they touch the same vehicle data).

## Release schedule: public in 2 weeks (set 2026-11-17, target 2026-12-01)
Usage limits: run **one build session at a time**, each a single day's piece. A piece left half-done writes where it stopped in its result block.
| Day | Piece | Who |
|---|---|---|
| 1 | First minute: Free Roam on public servers, MODES button, party travel, funnel events | session r2-first-minute |
| 2 | Store round 2: Starter Pack, Rush Boost, Fleet Manager pass, Premium perk (gifting cut to update 1) | session r2-store |
| 3 | Keep playing A: playtime gifts, rush hour, tomorrow card | session r2-keep-playing |
| 4 | Keep playing B: taxi fleet, sticker book (weekly goal, notification opt-in if time) | session r2-keep-playing |
| 5 | Friends: two-sided referral, wedding convoy | session r2-friends |
| 6-7 | Badges in Creator Hub, private servers on (free or cheap), title, icon, 3-5 thumbnails, description | owner |
| 8 | Hand-drive every car and bike, fix what breaks | one session |
| 9 | Phone pass: 30+ FPS on a low-end phone, vehicles streamed whole (Atomic) | one session |
| 10 | Real playtest with 2-3 accounts: friend bonus, invite, party travel, convoy | owner + one session |
| 11 | Fix list from days 8-10 | one session |
| 12 | Soft launch: publish public, share with friends / a group, read the funnel | owner |
| 13 | Fixes from the funnel (where kids leave) | one session |
| 14 | Launch: small sponsored ad test, update announcement | owner |
**Update 1 (2-3 weeks after launch):** race your friends, photo mode, gift a pass, per-car upgrades, "Nice car!" reaction, a new car or paint set.

## Result: first minute and travel (2026-11-18, place v305)
- **Public servers run Free Roam** (`PlaceConfig.pick` returns "FreeRoam"; reserved servers still read the mode from teleport data). New players are seated in their taxi on join (ShopService one-line hook `spawnTaxi(player, true)`); Studio test: seated at ~13 s after Play, first ride and tutorial unchanged (step 1 text now "This is your taxi!").
- **Modes from Free Roam**: MODES button on the HUD (right column, above SETTINGS) opens the four mode cards (PICK A GAME, X to close, "YOU ARE HERE" on the current mode); a glowing **MORE GAMES** ring on the Raml Station square opens the same cards. Two taps to any mode. In Bike / Checkpoint / Racing, SETTINGS has **BACK TO TAXI** (was BACK TO LOBBY).
- **Lobby mode: kept as a fallback only** (Studio tests with Mode = "Lobby", or a Lobby place set in `PLACES`). Players never land there. Retire it later if nothing uses it.
- **Party travel**: picking a mode sends Roblox friends in the server a "Go with <name> to <mode>?" card (YES / NO, 8 s). Everyone who says yes goes with the picker in ONE `TeleportAsync`. Reserved servers now use `TeleportOptions.ReservedServerId` (a GUID; `ReserveServer` is deprecated). **`LobbyService.TravelParty(players, mode, data)`** is public; `data.private = true` gives the group a fresh reserved server of its own (for "race your friends"). Decision code tested in Studio (friend yes/no, no friends, timeout, stranger answer ignored, current mode ignored); real teleports only work in a published game.
- **Can Roblox's "Join" follow a friend into a reserved server? No.** Reserved servers can't be joined from a friend's profile, only by a teleport from our code (LihFolk [Joining Friends Parties and Private Servers]; the Roblox teleport docs only describe joining by teleport). So Free Roam stays on public servers, where Join works, and the other modes use party travel.
- **Funnel** (new `Services.AnalyticsService`, every mode; prints `[Analytics] ...` in Studio, records only in a published game): Onboarding funnel for new players: 1 Joined, 2 Seated, 3 First pickup, 4 First fare, 5/6/7 Played 5/15/30 min. Custom events: `Played5Min` / `Played15Min` / `Played30Min` (minutes carry across teleports), `SecondModeTried`, `Purchase` (unique users = first purchase). Economy events for every Coins change (Source / Sink). TaxiService has two one-line hooks (steps 3 and 4). **Where to read**: Creator Hub > Alexandria > Analytics > **Funnels** (onboarding) and **Custom events** / **Economy**; the data shows up about a day after publish.
- Files: PlaceConfig, LobbyService, LobbyController, TutorialController (1 line), new AnalyticsService; hooks in ShopService (1), TaxiService (2), SettingsController (3 strings).

## Result: store round 2 (2026-11-18, place v311)
- **Created on Roblox** (Open Cloud, all for sale, icons from `store_icons/make_icons.py`): **Starter Pack** dev product 3732959145 (49 R$, once: 10,000 coins + Starter Green paint on every vehicle + green turbo flame), **Rush Boost** dev product 3732959158 (19 R$, x2 earned coins for 15 min of play, stacks with 2x Coins and with itself), **Fleet Manager** pass 2092971002 (129 R$, sets `Pass_FleetManager`; the fleet session reads it for 8 h -> 24 h).
- **Code**: `StoreConfig.OFFERS` (Starter, Rush) and `RUSH_SECONDS`; every item has `free` ("or earn it: ..." on each card). `MonetizationService` grants offers once per PurchaseId, sets attributes `Starter`, `RushLeft` (counts down each second while playing, saved as `data.rushLeft`) and `Premium` (from `MembershipType`, live on `PlayerMembershipChanged`); never prompts a second Starter; `PromptPremiumPurchase` only from the Premium card. `PlayerData`: fields `starter`, `rushLeft`; `AddCoins` earned x2 while Rush runs, x1.1 for Premium. `StoreController`: OFFERS tab (Rush, Premium, Starter; Starter card hidden once bought), HUD chips under STORE ("x2 RUSH 12:44", "PREMIUM +10%"). Paint hook (targeted edits): `PaintConfig` paint `StarterGreen` (`starter = true`, end of the Paint Studio row), `PaintService`/`PaintController` unlock it and the Green flame when `Starter`.
- **Starter Stripes became "Starter Green"**: a paint is one colour on the body panels; real stripes need a texture on mesh cars. Product description says Starter Green.
- **Studio test (Lobby + Free Roam Play, test hook, no real purchases)**: Starter receipt +10,000 coins once, a retry Granted with +0, Starter card hidden; before Starter the paint and Green flame are refused ("starter" / "pass" with Turbo Flames off), after it both work and Purple stays locked. Rush: earned 100 -> 200 (2x pass) -> 400 with Rush; bonus coins not multiplied; second Rush stacks to 30:00; counts down; fake rejoin keeps the time left. Premium forced: 100 -> 440 (2 x 2 x 1.1). Fleet Manager attribute on (owner owns it as creator, and via the grant). No Output errors from these scripts.
- **Not tested**: real Robux prompts with a non-owner account, the Premium prompt, how the screen looks (screen capture timed out; positions checked by numbers, chips sit under the STORE button clear of the taxi HUD), phone layout. **Gifting** moved to update 1 (Make a Burger's gift inbox pattern in [[Purchase Handling]] is the plan).

## Result: keep playing A (2026-11-18, place v312)
- **Playtime gifts** (`Services.GiftService`, `Controllers.GiftController`, every mode but Lobby): gift bar top right of the goal pill ("GIFT 1/6", bar + "2:41", green pulsing "OPEN!" when ready, one tap: chest sound, confetti, "+20 COINS"). Gifts at 2, 5, 10, 15, 22, 30 min of play a UTC day; 20/30/40/50/60/120 coins times the best vehicle's fare (`QuestService.scaled`, now exported), paid as "bonus". Saved as `gifts = { day, secs, got }` (made by GiftService; PlayerData untouched). Player attribute `PlayMins`. **All coins**: PaintService has no free-unlock call, so no paint chip yet.
- **Rush hour** (`Services.RushHourService`, `Controllers.RushHourController`, Free Roam): last 2 min of every 12 min of UTC time, same moment in every server. Workspace attributes `RushHour` (2 / 1), `RushAt`, `RushEnd`. "RUSH HOUR IN 0:59" chip a minute before; orange pulsing "RUSH HOUR! FARES x2 1:42" banner with fanfare and confetti. TaxiService one line before AddCoins multiplies the fare by `RushHour` (stacks with 2x pass, Rush Boost, friend bonus). Studio-only `RushForce` Workspace attribute keeps it on.
- **Tomorrow card** (`Controllers.TomorrowController`, every mode but Lobby): "SEE YOU TOMORROW! / TOMORROW: 200 COIN GIFT + NEW QUESTS", slides in when SETTINGS or MODES opens, or when today's play crosses 30 min; at most once per 3 min, 7 s or a tap. `DailyService` State now sends `tomorrow` (one field). Fleet line comes with day 4.
- **Studio test (Free Roam, Play)**: test hook `QuestTest "gift" 125` -> bar showed "OPEN!", claim +20 coins, bar to "GIFT 2/6 2:25". `RushForce` on -> banner "RUSH HOUR! FARES x2 0:59"; scripted first ride (fare 60) paid +240 (x2 rush, x2 pass). Rush off -> RushHour 1, next in 117 s. SETTINGS opened -> card with "200 COIN GIFT". No Output errors from game scripts (only Studio plugins, the untrusted sound 920587237, DataStore in Studio).
- **Not tested**: the slide/pulse tweens (Studio rendered in the background, tweens froze), real 30 min of play, the gift bar's spot on a phone screen, the countdown chip in real time.
- **Day 4 next**: taxi fleet (+ fleet line on the tomorrow card), sticker book, weekly goal, notification opt-in.

## Result: keep playing B (2026-11-18, place v315)
- **Taxi fleet** (`Services.FleetService`, `Controllers.FleetController`, every mode): each owned vehicle you are not driving earns 40 coins an hour x its fare multiplier while you are away (Classic 40/h, Supercar 200/h; a full garage about 2,100/h), capped at 8 h, 24 h with `Pass_FleetManager`. Pass-only vehicles (Gold VIP Taxi) do not earn. Paid as "bonus" 5 s after the data loads (so Pass_ attributes are on), with a TAXI FLEET card: coins count up, "2 CARS · 3 H" or "FULL! 8 H IS THE MOST", COLLECT. Server time only: `fleet.at` is refreshed every 30 s while playing. Attributes `FleetRate`, `FleetCap`, `FleetAsked`. The tomorrow card adds "· FLEET FULL IN 8 H" once a fleet exists.
- **Sticker book** (`Shared.StickerConfig`, `Services.StickerService`, `Controllers.StickerController`): 40 stickers in 4 pages, built from TaxiConfig: SPECIAL RIDERS 3, CITY SPOTS 13 (TaxiConfig.PLACES; district stops from the map are not in the book), GARAGE 20 (coin vehicles), FIRSTS 4 (first fare, bike run, race win, Checkpoint shift). BOOK button (left, above PAINT, "!" when something is new) opens the book: bar "10 / 40", next milestone, tabs, colour stickers and "?" silhouettes. "NEW STICKER!" pop (several at once: "+3 NEW STICKERS!"). 25 / 50 / 100 % pay 500 / 1,500 / 5,000 bonus coins once. Fed by `QuestService.record` (one line) and two new TaxiService events on drop-off (`place:<name>`, `rare:<key>`; QuestService and BadgeService ignore them).
- **Weekly goal** (QuestService / QuestController): every claimed quest is a star; 7 stars in a UTC week (Monday start) pay 300 x the best vehicle's fare once (bonus). Chip under the tracker "THIS WEEK ★ 3 / 7" -> "DONE!". A missed week just starts again; nothing is lost. No weekly cosmetic yet (no horn or paint unlock API), so coins.
- **Notification opt-in** (FleetController): "Tell me when my fleet is full?" YES / NOT NOW, never at join: after COLLECT on the fleet card, or 4 s after the second vehicle is bought. YES calls `ExperienceNotificationService:PromptOptIn()` only if `CanPromptOptInAsync()`. Either answer is saved (`fleet.asked`), asked once.
  - **Owner, to send it** (13+ only, the experience needs 100+ visits): Creator Hub > Alexandria > Engagement > Notifications > Create a notification string: **"Your taxi fleet is full! Come collect your coins 🚕"** (under 99 characters). Sending is Open Cloud only (`POST https://apis.roblox.com/cloud/v2/users/{userId}/notifications`, scope `user.user-notification:write`, body with the string's message id). Roblox has no in-game scheduler for a later send, so it needs a small outside job: save each player's leave time (e.g. an OrderedDataStore keyed by userId, written on leave), and a cron (every hour) that sends to players whose leave time + cap is past and who were not sent one today. Not built: needs an Open Cloud key on a server the owner runs.
- **Studio test (Free Roam, Play)**: bought City Hatch and Supercar (driving Supercar) -> `FleetRate` 90 (40 + 50), "+2 NEW STICKERS!" card. Test hook `QuestTest "fleet"`: 3 h away (no pass) +270; 30 h away -> capped 8 h +720 ("FULL! 8 H"); with Fleet Manager 30 h -> 24 h +2160; 0 h +0. Opt-in card came up after the second car; "asked" saved `FleetAsked` true. A scripted taxi ride to Raml Station gave "Raml Station" and "First fare"; quest events for VIP, Tourist and 3 places -> 10 / 40 and the 25 % milestone +500 once (a 2nd-place race gave no win sticker). 7 quest claims -> weekly +1500 (x5 Supercar), chip "THIS WEEK ★ DONE!". Tomorrow card: "200 COIN GIFT + NEW QUESTS · FLEET FULL IN 24 H". No Output errors from game scripts.
- **Not tested**: a real rejoin after real hours (Studio uses an in-memory store; `fleet.at` rides the normal profile save), the opt-in prompt itself (Studio can't show it), tapping COLLECT / the book with a real click (checked by reading the UI), the book's look on a phone, Bike / Racing / Checkpoint firsts in their own modes (the event mapping was tested by events).
- **Files**: new FleetService, StickerService, StickerConfig, FleetController, StickerController; targeted edits in QuestService (sticker forward, weekly goal, test actions), QuestController (week chip), TaxiService (one sticker line), TomorrowController (fleet line). PlayerData untouched (new fields `fleet`, `stickers`, `quests.wk` are made by their services).

## Result: friends A, referral and wedding convoy (2026-11-18, place v319)
- **Two-sided referral** (`Services.ReferralService`, every mode). The INVITE button now sends launch data `ref<userId>` (SocialController). A friend who joins through an invite (`JoinData.ReferredByPlayerId`, or that launch data, polled for 5 s) on a brand-new profile (first join under 10 min ago) gets the **Friend Yellow** paint on every vehicle, put on their taxi at once (PaintConfig `unlock = "FriendGift"`, same path as the Starter paint), and a "A GIFT FROM YOUR FRIEND!" banner. After 10 min of play (any mode, over any number of visits) the inviter is credited once in the mailbox DataStore `Referrals` (key = inviter id; works while the inviter is offline): idempotent per friend, **3 a day, 20 for ever**; a friend over today's cap is tried again on their next visit. The inviter's server reads the box on join and every 2 min (read-only, so nothing is lost if a server stops) and keeps `data.refs`. Rewards: 1 friend = **FRIEND HORN** (an "ahooga" klaxon, attribute `HornId`, played by `TaxiService.Honk`), 3 friends = a yellow **roof flag** with a heart that everyone sees. Banners in the new `Controllers.FriendsController`. Save shape: `ref = { by, secs, sent }`, `friendGift`, `refs`.
- **Wedding convoy** (`Services.ConvoyService`, Free Roam). Every JUST MARRIED ride starts one (hook `TaxiService.onRide(player, "start"|"paid", rareKey, vehicle, drop, fare)`): the couple's taxi gets a big "♥ JUST MARRIED ♥ / JOIN THE CONVOY!" sign everyone sees (500 studs), and drivers within 500 studs get a "WEDDING! JOIN THE CONVOY!" banner. Staying within 90 studs behind the couple (not in front) for 4 s joins ("IN THE CONVOY!"). At the hall every member within 140 studs gets **50 % of the fare** as bonus coins (min 50), the couple's driver gets 50 % with followers or **20 % solo**; all convoy cars honk twice together, confetti for all. Ends when the couple's car is gone or after 5 min.
- **Hooks in other scripts**: TaxiService (`onRide`, `Honk` with `HornId`; Horn remote uses it), SocialController (invite launch data), PaintConfig / PaintService / PaintController (the `unlock` field; Paint Studio row now fits 8 swatches), PlaceConfig (`ConvoyService = "FreeRoam"`).
- **Studio test (Play)**: Lobby and Free Roam. Faked referral: welcome gave ref.by and FriendGift, the taxi turned Friend Yellow; a second welcome was ignored; 600 s of play credited the inviter once (box total 1), more play and a repeat credit were "dup"; 4 friends in one day gave ok, ok, ok, today (cap); claim set refs 3, HornId and the roof flag. Convoy: a stand-in couple car 30 studs ahead got the sign, the player's taxi behind it joined after 5 s, arrival paid +150 (fare 300, bonus so the 2x pass did not double it) and removed the sign; a couple car behind the player gave 0 members; solo arrival paid the driver +60. Self-checks for the mailbox caps and the "behind" test run in Init. No Output errors from game scripts (only Studio plugins and the untrusted sound 920587237). Test hooks (Studio only): `ServerStorage.ReferralTest`, `ServerStorage.ConvoyTest`.
- **Not tested**: a real invite (Studio has no invite screen, so ReferredByPlayerId / launch data were faked), a real JUST MARRIED ride with a second real driver, the horn and flag on a phone, the klaxon sound itself (not yet auditioned).
- **Moved to update 1** (owner, 2026-11-18): race your friends, photo mode, "Nice car!".

### Creator Hub: Referral Rewards banner (owner pastes)
Creator Hub > Alexandria > Engagement > Referral Rewards (or the experience's Social settings), turn it on and use:
- **Title**: Bring a friend, get a gift!
- **For the invited friend**: Free Friend Yellow paint for every car.
- **For you**: A Friend Horn when your friend plays 10 minutes, and a roof flag at 3 friends.
- Keep it matching the game: no coins promised, capped at 3 friends a day.

## Result: drive test of every vehicle (2026-11-19, place v334)
Free Roam Play, real held keys (`user_keyboard_input`): W 2.5 s, W+D 1.5 s, W+Shift 2 s (turbo on cars, wheelie on bikes), S 2 s. Every vehicle was owned through the admin ALL TAXIS button, with Turbo 5. Checked: seated, top speed, upright the whole run, rear wheel turning, no part more than 3 studs from where it started, camera within 60 studs, Paint Studio "Gold" on and back to factory.

| Vehicle | Top speed (studs/s) | Upright | Wheels | Parts | Camera | Paint | Wheelie |
|---|---|---|---|---|---|---|---|
| Classic Saloon | 86 | yes | turn | all on | ok | ok | - |
| City Hatch | 64 | yes | turn | all on | ok | ok | - |
| Modern Saloon | 76 | yes | turn | all on | ok | ok | - |
| Family Wagon | 87 | yes | turn | all on | ok | ok | - |
| Sport Coupe | 92 | yes | turn | all on | ok | ok | - |
| Gold VIP Taxi | 100 | yes | turn | all on | ok | ok | - |
| Pickup | 62 | yes | turn | all on | ok | ok | - |
| Dune Buggy | 109 | yes | turn | all on | ok | ok | - |
| Desert 4x4 | 70 | yes | turn | all on | ok | ok | - |
| Minibus | 75 | yes | turn | all on | ok | ok | - |
| Supercar | 131 | yes | turn | all on | ok | ok | - |
| Scooter | 56 | yes | turn | all on | ok | ok | 0 deg |
| Delivery Scooter | 52 | yes | turn | all on | once over 60 studs | ok | 0 deg |
| Dirt 125 | 76 | yes | turn | all on | ok | ok | 38 deg |
| Moto | 75 | yes | turn | all on | ok | ok | 0 deg |
| Cruiser | 78 | yes | turn | all on | ok | ok | 4 deg (15 on its own run) |
| Street Bike | 94 | yes | turn | all on | ok | ok | 30 deg |
| Sport Bike | 120 | yes | turn | all on | ok | ok | 29 deg |
| Dirt 450 | 100 | yes | turn | all on | ok | ok | 38 deg |
| Adventure | 94 | yes | turn | all on | ok | ok | 30 deg |
| Sport 1000 | 146 | yes | turn | all on | ok | ok | 30 deg |

- **Fixed: cars too twitchy and sliding (owner).** A plain turn without the handbrake slid 70 / 82 / 50 deg (Classic / Sport Coupe / Supercar), almost a spin. `VehicleConfig`: rear grip now above front (base 0.60 -> 0.78, Sport Coupe 0.86, Supercar 0.95, Dune Buggy 0.5 -> 0.7, bikes 0.68 -> 0.84), steering eases in slower (steerRate 7 -> 4.5), slide assist from 18 deg instead of 35 and stronger (slipAssist 18 -> 40, maxYawRate 2.2 -> 1.8). `VehicleSim`: a wheel's cornering grip comes first and throttle or brake only get what is left, so the gas no longer swings the tail out. After: 20 / 2 / 16 deg on the same turn; 2-5 deg for cars and bikes on open-road S-turns. The handbrake drift still works (89 deg on purpose), so drift coins are unchanged.
- **Fixed: hole near spawn (owner).** The side-street widening left gaps around the Raml Station plaza: an 8-stud wedge between the plaza and the District R side street, a 4-stud crack between the plaza and the Old Flats, a strip beyond the side street's far pavement, and an empty area behind the station. Filled with plain pavement slabs in `Workspace.GapFill` (top at 0.3, under the 0.4-0.6 walkways and never over asphalt). A rescan finds 7 small gap cells left within 130 studs of spawn, all under building edges. **For the map owner (Fable account):** past the area behind the station the map has no ground at all (at least 400 studs west and north); replace `GapFill` with real kit pieces and close the map edge.
- **Not checked:** a fare pickup with each vehicle, turbo on its own (it was held as part of each run), the low wheelies on the scooters, Moto and Cruiser (0-4 deg in the run, 15 deg for the Cruiser on its own), and the Delivery Scooter camera moment (seen once). Speeds include crashes: the test script cannot see the road, and right turns from the kerb lane often hit the kerb.

## Result: phone pass (2026-11-19, place v336)
- **Vehicles stream whole:** already true. Taxi and bike templates, `ReplicatedStorage.TrafficModels` and `Workspace.ParkedCars` are all `ModelStreamingMode.Atomic`, and a player's taxi is a clone of an Atomic template.
- **Load distance halved:** `Workspace.StreamingTargetRadius` 1024 -> 512 and `StreamingMinRadius` 64 -> 128 (StreamOutBehavior Opportunistic and PauseOutsideLoadedArea unchanged). From the same three camera views at spawn: parts loaded 14,292 -> 5,335, triangles 430-460k -> 245-252k, draw calls 840-880 -> 570-600. A Supercar on turbo at 160 studs/s never ran out of loaded road; the few "no ground ahead" points were off the map on the server too.
- **Checked, already fine:** map meshes use Automatic render fidelity (12,204; the 606 Precise ones are character bodies), building signs hide past 300 studs, shadows and signs off made no frame-time difference, the server runs at 60 Hz (heartbeat 0.2 ms, physics 0.6 ms), and the client held 60 FPS in Studio once the map had loaded. It was 15 FPS for the first seconds after joining while streaming filled in.
- **Not measured:** a real low-end phone. Studio caps at 60 FPS on this Mac and cannot show a phone GPU. Day 10's playtest should include one phone and use the dev console (F9 -> Stats) for FPS and memory. If a phone still drops under 30, next steps are: fewer traffic cars on phones (64 client-side cars of 34 parts each), lower `StreamingTargetRadius` to 384, and hollow-building walls with CastShadow off.
