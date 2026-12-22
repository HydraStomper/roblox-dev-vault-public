---
type: note
tags: [shear-the-sheep, audit]
---

# Shear the Sheep: pre-ads audit (2026-11-11)

Project: [[Shear the Sheep]]. Places checked: lobby "Shear the Sheep" (102439050357515) and "In Game" (109840122322442), both open in Studio. Code read from `06 Attachments/shear-the-sheep/game/`; disk and Studio compared by hash. Live checks were done in Edit mode and in Play in both places.

Phone math: an 896x414 landscape phone draws the 1920x1080 canvas at 736x414, which is 0.383 of design size. Phone px = AbsoluteSize ÷ canvas height × 414. A button's HitArea counts if it has one.

Studio reports TouchEnabled=false and PreferredInput=KeyboardAndMouse, so every phone item marked 📱 still needs a real phone.

## Fixed in this audit
All six fixes are on disk and in both Studio places, and the hashes match. Each was tested in Play, with 0 errors and 0 warnings from game scripts.

| # | Fix | Where | Test |
|---|---|---|---|
| 1 | Play Again only works once the run is over | `server/Services/RunManager.luau:392-393` | Fired PlayAgain mid-run: stayed in the place for 6 s, no teleport |
| 2 | Tuft requests limited: 40 at once, refilling at 20 per second | `server/Services/ShearServer.luau:321-334` | 100 sent → 40 answered; after a 3 s rest, 10 sent → 10 answered. Normal play needs 8 at most (`Config.View.rigMax`) |
| 3 | Jump reports counted at most every 0.2 s | `server/Services/MoodServer.luau:233-237` | Code check |
| 4 | Phone check uses `PreferredInput == Touch`, not TouchEnabled/KeyboardEnabled; the HUD re-lays out when input changes | `shared/UI/Kit.luau:30-34`, `client/Controllers/HudUI.luau:184,231` | Both places: IsPhone=false on PC, no errors |
| 5 | Pop-ups no longer tell phone players to "press 2" or "press 3" | `shared/UI/Celebrate.luau:168-176` | Bought the lift and Fluff Bomb for real: the PC text showed. Phone text: 📱 |
| 6 | Cleared the leftover `workspace.DevSkipIntro = true` | In Game place | Gone. It worked only in Studio. It is kept the next time the place is saved |

## 1. Exploit
| ID | What's wrong | Where | How measured | Sev | Status |
|---|---|---|---|---|---|
| E1 | Anyone could fire PlayAgain mid-run and send the whole server to a new run | RunManager.luau:389 | Code read, then a Play test after the fix | High | Fixed |
| E2 | RequestTufts had no limit: spamming it made the server answer every request | ShearServer.luau:321 | 100-request burst test | Medium | Fixed |
| E3 | Jumped had no RemoteGuard or limit. Spam still keeps nearby sheep scared, because the 0.5 s window is longer than the cap | MoodServer.luau:233 | Code read | Low | Fixed (rate cap) |
| E4 | Ram hits are reported by the player's own client. A cheater can stop reporting them and never be knocked out. They cannot knock out anyone else, because the server checks the charge and the distance | KnockoutServer.luau:139-143 | Code read | Medium | Owner decision |
| E5 | The run server trusts TeleportData (runId, mode, leader). TeleportData passes through the client, so a cheater who knows a run id (any run they were in) can load that run and overwrite its save | RunManager.luau:235-247 | Code read. Every real start uses a reserved server (LobbyServer:198, RunManager:287, AdminServer:410) | Medium | Owner decision. Proposed guard: send anyone in a non-reserved run server back to the lobby, and only continue a run the arriving player has. It works online only, so test it on a private publish with 2 players |
| E6 | TutorialDone gives 25 gems once, even if the tutorial was not played | ProgressionServer.luau:441-448 | Code read | Low | Owner decision |

## 2. Client vs server
| ID | What | Where | How measured | Sev | Status |
|---|---|---|---|---|---|
| C1 | Pass: the server owns coins, gems, prices and order (EconomyServer:94-161), shear damage with range checks and a bucket (ShearServer:171-251), gates, receipts (Purchases, idempotent), cosmetic stock, spins, lift and admin | Server services | Read every bound remote | – | OK |
| C2 | Client-trusted items are E3-E6 above, plus Track (analytics only, no reward) | – | – | – | See above |
| C3 | The `Drive` and `StoreClass` remotes exist but nothing listens to them. Harmless | shared/Remotes.luau:10,12 | Code read | Low | Owner decision (cleanup) |

## 3. Optimization
| ID | What | Where | How measured | Sev | Status |
|---|---|---|---|---|---|
| O1 | Lobby: 14,198 instances, 901 parts, 47 scripts. Run: 19,929 instances, 5,598 parts, 70 scripts. Streaming is on in both | Both places | Live count in Edit | – | OK |
| O2 | The wool step runs every frame and makes small tables each time | client/Controllers/WoolClient.luau:111 | Code read | Low | Left as is |
| O3 | A Heartbeat check runs every frame and does real work every 0.25 s | client/Controllers/Fx.luau:312 | Code read | Low | Left as is |
| O4 | The sell loop runs every 0.2 s over all players | server/Services/EconomyServer.luau:176 | Code read | Low | OK |
| O5 📱 | FPS and memory on a low-end phone (target 30+) not measured | – | Not possible in Studio | – | Needs a phone |

## 4. Mobile
| ID | What | Where | How measured | Sev | Status |
|---|---|---|---|---|---|
| M1 | The phone check used the banned TouchEnabled + KeyboardEnabled guess | Kit.luau:30, HudUI.luau:184,231 | Code read, then a Play test | Medium | Fixed 📱 |
| M2 | Pop-ups said "press 2" and "Press 3" on phones | Celebrate.luau:169,176 | Grep for key words, then a Play test | Medium | Fixed 📱 |
| M3 | 65 buttons were under 44 px on an 896x414 phone (list below) | StarterGui in both places | AbsoluteSize ÷ canvas height × 414, HitArea counted | High | **Fixed 2026-11-11 (owner OK): invisible tap areas, the look is unchanged.** 53 reach 44 px. 12 sit too close to a neighbour and grow only halfway into the gap (see "After the fix" below) |
| M4 | The Settings slider knobs are 13-15 px on a phone | Run Settings window (ui_spec.json) | Spec math | Medium | Owner decision |
| M5 | Phones get fewer full sheep models (5 instead of 8), chosen by TouchEnabled. This is a speed setting, not layout | FlockClient.luau:292 | Code read | Low | OK |

**Lobby (43):**
- PartyPanel: ClearButton 37x23, FriendsButton 77x26, Size1-4 86x38, PastRuns and Invite 175x40
- RobuxStore and _More: tabs 86x28, pass Buy 153x31 and 237x31, boost Buy 83x32
- Classes: Swap 100x28, Back 115x38, gem + 29x29
- Index tabs 123x29
- LobbyHUD: gem + 29x29, Admin and Settings 32x32, Play 153x43
- GemPerks Buy 152x32
- PastRuns: Back 161x38, Run1-5 415x41
- DailyReward Claim 330x43

**Run (22 of 48):**
- RunHUD: FieldButton 268x27, SkipButton 92x28, SettingsButton 38x38
- BarnCard: Buy 245x42, Prev/Next 54x32, Back 115x32
- Cutscene Skip 92x32
- Index tabs 123x29
- RobuxStore: tabs 86x28, Buy 153x31
- RobuxStore_More boost Buy 83x32

**After the fix (owner OK, 2026-11-11):** `Kit.Press` gives every button smaller than 44 phone px an invisible `HitArea` (attribute `AutoHit`) in `shared/UI/Kit.luau` (`regrow`, `steady`, `tapArea`). Because it is code, it survives a UI re-import.
- **Growth:** each area grows to 44 px but never into another button or text box, and takes only half the gap to a neighbour.
- **Resizing:** it is re-measured when its window opens, when the screen size changes, and when the input type changes.
- **Squash:** it scales back against the press squash. Without this, a tap near its edge was lost on release: measured in Play, the down landed and the up missed.
- **Tests (Play, both places):**
  - 0 errors.
  - Among buttons shown together, 0 tap areas reach into a button and 0 overlap each other (672 pairs in the lobby).
  - A click just outside the drawn Settings button, inside its tap area, opened Settings in both places. A click outside the tap area did nothing.
  - A click 1.5 px inside the area's edge worked 2 out of 2 times.
  - A click below the gem "+" opened the store. Inside the open store, every button taps at 44 px.

**Still under 44 after the fix (12 of 65 player buttons, plus 1 more), because a neighbour is close:**
- LobbyHUD Settings 40x44 (next to the hidden admin crown)
- PartyPanel Friends 77x34 and Clear 44x37
- PastRuns rows 415x42-43
- BarnCard Back/Prev/Next 41 tall
- Knockout Give Up 88x40

Getting these to 44 needs more space between buttons, which is a layout change for the owner.

**Layout follow-up (owner said yes to all four, 2026-11-11, after mock-ups on the review page "Shear Tap Area Review"):**
1. **Create Party (lobby):** the window grows from 760 to 829 design units tall and the rows are spaced out. The Friends toggle (now 80 tall) and Clear (72) fill their rows. Taps: Friends 77x44, Clear 44x44.
2. **Barn card (In Game):** the card grows from 800 to 818 tall and Prev/Back/Next move 18 lower. All three tap at 44 tall.
3. **Lobby crown:** the hidden, unused `LobbyHUD.Canvas.AdminButton` is deleted. AdminUI still makes the owner's crown at runtime. Settings is 44x44 for players, computed with the same rule; for the owner it is 43x44, next to their own crown.
4. **Left as they are:** Past Runs rows (42-43) and Give up (88x40, so a run is harder to lose by accident).

Tested in Play in both places: 0 errors, 0 overlaps, and the captures match the mock-ups.
- Backups: `ServerStorage.UiBackup_2026-11-11` (PartyPanel and the old AdminButton in the lobby, BarnCard in In Game), plus the old spec in `06 Attachments/shear-the-sheep/backup/2026-11-11 before tap layout/`.
- `export/ui_spec.json` is updated for both windows. Its LobbyHUD entry was already older than Studio before this change.
- The Figma design is not updated.

The Settings slider and toggle areas are M4, not covered by this fix. The admin panel also got tap areas; it is admin only.

**📱 Still needs a real phone:**
- That a phone reports Touch and gets the phone layout and the new pop-up wording
- That tap targets hit
- That the thumbstick and jump button don't cover the HUD
- That the notch area is safe
- That small text is readable at 0.38x
- 30+ FPS

## 5. Sound
| ID | What | Where | How measured | Sev | Status |
|---|---|---|---|---|---|
| S1 | Pass: 33 sounds, all real Creator Store ids with measured play windows. Every sound name the code plays exists. No placeholder ids were added | shared/SoundIds.luau | Grep of every `Sound(...)` and `kit:Play(...)` name against SoundIds | – | OK |
| S2 | Three files are used twice: Pop and Poof, Baa and BaaSparkle, UIHover and Talk. They differ by volume and pitch | SoundIds.luau:8,12,25,26,27,43 | Code read | Low | Owner decision |
| S3 | Loudness balance and how each sound feels were not judged: the AI cannot listen | – | – | – | Owner's ears |

## 6. Dopamine
| ID | What | Where | How measured | Sev | Status |
|---|---|---|---|---|---|
| D1 | Pass: every buy, upgrade, reward and cleared field has a big pop, stars and a sound. Combos step up in pitch. Rare classes get the Milestone sound | Celebrate.luau:159-214, ClassesUI.luau:388, Fx.luau:138 | Code read and Play test (lift and bomb pops) | – | OK |
| D2 | All 13 badges have `id = 0`. In-game gems are still given, but no real Roblox badge is awarded | shared/Config.luau:417-429 | Code read | Medium | Owner: create the badges in Creator Hub and paste the ids |
| D3 | About 15 minutes with no new tool or basket: Small Basket at 1.6 min, Big Shears at 17.2 min. Gates still open in between | tools/economy_sim.py | Sim | Medium | Owner decision |

## 7. Balancing
These numbers come from `tools/economy_sim.py`, which matches Config.

| ID | What | How measured | Sev | Status |
|---|---|---|---|---|
| L1 | Pass: the whole run is 2.04 h plus the boss (target 2-3 h) | Sim | – | OK |
| L2 | Pass: each gate costs 18-26% of that field's income, which is 2.7-5.4 minutes of play | Sim | – | OK |
| L3 | Golden Clipper (100,000) and Mega Bale Pack (60,000) are never bought before the end | Sim | Medium | Owner decision |
| L4 | The Mega Ram takes 0.3 min in the sim. The finale may feel too short | Sim (not a real fight) | Medium | Owner decision |
| L5 | 3 ram hits in 120 s lose the whole run unless the player pays R$ for a revive. For kids arriving from ads this is harsh, and it can feel like "pay or lose" | Config.Knockout, KnockoutServer.luau:54-74 | High | Owner decision (your 11-09 design) |

## 8. Bug
| ID | What | Where | How measured | Sev | Status |
|---|---|---|---|---|---|
| G1 | A Revive can take Robux and do nothing. The receipt is marked done even when `Revive` fails, for example when the 60 s buy window ran out, or Roblox re-sends the receipt after the player is in the lobby | MonetizationServer.luau:82-86 | Code read. Real Robux not tested | High | Owner decision (suggestion: save a free revive for next time) |
| G2 | Studio drift: In Game has an old ClassesUI copy (lobby only, unused there). The lobby's Fx (12,080 vs 14,592 bytes) and AdminServer are older than disk. WoolBookUI is in both places but on no disk and used by nothing | Both places | Hash compare | Low | Owner decision (I can sync it) |
| G3 | `ReplicatedStorage.Mutations` and `Shared.IconMap` are live game modules that exist only in Studio, not on disk | Both places | Hash compare | Low | Owner decision (I can copy them to disk) |
| G4 | Not a bug: the hat texture 112222651607850 warned once. Measured again, it loads (Success as an image and on the hat) | Assets.CosmeticHats | PreloadAsync and IsLoaded | – | OK |
| G5 | Pass: Play in both places showed 0 errors and 0 warnings from game scripts | – | LogService, filtered | – | OK |

## 9. Security sweep
| ID | What | Where | How measured | Sev | Status |
|---|---|---|---|---|---|
| X1 | Pass: HttpEnabled is off in both places | – | Live | – | OK |
| X2 | Pass: 117 scripts scanned. No `require(number)`, getfenv, setfenv, loadstring or InsertService. The only scripts outside the game folders are ours (LoadingScreen, Mutations, Main) | Both places | Live scan | – | OK |
| X3 | Pass: the admin panel is checked on the server on every press, for <owner user id> only. The Dev hook and the free Studio grants work only in Studio | AdminServer:651-663, DevServer:13, MonetizationServer:145,163 | Code read | – | OK |
| X4 | `ServerStorage.UiImporter`, a dev tool that uses HttpService, is still in the lobby. It never reaches players, and it can't call out with Http off | Lobby | Live scan | Low | Owner decision (remove before ads) |
| X5 | Studio plugins can change places when they are saved. I can't see what's installed | – | – | – | Owner to review |

## 10. UI scale
| ID | What | How measured | Sev | Status |
|---|---|---|---|---|
| U1 | Pass: both places have 0 Offset-sized UI, all text with words is TextScaled, and all 908 lobby and 494 run UIStrokes use ScaledSize | Live scan | – | OK |
| U2 📱 | The canvas draws at 0.38x on an 896x414 phone. Text readability needs a phone | Math | – | Needs a phone |

## 11. Test-flag sweep
| ID | What | Where | Sev | Status |
|---|---|---|---|---|
| T1 | `workspace.DevSkipIntro = true` was saved in In Game. It worked only in Studio (CutsceneClient.luau:615) | In Game | Low | Fixed (cleared) |
| T2 | Pass: DevNoRewards works only in Studio (NoRewardsServer.luau:43). DevMetrics only prints and is not set | – | – | OK |
| T3 | `Config.Test = {Moods, Sparkle, Boss}` are all on. They are live feature switches, not cheats | Config.luau:434 | – | OK |
| T4 | Pass: runs don't save in Studio only (RunManager.luau:341). The lobby has no Dev attributes | – | – | OK |

## BLOCKERS BEFORE ADS
1. **Publish.** Nothing since 11-05 is live (In Game v25, lobby v16), including these fixes.
2. **G1 Revive:** players can lose Robux for nothing.
3. ~~**M3:** 65 buttons are too small for phones~~ **Fixed 2026-11-11.** 53 now reach 44 px and 12 grew partway; their layout is the owner's call.
4. **Real phone test:** phone layout, new pop-up wording, 30+ FPS, thumbstick overlap.

Decide before ads (not technical blockers):
- L5 (lose the whole run)
- E5 (TeleportData guard)
- D2 (badge ids)
