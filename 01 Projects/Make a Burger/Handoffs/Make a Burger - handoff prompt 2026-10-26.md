---
type: note
tags: [make-a-burger, handoff]
---

# Handoff prompt: Make a Burger (Roblox), 2026-10-26

Paste everything below this line into the next AI session.

---

You are taking over a Roblox game project called **Make a Burger** from another AI session. Assume you know nothing; everything you need is below. Read it all before touching anything.

## 0. First thing to do (the owner's latest instruction)

The owner stopped the last session with: **"why are u making it round, i didnt ask for that for this ui"**. During a "make the game follow the vault rules" pass, the last AI rounded every screen UI element of the match and lobby (windows, buttons, cards, side buttons, bars, key caps) to match a general vault style rule. The owner did not want that for this game's UI. **Your first job is to undo the UI rounding** (section 6 has the exact list), reinstall, rebuild the UI in both places, and tell the owner it is reverted. Do NOT undo anything else in section 5 without asking: the owner asked for all of it.

Ask the owner one question while you do it: should the new in-world signs (the round buy-pad sign, the waiting-car sign, the small count pills over food piles) stay as they are, or also lose their rounded look? Those were built for this request (the owner asked for "a good billboard gui by following the rules in the vault"), so leave them until the owner answers.

## 1. Who and where

- The owner (Roblox user id <owner user id>) makes Roblox games for kids. Talk to them in short, plain words. They often say "stop getting back to me, fix everything, then report".
- **Vault** (Obsidian, PARA layout): `C:\Users\PC\Documents\Roblox Dev Vault`. Start at `00 Home.md`. Its `CLAUDE.md` rules:
  - Read the relevant Area notes (`02 Areas\...`) before building. Kids of all ages: extremely simple and clear. Games must feel smooth and satisfying (`02 Areas\Game Design\Game Feel.md`).
  - Plain ModuleScripts, `--!strict` typed Luau, no frameworks, server authoritative. ShadowMap lighting, fair never-pay-to-win, 30+ FPS on a low-end phone.
  - New model-building guidance goes into the Models and Building notes. Use [[wikilinks]] and keep PARA.
  - Do not save reference-game analysis notes unless the owner says so. **Do not modify the owner's game "Loot The Luggage".**
- **Project note**: `01 Projects\Make a Burger.md` (owner's picks, decisions, and a dated log; the newest entries are in the middle of the Log section, above the 2026-10-25 ones). Add a log entry for every round of work.
- **Game source** (not in git, not in the vault): `W = C:\Users\PC\AppData\Local\Claude-Data\claude_pzs8sxrjxfjjc\scratch-workspaces\23e5ee41-b032-44d8-9d0e-d2c7cdb22512\d440b84f-236f-4ac6-8b1d-8add8b28fdbc\scratch-2026-10-24-7056f2\`
  - `W\game\DESIGN.md`: the technical design, the source of truth for every script. It is up to date with this round except the rounding revert. **Read it fully first.**
  - `W\game\src\` match code, `W\game\lobby\src\` lobby code, `W\game\build\` edit-mode builders, `W\game\tools\` installer and servers, `W\game\ui\FRAMES.md` Figma frame notes.
- **Memory** (persists across sessions): `C:\Users\PC\.claude\projects\C--Users-PC-Documents-Roblox-Dev-Vault\memory\` with `MEMORY.md` as the index. Read `studio-mcp-tool-quirks.md`, `ui-round-shapes-only.md`, `confirm-new-visuals-first.md`, `models-follow-vault-round.md`, `figma-starter-limit.md`, `map-border-buildings.md`.

## 2. The game in one paragraph

First-person fast-food incremental for kids. A fired worker opens their own burger restaurant. Loop: click the big red RESTOCK button on the east wall -> a truck drops raw meat on a pile outside the back door -> pick meat up (one piece per click or E) -> smash it at the smasher (minigame: hold the mouse to press, move it around, let go to lift) -> grill it (8 s) -> wrap it (minigame: fold 4 flaps with A/D/W/S) -> sell at the drive-thru window to one waiting car at a time -> buy upgrades (Bucket to carry more, Faster Smasher, Smash 3 at Once, Cash Boost) and machines (Conveyor, then an automatic line: Auto Smasher, Auto Grill, Auto Wrap) -> earn $1,000,000 to win. Co-op parties of 1-4 share one kitchen. Two Roblox places: the **match** "In game" (placeId 73078097350610) and the **lobby** (placeId 104530302067442) with party pads, daily rewards, leaderboards and statues. Generic red/yellow fast-food look, no real brands. Nothing is sold for Robux right now (the Shop says "Coming soon!").

## 3. How to work on it

- Two Roblox Studio windows are open (one per place), driven through the Roblox Studio MCP tools. Get ids with `list_roblox_studios` (they change when the plugin reconnects; last seen: match `82a4c6ef-e9bf-45ae-8178-3db16178f48b`, lobby `c1278525-aa7b-4763-9d1d-a8cff1212cc4`).
- Script servers (Python, localhost only) serve the source to Studio. They were running as background shells; if not, start them (run in background):
  - match: `& "C:\Program Files\Blender Foundation\Blender 5.1\5.1\python\bin\python.exe" -I "W\game\tools\serve.py" 8766`
  - lobby: same with `8768 lobby`
- Install code and rebuild UI from Studio with `execute_luau` (datamodel Edit). Pattern used every time:
  ```lua
  local HS = game:GetService("HttpService"); local was = HS.HttpEnabled; HS.HttpEnabled = true
  _G.InstallPort = 8766 -- 8768 for the lobby
  for _, f in { "tools/install.luau", "tools/build_ui.luau" } do
    local src = HS:GetAsync("http://127.0.0.1:8766/raw/" .. f, true) -- same port as above
    HS.HttpEnabled = true; print(f, pcall(loadstring(src)))
  end
  HS.HttpEnabled = was
  ```
  World builders run the same way: `build/BuildRestaurant.luau` then `build/DressRestaurant.luau` (always both, in that order), and `build/BuildWorld.luau`. No `?query` on the /raw URL (it 404s).
- The installer only writes changed scripts and never deletes; remove a deleted ModuleScript by hand in Studio.
- Play tests: `start_stop_play`; read errors with `LogService:GetLogHistory()` filtered to errors/warnings (ignore asset 203785492, a Studio plugin). Studio saves go to memory (API access is off), so every Play test is a brand-new player: the backstory cutscene and the tutorial run each time.
- Test services through the owner dev panel remote in Play, from the Client datamodel: `game.ReplicatedStorage.Remotes.Dev:FireServer("allMachines")` (also `pile50`, `handsBurger`, `handsWrapped`, `cash10k`, `carTimeout`, `tpLine` ...). Requiring server modules from `execute_luau` gives a fresh unstarted copy; don't.
- Real input: `user_mouse_input` / `user_keyboard_input` (datamodel Client). In locked first person the crosshair is at (960, 482); a `moveTo` from elsewhere turns the camera. Aim by setting `workspace.CurrentCamera.CFrame` from a Client script. For GUIs with IgnoreGuiInset click at AbsolutePosition + AbsoluteSize/2 (tool y = screen y - 58).
- When the owner's PC display sleeps, `screen_capture` times out and the client stops rendering and taking key presses; server logic still runs. Test by numbers then, and say so.
- **The owner must save and publish both places** after every change (scripts cannot). Tell them at the end.
- Never claim untested work as tested. Uploads to Roblox (meshes, images) are permanent assets on the owner's account: ask first. Never send the owner's email anywhere.
- Every visible model goes through the vault Style Selection Round (all 9 styles in Blender, QA, overview sheet, owner picks). No part-built model options. Show options before adding any new visible element (except when the owner asked for exactly that element).
- **Figma**: the UI's design draft is `uNSKtWHiV97MgNNfsmxqv4` ("Make a Burger UI", ASect team). The connector's Starter plan allows about 20 calls per month per team and **the limit was hit on 2026-10-26**; no Figma MCP calls will work until it resets (or the owner upgrades). The fallback route is in memory `figma-dev-plugin-route.md` (needs the owner's Figma desktop).

## 4. The owner's request that the last session worked on (verbatim)

"this is not what i asked for for the conveyer. have a small opening area here for the conveyer, it doesnt need to be that long and change the model for it. secondly have the player be only able to pick up one burger at a time by clicking OR by pressing E. how the smashing works is kind of right but is wrong in the same time. when the player holds, it the smasher should press on the burger, and then when the player moves the mouse around, then the smasher moves around with it and only when the player lets go of clicking does the smasher go back up. have more animations for the items in general, i need this entire game 10x better, use the buildings as the border, the player should not see past the buildings, that should be the walls of the map. have the tutorial come to an end after buying the first upgrade. i dont want this transparent look of how it would look like. remove that and instead just create a billboard gui by following the rules in the vault and create a good billboard gui. add a timer for how long the guy in the drive thru stay before leaving which makes the player have a lower multiplier of cash. i need the button to have a click animation. go through everything i said and fix it, after that go through the vault and apply anything that is wrong in this game and make sure this game follows all the vault rules, also the packing the burgers part is flipped so please rotate that correctly to 180 degrees. remove the vaccum entirely and make it so if you hold Q you it keeps on dropping instead of keeping on pressing, just a faster and easier way. fix how the auto line works, it looks really bad right now and nothing is animated"

Owner's answers to follow-up questions: the car timer = when it runs out the car leaves and the cash multiplier drops a bit for the rest of the match; keep an empty Shop ("Coming soon!"); the auto line belt comes in through a wall hatch; one piece per pick-up applies to all food.

## 5. What was done (all installed in Studio; the owner has NOT saved/published yet)

1. **Auto line rebuilt** (`build/BuildRestaurant.luau`, `build/DressRestaurant.luau`, `ServerScriptService/Services/AutoLineService.luau`). The long red counter is gone. The picked Conveyor model (scale 1.25, on legs) starts outside by the meat pile (x 41), enters through a framed hatch in the east wall (z -19.2..-15.6, y 2.4..5.6; wall split into EastA1/EastA2/HatchLow/HatchHigh, invisible HatchBlock, a HatchShutter that rolls up when the Auto Smasher is bought) and runs west along the north wall at z -17.4: Auto Smasher (x 27, across the belt on a stand), Auto Grill (x 20.2: hot plate + robot arm on a pedestal in front), Auto Wrap (x 13.3, over the belt), end tray (x 5.9). Once the Auto Smasher is owned the belt takes meat from the pile by itself (no more "Put meat" tray/LineFeed). Each machine's section (conveyor pieces, stand, machine, sign, invisible collider) waits in ServerStorage.LockedSections until bought, then rises out of the floor. Play tested: food runs the whole line, no errors.
2. **Animated line and items** (`StarterPlayerScripts/Controllers/WorldController.luau`, rewritten): yellow arrows slide along each belt cover, meat hops from the pile onto the belt, the smasher head pumps and squashes food, the robot arm swings and flips patties, patties darken, the wrap roll spins, lights blink; pile pieces drop in and squash, the next piece bobs; floor food bobs; food flies into your hands and out to the grill and the car; held stack pieces pop in (`HeldController.luau`).
3. **No ghosts; pad sign instead**: each buy pad has a BillboardGui sign (machine icon + name, a price bar that fills with cash and pulses green when affordable). A duplicate-sign bug (server re-parents the pad at start) was fixed.
4. **One piece per pick-up** (click or E) from pile, MEAT bin, grill, end tray (invisible ClickBox parts with ClickDetectors) and floor (click it, or E with no prompt showing grabs the nearest, new remote `GrabFloor`). **Holding Q** (or the phone DROP button) keeps dropping every 0.16 s (`CrosshairController.HoldDrop`). Tested with real input.
5. **Vacuum removed everywhere**: Config, upgrade card (4 cards now), HUD VACUUM R$99 button, held tool, FloorService vacuum, StoreService (deleted), the Vacuum Starter pass, the Gift window and the gift inbox in `Lib/SaveService`. The Shop window now says "Coming soon!".
6. **Smasher** (`StationController.luau`): hovers over the mouse, presses down while held, follows the mouse while held, lifts on release. Tested with the real mouse.
7. **Wrap view turned 180°** (WrapCam up vector +Z; the scene uses a frame turned half a turn so A/D/W/S still match the screen). A tested; D/W/S presses were lost to the sleeping display, so retest a full wrap.
8. **Car timer** (`CustomerService.luau`): every car after the tutorial's first waits 75 s (`Config.Cars.WaitSeconds`), shown by a sign with a draining timer bar over the car; then it drives off and `State.CashMult` drops 0.05 (floor 0.5); "Car left! Cash x0.95" notice. Server-tested (multiplier 1 -> 0.95). Sign not seen on screen yet.
9. **Restock button click animation**: presses in the instant you click (client-side ClickDetector), then lights/sparks on the server's answer. Tested (0.43 studs in, springs back).
10. **Tutorial** (`TutorialController.luau`): 7 steps; after the first sale the HUD appears, the Upgrades window opens, "Buy an upgrade!"; ends at the first purchase. Not play-tested end to end yet.
11. **Map border** (`build/BuildWorld.luau`): buildings shoulder to shoulder on all four sides with a backdrop wall behind, south edge moved to z 125, dark tunnels where the drive-thru lane, truck road and highway leave; cars/truck spawn behind the tunnels' black far walls (`TrafficService`, DriveThru waypoints). Checked on screen from all sides.
12. **Vault audit extras**: instant squash when you click a pile, crosshair grows yellow over clickables, pad colours tween. **Plus the unwanted rounding (section 6).**
13. Docs: `W\game\DESIGN.md` and the vault project note log are updated (both still describe the rounding as done; fix them after the revert). Memory updated.

## 6. Revert the UI rounding (do this first)

Files: `W\game\src\ServerStorage\DevTools\UiKit.luau` and `W\game\src\ServerStorage\DevTools\UiScreens.luau` (shared by both places).
- `UiKit.luau`:
  - `Kit.Window`: `local round = o.round ~= false` -> `local round = o.round == true` (only the lobby Party window passes `round = true`, which the owner did ask for earlier; keep that). Fix the comment above it.
  - `Kit.Card`: remove `radius = 20`.
  - `Kit.Button`: `radius = op.radius or h / 2` -> `radius = op.radius` (buttons that pass their own radius keep it; those were there before).
  - `Kit.Pips`: remove `radius = 22` on the track and `radius = 17` on each pip.
  - `Kit.Side`: remove `radius = 48`; restore the comment "Square HUD side button with an icon and a label under it."
  - `Kit.Toggle` Knob: `radius = 22` -> `radius = 10`.
- `UiScreens.luau` (radius values back to what they were):
  - HUD `GoalBar` radius 30 -> 16; its `Fill` 24 -> 11; `AltHint` `Key` 20 -> 8.
  - Station `ProgressBar` (560, 40, 800, 70) radius 35 -> 20, its `Fill` 29 -> 15; fold-cap `Touch` 65 -> 26.
  - Loading `ProgressBar` (560, 730, 800, 56) radius 28 -> 20, its `Fill` 22 -> 15.
  - Keep the Shop's new "Coming soon!" content and its window height 368 (the card would overflow at 330).
- Then install + `build_ui` in **both** places (section 3) and look at the Upgrades, Shop, Settings, HUD with a screenshot (temporarily set the StarterGui screen's Enabled in Edit, set it back after).
- **Figma**: the last session's edit call already changed the draft: removed the HUD VACUUM button (2:239), the Vacuum upgrade card (2:378), the Shop's "- Starter -" header and its Gift/Buy buttons (2:414, 2:429, 2:434) and the whole Gift frame (2:439); narrowed the Upgrades window to 1104 wide (its dark body layer may still be the old 1375 width: unverified); turned the Shop card into "COMING SOON!" (window 368 tall); tutorial "Step 1 of 7"; **and rounded 118 nodes** (window title bars and close buttons, every `*_imagebutton`, side buttons, GoalBar and its Fill, the ALT key, pips, toggle knobs, progress bars) across the HUD, Upgrades, Shop, Settings, LeaveConfirm, YouWin, Popups, SmashOverlay, WrapOverlay, Tutorial, LobbyHUD, DailyRewards, Leaderboard and GroupRewards frames. A second call (rounding the child layers of bodies/cards/buttons and resizing the Upgrades/Shop body layers) **timed out; whether it applied is unknown**. The Figma call limit is now reached, so you cannot fix Figma through MCP. Tell the owner: the Figma draft has rounded corners that need undoing (Figma version history before 2026-10-26 evening would also bring back the Vacuum frames; manual corner-radius reset is cleaner), or wait for the monthly limit to reset and do it in one validated call.

## 7. Still to check or do after the revert

- Play test (with the screen awake): the full tutorial including step 7 and the first purchase; a whole wrap with the turned view; the car sign and its timer on screen; the pad sign on the next pads; the Auto line from a fresh match through buying each machine with real walk-over purchases; the hatch shutter rolling up; holding the phone DROP button (touch emulation).
- Answer from the owner on the world signs (section 0).
- Economy: the simulator (`economy/burger_economy_sim_v2.py` in W) still assumed the Vacuum after the Auto Wrap; without it the last part of a match may be slower. Check and tune `Config.luau` only if the owner wants.
- Update `W\game\DESIGN.md` (sections 7 and 10 and the header mention "round UI everywhere") and the vault project note's 2026-10-26 "owner's second review" log entry (its "Vault audit" bullet) to say the rounding was reverted at the owner's request.
- Tell the owner to save and publish both places.

## 8. Things that are easy to get wrong here

- A ClickDetector on a Model never fires; always put it on a part (an invisible ClickBox).
- Pads and auto line sections live in ServerStorage (LockedPads / LockedSections) until needed; DressRestaurant parks them at its end, so Edit mode shows the start state. Always run BuildRestaurant then DressRestaurant together.
- Client controllers wait for `ReplicatedStorage.State` with no timeout; StateService.Init runs first in `Main.server.luau`.
- `execute_luau` resets the camera type at the end of a call; set a Scriptable camera inside `task.delay` when you need it to stay for a screenshot.
- Keep kid text to 6 words or fewer, one goal at a time, and give every action a visual + sound + motion on the same frame (vault Game Feel).
