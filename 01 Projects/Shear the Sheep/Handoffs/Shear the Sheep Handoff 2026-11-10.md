---
type: note
tags: [shear-the-sheep, handoff]
---

# Shear the Sheep: handoff prompt (2026-11-10)

Paste everything below the line into the next session.

---

You are continuing work on the owner's Roblox kids' game **Shear the Sheep**, inside the Obsidian vault `C:\Users\PC\Documents\Roblox Dev Vault` (read `CLAUDE.md` and `00 Home.md` first). Related notes: [[Shear the Sheep]] (project log, newest entries at the bottom), [[Shear the Sheep Lobby Redesign]], [[Shear the Sheep Products and Passes]]. Nothing in this handoff has been published.

## Owner's standing rules (follow exactly)
- Be concise, give direct answers. Optimized, readable, strict-typed Luau, plain ModuleScripts, no frameworks. Don't over-engineer, don't rewrite whole scripts when a small fix does, don't change systems unasked, never invent Roblox APIs, secure every RemoteEvent (RemoteGuard), think about server/client performance.
- Ask questions before starting a job if important info is missing; otherwise work through without stopping.
- **Never say something is done, tested or working unless you actually did it.** Say plainly what is untested (phones, 2+ players, real Robux, real saves).
- **Do not publish** unless the owner says so. Only touch the Studio places "Sheer the Sheep"/"Shear the Sheep" (lobby, placeId 102439050357515) and "In Game" (placeId 109840122322442). Never touch BackupFireGame or "Loot The Luggage".
- Keep `HttpEnabled` off, leave "Studio access to API Services" off, change no security settings, don't get around the Studio assistant's localhost HTTP block. No passwords, no purchases.
- Send the owner every new UI and map change for review (phone: SendUserFile proactive, small JPEGs, short numbered questions). Figma: draft mode, never ask which route.
- Clear any test workspace attributes after tests (`DevSkipIntro`). Restore `StarterGui.ShowDevelopmentGui = true` after Edit-mode screenshots.

## How the code is kept
- Source of truth on disk: `06 Attachments/shear-the-sheep/game/` (`shared/`, `server/Services`, `server/Lib`, `client/Controllers`). Studio paths: `ReplicatedStorage.Shared.*`, `ServerScriptService.Services.*`, `ServerScriptService.Lib.*`, `StarterPlayer.StarterPlayerScripts.Sts.Controllers.*`. Both places get every shared module; each place has only the services it needs (lobby: LobbyServer, CosmeticShopServer...; run: RunManager, FlockServer, MegaServer, KnockoutServer...). Every service is auto-loaded by `server/Main.server.luau`; every controller by `client/Main.client.luau`.
- Workflow: edit the file on disk, then patch Studio (Edit mode only, stop Play first): `multi_edit` with exact old/new strings for small edits, or a zstd+base64 payload for whole files (scratchpad packer `pack_src.py`; Studio side: `EncodingService:DecompressBuffer(EncodingService:Base64Decode(buffer.fromstring(s)), Enum.CompressionAlgorithm.Zstd)`). Then compare hashes: `(h*31+byte) % 2147483647` over the source with `\r\n` turned into `\n`; disk side `python -I hashes.py <gameDir> <files...>` using Blender's Python (`C:\Program Files\Blender Foundation\Blender 5.1\5.1\python\bin\python.exe`). Scratchpad scripts may be gone in a new session: rewrite them (a few lines each).
- Studio ids change: run `list_roblox_studios` first. Test-script `execute_luau` runs in a separate copy of the modules, so drive the real game through remotes or the Studio-only hook `ServerStorage.Dev` (DevServer: `Dev:Invoke("gate", p)`, `"clear", field, keep`, `"coins", n`, `"state"`, `"data"`, `"mega", n`, `"tp", pos`). Admin remote: `Remotes.AdminAsk:FireServer("setField", userId, n)`. The tutorial switches off other prompts on the client, so test gates with `Dev:Invoke("gate", p)`. Losing a run in Studio teleports the play session to the lobby place. `screen_capture` lags about 4 s in Play.

## Done and tested (2026-11-09 / 11-10), all synced to Studio, hashes matched
1. **Gameplay fixes** (details in the project note log, 2026-11-09 entry): gates need every sheep sheared + coins (short of coins pays what you have), no regrow, 55/60/55/55/55/50/50 sheep, field 8 = Mega Ram only on the summit hill (middle barn moved to `ServerStorage.MapBackup_2026-11-09`), 2-3 h balance (`tools/economy_sim.py` ≈ 2.0 h + boss), tutorial field has no sheep hidden behind buildings, idle sheep glow through walls after 20 s, repeatable moods, knockout system (3 ram hits in 2 min → R$9 Revive or lose the run), hit screen effects, smaller notifications, sound rework (measured play windows per sound), new farmer-dialogue opening cutscene.
2. **Store pictures**: 14 icons (8 passes, 6 products) in the +1 Pickaxe painted style, made with Figma AI sheets in the draft "Shear the Sheep UI" (`gv9e0KHugWXTaS2SeyuMeI`, nodes 2:2/2:3), cut and composed by `06 Attachments/shear-the-sheep/ui/store-icons/` (`split.ps1`, `node build.js cut|compose`). Upload copies: `store-icons/upload/` and `Shear the Sheep store pictures.zip` (sent to the owner).
3. **Ids in Config** (both places): passes TwoXCoins 2074462823, SuperReach 2074276782, BigBasketForever 2076166782, ElectricForever 2074702836, CloudBlimp (Cloud Tractor) 2075056749, VIP 2075680763, TwoXLuck 2075512697, ExtraSlot 2075044782; products CoinBoost 3730059816, ShearBoost 3730059857, LuckySpin1 3730059901, LuckySpin5 3730059993 (R$149), LuckySpin10 3730060125 (R$329), Revive 3730060156. ClassesUI now shows Lucky Spin prices from Config.
4. **Owner notes 2026-11-10**: one ram sheep at a time per player (MoodServer `rammer`); Mega Ram knockout 7 s, solid "Belly" block (no walking under it), riders thrown off when it wakes (BossClient "wake", LinearVelocity push). All tested in Play.
5. **Party pads (lobby)**: players in a party walk freely inside the 16x16 square but cannot leave (4 `PadWall` parts per pad, solid only on members' own screens via LobbyUI; server puts escapees back); only EXIT or the window's X leaves; anyone who can't join a pad is pushed out of its square. Tested: walking inside, blocked at the edge, EXIT. **Not tested: the push-out with a second player.**

## In progress when stopped: analytics funnels (owner: "figure out everything about the player: when he leaves, where, why, how long he stays")
Built and synced to both places (hashes matched): new `server/Services/AnalyticsServer.luau` (Roblox AnalyticsService), new `client/Controllers/TrackClient.luau` (reports which screen opened/closed via new remote `Track`), `RemoteGuard.Last` (last action per player), profile field `onboard`, hooks in ProgressionServer, MonetizationServer, LobbyServer, CosmeticShopServer, RunManager, ShearServer, EconomyServer, KnockoutServer, MegaServer.
- Funnels: Onboarding (16 steps, once per player: Joined the lobby → ... → Mega Ram sheared), Party, Run (per run, session id runId_userId), Store, Barn, Classes, Cosmetics, Knockout.
- Progression "Fields" (start/complete/fail per field) + custom event "Field Time".
- Economy: Coins (Sell, Gate, each Barn purchase) and Gems (Daily, Group, Badge, Gate, Vault, Index, Tutorial, Mutation in; Spin, Perk, Cosmetic out).
- Custom events: Session End (value = seconds; where, why/last action, idle bucket), Run End (Won / Lost: knocked out, with Gave up / Time ran out), Party Left, Daily Claimed, Group Reward Claimed, Tutorial End, Robux Purchase.
- Tested so far: lobby Play shows the calls firing ("AnalyticsService: ... event fired" in Output) with no warnings (onboarding, Store funnel incl. no double count on tab switch, Party funnel, Party Left, gems). Run place: arrival, story, Barn open, field start fired; the profile's `onboard` reached 12 after `Dev:Invoke("clear", 1, 50)`, so First wool / First sale... steps ran.

## What is left (in order)
1. Finish testing the analytics in the run place: gate opened (Field complete/start, Run funnel field steps), a Barn purchase (coins out + Barn funnel), knockout → revive / lose (Knockout funnel, Run End), Mega knocked out / sheared, and check Session End fires on leave (Output shows "LogCustomEvent event fired" at Stop/BindToClose). Watch Output for any "[Analytics]" warnings.
2. Write a short vault note for the owner: where to look in Creator Hub > Analytics (Funnels, Progression, Economy, Custom events), what each funnel/event means, and that Studio tests are not counted; data appears after publishing.
3. Log the analytics + pad-box work in `01 Projects/Shear the Sheep/Shear the Sheep.md` and update memory `sts-project-state.md`.
4. Report to the owner: what is tracked, what was tested, what is untested (2-player pad push-out, real Robux revive/purchases, phones, real saves).
5. Still waiting on the owner: uploading the 14 store pictures in Creator Hub (the Claude in Chrome extension was not connected and the app's browser was not signed in to Roblox; the owner downloaded the zip instead); answers to earlier questions (do stomp-wave hits count toward the knockout; in a party, a knocked-out player loses the run alone; publish when?).
