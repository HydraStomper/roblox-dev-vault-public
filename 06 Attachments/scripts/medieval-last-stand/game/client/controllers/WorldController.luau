--!strict
-- WorldController (CLIENT): the two Map V1 look scripts, moved into the game (2026-11-18).
--   Forest light: once the camera is in the trees (outside the dirt track around the meadow, below the
--     lobby), the colour correction, atmosphere and ambient light ease to a warm golden forest mood; back in
--     the open they ease back to the normal light. Same numbers as Map V1's BiomeLighting.
--   Wind sway: foliage tagged WindSway rocks gently, only near the camera. Same as Map V1's WindSway.
-- Positions are measured from the map's Origin (MapInfo), so the arena can sit anywhere in the place.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local MapInfo = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MapInfo"))

local WorldController = {}

local TRACK = Vector2.new(300, 262) -- the dirt track ellipse around the meadow (studs from the centre)
local FOREST_TOP = 176 -- above this height (from the ground) the camera is up at the lobby: normal light
local SWAY_RANGE = 260

type LightSet = { cc: { [string]: any }?, atmo: { [string]: any }?, amb: { [string]: any } }

local function forestLight()
	local cam = workspace.CurrentCamera
	local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	local open: LightSet = {
		cc = if cc then { TintColor = cc.TintColor, Saturation = cc.Saturation, Brightness = cc.Brightness } else nil,
		atmo = if atmo then { Color = atmo.Color, Decay = atmo.Decay, Density = atmo.Density, Haze = atmo.Haze, Glare = atmo.Glare } else nil,
		amb = { OutdoorAmbient = Lighting.OutdoorAmbient, Ambient = Lighting.Ambient, EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale },
	}
	local forest: LightSet = {
		cc = { TintColor = Color3.fromRGB(255, 244, 222), Saturation = 0.45, Brightness = 0.22 },
		atmo = { Color = Color3.fromRGB(196, 214, 150), Decay = Color3.fromRGB(120, 140, 70), Density = 0.38, Haze = 1.6, Glare = 0.4 },
		amb = { OutdoorAmbient = Color3.fromRGB(120, 116, 92), Ambient = Color3.fromRGB(150, 142, 112), EnvironmentDiffuseScale = 0.35 },
	}
	local info = TweenInfo.new(2.5, Enum.EasingStyle.Sine)
	local function apply(set: LightSet)
		if cc and set.cc then TweenService:Create(cc, info, set.cc):Play() end
		if atmo and set.atmo then TweenService:Create(atmo, info, set.atmo):Play() end
		TweenService:Create(Lighting, info, set.amb):Play()
	end
	local state: boolean? = nil
	while true do
		local origin = MapInfo.Origin()
		local p = cam.CFrame.Position - origin
		local inForest = math.sqrt((p.X / TRACK.X) ^ 2 + (p.Z / TRACK.Y) ^ 2) > 1.08 and p.Y < FOREST_TOP
		-- (2026-11-21) the crate showcase owns the light while it is up (UI/CaseOpen); look again after it
		if Lighting:GetAttribute("Showcase") == true then
			state = nil
		elseif inForest ~= state then
			state = inForest
			apply(if inForest then forest else open)
		end
		task.wait(0.5)
	end
end

type Sway = { cf: CFrame, phase: number, amp: number, pivot: Vector3 }

local function windSway()
	local cam = workspace.CurrentCamera
	local base: { [BasePart]: Sway } = {}
	local function register(p: Instance)
		if p:IsA("BasePart") and not base[p] then
			local h = p.Size.Y
			base[p] = {
				cf = p.CFrame,
				phase = (p.Position.X * 0.05 + p.Position.Z * 0.07) % (math.pi * 2),
				amp = math.clamp(0.9 / math.max(h, 4), 0.004, 0.05),
				pivot = Vector3.new(0, -h * 0.45, 0),
			}
		end
	end
	for _, p in CollectionService:GetTagged("WindSway") do register(p) end
	CollectionService:GetInstanceAddedSignal("WindSway"):Connect(register)
	CollectionService:GetInstanceRemovedSignal("WindSway"):Connect(function(p: Instance)
		if p:IsA("BasePart") then base[p] = nil end
	end)
	local near: { BasePart } = {}
	local t0 = 0
	RunService.Heartbeat:Connect(function()
		-- the Low graphics setting (Settings screen) stops the sway to save the phone's work
		if workspace:GetAttribute("LowGraphics") == true then return end
		local t = os.clock()
		if t - t0 > 1 then
			t0 = t
			table.clear(near)
			local c = cam.CFrame.Position
			for p, b in base do
				if p.Parent and (b.cf.Position - c).Magnitude < SWAY_RANGE then table.insert(near, p) end
			end
		end
		for _, p in near do
			local b = base[p]
			if b then
				local s = math.sin(t * 1.3 + b.phase) * b.amp + math.sin(t * 2.9 + b.phase * 1.7) * b.amp * 0.35
				local pivot = b.cf * CFrame.new(b.pivot)
				p.CFrame = pivot * CFrame.Angles(s, 0, s * 0.6) * pivot:ToObjectSpace(b.cf)
			end
		end
	end)
end

function WorldController.Start()
	task.spawn(forestLight)
	windSway()
end

return WorldController
