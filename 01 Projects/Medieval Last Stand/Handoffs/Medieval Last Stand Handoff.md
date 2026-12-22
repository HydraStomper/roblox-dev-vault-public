# Handoff: Medieval Last Stand (for the next AI)

Branch: `medieval-last-stand` in `HydraStomper/roblox-dev-vault`. Last updated 2026-11-22 (place version 184). UI rule: every Canvas fills the screen with no aspect constraint; items carry their own and are placed by `UI/Layout` (see "UI fits every screen" in the project note and `02 Areas/UI/UI Scaling and Anchor Rules.md` section 7). The project note is newer than parts of this file: when they differ, the note wins.

## NEXT JOB: start here (2026-11-22, place v184)
**Robux items are LIVE in Creator Hub and wired into the game** (universe 10777120208, group 773539808). Regional pricing (Managed Pricing) is on for all of them; the owner agreed to the one-time Managed Pricing terms. The "Protect your revenue" question was answered "does not allow trading or gifting" (true: the game has none). Ids are in `Shared/Cosmetics` (`Cosmetics.Robux`) and `Shared/Swords` (`Swords.Packs`):
| Item | Kind | Id | Robux |
|---|---|---|---|
| VIP | pass | 2096725890 | 299 |
| 2x Coins | pass | 2097287725 | 199 |
| Lucky Spin x1 / x15 / x30 | product | 3734573279 / 3734573483 / 3734573607 | 49 / 599 / 999 |
| 100 / 550 / 1200 / 3000 Gems | product | 3734573658 / 3734573859 / 3734573914 / 3734573977 | 49 / 199 / 399 / 899 |
| Starter / Ocean / Clockwork / Inferno / Bone Pack | product | 3734574025 / 3734574198 / 3734574266 / 3734574320 / 3734574380 | 99 / 399 / 249 / 299 / 349 |

What each one does (all looks or currency only, never power):
- **VIP:** attribute `PassVIP` = 1; 25 free gems once a day (`Cosmetics.Robux.VipDailyGems`, saved day `VipGemsDay`); the gold "VIP" title (`Shared/Titles`, stat "VIP"). The design also lists "VIP banner" and "Gold name tag": not built (the title already shows in gold over the head); ask the owner before adding new visuals.
- **2x Coins:** attribute `Pass2xCoins`; `MatchService.reward` doubles match coins (the results screen shows the doubled number).
- **Lucky Spins:** saved field `LuckySpins`. Spin order: the free daily spin, then a lucky spin, then gems. A lucky spin weighs Armor and Crate prizes x3 (`Cosmetics.LuckyBoost`). The Spin screen shows "You have N lucky spins" and the button says LUCKY.
- **Gems / packs:** `EconomyService.processReceipt`, once per receipt (`data.receipts`).
- Passes are checked on join (`UserOwnsGamePassAsync`) and on `PromptGamePassPurchaseFinished`. The PASSES tab buy labels say OWNED once you have one.
- Admin: `spins N` (+ lucky spins) and `pass vip|coins` (toggle a pass for this session) in the panel and `/a`.

**Tested in play (v180):** passes read on join (the owner's account shows both as OWNED, and VIP gave 25 gems), a lucky spin used 1 spin and no gems. **Not tested:** a real purchase receipt: `ProcessReceipt` can't be called from a script, and Studio's test-buy dialog can't be clicked by the AI. **Owner: buy one gem pack and one sword pack in a Studio play test (free in Studio) to confirm.**

**Also done (v180):** squashed labels widened: Mastery weapon names, unlock names and levels, Locker card names (0.08-0.92 of the card), LockerTitles counts, ShopPacks buy labels. A finder pass at 1366x768 found no squashed text on any screen.

**Slow DataStore fix (v182):**
- Studio's DataStore sometimes hangs. Before this fix, a hang left the player unable to spawn.
- `SaveService` now waits at most 12 s (`LOAD_WAIT`). After that, the player plays on a temporary profile that is never saved (attribute `SaveTemp`).
  - The shop and Robux receipts wait during that time; receipts return NotProcessedYet, so Roblox retries them.
  - When the real progress arrives, it replaces the temporary profile and keeps the coins, XP, gems and counts earned meanwhile (`SaveSwap` during the swap). EconomyService does not hand out win gems again and re-shows owned items.
- Leaving never saves a temporary profile.
- The Studio store check gives up after 6 s and uses the memory store.
- Tested in play with a forced 4 s delay: the player spawned at once, and 100 coins earned on the temporary profile were kept after the swap.

**UI check in play, done (v184):**
- Checked on PC: Settings, Daily, Shop (Crates, Packs, Spins, Passes), Locker, Mastery, Results (win and eliminated, shown by firing Notify "Results").
- Fixed:
  - Every Robux price now shows what the player really pays (regional pricing, `livePrice` in `UI/Menus`); Packs already did. In the Netherlands, for example, Lucky 1x shows 40 instead of 49.
  - The spin button: on a free or lucky spin it shows FREE / LUCKY SPIN across the whole button with no gem icon, and the row line says what the spin costs.
  - OWNED fills the pass button with no Robux icon.
  - The VIP card lists only what VIP gives: "25 gems every day", "Gold VIP title", "Looks only". The design's "VIP banner" and "Gold name tag" lines are gone; build them only if the owner asks.
  - The AFK toggle label is widened.
- The squashed-text finder run in play finds nothing now.

**Left, for the owner:**
1. A test purchase in Studio (free there): one gem pack and one sword pack.
2. Phone check in the Device Emulator, which the AI can't switch on. Layouts were checked with `PhoneProbe` in Edit. 568x320 still overlaps.
3. The launch checks (see "The job right now" below), and icons for the passes and products (ask before uploading images).

Earlier, 2026-11-21 (v179, commits 53e4e74 and c918eea): phone button arc and 46 px touch minimum, shop X fix, spin wheel fixes, rarity labels, `DevTools.PhoneProbe`. 568x320 phones still overlap.

## Read first
1. `CLAUDE.md` (vault rules: kids audience, strict typed Luau, plain ModuleScripts, no frameworks, 30+ FPS on low-end phones, never pay-to-win).
2. `01 Projects/Medieval Last Stand.md` (full state: what is built, where it lives, what was tested, what is not done). The newest sections are at the end: "UI in Studio and coded", "1080p accuracy pass", "Lobby layout for the builder", "Map V1 is the game map", "Loot and ice weapons", "Ranged weapons", "Supply drops", "Core systems finished".
3. The vault's standards before building anything: `02 Areas/Scripting`, `02 Areas/Networking and Security`, `02 Areas/Game Design/Game Creation Process.md`.
4. The owner's two PDFs (not in the repo): the Game Design Document and "Systems, Animations & VFX". Ask the owner for them if you need them.

## Smart bots (owner spec 2026-11-21): BUILT and play tested, place v171 - see "Built and play tested" in the project note
Owner: bots that really play when there aren't enough players, not just fight each other. They run when low. They don't rush the middle and fight at once: they visit the middle, then go into the woods, like real people. Pathfinding never walks into blocks and adjusts its course to the terrain. All questions were asked up front; the owner said to start right after.

### Who plays
- **Fill:** live servers too, up to **8 fighters** in a match (`Config.BotFill`, today Studio-only). 8 or more real players = no bots.
- **Match start:** **one ready player is enough** on a live server: after the normal 20 s lobby wait, the match starts and bots fill it to 8 (today 2 real players are needed).
- **Bots can win.** The match plays on after the last real player is out (they spectate or wait in the lobby).
- **Targets:** everyone the same: whoever is close and looks beatable, player or bot.

### How they look
- **Avatar:** the look of a **random friend of a random real player in the match** (server side: `Players:GetFriendsAsync` on a player in the match, pick a friend, `Players:GetHumanoidDescriptionFromUserId`), on the same blocky R15 body players get (`AvatarService`). No friend twice in one match. Cache friends lists per player for the session.
- **Name:** the **friend's display name** (owner's choice).
- **Fallback** (nobody in the match has friends, the list can't be read, or the call fails): made-up looks (random skin tones, faces, hair and clothes from a set the AI picks) with a player-like made-up name.
- **Armor:** every bot wears a **random armor skin** on top (WearKit, same seating as players).
- **Weapon skins:** **mostly common**: Common/Rare most of the time, Epic or better now and then (rare skins stay special).
- **Loadouts:** **any weapon type** in the game, ranged included.

### How they count
- A bot knockout counts like a real player's: normal XP, coins and kill stats for whoever knocked it out; placement counts bots.
- **Leaderboards:** bots never appear on the Wins/Kills boards (real players only). Bots never save data.

### Skill and personality (per bot)
- **Skill mix:** some easy, some decent, a few good. Skill sets reaction time, aim spread, block/dodge chance, combo use and how well they pick fights.
- **New players:** when the real players in the match are low level (1-5), the mix leans to easy bots so a new player can win early.
- **Low health:** mixed by personality: careful bots run to the woods and heal; brave bots keep fighting an enemy who is also low; a few panic too late.

### What they do
- **Opening:** visit the middle (horn, armory, crates) for gear, then spread into the woods like people do; not everyone rushes the centre.
- **Loot:** open crates, take from the armory and supply drops; **swap to a better weapon** found on the floor.
- **Heal** with potions and bandages when safe (no enemy close).
- **Ranged:** bows, crossbows and throws with real arcs (the same RangedService projectiles), less accurate than a good player, worse for easy bots.
- **Defence:** block with a shield or blade and dodge (step aside, back off).
- **Zones:** leave a warned or closing zone in time, by path.
- **Extras (owner picked all four):** careful bots **crouch-sneak in the woods** near enemies; **short team-ups**: two bots may gang up on a strong player for a while, then split; **emotes**: cheer or wave after a knockout and on a win.

### Movement
- `PathfindingService` with the bot's agent size, material/terrain costs (prefer paths and grass, avoid water and steep rock), never walking into blocks; re-path when blocked or when the goal moves; stuck detection (no progress for a while: jump, step aside, re-path); smooth turning.
- Performance: few path computations a second across all bots, staggered thinking; must hold 30+ FPS on a low-end phone with 8 bots.

### Build plan
1. Rewrite `ServerScriptService.Services.BotService` (today chase-the-nearest) into small modules: navigation (paths, stuck, re-path), senses (who is near, who looks beatable, zone danger), brain (goals: loot, roam the woods, fight, flee, heal, regroup), combat (melee, block, dodge, ranged aim), looks (friends' avatars, fallback, armor, skins).
2. `MatchService`: live fill to 8, one-player start, match goes on after the last real player is out; `Config` numbers for everything.
3. Leaderboards skip bots; rewards and kill feed treat them as fighters.
4. Admin (owner rule: unasked): add bot N with skill, remove/freeze bots, show a bot's path and goal, set the bot skill mix, force friend looks or fallback.
5. Play test: 1 player + 7 bots for full matches, bots alone, the path test on the woods and the horn, phone frame rate in the Device Emulator.

## The job right now
The game is feature-complete for a first launch and play tested in Studio (place v133). Newest: shields upright, halberd/hammer blade facing fixed. An armor-fit attempt (widen pieces, hide covered body parts) was UNDONE at the owner's word: armor overlap with the blocky body is still open, do not redo that approach. Before that: every player spawns as the blocky R15 body with their own look (`Services/AvatarService`, Roblox's own spawning is off: respawn only through `AvatarService.Spawn`). Before that: everything in Workspace.MLS_Library (see "MLS Library" in the project note): 10 new weapon types, 122 skins with the gold rarity add-ons, three shield kinds, 12 armor sets worn in 3D, helmets / cape / banner / belt, backpacks, quiver, 74 new animations. Before that: the owner-only admin panel and `/a` chat commands (see "Owner admin panel and commands" in the project note; add new admin features there without being asked). Before that: the real swords (6 types with their own move sets, 66 skins, crates / levels / mastery / Robux packs, see "The real swords" in the project note). Before that: the owner's fix list (shield on the forearm, crates open on a tap of E, the game's own shift lock, top-middle notifications), UI motion from the owner's reference video, and full-body animations (legs work with the body). See the project note sections "Lobby tested, shop and economy..." and "Owner fixes, UI motion and full-body animations". Left, mostly for the owner:
1. **Owner checks:** try shift lock (Settings or Left Alt) and the new walk/run in a normal play test (the AI's test session had no camera script), listen to the sounds (`Shared/Sounds`), test on a low-end phone and with a fresh account, play with 2+ real players, and go through `02 Areas/Publishing and Analytics/Launch Checklist.md` (store icon and thumbnails, maturity questionnaire).
2. **Robux items** (sword packs in the PACKS tab: put the product ids in `Shared/Swords.Packs`; Passes tab, Lucky Spins, gem packs) say "coming soon" until the owner creates the products; then wire them through the vault's Purchase Handling note.
3. **Final weapon models** for Spear, Mace, Bow, Crossbow (placeholders; swords are done): the vault's style selection round, the owner picks.
4. Armor looks have no 3D model on the character yet; mastery rewards (skins, trail, title) are goals still to be made.
5. Analytics events (vault Analytics Plan) are not added yet.
6. Move the workbench (origin: VFX packs, weapon meshes) to ServerStorage before publishing.

## Core systems (2026-11-19)
- **Library pass:** skins `source-tools/LibraryBuilder`, wear `source-tools/WearBuilder` (-> `ReplicatedStorage.WearKit`, drawn by `Controllers/WearController`), moves `source-tools/LibraryAnims` (ids `anim_ids_library.txt`). Shields are types now (`Config.Shields`, Offhand = the type). Every weapon type has skins in `Shared/Swords`.
- **Admin:** `AdminService` (server, checks `Config.Admins` on every call, logs to `MLS_AdminLog`) + `AdminController` (panel, F8, `/a` chat, fly / noclip / spectate). Admin-touched players skip the leaderboards.
- **Swords:** `Shared/Swords` (types, skins, packs, mastery boost) + `WeaponKit.Swords` (skin models, built by `source-tools/SwordBuilder`); menus in `UI/SwordMenus`; move sets `source-tools/SwordAnims` (ids `anim_ids_swords.txt`). A skin is looks only; the type sets stats; mastery adds up to +10%.
- **Camera:** `Controllers/CameraController` (the game's shift lock, setting `ShiftLock`, Left Alt; camera effects). Never turn on Roblox's own lock.
- **Animations:** edit-time `source-tools/LegLayer` (leg IK) + `AnimPass3` (definitions) on top of `AnimDefs`/`AnimBuilder`; attacks have `<name>Move` upper-body twins that `WeaponAnimator.Play` uses while moving. Ids: `source-tools/anim_ids_pass3.txt`.
- **UI motion:** `UI/UIAnim` (`WindowIn`, `WindowOut`, `SlideFromLeft`; numbers in `UIAnim.Config`) used by `UI/Screens`.
- **Economy:** `Shared/Cosmetics` (catalogue, prices, rates, gems, mastery) + `Services/EconomyService` (remote `Shop`). Client: `UI/Menus` (Shop, CrateReveal, Locker, Mastery, Settings).
- **Sky Lobby:** `Services/LobbyService` (prompts, boards) + `Controllers/LobbyController`; knocked-out players go to `LobbyBalcony` (MatchService).
- **Sounds:** `Shared/Sounds` + `Controllers/SoundController` (listens to Fx / Notify / Match; `Play`, `PlayAt`, `SetGroupVolume`). Server Fx "Swing" from `CombatService.Attack`; your own swing plays from `InputController`.
- **Anti-cheat:** `Lib/MovementCheck` + `Services/MovementService` (`Allow(player, seconds?)` for any new teleport you add). Numbers in Config (`MoveCheckEvery`, `MoveTolerance`, `MoveStrikes`, `MoveHardSpeed`, `MoveKickAfter`, `MoveGrace`).
- **Saving:** `Lib/DataService` + `Services/SaveService` (`SaveService.Get(player)`; attributes are the live values). Add a saved field in SaveService's `FIELDS`.
- **Unlocks:** `Config.LevelFor`, `WeaponUnlock`, `WeaponPoints`, `MaxLoadoutPoints`, `LoadoutAllowed` (server: `FighterService.SetLoadout`; client: `UI/Menus`).
- **Test hooks (Studio only):** `ServerStorage.MLS_Debug` commands Start, Scale, Skip, Hurt, Give (MatchService) and Item, Drop, BotShoot (`Services/DebugService`).

## Loot: what is built (play tested 2026-11-18)
- `ServerScriptService.Services.LootService`: every `LootSpawn` part (22 crates and barrels around the horn) gets a ProximityPrompt "Open" (a tap of E since 2026-11-19, Style Custom). Opening hides the crate and drops one thing on the ground: a weapon (45%, one of `Config.LootWeapons`), a potion (30%) or a bandage (25%). Drops are in `Workspace.LootDrops` with a "Pick up" prompt and a gold ring. Crates close and drops vanish when a match counts down (and in the lobby). A knocked-out fighter drops their slot-3 weapon. Binds the `UseItem` remote.
- `FighterService`: new fighter fields `slot`, `floor`, `potions`, `bandages`; character attributes `Slot` (1-3, in hand), `Slot3` (found weapon), `Potions`, `Bandages`. `Switch(f, slot?)` (slot 1 primary, 2 secondary unless it is a shield, 3 found weapon; no slot = next), `ResetInventory`, `GiveFloorWeapon` (equips it, returns the old one), `AddItem` (max `Config.MaxPotions` 3 / `Config.MaxBandages` 5), `UseItem` (heal `Config.PotionHeal` 40 / `Config.BandageHeal` 25, plays the DrinkPotion / Bandage action animation, busy `Config.UseItemLock`).
- `Remotes`: new `UseItem("Potion" | "Bandage")`; `Switch` now takes an optional slot number (validated in CombatService).
- Client: `Controllers/LootController` draws slot 3, the lit in-hand slot, the bag buttons (Bag1 = bandage, Bag2 = potion, with counts) and the HUD's PickupPrompt for the Custom prompts (phone: hold the prompt itself). `InputController`: keys 1 2 3 pick a slot, 4 bandage, 5 potion, X still cycles. `FxController`: "Heal" and "CrateOpen" effects. `UIController`: slot buttons pick a slot, key help text updated, the old in-hand loop removed.
- Bots loot too (smart bots, 2026-11-21): `LootService.BotTargets` / `BotUse`.

## Supply drops (play tested 2026-11-19)
- `ServerScriptService.Services.SupplyDropService`: every `Config.SupplyDropEvery` (90 s) a 1.6x copy of the map's steel crate drifts down (`SupplyDropFall` 8 s from `SupplyDropHeight` 120) beside the `SupplyDrop` pad (the prize orb stands on the pad), with a gold light column. Middle of the map if that corner is closed; none from the final zone on. Hold 1.2 s to open: one `Config.SupplyWeapons` weapon, a potion and a bandage (through `LootService.Drop`). Notify `SupplyIncoming` / `SupplyLanded` / `SupplyOpened` drive the HUD event banner in `UIController`.

## Ice weapons
The owner said "you can use these assets for some of the weapons": the ice weapons on the workbench (origin of the place). Copies were made into `ReplicatedStorage.WeaponKit.Models`: **Sword** (from "Icey"), **Axe** (the big axe "Roblox (SurfaceAppearance)"), **Dagger** (one of the two "Axe" ice knives). Upright, +Y to the tip, -Z the front, scaled to 5.2 / 5.4 / 2.8 studs, with a `Grip` attachment. `RigController` and loot drops use `Models` first, then `Placeholders` (Spear and Mace still placeholders). Not yet used: the curved ice sickle ("Axe" at X 38) and the thin "Another dag". The workbench originals were not changed.

## Standing owner calls
- **VFX stay simple and clear** ("like the tribes 3v3 game"). No rings, lights, flipbooks or stacked layers unless the owner asks.
- **Lighting must stay identical to Map V1** (copied 2026-11-18; forest light and wind sway in `Controllers/WorldController`).
- **The real UI is in**: 16 screens in `StarterGui."Medieval Last Stand UI"`, run by `Controllers/UIController` + `StarterPlayerScripts.UI` (Screens, UIAnim, Popups, Menus). Matches the design within 2 px at 1080p. Keep `HudController` for its signals (its placeholder HUD is off). Never re-add a background image in Studio; dark shades stay full screen. Screens are cloned once by `UI/Screens` because a StarterGui folder is wiped on respawn.
- Do not invent final art; models follow the vault's style selection round.
- Ask before anything that creates assets on the group (uploads).
- The owner reviews on their phone: send screenshots (SendUserFile) and keep messages short.

## Where things are
| What | Where |
|---|---|
| Studio place | "[IN PROGRESS]", placeId 85295369926659, universe 10777120208 (group 773539808) |
| Map | `Workspace.Map` = the **Map V1** arena (made in the separate place Map V1, 136795548547803; moved in as group model 85990728077469), at X 4000, Origin (4000, 24, 0). MapBuilder is retired; the old grey box is `ServerStorage.MapGreybox` |
| Lobby | temporary grey-box deck in `Workspace.Map.Lobby` at Y 260 (attribute Placeholder) |
| Game code | `ReplicatedStorage.Shared`, `ServerScriptService` (Main, Lib, Services), `StarterPlayerScripts` (Main, Controllers, UI, UIScreenFit) |
| Weapon kit | `ReplicatedStorage.WeaponKit`: modules, `Animations` (77, uploaded), `VFXAssets`, `Models` (owner's ice Sword/Axe/Dagger), `Placeholders` |
| UI tools | `ServerStorage.DevTools`: FigmaUIBuilder, MLSUIImport, MLSUIFixups, MLSUIShadows, UIReview (show a screen at 1080p in Edit, `Dump()` for `ui/studio/compare_rects.js`) |
| Edit-time tools | `ServerStorage.WeaponKitSource` (AnimDefs, AnimBuilder), `ServerStorage.BotRig` (bot template) |
| Parked | `ServerStorage.WeaponKitDemo` (the animation/VFX review stage) |
| Workbench | the origin of the place: the owner's weapon meshes and VFX packs. Leave it alone |
| Source in this repo | `06 Attachments/scripts/medieval-last-stand/`: `game/` (shared, server, client, map), `kit/`, `source-tools/`, `demo/`, `data/animation_ids.txt`, `tools/` (incl. `tools/ui/`) |
| UI sources | `06 Attachments/medieval-last-stand/ui/` (HTML builder, textures, AI icons, Studio specs, shadows) |
| Lobby plan | `06 Attachments/medieval-last-stand/lobby/lobby-plan.html` |

Not in the repo (binary, Studio only): the map, KeyframeSequences, `VFXAssets`, weapon models, BotRig, the UI instances.

## How to work on it
- **Studio is the source of truth; the repo mirrors it.** Edit scripts in Studio (`multi_edit`, or `script.Source = [==[...]==]` from an Edit `execute_luau`), then copy them to disk without retyping: print each source as hex lines (`MLSX|run|path|index|hex`, 400 hex characters per line, then `MLSX|run|END`) and run `node tools/export_from_log.js <run> <scripts folder>`, which reads Studio's log file and rebuilds the files. Compare the length and the `(h*31+byte) % 2147483647` hash with the same hash computed in Studio.
- If the place is in a play test you did not start, the owner may be playing: do not stop it; wait.
- `execute_luau` cannot reach localhost, and modules required from it are fresh copies, not the running game. Drive tests through the game's own remotes, prompts (`prompt:InputHoldBegin()` from the Client, with the camera pointed at the prompt), real mouse input (`user_mouse_input`), or the Studio-only hook `ServerStorage.MLS_Debug:Fire("Skip", seconds)` / `("Start")` / `("Scale", n)` / `("Hurt", amount)` / `("Give", weaponType)`.
- A long `execute_luau` (over about a minute) is moved to the background; keep test steps short.
- All balance numbers live in `Shared/Config` and are placeholders for the balance pass.

## Known gaps
- Phone prompt tap and the phone Attack button not tested. Saving tested on the Studio DataStore only (not live, not two servers).
- UIStroke outlines from the import are ScaledSize: change their thickness only with `UIAnim.StrokeTo` (pixels make huge blobs).
- Not tested with two or more real players, on a phone, or with a gamepad.
- Sounds were picked by their descriptions (the AI cannot listen); the owner should audition them.
- R15 only. Two-handed weapons: left hand posed, not IK-locked.

## Working with this repo
- Commit to `medieval-last-stand`, not `main`. Keep the scripts folder in sync with Studio after every change, and update the project note and this file.
- Do not touch "Loot The Luggage" or the other games' notes.
