--!strict
-- SoundController (CLIENT): every sound and the music. The list of sounds is Shared/Sounds.
--   World sounds play where they happen (fade with distance): swings, hits, blocks, shots, crates, pick-ups, heals.
--   Screen sounds play flat: countdown ticks, GO, zone bells, supply drop, victory, button clicks.
--   Music: the lobby tunes in the lobby (random rotation), the battle tune in a match, cross-faded.
-- It only listens (Fx, Notify, the Match attributes); other controllers may call Play / PlayAt for their own moments.
-- Follows the vault's Audio rules: SFX / UI / Music sound groups, a minimum gap per sound (no spam with 24 fighters),
-- at most MAX_WORLD world sounds at once, every sound preloaded.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sounds = require(Shared:WaitForChild("Sounds"))
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local SoundController = {}

local player = Players.LocalPlayer
local HEARING = 140 -- studs: world sounds fade out by this distance
local MIN_GAP = 0.05 -- seconds between two plays of the same sound
local MAX_WORLD = 12 -- world sounds playing at once

local groups: { [string]: SoundGroup } = {}
local music: { [string]: Sound } = {}
local currentMusic = ""
local lastPlayed: { [string]: number } = {}
local worldPlaying = 0

local function allowed(name: string): boolean
	local now = os.clock()
	if now - (lastPlayed[name] or 0) < MIN_GAP then return false end
	lastPlayed[name] = now
	return true
end

local function make(name: string): Sound?
	local info = Sounds[name]
	if not info then return nil end
	local s = Instance.new("Sound")
	s.SoundGroup = groups[info.group or "SFX"]
	s.Name = name
	s.SoundId = "rbxassetid://" .. info.id
	s.Volume = info.volume
	s.PlaybackSpeed = info.pitch or 1
	s.Looped = info.loop == true
	return s
end

-- Play a sound flat (same loudness everywhere). `pitch` scales the sound's own pitch.
function SoundController.Play(name: string, pitch: number?)
	if not allowed(name) then return end
	local s = make(name)
	if not s then return end
	s.PlaybackSpeed *= pitch or 1
	s.Parent = SoundService
	s.Ended:Once(function() s:Destroy() end)
	s:Play()
	task.delay(12, function() if s.Parent then s:Destroy() end end)
end

-- Play a sound at a place in the world (or on a part / model).
function SoundController.PlayAt(name: string, where: Vector3 | Instance | nil, pitch: number?)
	local position: Vector3? = nil
	if typeof(where) == "Vector3" then
		position = where
	elseif typeof(where) == "Instance" then
		if where:IsA("Model") then
			position = where:GetPivot().Position
		elseif where:IsA("BasePart") then
			position = where.Position
		end
	end
	if not position then
		SoundController.Play(name, pitch)
		return
	end
	if worldPlaying >= MAX_WORLD or not allowed(name) then return end
	local s = make(name)
	if not s then return end
	s.PlaybackSpeed *= (pitch or 1) * (0.95 + math.random() * 0.1) -- +/-5% so repeats do not drone
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 10
	s.RollOffMaxDistance = HEARING
	local holder = Instance.new("Attachment")
	holder.Name = "Sound_" .. name
	holder.WorldPosition = position
	holder.Parent = workspace.Terrain
	s.Parent = holder
	worldPlaying += 1
	local done = false
	local function finish()
		if done then return end
		done = true
		worldPlaying -= 1
		holder:Destroy()
	end
	s.Ended:Once(finish)
	s:Play()
	task.delay(12, finish)
end

local function setMusic(name: string)
	if name == currentMusic then return end
	local old = music[currentMusic]
	currentMusic = name
	if old then
		local fade = TweenService:Create(old, TweenInfo.new(1.5), { Volume = 0 }) -- 1.5 s cross-fade (vault Audio note)
		fade.Completed:Once(function() if music[currentMusic] ~= old then old:Stop() end end)
		fade:Play()
	end
	local new = music[name]
	if new then
		local info = Sounds[name]
		new.Volume = 0
		if not new.IsPlaying then new:Play() end
		TweenService:Create(new, TweenInfo.new(2), { Volume = info.volume }):Play()
	end
end

local LOBBY_TRACKS = { "MusicLobby", "MusicLobby2" } -- played in random order, one after the other
local lastLobby = ""

local function isLobbyTrack(name: string): boolean
	return table.find(LOBBY_TRACKS, name) ~= nil
end

-- a random lobby track, never the same one twice in a row
local function nextLobbyTrack(): string
	local choices = {}
	for _, name in LOBBY_TRACKS do
		if name ~= lastLobby and music[name] then table.insert(choices, name) end
	end
	if #choices == 0 then return LOBBY_TRACKS[1] end
	lastLobby = choices[math.random(#choices)]
	return lastLobby
end

-- (2026-11-20) every weapon has its own swing: light blades high and quick, big weapons deep
local SWINGS: { [string]: { string | number } } = {
	Dagger = { "Swing", 1.4 }, Rapier = { "Swing", 1.3 }, Katana = { "Swing", 1.2 }, Sword = { "Swing", 1.1 },
	Spear = { "Swing", 0.95 }, Pike = { "Swing", 0.85 }, Staff = { "Swing", 0.9 }, Shield = { "HeavySwing", 1.25 },
	Axe = { "HeavySwing", 1.1 }, Cleaver = { "HeavySwing", 1.0 }, Mace = { "HeavySwing", 0.95 }, Scythe = { "HeavySwing", 0.92 },
	Halberd = { "HeavySwing", 0.88 }, Greatsword = { "HeavySwing", 0.82 }, Hammer = { "HeavySwing", 0.72 },
}
-- and its own hit: blades ring, blunt weapons thud, big weapons clang (on top of the soft hit everyone hears)
local HITS: { [string]: string } = {
	Dagger = "HitBlade", Rapier = "HitBlade", Katana = "HitBlade", Sword = "HitBlade", Spear = "HitBlade", Pike = "HitBlade",
	Scythe = "HitBlade", Cleaver = "HitHeavy", Axe = "HitHeavy", Halberd = "HitHeavy", Greatsword = "HitHeavy",
	Mace = "HitBlunt", Hammer = "HitBlunt", Staff = "HitBlunt", Shield = "HitBlunt",
}

-- The swing sound for a weapon (name, pitch); heavy attacks are a little lower.
function SoundController.SwingFor(weaponType: string?, heavy: boolean?): (string, number)
	local s = if weaponType then SWINGS[weaponType] else nil
	local name = if s then s[1] :: string else (if heavy then "HeavySwing" else "Swing")
	local pitch = if s then s[2] :: number else 1
	if heavy then
		name = "HeavySwing"
		pitch *= 0.9
	end
	return name, pitch
end

local function isMine(model: any): boolean
	return typeof(model) == "Instance" and model == player.Character
end

local function onFx(kind: string, a: any, b: any, c: any, d: any, e: any)
	if kind == "Swing" then
		-- your own swing already played on your screen when you pressed
		if not isMine(a) then
			local weapon = if typeof(a) == "Instance" then a:GetAttribute("Weapon") else nil
			local name, pitch = SoundController.SwingFor(if type(weapon) == "string" then weapon else nil, b == true)
			SoundController.PlayAt(name, a, pitch)
		end
	elseif kind == "Hit" then
		-- (position, weapon, direction, heavy)
		SoundController.PlayAt("Hit", a, if d then 0.85 else 1)
		local layer = if type(b) == "string" then HITS[b] else nil
		if layer then SoundController.PlayAt(layer, a, if d then 0.9 else 1) end
	elseif kind == "Block" then
		SoundController.PlayAt("Block", a)
	elseif kind == "Death" then
		SoundController.PlayAt("Knockout", a)
	elseif kind == "Heal" then
		SoundController.PlayAt(if b == "Potion" then "Potion" else "Bandage", a)
		task.delay(0.5, SoundController.PlayAt, "Heal", a)
	elseif kind == "CrateOpen" then
		SoundController.PlayAt("CrateOpen", a)
	elseif kind == "Pickup" then
		SoundController.PlayAt("Pickup", a)
	elseif kind == "Shot" then
		-- (id, weapon, origin, velocity, gravity, owner)
		local weapon, origin = b, c
		local r = Config.Ranged[weapon]
		local style = if r then r.style else ""
		if style == "draw" then
			SoundController.PlayAt("BowShot", origin)
		elseif style == "bolt" then
			SoundController.PlayAt("CrossbowShot", origin)
			task.delay(0.45, SoundController.PlayAt, "CrossbowReload", origin)
		elseif style == "clip" then
			SoundController.PlayAt("CrossbowShot", origin) -- the reload sound only after the last bolt (too busy otherwise)
		else
			SoundController.PlayAt("Throw", origin)
		end
	elseif kind == "ShotHit" then
		-- (id, position, normal, weapon, hitFighter): a fighter hit already sounds through "React"/"Hit"
		if typeof(b) == "Vector3" then
			SoundController.PlayAt("ShotHit", b)
			-- a miss sticks into the ground or a wall: a solid thunk
			if e ~= true then SoundController.PlayAt("Thunk", b) end
		end
	end
end

local function onNotify(kind: string, _a: any, _b: any, _c: any, _d: any, e: any)
	if kind == "ZoneWarning" or kind == "ZoneClosed" or kind == "FinalZone" or kind == "SuddenDeath" then
		SoundController.Play("ZoneBell", if kind == "ZoneWarning" then 1.15 else 1)
	elseif kind == "SupplyIncoming" then
		SoundController.Play("SupplyIncoming")
	elseif kind == "SupplyLanded" then
		SoundController.Play("SupplyLanded")
	elseif kind == "Results" then
		if e == true then task.delay(1.4, SoundController.Play, "Victory") end
	elseif kind == "BagFull" then
		SoundController.Play("Click", 0.7)
	end
end

local function hookButton(button: Instance)
	if button:IsA("GuiButton") and not button:GetAttribute("ClickSound") then
		button:SetAttribute("ClickSound", true)
		button.Activated:Connect(function() SoundController.Play("Click") end)
	end
end

function SoundController.Init()
	for _, name in { "SFX", "UI", "Music" } do
		local g = Instance.new("SoundGroup")
		g.Name = name
		g.Volume = 1
		g.Parent = SoundService
		groups[name] = g
	end
	local names = table.clone(LOBBY_TRACKS)
	table.insert(names, "MusicMatch")
	for _, name in names do
		local s = make(name)
		if s then
			s.Parent = SoundService
			music[name] = s
			if isLobbyTrack(name) then
				-- when a lobby track finishes, move on to another one
				s.Ended:Connect(function()
					if currentMusic == name then setMusic(nextLobbyTrack()) end
				end)
			end
		end
	end
end

-- Settings can turn a group down: "SFX" | "UI" | "Music", 0..1.
function SoundController.SetGroupVolume(name: string, volume: number)
	local g = groups[name]
	if g then g.Volume = math.clamp(volume, 0, 1) end
end

function SoundController.Start()
	-- preload every sound (Sound objects, not id strings) so the first hit is not late
	task.spawn(function()
		local list: { Instance } = {}
		for name in Sounds do
			local s = make(name)
			if s then table.insert(list, s) end
		end
		pcall(function() ContentProvider:PreloadAsync(list) end)
		for _, s in list do s:Destroy() end
	end)
	Remotes.Get("Fx").OnClientEvent:Connect(onFx)
	Remotes.Get("Notify").OnClientEvent:Connect(onNotify)

	local match = ReplicatedStorage:WaitForChild("Match")
	local function onState()
		local state = match:GetAttribute("State")
		if state == "Countdown" or state == "Playing" then
			setMusic("MusicMatch")
		elseif not isLobbyTrack(currentMusic) then
			setMusic(nextLobbyTrack())
		end
		if state == "Playing" and player:GetAttribute("InMatch") == true then SoundController.Play("Go") end
	end
	match:GetAttributeChangedSignal("State"):Connect(onState)
	onState()
	match:GetAttributeChangedSignal("Countdown"):Connect(function()
		local n = (match:GetAttribute("Countdown") :: number?) or 0
		if match:GetAttribute("State") == "Countdown" and n > 0 and player:GetAttribute("InMatch") == true then
			SoundController.Play("Tick", 1 + (5 - math.min(n, 5)) * 0.06)
		end
	end)

	-- every button in the UI clicks
	local gui = player:WaitForChild("PlayerGui")
	for _, d in gui:GetDescendants() do hookButton(d) end
	gui.DescendantAdded:Connect(hookButton)
end

return SoundController
