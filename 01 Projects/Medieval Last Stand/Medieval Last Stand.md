---
type: project
tags: [project, medieval-last-stand, pvp]
status: active
---

# Medieval Last Stand (working title)

## Goal
A 24-player free-for-all last-player-standing game: scramble for gear, shrinking zone and supply drops force fights, last player wins. Matches last 5 to 10 minutes. Robux never buys combat power.

Source documents (owner's PDFs, 2026-11-16): the Game Design Document and the Systems, Animations and VFX list. The owner hands out one pass at a time and reviews before the next.

## Passes
- [x] **Pass 1: weapon animations and weapon VFX** (2026-11-16)
- [~] **Pass 2: all animations and VFX, "great not good"** (2026-11-16, in progress, see below)
- [~] **Pass 3: map layout and game code** (2026-11-16, owner: "continue with the game, make a simple layout for the map then start coding"). Slice 1 is built and play tested, see below.

## Pass 3: grey-box map and the first playable loop (2026-11-16)
Place version 28. Everything is plain parts and a placeholder HUD, as the vault's Game Creation Process asks for a grey-box first.

### Map (grey-box, `Workspace.Map`, built by `ServerStorage.MapSource.MapBuilder`)
- 440 x 440 studs at (4000, 0, 0), far from the workbench at the origin. Run `require(game.ServerStorage.MapSource.MapBuilder).Build()` to rebuild; it only replaces `Workspace.Map`.
- Two roads split it into four quadrants around a round plaza: **NW Forest** (trees, watchtower with a ladder), **NE Farm** (windmill, barn, wheat, hay), **SW Mushroom Grove** (pond, waterfall cliff), **SE Village** (six cottages, well, stalls). The roads are the lines where zones close.
- Plaza: 8 loot tables and the supply-drop pad (not used by code yet). 24 spawn pads on a ring near the edge, all facing the middle. 28 tagged loot spots.
- Lobby deck: a glass floor 170 studs up over the south wall, so players spawn looking down on the whole arena (GDD: "spawn above the map and see the full arena below").
- Code reads the map through attributes (`Origin`, `Half`, `CenterRadius`) and tags (`SpawnPad`, `LobbySpawn`, `LootSpawn`, `SupplyDrop`), so the layout can change without code changes.
- Ground colours are dark on purpose: the place's lighting (Brightness 3 plus colour correction) washes pale floors to white. Lighting itself was not touched.

### Code (vault architecture: one Script, one LocalScript, plain ModuleScripts)
| Where | Modules |
|---|---|
| `ReplicatedStorage.Shared` | Config (every tunable), MapInfo, Remotes, Signal, Maid |
| `ServerScriptService` | Main, `Lib.RemoteGuard`, `Services`: FighterService, CombatService, ZoneService, BotService, MatchService |
| `StarterPlayerScripts` | Main, `Controllers`: RigController, InputController, FxController, HudController, SpectateController |

- **Match loop**: Lobby -> Intermission -> Countdown 5..1 frozen on the pads -> Playing -> Results -> Lobby. Everyone in the lobby goes in unless AFK is on. State replicates as attributes on `ReplicatedStorage.Match`.
- **Fighters**: players and bots share one record (health 100, loadout, sprint/crouch/block). Knockout is a fall, a star burst, then back to the lobby deck; no respawn into the match.
- **Combat**: all 5 melee weapons with their combo chain, finisher and heavy, plus shield block. The client plays the swing at once; the server checks the hit at the animation's Hit marker time with a box in front of where the fighter really stands, and walls stop hits. Block stops 80% from the front.
- **Zones**: quadrants close in a random order at 2:00, 4:00, 6:00, 8:00 (20 s warning each); at 10:00 the plaza shrinks to radius 22; at 11:00 damage everywhere, ramping up.
- **Bots**: fill a match in Studio (BotFill 8, live 0). Easy on purpose: calm for 12 s, slow swings, 60% damage.
- **Rewards**: XP and coins by placement, kept as player attributes for the session only (no saving yet).
- **Controls**: Attack = left mouse / R2 / button; Heavy = Q / R1; Block (hold) = F / L2; Sprint = hold Left Shift / L3; Crouch = C or Left Ctrl / B (hides the name tag); Switch weapon = X / Y. Touch buttons exist for all of them.
- **Lobby**: placeholder buttons for weapon, other hand and AFK, and "Watch the fight".
- Studio test hook: `ServerStorage.MLS_Debug:Fire("Skip", seconds)`, `("Start")`, `("Scale", n)`, `("Hurt", amount)` (Studio only).

### Decisions made where the GDD was silent (owner can overrule)
1. Zones are the four map quadrants, closing in a random order; the plaza is the last safe place.
2. A shield is worn in the Secondary slot and blocks; without a shield there is no block. With two weapons, X swaps them.
3. Bots only in Studio for now. Whether live servers fill with bots is the owner's call.
4. A live match needs 2 ready players.
5. Knocked-out players go back to the lobby deck and get a spectate camera.
6. The review demo (`WeaponKitDemo`) was moved to ServerStorage so it does not run in matches; Roblox's default Animate and Health scripts are replaced by empty ones (the kit animates, no free healing); mouse lock on Shift is off so Shift can sprint.

### Tested in a Studio play test (one player plus 7 bots), no script errors
- Full loop three times: auto start, countdown, fighting, knockouts, placement and rewards, winner, back to lobby, next match.
- Player hits on a bot: 14, 14 and 30 damage (sword light, light, heavy). Blocked hits took about 1.7 health, unblocked 7 to 18.
- Real key presses: heavy attack, block, crouch and sprint play at once and the server confirms them.
- Zones: warning, close, final shrink, sudden death, reset. Loadout change, weapon swap, refused bad loadouts, AFK.
- Spectating after a knockout.
- Bugs found and fixed: bots knocked a standing player out in 6 s (now gentle); a bot that could not move never attacked.

### Not tested
- Two or more real players (other players' weapons and trails were only seen on bots).
- A phone: touch buttons, HUD size, frame rate. Gamepad.
- Players leaving mid-match. Strict type analysis of the new modules (the runtime does not check types).

### Not built yet (next slices)
Ranged weapons (bow, crossbow, thrown), floor loot and inventory/backpack, consumables, supply drops, saving (DataStore), levels and unlocks, shop and economy, real UI (owner's style through Figma), sounds, movement anti-cheat, owner admin panel.

Shots: `06 Attachments/medieval-last-stand/map-greybox-*.jpg`, `game-*.jpg`. Source: `06 Attachments/scripts/medieval-last-stand/game/`.

## Pass 2 (current state, 2026-11-16)
Owner's feedback on pass 1: the bow felt weird; add combos for every weapon; add movement animations; VFX must be great, using the owner's two packs in Studio (a `VFX` folder and a `VFX PACK` group). Blender only if it is better than Studio for animating (it was not used).

Done so far:
- Bow draw re-solved (hand lands at the cheek), plus a QuickShot.
- **77 animations, uploaded to the group (773539808) on 2026-11-16 with the owner's yes.** Every Animation in `WeaponKit.Animations` has its AnimationId; ids are recorded in `06 Attachments/scripts/medieval-last-stand/data/animation_ids.txt`. All 77 load from their ids in a play test. Changing a pose now means re-uploading that one animation and updating its id (the `Source` KeyframeSequence stays under each Animation):
  - Sword, Axe, Spear, Mace, Dagger: Equip, Idle, Light1-3, Heavy, Finisher
  - Shield: Equip, Idle, BlockRaise, BlockHold, BlockHit, Bash
  - Bow: Equip, Idle, Draw, AimHold, Release, QuickShot
  - Crossbow: Equip, Idle, Aim, Fire, Reload, Bash
  - Thrown: Equip, Idle, WindUp, WindUpHold, Release, QuickThrow
  - Movement: Idle, Walk, Run, CrouchIdle, CrouchWalk, JumpStart, Fall, Land
  - Action: HitReact, Stagger, Death, Pickup, DrinkPotion, Bandage
  - Social: Wave, Cheer, Victory, LobbyIdle
- Best pack pieces copied into `ReplicatedStorage.WeaponKit.VFXAssets` (16 effect meshes, 29 emitter sets).
- New modules: **VFXCore** (pack textures, meshes and emitter templates, burst cap), **WeaponVFX v2** (SlashArc per attack, Hit, GroundSlam, Block, Launch, ArrowTrail, BowCharge), **GameVFX** (DeathBurst, FootstepDust, SprintTrail, LandPuff, PotionSparkle, HealGlow, CoinPickup, GemPickup, LevelUp, Milestone, CrateOpen, RarityBeam, VIPAura, ZoneWall, ZoneWarning, SupplyBeacon, SupplyLanding, WaterfallMist, AmbientLobby), **MovementAnimator**.
- Fixed: pack textures are painted on black, so they only work as additive glow (LightEmission 1); dust uses Roblox's built-in smoke texture.

Pass 2 screenshots: `06 Attachments/medieval-last-stand/pass2-*.jpg`.

### VFX v3: simple and clear (2026-11-16)
Owner on v2: "the vfx is too much honestly, make it like the tribes 3v3 game, simple but clear vfx". **This overrules "great, not good" for VFX: clarity beats spectacle.** Rules now in `WeaponVFX` and `GameVFX` (same function names, so nothing that calls them changed):
- One idea per effect, at most 3 layers; combat effects live 0.3 s or less; no lights, no pack flipbooks, no big meshes.
- Swing trail: one thin streak, white at the blade edge, then the class colour (sword blue, axe orange, spear cyan, mace purple, dagger green, thrown gold). Light hits and spins draw nothing else; big swings/thrusts (scale 1.2+) get one faint shape.
- Hit: white 4-point star pop plus 4-6 short class-colour streaks. Block: blue-white star plus gold sparks. Slam: low dust puff. Arrow: one thin streak. Bow charge: one soft glow that grows, a star ping at full.
- Game effects: small star bursts and dust; crates show rarity by colour first; rarity and supply beams are a single beam; zone warning is a faint orange ground ring; VIP auras run at half the pack's density.
- **No rings**: the pack's ring textures (Ring, SoftRing, SpikyRing) draw as filled bubbles or splashes, and the Ring mesh is a thick white torus. Only the zone warning keeps a faint ring mesh.
- `VFXCore` active cap is 40.

Play tested in Studio (no script errors; 14 "infinite yield" warnings at start are the demo waiting for streamed rig hands, harmless). Shots: `06 Attachments/medieval-last-stand/pass3-simple-*.jpg`. Place saved as version 19. **Owner approved VFX v3 on 2026-11-16 ("Looks good").**

## Source on GitHub
All module source is exported to `06 Attachments/scripts/medieval-last-stand/` (kit, source-tools, demo). The exported files match the Studio scripts byte for byte (checked 2026-11-16). **The Studio place is still the source of truth** for things that are not text: the 77 KeyframeSequences/Animations, `VFXAssets` (pack meshes and emitters) and `Placeholders`. Animations can be rebuilt from `AnimDefs` with `AnimBuilder`. See `HANDOFF - Medieval Last Stand.md` in the repo root.

## Pass 1: Weapon Kit
Studio place: "[IN PROGRESS]" (placeId 85295369926659, group-owned). Everything is new folders; the owner's weapon meshes in Workspace were not touched.

### Where it lives
| Place | What |
|---|---|
| `ReplicatedStorage.WeaponKit` | The reusable kit: 5 modules, `Animations`, `Placeholders` |
| `ServerStorage.WeaponKitSource` | Edit-time tools: `AnimDefs` (pose data), `AnimBuilder`, `Placeholders`, `PreviewRig` |
| `Workspace.WeaponKitDemo` | Review stage: 9 rigs loop every animation and effect. Delete after review |

### Modules (plain ModuleScripts, strict Luau, presentation only)
- **WeaponConfig**: one entry per weapon type (hand, trail style, accent colour, light chain, heavy). No combat numbers.
- **WeaponMount**: `Attach(rig, weapon, type)` welds any model into the hand. Grip is found from an Attachment `Grip`, else a root part named `Handle`, else automatically (longest side is the weapon, heavy end is the tip). Optional `TrailBase` / `TrailTip` attachments.
- **WeaponAnimator**: `new(rig, type)`, `Play(name)`, `Stop`, `OnMarker(marker, fn)`. Works on any rig with an Animator and R15 joint names.
- **WeaponVFX** (client): `SwingTrail`, `Hit`, `Block`, `ArrowTrail`, `BowCharge`. Burst cap 20, built-in textures only.
- **Wield**: one call that mounts, loads animations and wires the trail to the `TrailOn` / `TrailOff` markers. `Equip()`, `Play(name)`, `NextLight()` for the combo chain.

Grip convention for final weapon models: origin where the hand holds it, **+Y to the tip, -Z is the leading edge**. Shield: outer face is -X. Bow: string toward +Z, arrows leave along -Z.

### Animations (47, upper body only so they layer over walk, sprint, jump and crouch)
| Type | Animations |
|---|---|
| Sword | Equip, Idle, Light1, Light2, Light3, Heavy |
| Axe | Equip, Idle, Light1, Light2, Heavy (two-hand slam) |
| Spear | Equip, Idle, Light1 (thrust), Light2 (sweep), Heavy (lunge) |
| Mace | Equip, Idle (on shoulder), Light1, Light2, Heavy (ground pound) |
| Dagger | Equip, Idle, Light1, Light2, Light3, Heavy (plunging stab) |
| Shield | Equip, Idle, BlockRaise, BlockHold, BlockHit |
| Bow | Equip, Idle, Draw, AimHold, Release |
| Crossbow | Equip, Idle, Aim, Fire, Reload |
| Thrown | Equip, Idle, WindUp, WindUpHold, Release |

Markers: Equip, TrailOn, TrailOff, Hit, Charge, BlockUp, Impact, Nock, DrawStart, FullDraw, Release, Fire, ReloadStart, Cock, BoltIn, Ready, WindUp.

To change an animation: edit the pose table in `AnimDefs`, then run `AnimBuilder.BuildAll(AnimDefs, WeaponKit.Animations)` from the command bar. `AnimBuilder.Sheet` builds a pose contact sheet for checking.

### VFX
- Swing trail per class: sword icy blue arc, axe hot orange crescent, spear thin cyan streak, mace gold-to-purple smear with falling sparks, dagger short green flick, thrown gold ribbon.
- Hit spark: star flash, ring, streaks and stars in the class colour; heavy is bigger with a dust puff. No gore.
- Block spark: steel-blue double ring with sparks thrown back off the shield face.
- Arrow trail: camera-facing ribbon plus glitter, also used for bolts and thrown weapons.
- Bow charge glow: motes fly inward, glow and light grow with the draw, pings when full, forward burst on release.

### Tested
- Play test in Studio: all 47 tracks load with the right lengths and play on the 9 demo rigs, markers fire, trails switch on and off, all five effects show, no script errors.
- Auto-mount tried on the owner's 6 weapon meshes with no setup: each lands in the hand with the heavy end as the tip.
- Screenshots: `06 Attachments/medieval-last-stand/`.

### Not done / not tested
- (Pass 1 note, now done: all animations are uploaded and have AnimationIds, see Pass 2.)
- Not checked on a phone or with a real player character and accessories.
- R15 only. R6 rigs can hold the weapon but have no animations.
- Left hand on two-handed weapons is posed, not IK-locked to the shaft.
- No sounds, camera shake, hit-stop, damage or input: those belong to the combat feel pass.
- VFX use Roblox built-in textures; custom painted textures can be swapped in `WeaponVFX.Textures`.
- (Pass 1 note, now outdated: module source is exported to `06 Attachments/scripts/medieval-last-stand/`.)

## Links
- Relevant areas: [[Game Feel]], [[Tools and Abilities]], [[VFX and Lighting]], [[VFX Library]], [[Performance]], [[Kids Audience Rules]]

## Log
- 2026-11-16: Pass 1 built and play tested. Stopped for review as the owner asked.
- 2026-11-16: Pass 2 mostly built (77 animations, VFX v2 with the owner's packs). Moved to GitHub branch `medieval-last-stand` so another AI can continue.
- 2026-11-16: Owner said VFX v2 was too much; VFX v3 made simple and clear (Tribes 3v3 feel). Place v19.
- 2026-11-16: Owner approved VFX v3. All 77 animations uploaded to the group and wired; ids in `data/animation_ids.txt`.
- 2026-11-16: Pass 3 slice 1: grey-box map and the first playable loop (match, melee combat, block, zones, bots, spectate). Place v28.

## Open request: redo the map (owner, 2026-11-16) - NOT DONE YET
Owner: "redo the map to be like [the reference style]. watch mrbeasts video and check the layout for their map, we want the same thing as that. not buildings, just nature, make it the exact same layout with the correct style. i gave u assets to use in the lobby also so keep it within that style."
- Reference images saved in `06 Attachments/medieval-last-stand/references/` (painted fantasy weapons; bright painterly forest path; windmill village).
- The owner's assets are in the place's Workspace near (208..240, 0, -65..-9), and in the open file "Free Environment Pack Yay.rbxl": painted rocks (Rock1-5_LP, big Rock3_LP.001, Cube.001), `Tree 3 (DG)` (leaf-card tree), `Palm Tree` (its texture showed white in a capture: check), `Cartoony Waterfall 1` (beams and particles), `Plane.030`.
- Video: youtube.com/watch?v=q6fgVVmdpgY, "$250,000 Hunger Games In Real Life" (12 teams, about 34 minutes). Its map layout has NOT been studied yet: watch it (the built-in browser plays it after one ad) and note the layout before designing.
- Then: replace the village/farm buildings in `MapBuilder` with nature only, in that layout and style, using the owner's assets; keep the tags and attributes the code reads (`SpawnPad`, `LobbySpawn`, `LootSpawn`, `SupplyDrop`, `Origin`, `Half`, `CenterRadius`); restyle the lobby deck with the same assets; play test.

## UI: all screens designed, waiting for the owner's review (2026-11-17)
Owner: "create all the ui for the game the Medieval Clean Modern UI style". Style = the **dark** version ([[Medieval Clean Modern UI]]).
- 16 frames (1920x1080), Figma draft "Medieval Last Stand UI" `gI4FwvM9glvb1G7wKVssXq` (Aspect team), page "Medieval Last Stand UI (review)", frames `1:2`-`16:2`: LobbyHUD, Loadout, ShopCrates, ShopPasses, ShopSpin, CrateReveal, Countdown, MatchHUD, MatchHUDPhone, ResultsEliminated, ResultsVictory, Spectate, Mastery, Locker, Settings, Popups.
- Built by `06 Attachments/medieval-last-stand/ui/build_ui.js` (HTML on the style's tokens and textures) and `render.ps1` (headless Edge, renders in `ui/renders/`), imported with one `html_to_figma` call plus one `use_figma` to name and lay out the frames.
- Icons: flat glyph silhouettes drawn in the builder (the vault's Vectors set has no medieval weapons). The game view behind the HUD is a placeholder painting.
- Rules followed: one crimson block per screen (header and main button), gold Cinzel for headings, Montserrat for body text, 3px card corners, short plain words for kids, drop rates shown in the shop, "Robux gems open cosmetics only" note, armor marked "looks only".
- **Not done: owner review (the gate), layer renaming in Figma, the Studio import, and wiring to the game code.** Layers inside the frames are still named "Container"/"Image" by the importer; the HTML ids are the intended Studio names.

### UI look v2 chosen by the owner (2026-11-17)
Owner on v1: the plain blue card fill, the brush texture and the window background were not good enough, and the frame should be cooler; keep it simple. The owner did **not** ask to change the colours: blue cards and crimson buttons stay.
- Frame: the "Forged" frame (gold double line, corner brackets with a diamond and dots, small crimson crest at the top centre) replaces the scooped frame.
- Textures from ui-resources.com (owner pointed there; downloaded with the owner's yes): window background = dark grunge, buttons = scratched metal on crimson, cards = brushed metal on blue, dark plates = the same brushed metal in dark brown. Originals in `ui/textures/` (`bg_grunge.png`, `btn_scratch.webp`, `card_metal.png`, plus unused `bg_stone.png`, `btn_brushed.webp`); `bake_textures.js` tints them into the UI colours as `baked_*.png/.jpg`.
- Build: `THEME=tex-grunge-scratch` (`render.ps1 -Theme tex-grunge-scratch`), page `screens_tex-grunge-scratch.html`, renders `ui/renders/*-tex-grunge-scratch.jpg`. Other looks shown and not chosen: `forged`, `stone`, `iron`, and the stone/brushed combinations.
- Figma `gI4FwvM9glvb1G7wKVssXq`: page "UI v2 - Forged frame, grunge + scratched (chosen)" (frames `23:2`-`38:2`); the old version is on page "UI v1".
- Still not done: layer names inside the frames, the Studio import and wiring. Licences: ui-resources.com is a community library; check each texture's original licence before release (skipped the Adobe Stock previews).
- **Background (owner, 2026-11-17):** every screen now sits on the owner's own background image (Roblox baseplate scene, blurred, with the ASPECTUI mark). Saved as `06 Attachments/medieval-last-stand/ui/ui-background.webp` (original) and `ui-background.jpg` (1920x1080 copy the builder uses). Menus darken it slightly; HUD screens show it as is. It replaced the painted placeholder hills. Figma page "UI v2 … (chosen)" now holds frames `59:2`-`74:2`.

### Icons and frame corners (2026-11-18)
- **Corners:** the Forged frame's corners were redrawn as one connected ornament each (owner: "make them actually connected"). Two versions, picked with `CORNER=scroll|plate`: Scroll (one gold line curling in at both ends, tied to an inner bracket, gem at the corner, current default) and Plate (one tapered gold plate with a leaf and a gem). Waiting for the owner's pick.
- **Icons:** the owner rejected the hand-coded vector icons and asked for "generated like the +1 Swing game": 2 Figma `generate_image` sheets (4x4, flat magenta, glossy cartoon style with thick dark outlines, gold trim) in the UI Figma draft, nodes `80:2` (items) and `80:3` (weapons). Cut with `ui/cut_icons.js` + `ui/cut.template.html` (the vault cutter) into `ui/ai/icons/`: gem, coin, gem_pile, xp, crate_common/rare/legendary, crown, trophy, banner, helm, backpack, potion, bandage, lock, wheel, sword, axe, spear, mace, dagger, bow, crossbow, thrown, shield, arrows, skull, heart, hourglass, players, crossed_swords, pouch. The builder uses them everywhere a matching icon is shown (`icon()` in `build_ui.js`); still flat glyphs: settings gear, player portrait, jump/crouch/sprint arrows, eye, music, speaker, plus, check, arrows left/right.
- `icons_rich.js` (hand-coded colour icons) was rejected and is only a fallback now.
- **Owner picked corner 1 Scroll (2026-11-18).** It is the builder's default (`CORNER` unset). Figma page "UI v2 - chosen (Forged scroll corners, grunge + scratched, AI icons)" now holds the final 16 frames `82:2`-`97:2` plus the two AI icon sheets (`80:2`, `80:3`); the old version stays on "UI v1".
- Lobby: the "18/24 players ready" plate is gone (owner: everyone goes in after a match unless AFK mode is on). LobbyHUD frame `99:2`.

## UI in Studio and coded (2026-11-18)
Owner: import, no extra frames; the background image is "only for looks in Figma"; dark shades must cover the whole screen on every device (no aspect-ratio box); scrolling frames where needed; then "code the ui to make it very clean", smooth animations.
- **Import:** the 16 screens are in `StarterGui."Medieval Last Stand UI"` (all off), built from the Figma-matching HTML by `ui/spec_ui.js` + `ui/studio_spec.js` -> `ServerStorage.DevTools.MLSUIImport.BuildAll()` (vault `FigmaUIBuilder`), then `ServerStorage.DevTools.MLSUIFixups.ApplyAll(folder)` (`ui/studio/MLSUIFixups.luau`). Images uploaded to the group; ids in `ui/studio/assets.json`.
- **Fix-ups:** the background picture is removed (results banner is plain dark now); `Scrim`/`DarkScrim` sit outside the 16:9 Canvas at full screen size; scroll lists: Loadout `WeaponGrid` (5 across), Locker `ItemGrid` (4 across), Settings `SettingsList`, Mastery `WeaponList`, Results `MasteryList` (UIGridLayout, sizes in design px resized by `UIScreenFit`, gold scroll bar); lock covers moved inside their cards; crate-reveal rays are a soft round picture (`ui/make_rays.js`, asset 130688465505135) that spins in code.
- **Code (client, strict Luau, plain ModuleScripts):** `Controllers/UIController` (lobby, countdown, match HUD, spectate, results; reads `Match` attributes, player attributes and `Notify`), `UI/Screens` (layers and one-window-at-a-time with shade fade, rise + overshoot pop, cards popping in one by one), `UI/UIAnim` (all motion numbers in `UIAnim.Config`: hover 1.05, press 0.93, release bounce, open 0.38 s Back), `UI/Popups` (toasts, level-up window), `UI/Menus` (loadout picking with slot highlight and points, shop tabs, crate pick + reveal, spin wheel with slow-down and pointer ticks, locker preview/equip, mastery pick, settings sliders and switches). `HudController` is kept for its signals; its placeholder HUD and touch buttons are switched off. `UIScreenFit` keeps 9-slice corners, big text and scroll cells right on every screen size.
- **Respawn trap:** a Folder in StarterGui is re-copied on every respawn and Roblox deletes everything that came from the old copy, even screens moved out of it. `Screens.Init` clones each screen once (script clones survive) and deletes every copy of the folder.
- **Real data:** match state, countdown, fighters left, zone timer, knockout feed, zone event banner, health, weapon in hand, results (place, kills, time survived, XP, coins), level from XP (UI curve: level n needs 100 + 50(n-1) XP; move to Config with the progression pass), AFK switch (lobby card and Settings), loadout -> `Loadout` remote.
- **Preview only (no system yet):** shop crates, spin wheel, passes, gem packs, locker equip (sets the `Armor` attribute only), mastery numbers, AFK gems, damage dealt. Hidden until their systems exist: third weapon slot, bag items, pick-up prompt, gems/mastery/banner reward cards, level-up unlock card. Settings write `SetMusic`, `SetSounds`, `SetShake`, `SetCameraFx`, `SetLowGraphics` player attributes (Music/SFX SoundGroups if they exist).
- **Tested** in a play test (1 player + 7 bots): lobby, countdown 3-2-1-GO, match HUD, knockout -> results with spectate, no script errors. **Not seen on screen:** Studio's screenshot tool timed out for the rest of the session (the play view stopped repainting), so the animations themselves have not been watched; check by eye in Studio. Phone layout not tested.

### 1080p accuracy pass (2026-11-18, owner: "some ui strokes are missing or look bad ... some UIs are messed up placement wise ... accurate to the HD 1080p screen")
- **How it was checked:** `ServerStorage.DevTools.UIReview` shows one screen in the Edit viewport (1919x1080 = a real 1080p canvas) or zoomed 3x; `UIReview.Dump()` prints every element's box and outline, and `ui/studio/compare_rects.js` compares them with the design (`spec_*.json`); `missing.js` lists design parts with no Studio match. Each screen was also captured next to its design render.
- **Placement:** everything outside the scroll lists was already within 2 px. The scroll lists crept up to 12 px off (card sizes measured at a small viewport); they now use the exact design numbers (`MLSUIFixups.ExactLists`, from `gridspec.js`) and `UIScreenFit` rounds cell sizes so other screens don't drift. All 16 screens are now within 2 px at 1080p.
- **Missing outlines (73):** a thin inside outline on a box with a full-size texture picture ("Art") was drawn under the picture. `MLSUIFixups.LiftCoveredStrokes` moves the outline onto the picture (coin/gem plates, drop-rate rows, HUD plates, feed rows, cards, settings rows, ...).
- **Soft effects the import dropped, now added** (`ui/shadows.js` reads them from the design page -> `studio/shadows_packed.txt` -> `DevTools.MLSUIShadows`): 170 drop shadows (one 9-slice soft shadow picture `ui/make_shadow.js`, asset 139412262039391), the gold glow on picked cards, and the countdown digit's dark red shadow (a copy of the label). `UI/Screens.LinkShadows` keeps each shadow moving, scaling, hiding and fading with its element. Cards inside scroll lists get no shadow (the list would clip it).
- **Other fixes:** the small "+120XP" / "+40XP" text is small again (rich text size; `spec_ui.js` and the builder now carry span sizes); inactive tab labels full brightness like the design; crate-reveal rays redrawn as straight bars like the design (`make_rays.js`, asset 108271647281404).
- **Rebuild order:** `MLSUIImport.BuildAll()` -> `MLSUIFixups.ApplyAll(folder)` -> `MLSUIFixups.ExactLists(folder, show)` -> `MLSUIShadows.Apply(folder, lines, show)` (lines unpacked from `FigmaSpecs.MedievalLastStand.Shadows`), with `show = UIReview.Show`.
- **Known left-overs:** headings use Merriweather Heavy (Roblox has no Cinzel), so serif letters differ slightly from the design; small text shadows (2 px) are thin outlines.

## Lobby layout for the builder (2026-11-18)
Owner: the game map is now built in a separate place, **Map V1** (placeId 136795548547803: meadow ring of 12 spawn pads around a centre horn, loot crates, wheat, forest about 1000 studs across); "now we need a lobby, so create a clear simple lobby layout for the builder to follow as a reference".
- Reference page: https://claude.ai/artifact/Jc7i9YZiWtdfidiRXmL5d3 (private until the owner shares it with the builder); source `06 Attachments/medieval-last-stand/lobby/lobby-plan.html`.
- Plan: a round sky island 180 studs across, floor about Y 260, centred over X 0, Z 300 (above the forest at the south end, about 235 studs over the meadow), so players spawn looking down on the arena as the GDD asks. Zones: 1 spawn plaza (tag `LobbySpawn`), 2 north viewing balcony with a glass rail (spectating), 3 shop stall (west), 4 armory / loadout (east), 5 locker tent (south-east), 6 training yard with dummies and the mastery board (south-west), 7 two leaderboards (wins, level), 8 AFK campfire (south edge). Every station visible from spawn and under 70 studs away; 12-stud paths; walls plus invisible walls on the edge; owner's painted assets; under 1,500 parts.
- Each station gets a ProximityPrompt on a part named `LobbyShop`, `LobbyArmory`, `LobbyLocker`, `LobbyTraining` so the menus can be wired to them once it is built.

## Map V1 is the game map (2026-11-18, place v54)
Owner: start the next steps; "make sure the lighting in the actual game is the same as the one in Map V1".
- **Lighting copied exactly** from Map V1: Lighting values (LightingStyle Soft, ClockTime 14.5, Brightness 3, ...), Sky "Stylized", Atmosphere, Bloom, ColorCorrection, SunRays, DepthOfField (off), terrain water and material colours, the 6 MaterialVariants (Grass_01, Sand_01, Rock, Ground_01, Ground_02, Field_01) and the terrain material overrides. `Lighting.Technology` cannot be read from a script; check it by eye in Studio if it ever looks different.
- Map V1's two client scripts are now `Controllers/WorldController`: the golden **forest light** when the camera is in the trees (outside the dirt track, below the lobby) and the **wind sway** of the 633 foliage parts tagged WindSway. Measured from the map's Origin, so the arena can sit anywhere.
- **Arena moved in:** Map V1's Arena folder + terrain region + materials were packed into one model, uploaded to the group (asset **85990728077469**, private) and inserted. `Workspace.Map` = the arena at X 4000 (where the grey box was, clear of the owner's workbench at the origin). Attributes: Origin (4000, 24, 0), Half 500 (covers the forest), CenterRadius 45, Source.
- **Tags:** 24 `SpawnPad` (the SpawnPoint part in each Pad_n, Index = n), 22 `LootSpawn` (the crates and barrels around the horn, Tier Center), `SupplyDrop` on the pebble disc by the prize orb, `LobbySpawn` in the temporary lobby.
- **Temporary lobby:** the old grey-box deck, moved to the lobby plan's spot (X 4000, Y 260, Z 300) without its pillars, attribute Placeholder. The builder's Sky Lobby replaces it (keep the `LobbySpawn` tag).
- Zone names are now North-East / North-West / South-East / South-West / Middle (the old map's Farm/Forest/Village/Grove are gone).
- The grey-box map is kept as `ServerStorage.MapGreybox` (tags removed); `MapSource.MapBuilder` is retired and refuses to run over the new map.
- **Play test:** spawn on the lobby deck, intermission, teleport to a Map V1 pad, countdown, match; no script errors; in play it looks like Map V1 (tall grass, pads, forest, same light). Map V1 itself was not changed.

## Loot and ice weapons (2026-11-18, place v56) - play tested
Owner: continue with the next steps; "you can use these assets for some of the weapons" (the ice weapons on the workbench). Stopped by the owner before the play test; handed off.
- **Loot:** `Services/LootService` (crates around the horn open with a held prompt and drop a weapon 45% / potion 30% / bandage 25%; drops have a pick-up prompt and a gold ring; reset each match; a knocked-out fighter drops their found weapon; `UseItem` remote). `FighterService` gained slot 3 and a bag (attributes Slot, Slot3, Potions, Bandages; Switch(slot?), ResetInventory, GiveFloorWeapon, AddItem, UseItem). New Config values: LootWeapons, LootChances, PotionHeal 40, BandageHeal 25, MaxPotions 3, MaxBandages 5, UseItemLock 0.9. Client: `Controllers/LootController` (slot 3, lit slot, bag counts, HUD pick-up prompt), keys 1 2 3 slots, 4 bandage, 5 potion.
- **Ice weapons:** copies in `ReplicatedStorage.WeaponKit.Models`: Sword ("Icey"), Axe (the big ice axe), Dagger (an ice knife); upright, scaled 5.2 / 5.4 / 2.8 studs, `Grip` attachment. RigController and loot drops use them first; Spear and Mace stay placeholders. The sickle and the thin dagger are not used yet.
- **Play test (v56):** crates open with the held prompt and drop items; picking up a weapon puts it in slot 3 and in the hand (Spear tested); potions go in the bag (HUD count updates); 1/2/3 and cycling switch slots, a shield stays worn (slot 2 refused), the lit slot follows; a potion healed and played the drink; ice Sword held in a match; knockout -> results -> lobby still works; no script errors. Fixed: the key-help plate stayed as an empty dark box after its text faded (FadeTree now fades the plate too).
- Test notes: only the nearest prompt per key is active (crates and drops close together), and Roblox hides a prompt whose part is off screen, so scripted tests must point the camera at it. Not tested: dropping the found weapon on knockout, bag full, bandage use, phone tap on the prompt.
- Next: ranged weapons, supply drops, saving. Prompt for the next AI: [[Medieval Last Stand - handoff prompt 2026-11-18]].

## Ranged weapons (2026-11-18, place v59) - play tested
Owner: "Yes, ranged next".
- **Server:** `Services/RangedService` flies every projectile (gravity, a 0.7-stud sphere cast each step that ignores non-colliding decoration), decides hits, and lets a shield block shots from the front. Remote `Shoot(direction, charge)`; reload and draw time checked on the server (a full draw needs drawTime since the last shot). Fx `Shot` / `ShotHit` for the visuals.
- **Weapons** (`Config.Ranged`, placeholders): Bow (hold to draw 0.8 s, 8 to 26 damage, faster with the draw), Crossbow (22 damage, 1.4 s reload), Knives = type "Thrown" (12 damage, 0.55 s). Bow and crossbow are two-handed: the shield is put away and you cannot block while holding one. They come from crates (`Config.LootWeapons`); the loadout cards stay level-locked. `Config.WeaponNames` shows "Thrown" as Knives.
- **Client:** `Controllers/RangedController`: Attack with a ranged weapon draws (bow, the character faces the aim and the bow-charge glow grows), clicks (crossbow, then the reload animation) or throws (knives, the knife leaves the hand for a moment). Aim = the middle of the screen (the HUD crosshair). Draws every projectile's flight with a trail and the hit spark. `InputController` routes Attack/Heavy to it while a ranged weapon is in hand.
- **Studio test hook:** `ServerStorage.MLS_Debug:Fire("Give", weaponType)` puts a weapon in every player's slot 3.
- **Tested:** bow by real mouse hold/release (full draw, 26 damage through the crosshair), crossbow (2 hits of 22, a click during reload ignored, shield put away), knives (3 hits of 12, shield kept), slot 3 icon "Knives", no script errors. Not tested: shooting at moving players, blocking a shot with a shield, phone Attack button, how the bow and crossbow placeholders look while drawing.
- **Bug found and fixed:** the lit-slot outline code set UIStroke Thickness in pixels, but the imported outlines are sized relative to their box, so a lit slot (and the Loadout slots and the AFK button) drew a huge blob over the HUD. `UIAnim.StrokeTo(stroke, factor, color)` now scales from the designed thickness. Slot 2's key label now reads 2.

## Supply drops (2026-11-19, place v61) - play tested
Owner: "continue" (supply drops were next).
- **Server:** `Services/SupplyDropService`. Every `Config.SupplyDropEvery` (90 s) of match time a big crate (a 1.6x copy of the map's steel loot crate) drifts down from 120 studs over `Config.SupplyDropFall` (8 s, slowing near the ground) so it lands on the mark. A thin gold light column shows where. It lands on the grass beside the `SupplyDrop` pad, on the side facing the horn (the prize orb stands on the pad itself); if that corner is closed it lands in the middle instead. No drops from the final zone on. Opening it (hold 1.2 s, Style Custom prompt "Open / SUPPLY DROP") drops one strong weapon (`Config.SupplyWeapons`: Crossbow, Bow, Axe, Sword), a potion and a bandage. Cleared at countdown, results and lobby.
- **Banner:** Notify `SupplyIncoming` / `SupplyLanded` / `SupplyOpened(name)`; `UIController` shows "SUPPLY DROP INCOMING!", "SUPPLY DROP LANDED! FIND THE GOLD LIGHT!", "<NAME> OPENED THE SUPPLY DROP!" (or "YOU").
- **Tested:** forced match, skip to 83 s: the crate fell and landed on time with the prompt on; the HUD pick-up prompt read OPEN / SUPPLY DROP; holding it opened the crate and dropped a Bow, a potion and a bandage; the banner showed; no script errors. First try landed inside the prize orb, so the spot moved beside the pad.
- Not tested: the middle fallback when the pad's corner is closed, two players racing for it, phone.

## Core systems finished (2026-11-19, place v67) - play tested
Owner: "lets finish all the core components of the game first", then "Yes, in that order" (open tests, sounds, anti-cheat, saving, unlocks).
- **Open checks, all passed:** bandage use (50 -> 75 health), full bag (the potion stays on the ground; new banner "POTIONS FULL! DRINK ONE FIRST" / "BANDAGES FULL! USE ONE FIRST"), normal pick-up, a shield blocking a crossbow bolt (22 -> 4.4), crossbow hits on a bot walking 13 studs/s from about 90 studs, a knocked-out fighter dropping their found weapon where they fell, the supply drop's middle fallback when all corners are closed.
- **Studio test hooks:** `Services/DebugService` (Studio only) adds `MLS_Debug` commands `("Item", "Potion"|"Bandage")`, `("Drop", kind or weaponType)`, `("BotShoot", weaponType)`.
- **Sounds:** `Shared/Sounds` (the list) + `Controllers/SoundController`. 24 sounds, all load: swings (yours play at once, others' from the new Fx "Swing"), hits (the vault's soft Cartoon Bonk), blocks, knockouts, bow/crossbow/knife shots and impacts, crossbow reload, crate open, pick-up, potion gulp, bandage, heal chime, countdown ticks, GO, zone bells, supply drop incoming/landed, victory fanfare, button clicks, lobby and match music (cross-fade). Follows the vault Audio note: SFX / UI / Music groups (`SoundController.SetGroupVolume` for a settings toggle later), 0.05 s minimum gap per sound, at most 12 world sounds at once, +/-5% pitch, preloaded. Sources: Pro Sound Effects, APM and DistroKid library audio (licensed for any experience) plus the vault's verified starter set. **The AI cannot listen: the owner should hear them once and name any to swap.**
- **Movement anti-cheat:** `Lib/MovementCheck` (from the vault) + `Services/MovementService`. Every 0.5 s: a little too fast 3 checks in a row, or ever faster than 80 studs/s, puts the player back on the last spot reached at a fair speed (the server takes physics ownership for 0.4 s so the client accepts it); 10 put-backs in a minute = kicked with a friendly message. Grace after respawns, match state changes and InMatch changes; anchored characters are skipped. Tested: an honest sprint is never flagged, a speed hack (150 studs/s) and a 200-stud teleport end 0 studs from where they started, normal walking works right after.
- **Saving:** `Lib/DataService` (the vault module: session lock, retries, versions) + `Services/SaveService`. Saves Coins, XP, Wins, Kills, Matches, Primary, Secondary (the game keeps using player attributes; SaveService mirrors them). Autosave 60 s, on leave, on shutdown; a failed load kicks with a clear message. Store `MLS_Players_v1` (Studio uses `MLS_Players_v1_Studio`, or memory when Studio has no API access). MatchService now also counts Kills and Matches. **Real DataStore tested (2026-11-19, after the owner turned on Studio API access):** in the `_Studio` store, Coins 130, XP 779, Wins 2, Matches 1 and the Axe + Knives loadout came back after stopping and starting the play test (Axe in hand); the session lock was released on leave (the next load was instant). Test values were reset to zero afterwards. Not tested: two servers at once, live servers.
- **Level unlocks:** `Config.LevelFor` (one level curve for server and UI), `Config.WeaponUnlock` (Knives 5, Bow 10, Crossbow 15, the numbers on the Loadout cards), `Config.WeaponPoints` + `Config.MaxLoadoutPoints` 4, `Config.LoadoutAllowed`. Bow, Crossbow and Knives can now be loadout weapons (bots stay melee: `Config.BotPrimaries`). The server refuses locked weapons and loadouts over 4 points (tested at level 1 and 10); a saved loadout that is no longer allowed falls back to Sword + Shield. The Loadout screen hides a lock badge once its level is reached, says "Unlocks at level N" when a locked card is tapped, and refuses picks over 4 points (tested by real clicks: Bow picked at level 10 and held in the lobby).

### Log
- 2026-11-19: Saving tested on the real Studio DataStore (stop, start, progress kept).
- 2026-11-19: Core systems: open checks, sounds, movement anti-cheat, saving, level unlocks (place v67).
- 2026-11-19: Supply drops built and tested (place v61).
- 2026-11-18: Ranged weapons (bow, crossbow, knives) built and tested; outline blob fix (place v59).
- 2026-11-18: Loot and ice weapon models installed (v55) and play tested, key-help fix (v56).
- 2026-11-18: Map V1 arena and lighting moved into the game (place v54).
- 2026-11-18: UI imported, fixed up and coded (see above). Scripts exported to the branch byte-exact. Place saved as v42.
- 2026-11-18: 1080p accuracy pass (outlines, list spacing, shadows, rays, XP text). Place v50.

## Sky Lobby and updated map (2026-11-19, place v69) - partly done, usage limit reached
- Updated Map V1 (arena with the builder's new MLS POIs + the Sky Lobby) uploaded as group asset 126861040214354 and swapped in at X 4000; old map backed up as `ServerStorage.MapV1_2026-11-18` (tags removed). Lighting checked identical to Map V1.
- Tags: 24 SpawnPad, 24 LootSpawn (15 horn crates Tier Center + 9 POI LootChests Tier Outer), SupplyDrop, LobbySpawn (Lobby.Anchors).
- `Services/LobbyService`: prompts on LobbyShop/Armory/Locker/Training (open Shop/Loadout/Locker/Mastery via `Controllers/LobbyController`), LobbyCampfire toggles AFK, TimerBoard status, BoardWins/BoardLevel top 10 (OrderedDataStore, falls back to players in the server), MasteryBoard sign. MatchService: knocked-out players during a match go to LobbyBalcony; fixed RespawnLocation error (LobbySpawn is a Part).
- Tested: player spawns in the Sky Lobby, prompts and boards appear, no errors. NOT tested yet: using each prompt, the balcony after a knockout, a match on the new map (new loot chests).
- NOT started (owner asked for them in this run): shop and economy (coins only), settings screen (music/sound), balance pass, launch prep check.

## Lobby tested, shop and economy, settings, balance, launch prep (2026-11-19, place v75) - play tested
Owner: "continue and do all those at once".
- **Lobby tested:** Shop, Armory, Locker and Training prompts open their screens (in the lobby and mid-match); the campfire toggles AFK; a fighter knocked out mid-match lands on the balcony facing the arena; a POI loot chest (Watchtowers) opens and drops loot. Fixed: the results window's "Return to lobby" now also stops spectating (it left the lobby HUD hidden), and stations stop spectating before opening a screen.
- **Economy (coins and earned gems only, never pay-to-win):** `Shared/Cosmetics` (catalogue and numbers) + `Services/EconomyService` (remote `Shop`: Crate n / Spin / Equip name / Setting {key, value}; Notify Reveal / Spin / ShopNo / Unlocked).
  - Crates: Wood 100, Knight 250, Royal 600 coins; a rarity roll gives armor; a duplicate refunds half; a Legendary roll pays a 1,000-coin jackpot (no Legendary crate armor yet). The reveal card shows the real item, rarity colours and picture.
  - Lucky Spin: free once a day, then 30 gems; prizes coins, gems, armor, a Wood Crate. Lucky Spins x1/x15/x30 and the Passes tab need Robux and still say "coming soon".
  - Gems: +1 per match, +5 for top 3 (4+ players), +15 for a win.
  - Locker: 8 armor looks; crate armor shows a CRATES badge until owned; King (10 wins), Ranger (level 20), Dragon (top 3 five times) unlock on their own; Equip is saved (attribute Armor). Armor is looks only and has no 3D model on the character yet.
  - Mastery: +40 XP to the weapon in hand for a knockout, +10 to both loadout weapons per match; levels from `Cosmetics.MasteryNeed`; the Mastery screen and the results panel show the real numbers. The unlock rewards (skins, trail, title) are goals still to be made.
  - Saved in the profile: gems, top3, armor, lastFreeSpin, owned, mastery, settings (SaveService).
- **Settings:** music and sound sliders and the switches load and save per player; Sounds also sets UI sounds; Low graphics stops the foliage sway. Shake and Camera FX are saved but nothing uses them yet (the game has no camera shake).
- **Balance pass (worked out, not play-tested with people):** melee about 32 damage/s (spear 28), ranged about 21-22/s; crossbow shot 22 -> 30; gems retuned as above; coins/XP pace kept (about 30 coins and 140 XP per match in a full server).
- **Launch prep:** a full match at 12x speed with no errors or warnings on server or client; 60 FPS in Studio (desktop); map 2,679 parts, StreamingEnabled on; shop remote reviewed (prices, gems and ownership checked on the server, rate limited). Owner-only items left on the vault Launch Checklist: phone test on a low-end device, a fresh-account test, sound audition, store icon and thumbnails, maturity questionnaire, analytics events. Advice: move the workbench (about 450 parts and 300 particle emitters at the origin) to ServerStorage before publishing.
- Studio test hook: `MLS_Debug:Fire("Teleport", Vector3)` (DebugService, with anti-cheat grace).

## Owner fixes, UI motion and full-body animations (2026-11-19, place v82) - play tested
Owner: the shield was in the wrong place and blocking felt broken; crates would not open with E; "shift lock is set by developer" but did not work; notifications should be at the top middle; make the UI motion like a reference video (Anime Rivals menu by Zac1kio on X) and check all UI; the legs did not work with the body in any animation. Owner's answers: both crate kinds; a custom shift lock in Settings with the game's own crosshair (no Roblox icon); OK to upload new animations to the group.
- **Crates and E:** match chests needed a 0.5 s hold, so a tap did nothing. They open on a tap now (LootService); the supply drop keeps its hold and its prompt says "HOLD TO OPEN". In the shop, E opens the picked crate and 1 2 3 pick one (ignored for 0.5 s after the station's E opened the shop). Crate prices show the coin, not the gem; the note under the crates says crates cost coins.
- **Shift lock:** new `Controllers/CameraController`. Settings row 3 (was SCREEN SHAKE, never used) is SHIFT LOCK, Left Alt toggles it too; saved as `ShiftLock` (EconomyService). On: mouse locked in the middle and hidden, the game's crosshair dot shows (a copy in `ShiftLockDot` outside a match), the camera sits over the right shoulder, the fighter faces the camera. Any open window frees the mouse. Roblox's own lock stays off (`StarterPlayer.EnableMouseLockOption = false`; a client cannot set `DevEnableMouseLock`). The default camera turns with a centre-locked mouse (checked in Roblox's own CameraInput source). Camera effects (row 4) now do something: a wider view while sprinting and a small kick when hit.
- **Shield:** it was held by its edge in the hand. `WeaponConfig` has `bone`/`boneOffset` now and `WeaponMount` straps the shield to the outside of the left forearm. New shield poses solved on the rig: low guard in front, block high in front of chest and face, a push-back on a hit, a forward bash.
- **Notifications:** `Popups.Note` sits at the top middle (under the match status bar and event banner) and drops down.
- **UI motion (reference video, studied frame by frame in Chrome):** windows rise from below the screen while settling from 1.1x (Quint out, 0.42 s); closing lifts a little then drops away (Back in); content slides in from the left one by one (grid cells pop because their layout owns the position); tab switches keep the window still and slide only the content; the lobby's side buttons tuck away while a window is open and come back with a stagger. All in `UIAnim` (`WindowIn`, `WindowOut`, `SlideFromLeft`, numbers in `UIAnim.Config`) and `Screens`.
- **UI bugs fixed:** Settings switches read their ON/OFF look from the design, so switches drawn OFF showed a gold track with "OFF" and the knob outside the track, and AFK showed OFF while on; they now draw ON/OFF, colour, gradient and the word from the real value. A level-up window popped mid-match when the saved XP arrived at join; only levels earned after the profile loaded count now. The Spin tab: the 300-coin prize showed a banner (now a coin), "You have 3 lucky spins" was made up (now "Lucky spins come soon!"), See Odds shows the real chances (Coins 61%, Gems 28%, Armor 6%, Crate 5%). Results show the gems the match gave (Reward3).
- **Checked, no bugs found:** all 8 weapons equip, switch (1 2 3, X) and attack with no errors (bow and crossbow put the shield away); loadout picks and saves (Spear + Knives, then back to Sword + Shield); sliders save; low graphics and shift lock switches save; crate reveal; full match at 12x with zero errors on server and client.
- **Animations, pass 3 (legs work with the body):** `source-tools/LegLayer.luau` (2-bone leg IK on the PreviewRig's real joints, feet planted to within 0.01 stud) and `source-tools/AnimPass3.luau` (the definitions).
  - Walk, Run, CrouchWalk rebuilt from foot paths: heel strike, toe off, swing lift, pelvis bob, sway and twist, shoulders against hips, arms against legs, 16 keys a cycle.
  - Light1-3 and Heavy of Sword, Axe, Spear, Mace and Dagger, and the shield Bash: same arms as before, plus the hips take part of the twist and lean, the body drops into a stance on the wind-up and the front foot lunges into the hit (deeper on Heavy).
  - While moving, `WeaponAnimator.Play` picks `<name>Move` (the old upper-body version, same uploaded ids) so the legs keep walking; standing still gets the full-body one. Markers from Move tracks report the base name (trails and arcs still work).
  - 30 new animations uploaded to the group (ids in `source-tools/anim_ids_pass3.txt`; each replaced Animation keeps its old id as attribute `OldId`). Finishers were already full-body and are unchanged.
- Not testable here: the Studio test session had no PlayerModule (no camera script), so the camera turning with the mouse and real WASD walking were not seen; the owner should try shift lock and the walk/run in a normal play test.

## The real swords: 6 types, 66 skins, packs (2026-11-19, place v100) - play tested
Owner: "implement the actual swords" (Workspace.All_Swords), each with rarity and stats by type, a TON of animation variety per type (learn from PVP games), cosmetics and reskins, a starter pack and Robux packs. Owner's answers: stats by TYPE, rarity is looks only, but mastery (grinding) improves stats a little (chosen: up to +10%); type in the Loadout, skin in the Locker; swords from coin crates, level unlocks, mastery rewards and Robux packs; Mythic added on top of Legendary; I design the packs and the owner adds the product ids; OK to upload all the animations.
- **Catalogue:** `Shared/Swords` (types, 66 skins with rarity and source, packs, mastery boost). Types: Sword (balanced), Katana (fast, 4-hit combo, draw-cut dash heavy), Rapier (fastest, narrow, longest one-hand reach), Cleaver (slow heavy chops), Greatsword and Scythe (two hands: no shield, they block with the blade, 60% instead of the shield's 80%). Stats in `Config.Weapons` (light combos about 30-35 damage/s, like the other melee weapons); points 1/1/1/2/2/2; unlock levels Katana 2, Rapier 4, Cleaver 6, Greatsword 8, Scythe 12.
- **Skins:** 50 one-piece swords + 9 multi-part swords (7 of them in two colours = reskins). `source-tools/SwordBuilder` made `ReplicatedStorage.WeaponKit.Swords/<skin>` from All_Swords: the grip was found by reading each mesh (EditableMesh: the narrow handle below the first wide slice, the guard); 3 ring pommels set by hand; scaled per type; attachments Grip / TrailBase / TrailTip. Every type has a free Common default; the rest come from crates, levels (Dawnbreaker 5, Crystal Heart 10, Last Oath 20, Abyss 30), mastery (each type: an Epic skin at mastery 5, a Mythic at mastery 10) and packs.
- **Rarity looks only:** Rare and up tint the swing trail with the rarity colour; Legendary and Mythic add a soft blade sparkle (`RigController.rarityLook`).
- **Mastery stats:** +1% damage and attack speed per mastery level with that weapon, max +10% at mastery 11 (`Swords.MasteryBoost`; server `CombatService.boostOf` scales damage, lock and hit times; the client plays the swing that much faster). Earned only by playing. The Mastery screen lists the new types and their goals (stat steps and the two skins).
- **Animations, 63 uploaded** (`source-tools/SwordAnims`, ids in `source-tools/anim_ids_swords.txt`). Ideas from PVP games (Deepwoken / Combat Warriors / For Honor style: light-medium-heavy classes, katana draw-cuts, rapier fencing thrusts, slow heavy overheads, three hits then a big finisher, mixed directions). Every type has its own Idle stance, Equip, 3-4 lights, Finisher, Heavy; two-handed types also BlockRaise / BlockHold / BlockHit; attacks have full-body versions (legs step in) and "<name>Move" upper-body twins for moving.
  - New tool `LegLayer.SwordPose`: a key can say where the SWORD is (grip, blade direction, edge) and the arms are solved to hold it: both hands on the hilt for greatswords and scythes (`LegLayer.TwoHand`), and rapier thrusts that really point at the enemy. Checked on frame sheets.
- **Menus:** Loadout has a card per type with the equipped skin in 3D (`UI/SwordMenus`); Locker has a SWORDS tab (was BANNERS): every skin, rarity tag, how to get it (CRATES / LEVEL n / MASTERY n / PACK), Equip; crates give swords too (reveal shows the 3D sword and its type); Shop tab COSMETICS is now PACKS (new screen ShopPacks): Starter 99 (Ember Fang, Ash Blade, Silver Needle, 1,500 coins, 100 gems), Ocean 399, Clockwork 249, Inferno 299, Bone 349 (suggested Robux prices). Pack buttons say "Coming soon!" until the owner makes the developer products and puts their ids in `Swords.Packs` (`productId`); `EconomyService` ProcessReceipt then grants once per receipt.
- **Server:** `EconomyService` (EquipSword, swords in crates, level / mastery unlocks, packs), `SaveService` (profile tables swords, swordSkin, receipts), `FighterService` (model attributes Skin_<Type>; bots get random skins), `CombatService` (blade blocks, mastery boost), `BotService` (bots use the new types and block with two-handed blades).
- **Tested in Studio:** Loadout cards and unlock badges; Katana in hand with the shield; crates gave Three Sisters, Frost Thorn, Verdant and Scout armor; Locker equip (Rapier skin Frost Thorn on the character); level 5 unlocked Dawnbreaker; Packs tab; Greatsword (shield put away, heavy, blade block) and Scythe (full combo to the Finisher); a full match with bots on the new types; Mastery screen. No errors. Fixed while testing: combo reset window now follows the swing length (greatsword combos reset before), Mastery rows numbering.
- Not done / for the owner: create the 5 pack developer products and send the ids; try the new move sets in a normal play test (feel, speed, balance with real players); the old ice Sword model is no longer used (the Sword type shows Prism by default).

## Owner admin panel and commands (2026-11-19, place v105) - play tested
Owner: "Make admin commands for me only, make it have everything, take inspo from past admin commands you made for me so I don't have to keep prompting you to add features". Built from the Shear the Sheep and Sea Road Rush admin panels.
- **Who:** only `Config.Admins` (<owner user id> owner, <second account id> second account), plus anyone in a Studio test. The server checks the user id on every call (`AdminService`, through `RemoteGuard`); the `IsAdmin` attribute only tells the client to build the panel, so faking it gives nothing.
- **Panel** (`AdminController`): a gold ADMIN button at the top left (phone sized) or F8. It reuses the game's own Settings window. Tabs:
  - **PLAYER:** pick a player with < > (or ME), then INFO, + COINS / GEMS / XP (minus takes away), SET LEVEL (unlocks everything up to it), + WINS, ALL SWORDS, GIVE / TAKE SWORD, ALL ARMOR, + MASTERY, MAX MASTERY, FREE SPIN, FREE CRATE (1/2/3), GIVE WEAPON, FULL BAG, HEAL, KNOCK OUT, GOD MODE, GO TO, BRING, WATCH, KICK, BAN (days, 0 = forever, Roblox ban API), UNBAN (user id), RESET DATA (type RESET).
  - **ME:** FLY (WASD follows the camera, Space up, Ctrl down), NOCLIP, WALK SPEED, JUMP HEIGHT, GOD MODE, HEAL, TO LOBBY, STOP WATCHING.
  - **MATCH:** START NOW, END NOW, CLOCK SPEED, SKIP TIME, NEXT ZONE, SUPPLY DROP, ADD / REMOVE / FREEZE BOTS.
  - **SERVER:** ANNOUNCE (top-middle note for everyone), ALL SERVERS (MessagingService), SERVER LIST with JOIN buttons (MemoryStore map `MLS_Servers`), LOGS, CLOSE SERVER (type SHUTDOWN).
  - An AMOUNT box and a TEXT box feed the commands; hovering a button says what to type.
- **Chat:** `/a` opens the panel, `/a help` lists commands, `/a <command> [player] [amount or text]`, e.g. `/a coins 5000`, `/a level bob 20`, `/a sword frost thorn`, `/a mastery rapier 3`, `/a announce Hello!`, `/a fly`.
- **Fair play:** any player an admin changed (and the admin) gets `AdminTouched` and never reaches the public leaderboards (`LobbyService.push`). Fly / noclip / speed switch the movement anti-cheat off only for that admin (`AdminMove`). Every action is logged to the output and the DataStore `MLS_AdminLog` (last 100, written every 20 s and when the server closes, so fast clicking does not fill the DataStore queue).
- **Hooks:** `MatchService` (AdminStart / AdminEnd / AdminScale / AdminSkip / AdminNextZone / AdminBots / AdminClearBots, ToLobby), `SupplyDropService.AdminLaunch`, `FighterService` (AdminSpeed, AdminGod), `MovementService` (AdminMove), `EconomyService` (Publish, CheckMastery, OpenFree), `SaveService.Template`, `Remotes` Admin / AdminData, `InputController` (admin speed), `Menus` (Announce note).
- **Tested in Studio:** all 25 player / me commands, the match commands (freeze, clock x3, skip, next zone, remove bots, end, start), chat `/a coins 123`, fly holds you in the air, noclip, god mode, logs kept across tests, no errors.
- Not tested: ban / kick / join / all-servers need a live server with two players.

## MLS Library: every weapon, shield, armor and accessory (2026-11-19, place v127) - play tested
Owner: "in a folder called MLS Library in the workspace. it contains the rest of the models needed for the game, including spears, crossbows, shields, more weapons, helmet, accessories, armor, all of that. implement everything there and make it work, balance it out, make animations for everything and add any vfx that is needed". Rules followed from the GDD: armor sets are looks only; backpacks are match loot that add bag slots (I +1, II up to +3); Robux never buys power; supply drops give rare weapons.
- **What the library holds** (Workspace.MLS_Library): 20 weapons (spear, trident, lance, halberd, glaive, bardiche, pike, quarterstaff, great hammer, battle axe, war scythe, mace, morning star, spiked club, war hammer, flail, double axe, dagger, twin daggers), 5 crossbows, 4 bows, javelin, throwing axes / knives, arrows and a fire arrow, 10 shields, 2 backpacks, a quiver, 12 armor sets (chest, belt, shoulders, forearms, shins, sometimes a helmet), 2 helmets, a cape, a back banner, a belt, and a **Rarity** folder that is not whole weapons: gold add-on pieces (horns, gems, rings) made to sit on the spear, dagger, mace, shortbow and crossbow.
- **Skins** (`source-tools/LibraryBuilder`, 56 models in `WeaponKit.Swords`): grips read from each mesh (shaft middle, guard, bow riser with the string on +X, crossbow stock), scaled per kind, grip convention of WeaponMount; the rarity add-ons are fitted onto their base by matching mesh points (average gap 0.05-0.1 stud) and make the Gilded / Crowned / Horned / Legend versions. Projectiles in `WeaponKit.Projectiles` (Arrow, FireArrow, Javelin, ThrowingAxe, Knife). Found and fixed: `Model:ScaleTo` on a model with a PrimaryPart drops a pivot that was set first (the first build lay along -Z); the builders now move and scale every part by hand.
- **Catalogue**: `Shared/Swords` now covers every type (group sword / melee / ranged / shield) and 122 skins; the Locker tab SWORDS is now WEAPONS. New skins come from crates, mastery 5 / 10 and the Legend Bow from crates (the first Legendary weapon in crates).
- **New types and balance** (Config): Halberd (2 pts, lvl 14, two hands, reach 11), Pike (2, lvl 19, reach 13, narrow), Hammer (2, lvl 16, slow, 30-50 per hit), Staff (1, lvl 3, four fast hits), Longbow (3, lvl 18, 1.25 s draw, 36 dmg, a full draw shoots a fire arrow), Hand Crossbow (2, lvl 7, one hand: the shield stays on), Repeater (3, lvl 22, five 11-dmg bolts then a 2 s reload), Throwing Axes (1, lvl 9), Javelin (2, lvl 13), Heavy Crossbow (supply drops only, 55 dmg). Light combos stay near 30-34 damage/s. Shields: Shield 80% block, Buckler 60% but walks fast (12) and bashes harder, Tower Shield 95% from a wide front but walks at 6 (`Config.Shields`).
- **Animations: 74 uploaded** (`source-tools/LibraryAnims`, ids `source-tools/anim_ids_library.txt`): Halberd, Pike, Hammer, Staff (idle, equip, 3-4 lights with Move twins, finisher, heavy, shaft blocks), Hand Crossbow, Repeater (fire, reload), Javelin and Throwing Axes (throw). Longbow / Heavy Crossbow reuse the bow / crossbow moves (the draw and reload play slower to match), Buckler / Tower Shield the shield's. Left-hand spacing on the shafts was tried from -1 to 1.8 studs; 0.3-0.35 keeps the hand on the shaft (worst miss about 0.4).
- **Wear** (`source-tools/WearBuilder` -> `ReplicatedStorage.WearKit`, `Controllers/WearController`): armor sets fitted onto R15 body parts (front of the library is +Z), each piece welded to its part and resized to each player's body; bots wear random sets; a helmet hides hats and hair. Extras (Locker): Open Helm (crates), Winged Helm (level 25), Cape (25 wins), Back Banner (top 3 x10), Utility Belt (level 15), saved as WearHead / WearBack / WearWaist. Backpacks show on the back, the quiver while a bow is in hand.
- **Loot**: crates can drop backpacks (8%); a knocked-out fighter drops their backpack; the HUD bag shows "1/3". Floor weapons show their real model (crossbows lie flat). Supply drops: Heavy Crossbow, Longbow, Repeater, Hammer, Halberd, Greatsword, Scythe.
- **VFX**: trail colours for the new weapons, slash shapes per attack (hammer slams hit the ground), fire arrow trail, throwing axes spin in flight; rarity looks (trail tint, sparkle) work on every skin.
- **Menus**: Loadout has 25 cards in catalogue order with 3D pictures (shields face the camera); Locker armor tab shows every set and extra in 3D; crate reveal shows armor and extras in 3D; Mastery has a row per weapon.
- **Admin**: GIVE WEAPON knows the new types; FULL BAG gives Backpack II first; ALL ARMOR includes the extras.
- **Tested in Studio** (place v127): Knight / Warlord armor on the character, Winged Helm, Cape, Belt, Backpack II and quiver; halberd, hammer and pike poses; repeater clip, javelin and fire-arrow shots through the real remote; Loadout and Locker; bots wear armor and carry bucklers / tower shields; no errors on server or client.
- **Not done**: the Decor2 (chimneys, dormer, pond, grass, weathervane, zone wall) and LootProps (weapon barrel, loot table, stands, sacks, dais, canopy, arrow crate) models are map pieces; they were not placed because the map belongs to the builder and a loot area made of library models was already taken off the map once (`ServerStorage.MLS_LootZoneRemoved`). Not tested: real players and a phone; balance with real players.
- Also exported: a lobby music rotation (second lobby track) that was in Studio but not in the repo (`SoundController`, `Sounds`).

## Every player is a blocky R15 body (2026-11-19, place v128) - play tested
Owner: "make sure every character default is built to r15 blocky rig ... to fit the dimensions of the armor, there also must have hands, legs, body, and head. Since there are roblox cosmetics that remove those body parts, make sure that doesnt happen".
- `Services/AvatarService`: Roblox's own spawning is off (`Players.CharacterAutoLoads = false`); every spawn is `LoadCharacterWithHumanoidDescription` with the player's own look (clothes, face, skin colours, hats, hair, accessories) but the six body parts set to the default blocky parts and every scale back to normal (height / width / depth / head 1, body type and proportion 0). So headless heads, missing-leg bundles and thin or tall bodies never show, and armor always fits.
- Used for the first spawn, every knockout respawn (FighterService) and the end of a match (MatchService); a safety net respawns any death nobody else handled; a character Roblox loaded before the service started is replaced. Each spawn is checked: R15 rig and all 15 body parts (a warning in the output if not). Spawns mark the character `BlockyBody` (set after loading returns, because CharacterAdded can run late with deferred signals: the first try respawned twice).
- Tested: first spawn, knockout respawn (one spawn, 1.6 s) and match-end respawn are all R15 with 15 parts, 5.2 studs tall, body ids 0, scales normal; armor (11 pieces) on the new body; no errors.
- For the owner: the experience's avatar type should stay R15 in Game Settings (a warning shows if a spawn is not R15).

## Armor fit (UNDONE), shields upright, blade facing (2026-11-19, place v132; armor fit undone in v133)
Owner: "i dont want any overlapping parts, for every armor piece its overlapping with the players character. we need to fix that, figure out how, also check the orientation of the shields and the models".
- **Why it overlapped**: the armor was made for a slimmer body than the blocky R15 one, so the body's corners came through: up to 62% of a piece's mesh points sat inside its body part (torso through chest plates, shins through greaves, the head through helmets). Left/right were checked and correct.
- **Fix** (`source-tools/WearBuilder` Enclose, run by Build): each piece is centred on its body part and widened across only (keeps its height) until at most 3% of its points are inside (straps, buckles), at most 1.7x (robe sleeves 1.3x); pauldrons grow evenly and move off the torso; capes, banners, backpacks and the quiver move back. A shell that then wraps its part all round and over 80% of its height is marked `Covers`, and `WearController` hides that body part while it is worn (chest -> upper torso, belt -> lower torso, greaves -> shins, vambraces -> forearms, a closed helmet -> head and face). First try (grow evenly until no point inside) made pieces 1.5-2.6x: dropped. Parts that touch on the R15 body (the two legs, an arm against the hip) still meet at their shared face.
- **Shields**: they lay along the forearm, so tall shields hung at an angle; now they stand across it (`WeaponConfig` UPRIGHT, -90 deg), face out, top up (checked with the Crest and Horned shields).
- **Weapons checked in hand** (tip and blade direction in idle and at the hit): spear, dagger, axe, mace, pike, staff, javelin, throwing axes, knives correct; bows: the string is toward the archer; all four crossbows point forward with the top up. **Fixed**: the halberd's overhead chop landed with the axe blade sideways; the blade facing now counts more in the pose solver for the Halberd and Hammer (`LegLayer` edgeWeight, `LibraryAnims.EDGE_WEIGHT`), both sets rebuilt and re-uploaded (26 animations, ids in `anim_ids_library.txt`).
- Seen while testing: the Kite Shield mesh sometimes keeps loading for 20 s+ in a Studio test (it loads in Edit and in other tests): watch for it in a live game.

- **Undone (owner, place v133): "undo everything you did with trying to fix body armor, that did not work".** WearBuilder (no Enclose) and WearController (no hidden body parts) are back to the versions from commit e2c50ec, and the WearKit was rebuilt from them. The shields upright and the halberd / hammer blade facing stay. The armor overlap with the blocky body is still open: the owner did not like widening the pieces and hiding the covered body parts.

## Armor fitted to CorrectRig at true size (2026-11-19, place v139) - checked in Edit and in play
Owner: "the body armors are the correct size and scaled to the rig called correct rig in the workspace. play around with the positioning of each body armor with the rig to make sure there is no clipping or overlapping and make sure its centered".
- **Real cause of the overlap**: the first builder shrank every set to about 85% (scaled to the old BotRig's chest-to-shin height), which pushed the body through the armor. Now every piece keeps its library size.
- **Reference body**: `Workspace.CorrectRig` (blocky R15: torso 2 x 1.6 x 1, arms and legs 1 wide). Every player spawns with exactly these part sizes (checked in play), so the fit carries over 1:1.
- **Seating** (`source-tools/WearBuilder` SeatAll, run by Build): each piece starts centred on its body part, then moves (never resizes) to where the fewest of its mesh points are inside the body: torso, head and legs count full; the arms count little for chest and belt pieces (they hang beside the torso and move in every animation). Chests hold their height (they cover the torso), everything is centred left-right (strong weight) and front-back; capes, banners and backpacks stay centred on the back. Right pieces copy their left twin mirrored, so both sides match. Each piece gets attributes `Clip` (% points inside torso/head/legs) and `ArmTouch`.
- **Result**: Clip 0-2% on chests, belts and pauldrons, 0-4% on greaves and vambraces (edge points resting on the surface); Monk sleeves 6-13% and the Utility Belt 7% are the highest. The Scout chest sits 0.25 off-centre on purpose: it is a hooded cloak with the hood to one side, centring its box pushed the hood into the head.
- Checked: all 12 sets on CorrectRig copies, front and side; in play the Knight set sits within 0.001 studs of the fit on the player. `WearController` is unchanged (no body parts hidden).

## Polish run: animations remade, real bow and crossbow, hit feel, kid guide (2026-11-20, place v152)
Owner: watch six reference videos (Roblox sword animation packs on X), remake all animations and movement after them, make the bow and crossbows feel real, VFX to match the builds, then play as a child and fix where they get stuck; always a reward moment. Owner OKs for this run: upload all animations, add new visuals without asking, only the [IN PROGRESS] place, save not publish.
- **What the references do** (Uby Studio, devArbrim, DevPablooo x2, Rexnet, Valkyrjur): anticipation, a very fast strike, the hit pose HELD; deep lunges, the whole body twists and leans into each cut, a different direction per combo hit; idle low and ready; a run leaning hard forward with the blade trailing; bold white crescent trails.
- **`source-tools/AnimPass4`** builds every animation (247, all re-uploaded; ids `anim_ids_pass4.txt`, the old ones `anim_ids_before_pass4.txt` to switch any set back):
  - Attacks: deeper LegLayer stances (strike drop 0.56 / front step 1.5, heavy 0.72 / 1.72), hips take 55% of the twist, the wind-up eases out into the hit, the hit pose is held 0.07 s (heavy and finishers 0.12 s). Hit times are unchanged, so Config combat timing is the same. 131 attacks.
  - Movement: combat-ready idle (soft knees, left foot forward, breathing), walk, run (22 deg lean, high knees, big arm swing), crouch, jump with a crouch first, tucked fall, squash landing.
  - Bow: side-on archer stance with the feet apart; the hand takes an arrow from the quiver over the shoulder, nocks it, raises the bow and draws to the jaw with a straight bow arm (placed from the bow's own ArrowRest so the arrow line is real); release flicks the hand back past the ear, the bow arm follows through. Move twins for shooting while moving.
  - Crossbow and Repeater: two hands, stock to the shoulder, cheek down when aiming; a kick when it fires; reload: nose down, haul the string back leaning into it, load a bolt, raise. Hand Crossbow: arm out straight at eye level, wrist kick, the free hand pulls the string.
- **Bow feel** (`RangedController`): an arrow sits on the string and follows the drawing hand while drawing; the view narrows a little at full draw (`CameraController.Aim`); every shot kicks the camera (`CameraController.Recoil`, crossbows more).
- **Hit feel** (`FighterService.Damage` sends Fx "Dealt" to the hitter only; `FxController`): a damage number pops out of the target (warmer and bigger for big hits), a gold "KO!" and a bell for a knockout, the target flashes white, the hitter's swing freezes 0.055-0.09 s (hit-stop), a small camera tap.
- **Swing trail** (`WeaponVFX`): one clean crescent, solid white at the blade, class colour as it fades, a little longer; still one layer.
- **Child playtest** found: (1) "LEAVE THE ZONE!" said what but never where, and health drops fast: new `GuideController` shows a big pulsing arrow to the safe middle with "RUN THIS WAY!" while you stand in a closing/closed zone or outside the final circle; (2) the controls card faded after 14 s: new players (under 5 matches) keep it for 60 s. Checked: lobby, countdown, controls card, crossbow, sword combo on a bot, KO popup, results window.
- Not changed, noted for the owner: "AFK MODE" is a word young kids may not know; on the results window a second RETURN TO LOBBY (the spectate bar's) shows behind it.
- Testing notes: the Studio assistant plugin stopped loading in play sessions until Studio was restarted; screen captures fail when the PC display sleeps (a keep-awake process fixes it); screen_capture leaves the play camera Fixed, so hold a RenderStep camera while capturing.

## Loot, locker, crates, daily rewards, sounds (2026-11-21, place v157)
Owner's list (2026-11-20): thrown weapons visible and accurate, Locker WEAPONS tab -> SKINS, titles, Sort By, helmets on the head, everyone starts in Leather, cooler sounds per item, a daily rewards frame, a rewarding spin, crates that open like the reference video (YouTube "Unboxing ... Sniper Duels", 3:40-3:50: a reel slows onto the prize, then a 3D showcase), crates for coins OR gems (gems hard to get, lots of grinding), more loot in the woods, the swords and shields in the middle pickable and random every game, the crate behind "E" clearly highlighted, all easy and phone friendly.
- **Thrown weapons** (`RangedController`): the projectile leaves the thrower's hand and settles onto the server's flight line; its TIP rides the line (the models' pivot is the tail: before, the tip flew up to 6 studs ahead of the real hit); knives and axes tumble about their middle; where it lands it sticks in tip first (5 s in the world, 1.2 s on a fighter it hit, riding with them), then fades; a "Thunk" sound on a miss.
- **Helmets** (`WearBuilder.FitHelmets`, run by Build): the clipping search had pushed helmets up off the head; now each helmet's inner dome rests on the top of the head, centred. Checked front and side (Knight helm, Open, Winged).
- **Leather for everyone** (`SaveService`): Leather is always owned; an empty or unknown saved armor goes back to Leather.
- **Locker**: the second tab is SKINS; TITLES is real (`Shared/Titles`, 38 titles from level, matches, knockouts, wins, top 3, best mastery, skins owned; `UI/TitleMenus`): locked cards say what to do, WEAR / TAKE OFF, the note shows progress (12 / 40). The worn title floats above the head in its rarity colour (`TitleController`, all players) and a NEW TITLE note pops when one is earned. A big SORT button next to the tabs cycles BEST / COMMON / A-Z / OWNED on all three tabs. Server checks titles (`EconomyService` "EquipTitle"); saved as `title`.
- **Crates** (`Cosmetics.Crates`): every crate costs coins OR gems: Wood 150 / 15, Knight 400 / 40, Royal 1000 / 100. Two big OPEN buttons (coins, gems) under the crates. Gem income unchanged (match 1, top 3 5, win 15) and the wheel's gem prizes were cut (20 -> 10, 5 -> 3), so gems stay rare.
- **Crate opening** (`UI/CaseOpen`, replaces the old reveal card): the HUD steps aside; a strip of 36 cards (rarity colour + the real 3D item) slides past a gold line for 5.4 s and slows onto the prize, ticking per card; the prize card lights up with a sting by rarity (RewardSmall / RewardBig / RewardEpic); then a white flash into a torch-lit stone hall built far above the map: the item turns on a stand (an armor set is worn by a copy of YOUR character), rarity + name + NEW ITEM / duplicate refund on top, big CLAIM and AGAIN (same crate, same currency) buttons.
- **Daily rewards** (`UI/Daily`, `EconomyService` "Daily", `Cosmetics.Daily`): a 7-day streak (100, 150 coins, 3 gems, 250 coins, 5 gems, 400 coins, a Knight Crate that opens with the reel), one claim per 20 h, missing 48 h starts again at day 1. A DAILY button under SETTINGS with a red dot when one waits; the window opens by itself in the lobby when ready. Claiming bursts coins/gems into the counter (`UI/Rewards`).
- **Spin**: ticks as the wheel turns; coin and gem prizes shower into the counter with a sound; armor and crates get the big sting.
- **Sounds** (`Shared/Sounds`, `SoundController`): every weapon its own swing pitch (dagger high and quick ... hammer deep), a second hit layer by weapon (blades ring: Metal Impacts; blunt thud: Body Hits; big weapons clang: Axe Clang), Thunk, Coins, ReelTick, RewardSmall/Big/Epic, Unlock. All Pro Sound Effects / APM library sounds (licensed); clips ripped from other games were skipped.
- **Woods loot**: 14 more crates (Map.WoodsLoot, 5 crate kinds) 270-470 studs out on open ground among the trees, at least 45 studs from any other crate.
- **Armory** (`LootService`): the weapons and shields laid out in the middle (Map.Centre.LootZone.Dressing; originals kept in ServerStorage.ArmoryOriginals at run time) are 18 spots; every match each holds a random weapon (shield spots a random shield) where the original stood, with a Pick up prompt. Weapons go in slot 3; a shield is worn for the match (`FighterService.GiveFloorShield`).
- **Highlight** (`GuideController`): the crate, drop or armory piece the E prompt is for glows gold (through leaves too) and pulses; it goes away when you leave or open it.
- Tested in play: daily window and DAILY dot, daily claim (+100 coins burst), crate reel + showcase (sword and armor), shop OPEN coins/gems buttons, Locker tabs and SORT, armory pick-up with highlight, throwing axe sticking in the ground; no errors in the client or server log. Not clicked by hand: the TITLES tab and SORT presses (Studio's input tool cannot click UI buttons): the owner should try them.

## UI redone in Figma first, daily-only skins, boots, shields, Norse, spectate, combo pace (2026-11-21, place v165)
Owner: "redo the UIs you made and make them in Figma first, then on Studio because they look bad"; two skins only from the daily reward (a bad one on day 2, a cool one on day 7); armor foot placement; shield placement; the updated Norse armor; a spectate; combos "not instant ... not too fast or too slow". Plus: everything easy and mobile friendly.
- **Figma first:** 7 frames in the UI draft (`gI4FwvM9glvb1G7wKVssXq`, nodes `113:2`-`119:2`): LobbyHUD (DAILY + WATCH tiles on the right, red dot), ShopCrates (each crate has its own coin and gem button), DailyRewards, CrateOpen (reel), CrateResult (words and buttons over the 3D hall), LockerTitles, GameFeedback (reference sheet for the coded bits). Source `ui/screens_v3.js` (called by `build_ui.js`), same Forged frame + grunge textures + royal cards + Cinzel/Montserrat as the rest. New AI icon sheet `112:2` (gift, spyglass, scroll, sort), cut to `ui/ai/icons/`.
- **Studio:** DailyRewards, CrateOpen, CrateResult, LockerTitles and ShopCrates imported with the usual route (`studio_spec.js` -> 7 new pictures uploaded -> `studio/pack.js` -> `MLSUIImport.Build` -> `MLSUIFixups.ApplyAll` -> `MLSUIShadows` with `studio/shadows_v3.txt`), sent in through the one-shot plugin bridge. `MLSUIFixups` turns LockerTitles' `TitleList` into a 2-across scroll list `TitleGrid`.
- **Code now fills the imported screens** (no more Gotham labels and plain boxes): `UI/Daily` (DailyRewards window; DAILY and WATCH lobby buttons cloned from SETTINGS with the new icons), `UI/CaseOpen` (reel cards cloned from `ReelCard4`, result words and CLAIM / OPEN AGAIN with price), `UI/TitleMenus` (its own screen; ARMOR/SKINS tabs go back to Locker; the Locker's SORT button is a copy of the designed one), shop crate buttons in `UI/Menus`. New `UI/Style` gives the coded bits the design's fonts and plates: hit numbers (Merriweather Heavy, red KO!), zone arrow (gold with crimson RUN THIS WAY! plate), title tag (leather plate), reward burst.
- **Gotchas found:** imported outlines use scaled thickness (a fraction of the box): setting `Thickness = 1.5` drew a stroke 150% of the card (huge tan blobs). Always use `UIAnim.StrokeTo`. Imported labels are as wide as the design's sample word, so long words shrank; code widens them. Edge 157's `--dump-dom` no longer writes to a node pipe: `ui/edge_dump.js` goes through a file (used by `studio_spec.js`, `shadows.js`, `cut_icons.js`).
- **Showcase hall:** model scale was absolute (`ScaleTo(k)`); now relative, so swords are the right size. The match map's sky light turned the hall blue: while it is up the hall has its own warm light (`warmLight` in CaseOpen; `WorldController` pauses while `Lighting.Showcase` is set). Other screens stay hidden for the whole showcase (the HUD used to switch itself back on).
- **Daily-only skins:** day 2 **Rust Fang** (Cleaver, now Common: plain rusty), day 7 **Solar** (Sword, Legendary, gold and white). `Swords` source `"Daily"` (never in crates, packs or the shop; Locker says "Only from the daily reward, day n"). `Cosmetics.Daily`: 100 coins, Rust Fang, 3 gems, 250 coins, 5 gems, Knight Crate, Solar. Owning it already (second time round) gives coins instead (150 / 600). A skin claim goes straight to the showcase hall. Admin command **DAILY NOW** (`daily`, optional day 1-7) makes the reward claimable now.
- **Boots:** every boot-style greave stood 0.4-0.7 studs under the floor and behind the heel (the clipping search dodged the foot). `WearBuilder.FitBoots` (run by `Build()`): the sole stands on the ground, centred on the leg; shin-only pieces (Monk) unchanged. Whole WearKit rebuilt.
- **Norse:** rebuilt from the library; the owner's updated set has one shoulder guard (right in the library), so the Norse kit has one pauldron. Owner (2026-11-21): one is on purpose, keep it.
- **Shields:** every shield cut about 0.4 studs into the forearm and through the vambraces, and sat half a stud high. `WeaponMount` now fits a strapped shield by its own box: back of the shield `strapOut` (0.74) out from the forearm's middle, centred along it (`WeaponConfig` Shield / Buckler / TowerShield). Checked on 6 armor sets with 6 shield skins, and in play.
- **Spectate:** the lobby WATCH button (spyglass) spectates the match that is on (same view as after a knockout: arrows, health, RETURN TO LOBBY); outside a match it says "NO FIGHT RIGHT NOW". The daily window no longer pops up over spectating.
- **Combo pace:** measured, every swing could start 0.07-0.12 s before the last one's animation ended and daggers chained 3+ swings a second. `Config.Tempo` (dagger/rapier 0.75 ... axe 0.92, cleaver/pike 0.95, slow two-handers 1) plays fast weapons' moves slower, `Config.Recover` (0.07 s) lets each recovery play out, hit and lock times turn into real seconds, damage scales so damage per second stays 28-34. Light swings now land every 0.44 s (dagger) to 0.95 s (hammer). Combo moves blend in over 0.12 s. Turning to the camera is no longer a snap: 0.06 s for a small turn up to 0.16 s for an about-face.
- **Tested in play:** daily window (claimed / today / skin cards), day-2 skin claim end to end (and the coin fallback), reel + sword and armor showcase in match and lobby light, shop, titles list and sort label, shield on the arm, title tag over the head, lobby spectate. No script errors. Not pressed by hand: buttons (Studio can't click GUI); phone size not checked on a device.

## Smart bots: the owner's full spec (2026-11-21) - built and play tested (place v171)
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

### Built and play tested (2026-11-21, place v171)
- **Code:** `Services/BotService` (the brain) with children `Nav` (paths, stuck recovery, one shared path queue) and `Looks` (friends' avatars, made-up fallback, bodies made ahead in the lobby). Repo: `game/server/services/BotService.luau`, `game/server/services/bots/Nav.luau`, `bots/Looks.luau`. Every number is in `Shared/Config` (Bot...: `BotSkills`, `BotSkillMix`, `BotSkillMixNew`, `BotPersonalities`, `BotCalm` 12, `BotSettle` 45, `BotWoods`, `BotTeamUp`, `BotCheer`, `BotWave`, `BotRangedShare`, `BotSkinWeights`, `BotWeaponValue`, `BotHair` / `BotShirts` / `BotPants` / `BotSkinTones` / `BotNames`).
- **Hooks in other services:** `LootService.BotTargets()` / `BotUse(f, inst)` (crates, ground loot and the armory by the player's own rules); `SupplyDropService.BotTarget()` / `BotOpen(f)`; `FighterService.Damage` scales a bot's damage by its skill (attribute `BotDamage`; was in CombatService); bots get mostly common skins; `AvatarService.Blocky(desc)`; `MatchService` calls `BotService.Prepare(players)` when the lobby countdown starts.
- **Live servers:** `Config.MinPlayers = 1`, `Config.BotFill = 8` (no longer Studio-only).
- **Admin (MATCH tab and `/a`):** ADD BOTS (`/a bots 3 good` sets their skill), BOT SKILL (easy / decent / good / mix for new bots), BOT LOOKS (friends' avatars on/off), BOT LIST (each bot's skill, personality, health, weapon, ally and what it is doing). Each bot model also has `BotSkill`, `BotPersona`, `BotFriend` and `BotMode` attributes.
- **Leaderboards:** unchanged code already keeps bots off (the boards read saved player data only); a real player's knockout of a bot counts in their kills, XP and coins as before.
- **Tested in Studio play (1 player + 7 bots, several matches, clock up to 5x):** all bots wore real friends' avatars with the friends' names when friends were there; the made-up fallback showed up too (a made-up bot won a match). Openings: middle visitors open crates and take the armory, woods bots leave the middle loot early on; fights mostly start after 12 s and spread into the woods afterwards. Seen: weapon swaps (longbow, halberd, hammer, repeater), backpacks, potions and bandages used, "Run away" at low health, "Leave zone" in time for every closing quadrant, cheering, sneaking, supply drops opened by bots, a bots-only match played out to a winner, ranged hits 9 to 13 of 30 to 40 shots, blocks raised by shield bots, no script errors. Server: bot logic 0.4 ms a frame, average frame 16.7 ms, one 108 ms spike in 50 s.
- **Fixed while testing:** bots stood beside crates without opening them; woods bots were pulled into the middle by its loot; everyone brawled in the middle at once (now `BotSettle`: they only fight someone they run into until 57 s); a bot kept going back to a crate it could not reach; no supply drop was ever opened (careful bots never went); bots reacted to swings after the hit had landed (they now also raise the guard ahead of time); too many bots held ranged weapons.
- **Not tested:** two or more real players with bots; a phone (bots are server-side, but 7 friends' avatars with accessories are extra for the phone to draw); a live server (GetFriendsAsync and GetHumanoidDescriptionFromUserId only ran in Studio); team-ups were not seen happening (they need a strong real player in a fight with two bots).
- **Owner checks:** watch a match from the spectate view; say if bots are too hard or too easy (BOT SKILL / Config.BotSkills).

## UI fits every screen, phone fixes, phone shift lock (2026-11-21, place v176)
Owner: "make sure layout for mobile ui and pc doesnt overlap with any other ui. make it so any image label or frame that takes up the entire screen doesnt have a uiaspectratio constraint under it ... give the uiaspectratio constraint to the items under the canvas frame, mainly for the HUDs"; "some buttons like the close buttons are hard to press on phone"; "give the phone option to turn on and off shiftlock from the HUD".
- **Canvas:** all 21 screens' Canvas frames fill the screen with no aspect constraint (it boxed the phone HUD into the middle 16:9). The HUD screens (LobbyHUD, MatchHUD, MatchHUDPhone, Spectate, Countdown) use ScreenInsets DeviceSafeInsets.
- **Items:** every item under a Canvas has its own UIAspectRatioConstraint and attributes DesignRect / GroupRect / GroupAnchor (design px), made once by `ServerStorage.DevTools.MLSUIAspect` (repo `source-tools/MLSUIAspect.luau`). Groups are an item with its shadows; on HUDs also items within 30 px of each other (the slot and health row, the feed, the lobby button column) and the phone's action pad.
- **Runtime:** `StarterPlayerScripts.UI.Layout` (new) pins each group to its design spot and keeps its spacing, scaled by k = min(w/1920, h/1080); `UIScreenFit` runs it on size changes, top-bar changes and added items, and its big-text and 9-slice scale now use the same k. Top HUD items that touch Roblox's top-bar buttons move down below the bar (the lobby player card on PC), and a group they would then touch moves down too. The notifications avoid the HUD's top items. `Screens.LinkShadows` reads the shadow offset live. Items stay direct children of the Canvas, so no script lookups changed.
- **Moved in the design:** the unlock toast is centred under the status bar (was done by code), the level-up window is centred, and the coins toast moved down into the notification lane (it covered the status plate; `Popups.Coins` has no callers yet). The lobby's DAILY / WATCH buttons are their own column pinned top-right (they were placed with the left column).
- **Phone:** Roblox's own jump button sat on the sprint and attack buttons; it is hidden and the HUD's drawn jump button jumps instead (held = keeps jumping). Small buttons (close buttons, slots, the action buttons) get an invisible touch pad at least 54 px across (`UIAnim.TouchPad`, used by `UIAnim.Button`).
- **Shift lock on the phone HUD:** a new ShiftLockButton (the crouch button's style, the Settings shift lock icon) above the jump button in the action pad; its outline turns gold while on. Uses `CameraController.SetLocked` / `IsLocked` / `LockChanged`, saved like the Settings switch.
- **Checked:** layout probe at 1920x1080, 1366x768, 2560x1080, 844x390, 667x375, 2400x1080 and 1024x768: no overlaps between groups, nothing off screen, nothing under Roblox's top-bar buttons, toasts clear of the HUD. Play test on PC: lobby and match HUD placed, no script errors. Shots: `ui-fit-lobby-pc.jpg`, `ui-fit-match-pc.jpg`, `ui-fit-phone-844x390.jpg` (the phone HUD laid out in a probe, icons not loaded in Edit).
- **Not checked:** a real phone (touch pads, the drawn jump button, hiding Roblox's jump, the shift lock button, the real top-bar size and notch); the probe used a guessed phone top bar of 120 x 48 px.

## Phone buttons, shop X, spin fixes (2026-11-21, place v179)
- Phone groups grow to a 46 px touch minimum (`TouchMin`). The action pad is an arc around Attack (`PadRing` / `PadAngle`, `Layout.placePad`). No overlaps from 667x375 to 1334x750; 568x320 still overlaps.
- The shop X on phone no longer says "passes coming soon" (TouchPad guard in `UIAnim.Button` and in the ShopPasses loop).
- Lucky Spin: prize labels stay upright, and the wallet waits for the wheel to stop (`WalletHold`).
- Rarity labels widened; `DevTools.PhoneProbe` added. Still to do: widen the squashed long names and make the Robux items. See "NEXT JOB" in the HANDOFF file.

## Robux items live and wired (2026-11-22, place v180)
- Created in Creator Hub with regional (managed) pricing:
  - Passes: VIP 299 and 2x Coins 199.
  - Developer products: Lucky Spins 1x/15x/30x (49/599/999), gem packs 100/550/1200/3000 (49/199/399/899), sword packs Starter 99, Ocean 399, Clockwork 249, Inferno 299, Bone 349.
  - Ids are in `Cosmetics.Robux` and `Swords.Packs`; the full table is in the HANDOFF.
- VIP: 25 gems a day and the gold VIP title. 2x Coins: doubles match coins. Lucky spins are used after the free spin and before gems, with x3 odds for armor and crates. Admin commands: `spins` and `pass`.
- Squashed labels widened (Mastery, Locker, LockerTitles, ShopPacks).
- Not tested: a real purchase receipt (the owner should test-buy in Studio). Studio DataStore sometimes hangs, so the player doesn't spawn in play.
- (v182) Slow DataStore no longer blocks spawning: after 12 s the player plays on a temporary, never-saved profile. The real one replaces it when it loads and keeps what was earned. The Studio store check times out after 6 s.
- (v184) UI checked in play on PC (Settings, Daily, all shop tabs, Locker, Mastery, Results). Robux prices are now live (regional). The spin button and OWNED pass labels are fixed, and the VIP card text now matches what VIP gives.

