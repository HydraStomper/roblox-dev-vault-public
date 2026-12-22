---
type: note
tags: [make-a-burger, handoff]
status: active
---

# Make a Burger: handoff prompt (2026-10-29, mid-overhaul)

Paste everything below the line into the next AI session.

---

You are continuing work on the owner's Roblox game **Make a Burger** (first-person co-op burger restaurant for kids).
The previous session was stopped in the middle of the owner's **48-point "Complete Game Systems, UI, Balancing,
Multiplayer & Admin Overhaul"**. Pick up exactly where it stopped (section "In progress" below).

## Where everything is
- **Build workspace** (all game source, tools, economy sims). It lives in the previous session's scratch folder:
  `C:\Users\PC\AppData\Local\Claude-Data\claude_pzs8sxrjxfjjc\scratch-workspaces\23e5ee41-b032-44d8-9d0e-d2c7cdb22512\d440b84f-236f-4ac6-8b1d-8add8b28fdbc\scratch-2026-10-24-7056f2`
  (if the owner moved the session to a real folder, use that instead). Key paths inside it:
  - `game/src/...` match place source; `game/lobby/src/...` lobby place source (Shared, server Lib, DevTools and a
    few client controllers are shared from `game/src`, see `game/tools/serve.py` MOUNTS)
  - `game/DESIGN.md` (technical design), `game/WORKLOG-2026-10-29.md` (**today's log: read it first**),
    `game/WORKLOG-2026-10-28.md`
  - `review/2026-10-29/overhaul-request.txt` = the owner's full 48-point request, word for word
  - `economy/burger_economy_sim_v4.py` (+ `v4_final.txt`, `v4_search.txt`): the balance sim used today
- **Obsidian vault (source of truth)**: `C:\Users\PC\Documents\Roblox Dev Vault`; project note
  `01 Projects/Make a Burger/Make a Burger.md` (Game Brief + dated log; today's entry is under "2026-10-29 owner's 48-point
  overhaul").
- **Memory**: the session memory file `make-a-burger-project.md` (owner decisions, Studio quirks).

## Studio / tools
- Two Studio windows: match place "In game" (placeId 73078097350610) and lobby "Make a Burger" (104530302067442). Ids
  change on restart: call `list_roblox_studios` first.
- Script servers (Python, run from `game/tools/serve.py`): `serve.py 8766` (match) and `serve.py 8768 lobby`. If
  they are not running, start them in the background (Blender's python:
  `"C:\Program Files\Blender Foundation\Blender 5.1\5.1\python\bin\python.exe" -I game\tools\serve.py 8766`).
- Install scripts into a place (Edit context): execute_luau with
  `_G.InstallPort = 8766` then fetch and run `/raw/tools/install.luau` from that port (see `game/tools/run.luau`;
  8768 for the lobby). Only changed files are written.
- Testing quirks: `execute_luau` needs `datamodel_type`. Requiring a server module from the command bar gives a FRESH
  copy (not the game's), so test through the Dev remote from the Client or by setting attributes from the Server.
  `user_keyboard_input` takes `key_code`. GUI buttons: set `GuiService.SelectedObject` (Selectable = true) in Client,
  then keyPress Return — **never on a purchase prompt** (it confirms it). To see the smash view without the prompt:
  from Server, `player:SetAttribute("Station", "Smash")` (E did not trigger prompts from the tool on 2026-10-29).
  The story cutscene takes the camera at match start: skip it (Skip_imagebutton) before screenshots; hold a camera
  with a RenderStepped loop for `screen_capture` (needs a `capture_id`).

## Standing rules from the owner
- The vault is the source of truth; ask the owner when it is unclear about a significant permanent decision.
- Show new BUILDS (models, scenes) as options and get a pick before building them in.
- Mesh/asset uploads are permanent: ask the owner first.
- Never claim untested work as tested; say what was and was not checked.
- The owner saves and publishes both places. No real purchases. Don't modify "Loot The Luggage".
- Studio screen control through computer-use was declined. Don't send the owner's email anywhere.
- Owner answers for this overhaul: Starter Pack = Mega Smasher only (no cash); Head Chef 1%; hand upgrades must not
  affect the automatic machines, the Faster Smasher was too expensive, don't change how the Auto Smasher is bought;
  keep ONE Upgrades window but every upgrade is the player's own; the Mega Smasher must be visible while smashing.
- Wait for the owner's "Limitless Games" logo image for the loading screen; do not make a logo.

## Done and tested (steps 1-6 of 8; all installed in both Studio places)
See `game/WORKLOG-2026-10-29.md` for details and numbers. In short: store ids/prices; Mega Smasher in the smash view;
**personal upgrades from shared cash** (player attributes `Lvl_*`, `Config.levelOf`, `StateService.LevelOf/SetLevel/
TopLevel`); Auto Smasher fixed speed; first Bucket 4; `Config.saleCash` (shown price = paid price); rebalance from sim
v4 (Faster Smasher 300/800/1,800/3,600; Cash Boost 1.75/2.75/4.25/6.25; cars by machines owned + party factor 0.6,
wait 90..40 and -5% per extra player, speed 36); Head Chef 1% with decimal odds in the Classes window; "Car is here!"
arrival notice; truck horn 3D from the dock; buy buttons prompt directly (Starter card BUY, BETTER LUCK -> VIP,
locked class slots -> their pass); Smash 3 at Once = three small patties under a smaller smasher; restock button
press/wobble with a generation counter; new restock panel (price, discount, meat, why grey). Docs updated (DESIGN.md
state section, vault note, worklog, memory).

## In progress: step 7, the Admin / Dev panel (NOT installed in Studio yet, NOT tested)
The Studio places still run the pre-admin code. The source files below are edited and **must be finished before
installing**: the old client panel (`DevPanelController`) still sends `Dev("List")`, which the new server no longer
answers, so installing now would leave an empty panel.

Written so far (server side):
- `game/src/ServerScriptService/Lib/AdminLog.luau` (NEW): ring log by category (game / buy / admin / error / join),
  `Audit()` into DataStore `AdminAudit_v1`, `AuditTrail()`, error capture, joins/leaves/deaths, `Added` signal.
- `Lib/LiveServers.luau` (NEW): MemoryStore heartbeat every 15 s (TTL 45 s), `Snapshot()`, `SetInfo(fn)` for the
  place's extra lines, `List()`, `RememberReserved(privateServerId, code)`, `Join(staff, job, spectate)` (reserved
  match servers via access code, lobby via ServerInstanceId; TeleportData `{adminJoin, spectate}`), TeleportInitFailed
  feedback.
- `Lib/ReplayService.luau` (NEW): match-only recorder (positions every 1 s, every AdminLog line as an event, header
  with players/stations/bounds), 5-minute chunks to DataStore `Replays_v1` + index of the newest 40 (older deleted);
  `List/Head/Chunk`, `SetResult`.
- `Lib/DevService.luau` (REWRITTEN): roles (`Config.OwnerUserId` owner, `Config.Admins` admin/mod,
  `Config.AdminRanks`), `Add` (legacy, mapped to tabs) and `AddEx({id, group(tab), label, rank, danger, params, run})`,
  `danger` needs `args.confirm == true`, every command audited; `Dev` RemoteEvent takes `(id, args)`; RemoteFunction
  `AdminQuery(what, arg)` with queries `commands, overview, players, servers, join, logs, audit, replays, replayHead,
  replayChunk`; commands kick, ban/unban (`Players:BanAsync/UnbanAsync`, universe-wide), spectate (server sets
  `ReplicationFocus`, fires Fx "Spectate"), spectateStop, tpTo, bring, respawnP, freeze/unfreeze, walkSpeed,
  setClassP, resetProgress, lobbyCashP, broadcast, shutdown (owner), classOdds (roll test), plus the old save/shop/
  class/player helpers. Staff arriving with TeleportData `adminJoin` get attribute `Observer` (hidden, parked at y 250)
  and `SpectateOnJoin`. Starts LiveServers and ReplayService.
- `Shared/Net.luau`: `Net.Functions = {"AdminQuery"}` + `Net.GetFunction`.
- `Shared/Config.luau`: `Config.Admins`, `Config.AdminRanks`, `Config.Admin` (heartbeat, TTL, replay sampling/chunks/
  keep, log size), `Config.crew(players)` (drops Observers).
- `Services/StateService.luau`: `StateService.Crew()`; TeamPerk and TopLevel use it.
- `Services/GameService.luau`: requires AdminLog + ReplayService; log lines for upgrade/machine purchases, trucks,
  tutorial end, win (`Replay.SetResult("won")`); `checkWin` rewards only `State.Crew()`.

Still to do for step 7:
1. **Observers out of the match maths**: `CustomerService` still uses `#Players:GetPlayers()` in `scheduleNext`
   (carGap) and the arrival wait (carWait) and loops all players for burgersMade in `Sell` -> use `State.Crew()`;
   `saleCash(..., Players:GetPlayers(), ...)` on the server (CustomerService.Sell) and clients (PromptController,
   WorldController car sign) -> pass `Config.crew(Players:GetPlayers())`. Add AdminLog lines for car arrived /
   missed (leaveUnserved) / sold.
2. **MatchDev**: `LiveServers.SetInfo` with match info (status cutscene/tutorial/active/won, match time from
   StartedAt, Earned/Goal, machines owned, cars served/missed, CashMult, car waiting, current gap/wait = difficulty,
   PartySize); new commands with params via `Dev.AddEx`: set/give/remove team cash (danger above a threshold), set a
   player's upgrade level (player + line + level), remove the waiting car, spawn meat N, force match end (exists as
   winNow). Move groups to the tab names (Gameplay, Economy, Upgrades, Classes, Cars, Items, Server, Debug).
3. **Lobby**: in `LobbyService.start`, keep TeleportAsync's result and call
   `LiveServers.RememberReserved(result.PrivateServerId, result.ReservedServerAccessCode)`; `LiveServers.SetInfo`
   with lobby info (pads in use).
4. **Client: rewrite `game/src/StarterPlayer/StarterPlayerScripts/Controllers/DevPanelController.luau`** (shared by
   both places) as the dashboard: DEV pill + F2 toggle (Modal frees the mouse), window ~1100x640 with UIScale for
   small screens, the game's UI style (vault: 28 px panel radius, pill buttons, Montserrat Heavy, white text with dark
   outline, gradient cards), left tab list: Overview, Players, Active Games, Spectate, Playback, Moderation, Gameplay,
   Economy, Upgrades, Classes, Cars, Items, UI, Audio, Server, Debug, Logs; search box filtering commands; result line;
   confirmation dialog for `danger` commands (sends `confirm = true`); forms for `params` (player picker, number,
   text, choice). Pages: Overview (stat cards from `overview`, refresh every 2 s while open, quick actions, Active
   Games button); Players (list + search + detail from `players`, actions); Active Games (`servers`, refresh 10 s
   while open; select -> players; Join Server / Join + Spectate via `join`); Spectate (bottom bar: name, prev/next,
   stop; camera follows the target; on target leave -> next or stop; on respawn re-subject; also starts from
   `SpectateOnJoin`); Playback (list `replays` -> `replayHead` + `replayChunk`s; 2D top-down map of the restaurant
   from header stations/bounds with player dots, play/pause, 1-8x, scrub slider, event list that seeks, follow a
   player, exit); Moderation (kick/ban/unban forms + `audit` trail); Logs (`logs` by category). UI and Audio tabs are
   client-only tools (open windows, test toast/notification, show loading screen, play each SoundIds sound, group
   volumes).
5. **Observer client**: skip the cutscene and tutorial (CutsceneController / TutorialController) when the player has
   the `Observer` attribute; hide their HUD bits that make no sense.
6. Install both places, test in Studio Play (one player): every tab opens, commands answer, a non-staff player gets
   nothing (server refuses), ban/unban in Studio probably errors (live only: say so), Active Games shows this server
   (MemoryStore needs API access), Playback "live" session plays from memory. Update docs (DESIGN.md remotes + admin
   section, worklog, vault note).

## Step 8 (after the panel)
- "Make a Party" window shape per the vault UI rules (28 px panels, pills; compare `lobby` UiScreens Party frame).
- Loading screen: add the bottom area for the studio logo; wait for the owner's image (keep aspect ratio).
- Kenney asset audit report (vault `Kennys Assets` file did not exist on 2026-10-28; the kits are in the vault's
  `06 Attachments/packs/kenney`); list what could still be swapped and ask before replacing.
- UI polish pass; truck sound check by the owner (the AI cannot listen).
- QA: multiplayer is not testable with the Studio tool (single player) — say so; edge cases from the request.
- **Final report** in the format of section 48 of the request (Completed, Systems Changed, Balance Changes,
  Multiplayer Changes, Admin/Developer Panel, Monetization, Assets, Classes, Testing, Remaining Issues, Vault
  References).

## Open questions / notes for the owner
- Solo average match is now ~30.5 min by the sim (vault target 25); parties of 2-4 ~0.85-0.93x solo.
- Late-game meat: analysed, not changed (the 2026-10-28 cut to 30 meat per truck stands); ask the owner to check in
  a playtest whether it still feels too fast.
- The restock panel says "Need $x more" even when the server's never-stuck rule would give a free truck (broke and
  no food anywhere). Small mismatch; could be fixed.
- The owner must save and publish both places after the work is installed and tested.
