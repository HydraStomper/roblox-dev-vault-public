---
type: note
tags: [handoff, medieval-last-stand]
---

# Medieval Last Stand: prompt for the next AI (2026-11-18)

Paste this to the next AI:

```
You are continuing the Roblox game "Medieval Last Stand" (a 24-player last-one-standing medieval battle for kids).

1. Open the Obsidian vault repo HydraStomper/roblox-dev-vault, branch `medieval-last-stand` (not main). Read, in order:
   CLAUDE.md, "01 Projects/Medieval Last Stand/Handoffs/Medieval Last Stand Handoff.md", then "01 Projects/Medieval Last Stand/Medieval Last Stand.md".
2. The game is the Studio place "[IN PROGRESS]" (placeId 85295369926659). Studio is the source of truth; the repo mirrors it
   (export route in the handoff file: hex lines in Studio's log + tools/export_from_log.js).
3. Where it stands (place v59): real UI coded and accurate at 1080p; the Map V1 arena and its lighting are the game map;
   a temporary lobby deck until the owner's builder makes the Sky Lobby; loot and inventory, and ranged weapons (bow, crossbow, knives), built and play tested;
   the owner's ice Sword, Axe and Dagger are the weapon models.
4. Your job, in order: supply drops; the few open loot and ranged checks; then saving and progression; then the shop.
   Details are in the handoff file under "The job right now".
5. Rules: kids audience, simple and clear; strict typed Luau, plain ModuleScripts; keep the lighting identical to
   Map V1; VFX simple and clear; ask before uploading assets to the group; do not touch "Loot The Luggage".
   If the place is in a play test you did not start, the owner may be playing: wait.
   After every change: export scripts, update the project note and the handoff file, commit and push to
   `medieval-last-stand`. The owner reviews on their phone: send short updates with screenshots.
```

Related: [[Medieval Last Stand]]

## Update 2026-11-19 (place v139): armor fitted to CorrectRig
Armor keeps its library size and is seated on `Workspace.CorrectRig` (WearBuilder SeatAll: least clipping into torso/head/legs, centred, right pieces mirror the left). Do not scale armor or hide body parts (owner rejected that). Rebuild with `require(ServerStorage.WeaponKitSource.WearBuilder).Build()` in a task.spawn (takes about 2 minutes). See the project note section "Armor fitted to CorrectRig at true size".

## Update 2026-11-20 (place v152): polish run
All 247 animations rebuilt by `source-tools/AnimPass4` (deeper lunges, snap and hold, new movement, real bow and crossbow) and re-uploaded (`anim_ids_pass4.txt`; old ids in `anim_ids_before_pass4.txt`). New: hit numbers / KO / flash / hit-stop (Fx "Dealt"), arrow on the string, camera aim and recoil, bolder swing trail, `GuideController` zone arrow, controls card stays 60 s for new players. To rebuild: clone-replace the source modules, `require(AnimPass4).Build()`, `AnimBuilder.BuildAll(defs, WeaponKit.Animations)`, upload one by one, then copy Bow->Longbow, Crossbow->HeavyCrossbow, Shield->Buckler/TowerShield folders. See the project note section "Polish run".

## Update 2026-11-21 (place v157): loot, locker, crates, daily, sounds
New modules: `Shared/Titles`, `UI/TitleMenus`, `UI/CaseOpen`, `UI/Rewards`, `UI/Daily`, `Controllers/TitleController`. Crates cost coins or gems; daily 7-day streak; armory in the middle (random every match); 14 woods crates (Map.WoodsLoot); helmets fitted by `WearBuilder.FitHelmets`. See the project note section "Loot, locker, crates, daily rewards, sounds".

## Update 2026-11-21 (place v165): UI redone Figma-first, daily skins, boots, shields, spectate, combo pace
New screens DailyRewards, CrateOpen, CrateResult, LockerTitles (+ rebuilt ShopCrates) imported from Figma frames `113:2`-`119:2`; new `UI/Style`; `WearBuilder.FitBoots`; `WeaponMount` fits shields by their box (`strapOut`); `Config.Tempo` / `Config.Recover`; admin DAILY NOW. Never set `Thickness` on an imported UIStroke (use `UIAnim.StrokeTo`). Norse has one shoulder guard on purpose (owner). See the project note section "UI redone in Figma first ...".

## Smart bots (owner, 2026-11-21): BUILT, place v171; spec and test notes in the project note ("Smart bots: the owner's full spec")
The owner gave the go on 2026-11-21 and answered every open question (friends' avatars and names, one-player start, no bots on leaderboards, mostly common skins, easier bots for new players, any weapon, crouch-sneak, weapon swaps, short team-ups, emotes). Owner's request: bots that really play when there aren't enough players, not just fight each other; they run when low; they don't rush the middle and fight at once (they visit the middle, then go into the woods, like real people); pathfinding never walks into blocks and adjusts to the terrain.
Owner's answers (asked up front):
- Live servers: bots fill a match up to **8** fighters (today `Config.BotFill` is Studio-only).
- Skill: **mixed** per bot (some easy, some decent, a few good).
- Look: player-like names and random avatars wearing armor skins; bot knockouts count like a real player's (normal XP, coins, kill stats).
- Skills: loot crates, armory and supply drops; heal with potions/bandages when safe; ranged weapons (bows, crossbows, throws) with real arcs, less accurate; block and dodge.
- Targets: everyone the same (whoever is close and looks beatable, player or bot).
- Bots can win; the match plays on after the last real player is out.
- Low health: mixed by personality (careful ones run to the woods and heal, brave ones keep fighting a low enemy, a few panic too late).
Plan: rewrite `ServerScriptService.Services.BotService` (today chase-the-nearest) around PathfindingService (agent size, terrain/material costs, stuck detection, re-paths), with a personality and skill per bot; add admin commands for bots (owner rule: new systems get admin commands unasked).
