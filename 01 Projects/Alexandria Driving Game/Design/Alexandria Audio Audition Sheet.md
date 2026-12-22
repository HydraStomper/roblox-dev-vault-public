---
type: project
tags: [project, alexandria, audio, audition]
status: waiting-for-owner
---

# Alexandria Audio Audition Sheet

Part of [[Alexandria Audio Plan]]. Nobody (and not the AI) has heard these sounds yet. Listen once and answer with a list like **"keep 1-20, swap 5, 12, 27 (too loud / wrong feel)"**. Swaps are made in `SoundIds` (one table) so nothing else changes. Results go in [[Taste Log]].

## How to listen
1. Open the Alexandria place in Studio, press Play, then in the **Command Bar (View > Command Bar)** with the *Client* view active, paste the script at the bottom.
2. It plays all sounds in this order with a printed label (`N name`), music and ambience for 8 s each, others 3 s. Use `A(5)` to replay one, `ALL()` to run all, `STOP()` to cut the sound.
3. Listen on a phone-speaker-like setup too if you can (laptop speaker is close). Level questions: is it clearly heard, too loud, or buried?

## Sheet

| # | Name | Where you hear it | Group | Level | Source note | Verdict |
|---|---|---|---|---|---|---|
| 1 | Engine (`116815666457202`) | car and bike engine loop (pitch follows speed) | SFX | 0.25-0.45 |  | |
| 2 | Skid (`112851268328371`) | tyre skid while drifting | SFX | 0-0.45 |  | |
| 3 | Horn (`9114402335`) | horn key, server | SFX | 0.7 |  | |
| 4 | Door (`9113205539`) | taxi door, server | SFX | 0.8 |  | |
| 5 | Coin (`1169806635`) | every coin, rising pitch in chains | SFX | 0.5 | Coin Collect 2 - SFX | |
| 6 | Purchase (`134810204798705`) | fare payout, buying | UI | 0.6 | Cash Register | |
| 7 | UIClick (`88442833509532`) | every button tap | UI | 0.5 | ui-simple-button-click | |
| 8 | UIOpen (`133820081532712`) | menu opens, also the turbo whoosh | UI | 0.45 | swoosh-sound for UI | |
| 9 | Pop (`109359226723492`) | passenger pickup, stickers | SFX | 0.5 | cartoon bubble pop | |
| 10 | Fanfare (`1848281810`) | rare passenger, final lap, shift end, tutorial end | UI | 0.6 | "Everything Works Out - Tag2" (APMOfficial), 3.7 s sting; the old pick was a 170 s track.  | |
| 11 | LevelUp (`112485797063762`) | GO of a race, unlocks | UI | 0.7 | UI - Level Up | |
| 12 | Milestone (`3454671965`) | sticker page, tutorial step | UI | 0.7 | Badge Fanfare (Roblox) | |
| 13 | Notify (`104000340117740`) | gift ready, countdown tick | UI | 0.5 | Notification Chime | |
| 14 | Error (`91501650514390`) | wrong verdict, can't do that | UI | 0.4 | Error Buzz - Daily Sounds | |
| 15 | ChestOpen (`116841971399984`) | daily/playtime gift | SFX | 0.7 | Chest opening | |
| 16 | Bonk (`3765689841`) | lamp post / bench hit, car hits | SFX | 0.6 | Cartoon Bonk (soft, kid-friendly hit) | |
| 17 | Landing thud (Bonk) (`3765689841`) | landing after a jump | SFX | 0.25-0.6 |  | |
| 18 | LowFuel (`109359226723492`) | low fuel, every 6 s (played lower) | UI | 0.4 | the short bubble pop, played lower, TaxiController every 6 s while the tank is low (the 2  | |
| 19 | AmbSea (`78025480791776`) | waves on the shore road | Ambient | 0.14 | "Soothing ocean waves" (DistrokidOfficial) | |
| 20 | AmbCity (`9112888010`) | city hum everywhere | Ambient | 0.08 | "Traffic Ca 3 (SFX)" (Pro Sound Effects), parkside traffic, honks, birds, 56 s loop | |
| 21 | AmbPark (`9112831284`) | birds near the Memorial Park | Ambient | 0.12 | "Morning Birds 1 (SFX)" (Pro Sound Effects), 36 s loop | |
| 22 | GullA (`9118858279`) | gulls near the sea | Ambient | 0.25 | "Seagull Squawks 1 (SFX)", 6 s | |
| 23 | GullB (`9118858259`) | gulls near the sea | Ambient | 0.25 | "Seagull Squawks 3 (SFX)", 3.5 s | |
| 24 | TramBell (`121689839470141`) | near the tram stops | Ambient | 0.25 | "Tram bell 2" (felixg19), vintage tram bell; user upload, length not checked | |
| 25 | RadioChill (`9046862941`) | car radio station 1 | Music | 0.25 | Sunset Chill (Bed Version) | |
| 26 | RadioUpbeat (`9044717069`) | car radio station 2 | Music | 0.25 | Higher Ground (b), sunny dance pop | |
| 27 | RadioBaladi (`1840794098`) | car radio station 3 | Music | 0.25 | "Arabian Souk (C)" (APMOfficial): chosen by title for the Egyptian vibe, content not heard | |
| 28 | MusicLobby (`1839857481`) | Lobby mode loop | Music | 0.3 | "Playtime", 105 s, bouncy | |
| 29 | MusicCheckpoint (`9039543444`) | Checkpoint shift loop | Music | 0.28 | "Playing it Straight (c)", 143 s, quirky pizzicato "light comedy tension" | |
| 30 | MusicRace (`9044427629`) | race loop from GO | Music | 0.3 | "Best Of Friends", 60 s, bright electro indie that builds | |
| 31 | Upgrade (`134821092416328`) | upgrades | UI | 0.7 | Rewards Level Up - Next Tier | |
| 32 | UIClose (`107710687218353`) | menu closes | UI | 0.4 | swoosh UI sound | |
| 33 | Friend horn (`9119663310`) | ahooga horn after 3 friend invites | SFX | 0.7 |  | |

## Things to listen for
- 1 Engine: does it feel like a car, not a buzz? Does a bike sound lighter? (same loop, higher pitch)
- 27 Baladi: does it sound Egyptian or just generic? This pick was by title only.
- 28 to 30 music: playful, not scary or sad (Checkpoint was described as 'light comedy tension').
- 19 to 24 ambience: waves and city hum should sit behind the engine, never cover it.
- 10 Fanfare: is a 3.7 s sting too long for a shift end?

## Audition script (paste in the Client command bar during Play)
```lua
local SS = game:GetService("SoundService")
local LIST = {
	{ "Engine", "rbxassetid://116815666457202", 3 },
	{ "Skid", "rbxassetid://112851268328371", 3 },
	{ "Horn", "rbxassetid://9114402335", 3 },
	{ "Door", "rbxassetid://9113205539", 3 },
	{ "Coin", "rbxassetid://1169806635", 3 },
	{ "Purchase", "rbxassetid://134810204798705", 3 },
	{ "UIClick", "rbxassetid://88442833509532", 3 },
	{ "UIOpen", "rbxassetid://133820081532712", 3 },
	{ "Pop", "rbxassetid://109359226723492", 3 },
	{ "Fanfare", "rbxassetid://1848281810", 3 },
	{ "LevelUp", "rbxassetid://112485797063762", 3 },
	{ "Milestone", "rbxassetid://3454671965", 3 },
	{ "Notify", "rbxassetid://104000340117740", 3 },
	{ "Error", "rbxassetid://91501650514390", 3 },
	{ "ChestOpen", "rbxassetid://116841971399984", 3 },
	{ "Bonk", "rbxassetid://3765689841", 3 },
	{ "Landing thud (Bonk)", "rbxassetid://3765689841", 3 },
	{ "LowFuel", "rbxassetid://109359226723492", 3 },
	{ "AmbSea", "rbxassetid://78025480791776", 8 },
	{ "AmbCity", "rbxassetid://9112888010", 8 },
	{ "AmbPark", "rbxassetid://9112831284", 8 },
	{ "GullA", "rbxassetid://9118858279", 3 },
	{ "GullB", "rbxassetid://9118858259", 3 },
	{ "TramBell", "rbxassetid://121689839470141", 3 },
	{ "RadioChill", "rbxassetid://9046862941", 8 },
	{ "RadioUpbeat", "rbxassetid://9044717069", 8 },
	{ "RadioBaladi", "rbxassetid://1840794098", 8 },
	{ "MusicLobby", "rbxassetid://1839857481", 8 },
	{ "MusicCheckpoint", "rbxassetid://9039543444", 8 },
	{ "MusicRace", "rbxassetid://9044427629", 8 },
	{ "Upgrade", "rbxassetid://134821092416328", 3 },
	{ "UIClose", "rbxassetid://107710687218353", 3 },
	{ "Friend horn", "rbxassetid://9119663310", 3 },
}
local cur: Sound?
function STOP() if cur then cur:Destroy() cur = nil end end
function A(n)
	STOP()
	local e = LIST[n] if not e then return end
	print(n, e[1])
	local s = Instance.new("Sound") s.SoundId = e[2] s.Volume = 0.5 s.Parent = SS s:Play() cur = s
	task.delay(e[3], function() if cur == s then STOP() end end)
end
function ALL() for i = 1, #LIST do A(i) task.wait(LIST[i][3] + 0.5) end end
print("ready: A(n) plays one, ALL() plays everything, STOP() cuts")
```

Level note: the script plays everything at 0.5, so it checks the sound itself. In the game each sound has its own level (the Level column) and the Settings sliders.
