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
