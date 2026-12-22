--!strict
-- AmbientController (client, driving modes): the sound of the place. Three looping beds (sea waves, city hum, park
-- birds) whose volume follows where the player is (checked 4 times a second, eased over 1 s so there are no pops), plus
-- random one-shots: gulls near the sea, a tram bell near the tram stops. All play in the Ambient SoundGroup, so the
-- SOUND slider in Settings controls them. Beds are plain 2D loops (cheap on phones); a bed at zero volume is paused.
-- Zones are read from the map: the sea is north (z below about -1750, shore road near z = -2050), the Memorial
-- Park sits at (-1028, -2049), the tram stops at Raml Station and the railway square.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local UIKit = require(Shared:WaitForChild("UIKit"))
local SoundIds = require(Shared:WaitForChild("SoundIds"))

local AmbientController = {}
local player = Players.LocalPlayer

local PARK = Vector3.new(-1028, 0, -2049)
local TRAM_STOPS = { Vector3.new(-202, 0, -1719), Vector3.new(-59, 0, -1322) }
local SEA_FAR, SEA_NEAR = -1750, -2050 -- z where the waves start and where they are full
local PARK_RADIUS, TRAM_RADIUS = 350, 300
local POLL = 0.25

local function flat(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

function AmbientController.Start()
	local group = (UIKit.sounds :: any)._groups.Ambient :: SoundGroup
	local beds: { [string]: Sound } = {}
	for _, name in { "AmbSea", "AmbCity", "AmbPark" } do
		local s = Instance.new("Sound")
		s.Name = name
		s.SoundId = SoundIds[name].id
		s.Looped = true
		s.Volume = 0
		s.SoundGroup = group
		s.Parent = SoundService
		beds[name] = s
	end
	local function fade(name: string, weight: number)
		local s = beds[name]
		local target = SoundIds[name].volume * weight
		if target > 0.005 then
			if not s.IsPlaying then s:Play() end
		elseif s.Volume < 0.005 and s.IsPlaying then
			s:Pause()
		end
		TweenService:Create(s, TweenInfo.new(1, Enum.EasingStyle.Linear), { Volume = target }):Play()
	end
	local nextGull, nextBell = os.clock() + 6, os.clock() + 15
	local gullTurn = false
	task.spawn(function()
		while true do
			task.wait(POLL)
			local char = player.Character
			local root = if char then char:FindFirstChild("HumanoidRootPart") else nil
			if not root or not root:IsA("BasePart") then continue end
			local pos = root.Position
			local sea = math.clamp((SEA_FAR - pos.Z) / (SEA_FAR - SEA_NEAR), 0, 1)
			local park = math.clamp(1 - flat(pos, PARK) / PARK_RADIUS, 0, 1)
			local tram = 0
			for _, stop in TRAM_STOPS do tram = math.max(tram, 1 - flat(pos, stop) / TRAM_RADIUS) end
			tram = math.clamp(tram, 0, 1)
			fade("AmbSea", sea)
			fade("AmbPark", park)
			fade("AmbCity", (1 - 0.6 * sea) * (1 - 0.5 * park))
			local now = os.clock()
			if sea > 0.4 and now > nextGull then
				nextGull = now + 8 + math.random() * 17
				gullTurn = not gullTurn
				UIKit.sounds:Play(if gullTurn then "GullA" else "GullB", { volume = SoundIds.GullA.volume * sea })
			end
			if tram > 0.2 and now > nextBell then
				nextBell = now + 20 + math.random() * 20
				UIKit.sounds:Play("TramBell", { volume = SoundIds.TramBell.volume * tram })
			end
		end
	end)
end

return AmbientController
