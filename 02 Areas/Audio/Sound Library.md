---
type: note
tags: [audio, code, library]
status: active
---

# Sound Library

Two modules: `SoundIds` (the default sound table) and `SoundKit` (plays them). Put both in ReplicatedStorage/Shared. Sources: `06 Attachments/scripts/scripting/SoundIds.luau` and `SoundKit.luau`. Rules: [[Audio]].

## Usage
```lua
local SoundKit = require(Shared.SoundKit)
local kit = SoundKit.new(require(Shared.SoundIds))   -- creates SFX/UI/Music groups in SoundService
kit:Play("UIClick")                      -- UI tap
kit:Combo("Coin", comboCount)            -- rising pitch chain
kit:Play("Bonk", { at = enemyRootPart }) -- 3D at a part
kit:PlayMusic("MainTheme", 1.5)          -- looping crossfade (add the entry to the table first)
kit:SetGroupVolume("Music", 0.5)         -- settings slider (squared curve: 0.5 = a quarter of the power)
kit:Duck(0.5, 1.2)                       -- dip the music under a reward, back to full in 1.2 s (slider untouched)
```

## What was verified
- **SoundKit:** tested in Studio: sound created with the right id and group, pitch inside +/-5%, repeat inside minGap blocked, unknown name returns nil, Combo(5) raises pitch about 30%, group volume set, looping music created, music fade-out clears it.
- **Sound IDs:** found with the public Creator Store audio search, then checked with `MarketplaceService:GetProductInfo`: each is asset type Audio and its name matches its category. This is the only check possible.
- **NOT verified:** what the sounds sound like (the AI cannot listen), their volume/quality, and whether they load in a live game. Loading could not be tested in Edit mode at all (even a Roblox library sound did not load there), so run the SoundCheck below in a Play test. Do not call the library final until the owner has auditioned it.

## SoundCheck (run once in a Play test; pattern, not yet run)
```lua
local SoundService = game:GetService("SoundService")
local ids = require(game.ReplicatedStorage.Shared.SoundIds)
for name, def in ids do
	local s = Instance.new("Sound")
	s.SoundId = def.id
	s.Parent = SoundService
	local t = 0
	while not s.IsLoaded and t < 6 do task.wait(0.25) t += 0.25 end
	print(name, s.IsLoaded and string.format("OK %.2fs", s.TimeLength) or "FAILED TO LOAD")
	s:Destroy()
end
```
Replace any entry that fails or sounds wrong. Keep the replacement in `SoundIds` so every system uses it.

## Load check run (Make a Burger, 2026-10-25)
The SoundCheck ran in a Play test: every default entry tried loaded. **"Fanfare" (110616737058623) is a 170-second track, not a jingle**, so use a short sting for wins instead (Make a Burger uses "Everything Works Out - Tag2", APMOfficial 1848281810, 3.7 s). Picks added there, all loading, still to be auditioned by the owner: lobby music "Playtime" (APMOfficial 1839857481, 105 s), match music "Funny And Cute Cooking Show" (DistrokidOfficial 128833114553990, 145 s), "Countdown beep" (117751546358455, 1 s), "Success Ding" (18448089848, 1.6 s). The Creator Store search tool's `verifiedCreatorsOnly` + `audioMinDuration`/`audioMaxDuration` filters were the quickest way to find music and stings.

## Candidate music (unvetted, audition before use)
Found by search, names only: "Pocket Band" (126187826682373), "Jungle Junction Act 1" (91894567046084), "Feel That Move" by APMOfficial (9044946334). Keyword search mixed in unsuitable tracks, so pick music by ear in the Creator Store audio browser.

## SoundIds (default table)
```lua
--!strict
-- SoundIds: default sound library for SoundKit. IDs came from the Creator Store audio search (names matched to the
-- category via MarketplaceService:GetProductInfo, asset type Audio). The AI cannot listen: audition them in a Play test.
-- Override or replace any entry per game. Run the SoundCheck snippet (Audio note) to find IDs that fail to load.
local SoundIds = {
	UIClick   = { id = "rbxassetid://88442833509532", volume = 0.5, group = "UI", minGap = 0.06 },   -- ui-simple-button-click
	UIHover   = { id = "rbxassetid://139719503904449", volume = 0.25, group = "UI", minGap = 0.08 },  -- UI_3_Clicks_02_Hover
	UIOpen    = { id = "rbxassetid://133820081532712", volume = 0.45, group = "UI" },                -- swoosh-sound for UI
	UIClose   = { id = "rbxassetid://107710687218353", volume = 0.4, group = "UI" },                 -- swoosh UI sound
	Coin      = { id = "rbxassetid://1169806635", volume = 0.5, group = "SFX", pitchVar = 0.03 },   -- Coin Collect 2 - SFX
	Pop       = { id = "rbxassetid://109359226723492", volume = 0.5, group = "SFX" },               -- cartoon bubble pop
	LevelUp   = { id = "rbxassetid://112485797063762", volume = 0.7, group = "UI", pitchVar = 0 },  -- UI - Level Up
	Upgrade   = { id = "rbxassetid://134821092416328", volume = 0.7, group = "UI", pitchVar = 0 },  -- Rewards Level Up - Next Tier
	Purchase  = { id = "rbxassetid://134810204798705", volume = 0.6, group = "UI", pitchVar = 0 },  -- Cash Register
	Error     = { id = "rbxassetid://91501650514390", volume = 0.4, group = "UI", pitchVar = 0 },   -- Error Buzz - Daily Sounds
	ChestOpen = { id = "rbxassetid://116841971399984", volume = 0.7, group = "SFX" },               -- Chest opening
	Fanfare   = { id = "rbxassetid://110616737058623", volume = 0.7, group = "UI", pitchVar = 0 },  -- Victory Fanfare (Reward/UI State)
	Milestone = { id = "rbxassetid://3454671965", volume = 0.7, group = "UI", pitchVar = 0 },       -- Badge Fanfare (Roblox)
	Notify    = { id = "rbxassetid://104000340117740", volume = 0.5, group = "UI" },                -- Notification Chime
	Bonk      = { id = "rbxassetid://3765689841", volume = 0.6, group = "SFX" },                    -- Cartoon Bonk (soft, kid-friendly hit)
	Jump      = { id = "rbxassetid://2772396665", volume = 0.4, group = "SFX" },                    -- Cartoon Jump Sound - BOING
}
return SoundIds
```

## Shared groups and ducking (Alexandria, 2026-11-20)
- Groups `SFX`, `UI`, `Music`, `Ambient` live under SoundService and are **shared by every kit** (a second `SoundKit.new` reuses them), so one slider reaches every sound, including a kit made in another controller.
- Music plays through `Music > Duck`: sliders set `Music`, `kit:Duck(level, back)` sets `Duck`. Never tween the `Music` group for ducking, it fights the slider.
- `SetGroupVolume` squares the value (a slider at 50% is half the loudness).
- SFX cap: at most 8 world sounds playing per kit; UI, reward, ambient and music sounds are never dropped.
- Search: the Studio `search_asset` tool (assetType Audio, `audioMinDuration` / `audioMaxDuration`) works but times out often, just retry. Roblox-licensed libraries (APMOfficial music, ProSoundEffects sfx and ambience) loaded every time; random user uploads (for example "Tram bell 2") may be removed, so keep the game quiet, not broken, when one fails.

## Alexandria picks (2026-11-20, all unheard until the owner auditions)
See [[Alexandria Audio Audition Sheet]]. Ambience beds: "Soothing ocean waves" 78025480791776, "Traffic Ca 3 (SFX)" 9112888010, "Morning Birds 1 (SFX)" 9112831284. Gulls 9118858279 and 9118858259, tram bell 121689839470141. Radio: "Arabian Souk (C)" 1840794098 (Baladi). Music: "Playtime" 1839857481, "Playing it Straight (c)" 9039543444, "Best Of Friends" 9044427629. Door "Audi Car Door ... 5" 9113205539. Short win sting "Everything Works Out - Tag2" 1848281810.

## SoundKit
```lua
--!strict
-- SoundKit (CLIENT, or SERVER for world sounds): play sounds by name with pitch variety, spam guard, volume groups, music crossfade.
-- Sound IDs live in one table (see the Audio note). Every game fills/overrides it.
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local MAX_SFX = 8 -- world sounds playing at once per kit (phone voice cap); UI, reward and music sounds are never dropped

export type SoundDef = {
	id: string,            -- "rbxassetid://123"
	volume: number?,       -- default 0.6
	group: string?,        -- "SFX" (default) | "UI" | "Music" | "Ambient"
	pitchVar: number?,     -- random pitch +/- (default 0.05)
	minGap: number?,       -- min seconds between plays of this sound (default 0.04)
}
export type PlayOptions = { pitch: number?, volume: number?, at: Instance? } -- at = Part/Attachment for 3D sound

local SoundKit = {}
SoundKit.__index = SoundKit

function SoundKit.new(defs: { [string]: SoundDef }, host: Instance?)
	local root = host or game:GetService("SoundService")
	-- groups are shared by every kit on the same host, so one slider reaches every sound
	local function group(name: string, parent: Instance): SoundGroup
		local found = parent:FindFirstChild(name)
		if found and found:IsA("SoundGroup") then return found end
		local g = Instance.new("SoundGroup")
		g.Name = name
		g.Parent = parent
		return g
	end
	local groups: { [string]: SoundGroup } = {}
	for _, name in { "SFX", "UI", "Music", "Ambient" } do groups[name] = group(name, root) end
	groups.MusicDuck = group("Duck", groups.Music) -- music plays through Music > Duck: sliders set Music, ducking sets Duck
	return setmetatable({ _defs = defs, _host = root, _groups = groups, _last = {} :: { [string]: number }, _music = nil :: Sound?, _live = 0 }, SoundKit)
end

function SoundKit.Play(self: any, name: string, opts: PlayOptions?): Sound?
	local def: SoundDef? = self._defs[name]
	if not def then warn("[SoundKit] unknown sound: " .. name) return nil end
	local o = opts or {}
	local now = os.clock()
	if self._last[name] and now - self._last[name] < (def.minGap or 0.04) then return nil end
	if (def.group or "SFX") == "SFX" and self._live >= MAX_SFX then return nil end
	self._last[name] = now
	self._live += 1
	local s = Instance.new("Sound")
	s.Destroying:Once(function() self._live -= 1 end)
	s.SoundId = def.id
	s.Volume = o.volume or def.volume or 0.6
	local var = def.pitchVar or 0.05
	s.PlaybackSpeed = (o.pitch or 1) * (1 + (math.random() * 2 - 1) * var)
	s.SoundGroup = self._groups[def.group or "SFX"]
	s.Parent = o.at or self._host
	s:Play()
	s.Ended:Once(function() s:Destroy() end)
	Debris:AddItem(s, 15) -- safety net if Ended never fires
	return s
end

-- Rising pitch for chains (coins, combos, streaks). step 0 = normal pitch, capped at 12 steps.
function SoundKit.Combo(self: any, name: string, step: number): Sound?
	return self:Play(name, { pitch = 1 + 0.06 * math.min(step, 12) })
end

function SoundKit.SetGroupVolume(self: any, group: string, volume: number)
	local g = self._groups[group]
	if g then g.Volume = math.clamp(volume, 0, 1) ^ 2 end -- squared: a slider at 50% is half as loud, not nearly full
end

-- Dip the music under a reward sound, then ease back to full. Sets Duck, so the Music slider is untouched.
function SoundKit.Duck(self: any, level: number, back: number)
	local g: SoundGroup = self._groups.MusicDuck
	g.Volume = level
	TweenService:Create(g, TweenInfo.new(back, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Volume = 1 }):Play()
end

-- Crossfade to a looping track. Pass nil name to fade music out.
function SoundKit.PlayMusic(self: any, name: string?, fade: number?)
	local t = fade or 1.5
	local old: Sound? = self._music
	if old then
		local o = old
		TweenService:Create(o, TweenInfo.new(t), { Volume = 0 }):Play()
		Debris:AddItem(o, t + 0.1)
		self._music = nil
	end
	if not name then return end
	local def: SoundDef? = self._defs[name]
	if not def then warn("[SoundKit] unknown music: " .. name) return end
	local s = Instance.new("Sound")
	s.SoundId = def.id
	s.Looped = true
	s.Volume = 0
	s.SoundGroup = self._groups.MusicDuck
	s.Parent = self._host
	s:Play()
	TweenService:Create(s, TweenInfo.new(t), { Volume = def.volume or 0.35 }):Play()
	self._music = s
end

return SoundKit
```
