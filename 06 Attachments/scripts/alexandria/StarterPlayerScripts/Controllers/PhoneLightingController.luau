--!strict
-- PhoneLightingController (client, every mode): on phones/tablets (touch and no keyboard) or when the graphics quality
-- level is low, turn off DepthOfField and SunRays and lower Bloom a little. On desktop at normal quality it puts them back.
-- The player's CAMERA EFFECTS setting (attribute CamFX) off also keeps them off. Event driven: no per-frame work.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local LOW_LEVEL = 5 -- quality level 1..5 counts as low (0 = automatic: decided by touch only)
local BLOOM_FACTOR = 0.6

local PhoneLightingController = {}
local player = Players.LocalPlayer
local original: { [Instance]: { [string]: any } } = {} -- as built in Studio, so desktop can get it back

local function remember(inst: Instance, prop: string)
	original[inst] = original[inst] or {}
	if original[inst][prop] == nil then original[inst][prop] = (inst :: any)[prop] end
end

local function isPhone(): boolean
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

local function isLow(): boolean
	local ok, level = pcall(function() return (settings() :: any).Rendering.QualityLevel.Value :: number end)
	return ok and level >= 1 and level <= LOW_LEVEL
end

local function apply()
	local lean = isPhone() or isLow() or player:GetAttribute("CamFX") == false
	for _, e in Lighting:GetChildren() do
		if e:IsA("DepthOfFieldEffect") or e:IsA("SunRaysEffect") then
			remember(e, "Enabled")
			e.Enabled = if lean then false else original[e]["Enabled"]
		elseif e:IsA("BloomEffect") then
			remember(e, "Intensity")
			e.Intensity = original[e]["Intensity"] * (if lean then BLOOM_FACTOR else 1)
		end
	end
end

function PhoneLightingController.Start()
	apply()
	player:GetAttributeChangedSignal("CamFX"):Connect(apply)
	UserInputService:GetPropertyChangedSignal("KeyboardEnabled"):Connect(apply)
	pcall(function() (settings() :: any).Rendering:GetPropertyChangedSignal("QualityLevel"):Connect(apply) end)
	Lighting.ChildAdded:Connect(function() task.defer(apply) end) -- effects added later (after a map import)
end

return PhoneLightingController
