---
type: note
tags: [make-a-burger, handoff]
---

# Handoff prompt: Make a Burger (2026-10-25)

Paste everything below into the next session.

---

You are continuing work on the Roblox game **Make a Burger**. Before you build anything, read these:
- the Roblox Dev Vault at `C:\Users\PC\Documents\Roblox Dev Vault` (start at `00 Home.md`, follow `CLAUDE.md`);
- the GDD at `C:\Users\PC\Downloads\Make a Burger GDD.pdf`;
- the project note `01 Projects/Make a Burger/Make a Burger.md`, which has the rework list, the review picks and the Round 2 model list.

The game is a first-person fast-food incremental for kids. It must be extremely simple, smooth and satisfying. Code is strict typed Luau in plain ModuleScripts, server-authoritative. Use ShadowMap lighting and keep 30+ FPS on low-end phones.

## Standing rules (do not break)
- Do not touch the owner's game "Loot The Luggage".
- Do not save reference-game analysis notes unless the owner says so.
- Figma: use the connector only, no desktop control. The Starter plan allows only about 20 calls a month, so budget them.
- No cosmetics, cash packs, 2x cash or Revive. Monetization is fair and never pay-to-win.
- Use a generic red/yellow fast-food look. No McDonald's names, logos or arches.
- Never claim untested work as tested. Report failures plainly.
- Uploads to Roblox are permanent assets on the owner's account. Ask the owner before every upload.
- Never send the owner's email to any service.
- Vault edits need the owner's OK (recording project decisions in the project note is accepted).
- Toolbox (Creator Store) models are for study only:
  - insert them into ServerStorage;
  - strip their scripts;
  - measure them, then delete them;
  - never ship them.
- Only the owner (Config.OwnerUserId) gets the dev panel. The server checks this.
- **Every visible model goes through the vault Style Selection Round** (see the memory `models-follow-vault-round` and `02 Areas/Models and Building/Style Selection Round.md`). Never show quick Studio part-built models as options; the owner rejected those.
  1. Build each model in all 9 styles in Blender.
  2. Run the QA.
  3. Show one labelled overview per model.
  4. The owner picks a style.
  5. Do the final build and export, then upload only after the owner says OK.

## Where things are
- Workspace: `C:\Users\PC\AppData\Local\Claude-Data\claude_pzs8sxrjxfjjc\scratch-workspaces\23e5ee41-b032-44d8-9d0e-d2c7cdb22512\d440b84f-236f-4ac6-8b1d-8add8b28fdbc\scratch-2026-10-24-7056f2\` (called W below).
- Match place code: `W\game\src\` (ReplicatedStorage\Shared, ServerScriptService\Services, client controllers, DevTools\UiScreens.luau).
- Lobby code: `W\game\lobby\`.
- World build scripts:
  - `W\game\build\BuildRestaurant.luau` (interior layout B);
  - `W\game\build\DressRestaurant.luau` (dressing, hanging tags, decor);
  - `W\game\build\BuildWorld.luau` (Highway stop outside; its models are placeholders until Round 2).
- Review scripts: `W\game\review\`.
- Tools:
  - `W\game\tools\serve.py`;
  - `W\game\tools\run.luau`, which fetches `GET /raw/<path>` and runs it with loadstring;
  - `W\game\tools\install.luau`, which reads `_G.InstallPort` (8766 by default).
- Economy: `W\economy\burger_economy_sim_v2.py` and `economy_costs_v2.json`.
- Blender pipeline: `W\models\`
  - `stylekit.py`: the Variant API and the 9 styles;
  - `models.py`: Round 1 builders and the MODELS registry;
  - `run_round.py` and `run_batch.ps1`;
  - also `final_build.py`, `final_sheet.py`, `render_scene.py` and `prep_upload.py`.
- Blender is at `C:\Program Files\Blender Foundation\Blender 5.1\blender.exe`.
- Round outputs go in `<vault>\06 Attachments\style-round\<key>\`. Round 1 (18 models) is there.

## Background processes still running (do not start them twice)
- `serve.py 8766`: match scripts.
- `serve.py 8768 lobby`: lobby scripts.
- `recv.py` on 8767: Studio scene dumps.
- `http.server 8765`: `06 Attachments\models-final`.
- `http.server 8771`: ui-icons.
- If port 8766 stops answering, a stale old serve.py may hold it. Windows lets two processes bind the same port (SO_REUSEADDR). Find that process and kill it.

## Studio
- Studio ids change when the plugin reconnects, so always run `list_roblox_studios` first. The last ids were:
  - match `e9607c82-8984-4277-9855-6a6f3288e03c`;
  - lobby `4e07cae8-bbca-4af9-ba27-3d32674263d4`.
- A reconnect once lost an unsaved script install. Re-run the installer after any reconnect.
- execute_luau runs untyped code, and loadstring works there.
- screen_capture needs a `capture_id`. It doesn't draw BillboardGuis during Play.
- A prompt must be on screen for InputHoldBegin, so aim `workspace.CurrentCamera.CFrame` at it first.
- In first person, user_mouse_input clicks at the screen centre and hits ClickDetectors.

## Done this session (since the last handoff)
The owner walked through both places and gave a long fix list. All of it was asked and answered before work began.

### Match: systems
- **Config** (rewritten):
  - money goal $1M (+20% per extra player);
  - base price 400, first-sale bonus 1000, CashBoost {1, 1.5, 2.25, 3.25, 4.5};
  - holding: hands 3; Bucket {5, 8, 12, 18, 26, 36} (it replaces Carry More); Vacuum capacity {46, 58, 72}, radius {10, 14, 18};
  - Q drops an item;
  - AutoLine settings; Floor settings; restock pile and cost settings;
  - cars: first after 20 s, then one every 30-60 s at random (gap ×0.5 in parties);
  - upgrade lines and machine prices: conveyor 2200, autoSmasher 7400, autoGrill 17000, autoWrap 38000;
  - `Config.nice` and other helpers.
  - The economy sim v2 puts an average kid at the goal in about 24:47.
- **New services:**
  - **FloorService**: items drop to the floor, settle and anchor after 2 s; click to grab same-kind items within 5 studs; the vacuum pulls items in its radius.
  - **AutoLineService**: a separate wall line. The player puts RAW MEAT on the StartTray; it goes through the auto smasher, then the grill, then the wrap, to the EndTray. Items drop on the floor if the next machine isn't bought.
  - **TrafficService**: cars drive along the highway.
  - **MatchDev**: dev commands.
  - **Lib/Leaderstats** (Wins first, then Cash; used in both places) and **Lib/DevService**.
- **CustomerService** (rewritten): one car at a time takes every wrapped burger the player holds and shows "🍔 xN = $X".
- **GameService** (rewritten):
  - machine pads appear one at a time, in Config.MachineOrder;
  - each pad has a BillboardGui tag, not a sign;
  - the red restock button is clickable;
  - you can leave the match from the win screen only.

### Match: client
- **Removed:** the LEAVE and sound buttons.
- **Added:**
  - DropKey (Q);
  - the "ALT Free mouse" hint;
  - PromptController (round-icon custom prompts);
  - CrosshairController (ring + dot; ALT frees the mouse);
  - DevPanelController (match and lobby).
- **Tutorial:** a green 3D arrow that bobs, scrolling floor chevrons and a glow outline on the target.
- **Smash 3 at once** shows two exact copies left and right.
- **Vacuum pass button:** pulses, hops and wiggles.
- **Hands:** now camera-relative.
- **UiController close buttons:** fixed (screens are now wired whenever they arrive).

### Match: world
- **Interior B:** the island is flipped to face north. The auto line runs along the wall. The restock button is a round wall mushroom. A dock belt sits overhead. Stations have hanging tags. Decor added.
- **Outside:** the "Highway stop" world replaces the baseplate. It is a placeholder.

### Verified in play tests
- leaderstats;
- the line: a 40-meat cap; a full line makes 23 wrapped in about 20 s;
- patties drop when the next machine is missing;
- Q drop and click pickup; a sale paid $9,000 + $1,000;
- the restock click; Smash 3 copies; the dev panel;
- one pad at a time;
- traffic;
- no script errors.

**Not verified:** on-phone UI; mobile drop (there is no touch drop button yet); BillboardGui looks in Play; a real 25-minute economy play; the grill light order after the 180° turn.

### Owner picks (recorded in the project note)
- **Sheet 1:** D hanging-tag signs, B floor pad + ghost, B wall mushroom restock (ROUND button), C round-icon prompts, C ring + dot crosshair, C green tutorial.
- **Lobby:** A Shop front, C menu-board leaderboards, bright day.
- **Map:** C Highway stop with more model detail, using Toolbox references. The method is now in the vault note `02 Areas/Models and Building/Reference Models from the Toolbox.md`.
- **Pads:** no signs; show one at a time; BillboardGui tags.
- **Interior:** B, with the conveyor against the wall and the island turned 180°.
- **Sheet 4** (part-built trees, buildings, lamps, walls and tables): REJECTED. "all these models are bad, you are not following the vault, follow the vault rules and do them again."

### Style Selection Round 2 (just started)
- The owner confirmed all four groups.
- **Last edit:** I added Round 2 roles to `W\models\stylekit.py`. It has not been run in Blender yet.
  - New roles in BASE: leaf, leaf_dk, bark, concrete, asphalt, brick, roof, glow_lamp.
  - A per-style table `R2` is merged into PAL.
  - glow_lamp was added to GLOW.

## What is left (in order)
1. **Round 2 builders.** Write builder functions with the Variant primitives: box, cyl, ring, lathe, blob, sphere, prof, arc, sheet, capsule.
   - **Variant rules:**
     - Units: 1 BU = 2.6 studs, z = 0 is the ground.
     - Fronts face −Y, because the 55° overview camera looks toward +Y.
     - Seat a part 0.002 into its base and declare every contact with `touches=`. Any other overlap fails the QA.
     - Rings around cylinders use `_clear_ring` so they don't clip.
     - Mark only symmetric base parts `center=True`.
     - Custom shapes: build a bmesh and call `v.add(nm, bm, role, touches=..., center=...)`.
   - **Files:** put the helpers in a new `r2kit.py` and the models in `r2_outside.py`, `r2_interior.py`, `r2_match.py` and `r2_lobby.py`. Load them from the bottom of `models.py` with importlib (run_round only loads `stylekit` and `models`), then `MODELS.update(...)`.
   - **Registry entry:** `key: (title, prefix, builder, voxel_n, height, size_hint)`. Each prefix must be unique; the used ones are MT PT BG WB GR WS RB CV AS AG AW BK VC TR CR DT RK HD.
   - **Outside (9 items, 11 renders):**
     - tree: a tapered trunk with root flare, 3 root wedges, 2 branch stubs, and ONE lumpy canopy mesh (a superellipsoid with lobes, so the canopy doesn't clip itself);
     - roadside buildings, 3 kinds:
       - A, a diner/shop: plinth, body, yellow band and red parapet, a storefront window and door with frames and sills, a striped awning, a sign box, a rooftop AC unit and a downpipe;
       - B, a garage: ribbed roll-up doors, an office window, a roof sign board, a tyre stack and an oil drum;
       - C, a two-storey corner store: a storey band, upper windows, a cornice and a rooftop water tank on legs;
     - lamp post: a plinth base, a pole split by a collar (a notch, not an overlap), a candy-cane arc arm and a hanging lantern with a glow_lamp lens;
     - boundary hedge on a low brick wall with a cap stone, plus end pillars with caps and finials;
     - fuel canopy + pump: an island, columns with base and cap collars, a two-band fascia, lights underneath, and a pump with a cylinder top, screen, holster and arc hose, plus bollards;
     - billboard: legs, a board with a frame, a flat burger graphic, a catwalk with a rail and 3 lamp arms;
     - W-beam guard rail: a prof extruded along X, posts, spacer blocks and reflectors;
     - fuel sign tower: a pylon, a cabinet with trim bands, a droplet logo and a price panel with glowing digits;
     - bench + bin: prof cast side frames, seat and back slats (backs tilted 12.5°) and a bin with a lid.
   - **Interior (8):** table + stools, fridge, sink, wall shelf, potted plant, ceiling light panel, wall clock + poster frame, ceiling-hung station sign.
   - **Match buttons (3):** machine buy pad, wall restock button (a round dome), auto line start and end trays.
   - **Lobby (6):** shop front with awnings, fence segment, party pad, leaderboard menu board, statue plinth, spawn pad.
2. **Run the batches** in the background:
   ```powershell
   powershell -File W\models\run_batch.ps1 -Models tree,lamp,... -Out "C:\Users\PC\Documents\Roblox Dev Vault\06 Attachments\style-round" -Log <scratchpad>\r2.log
   ```
   Every model must print `ROUND_RESULT <key> PASS`. Fix any FAIL (overlaps, off-centre parts, cropping), check the QA views A/B/T by eye, then send the `<key>-all-styles.png` overviews to the owner.
3. **Ask the owner** for one style per model, with all models grouped into one round of questions. Record the picks under "Style choices" in the project note.
4. **Final build** (`final_build.py`), then export. Upload only with the owner's OK; the upload route is in the memory `roblox-mesh-upload-route`. Then replace the placeholders in BuildWorld, DressRestaurant and the lobby. Add a detail pass outside.
5. **Lobby rebuild** to layout A (Shop front):
   - compact, no extra grass;
   - menu-board leaderboards with live weekly Wins, Fastest and Burgers;
   - real arrows to the pads; bright-day lighting;
   - install Leaderstats and DevPanel in the lobby; delete `workspace.ReviewLobby`.
6. **Cleanup:** delete `workspace.ReviewModels` in the match place.
7. **Add a mobile drop button** (touch).
8. **Update DESIGN.md and the vault notes** for the rework.
9. **Owner-side items** to remind them of:
   - save and publish both places;
   - set Lighting.Technology = ShadowMap;
   - set the pass and gift product ids and Config.GroupId;
   - audition the sounds.
