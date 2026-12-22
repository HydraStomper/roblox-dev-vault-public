--!strict
-- SupplyDropService (SERVER): every Config.SupplyDropEvery seconds of a match a big crate drifts down from the sky
-- onto the SupplyDrop pad by the horn (the middle of the map when that corner is closed). A gold light column shows
-- where it lands. The HUD banner tells everyone when it is coming, when it lands and who opened it.
-- Opening it (hold E / hold the prompt) drops one strong weapon, a potion and a bandage. No drops after the final zone.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)
local MapInfo = require(Shared.MapInfo)
local FighterService = require(script.Parent.FighterService)
local ZoneService = require(script.Parent.ZoneService)
local LootService = require(script.Parent.LootService)

local SupplyDropService = {}

local GOLD = Color3.fromRGB(255, 205, 90)

local match: Instance
local notify: RemoteEvent
local fx: RemoteEvent
local pad: BasePart? = nil
local template: Model? = nil
local nextAt = 0
local current: Model? = nil
local landed: Vector3? = nil -- where the current crate stands once it has landed (bots go for it)
local rng = Random.new()

local function playing(): boolean
	return match:GetAttribute("State") == "Playing" and FighterService.CombatEnabled
end

local function groundAt(x: number, z: number): Vector3
	local origin = MapInfo.Origin()
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { MapInfo.Map(), workspace.Terrain }
	local hit = workspace:Raycast(Vector3.new(x, origin.Y + 200, z), Vector3.new(0, -400, 0), params)
	return if hit then hit.Position else Vector3.new(x, origin.Y, z)
end

-- Where the next crate lands: on the grass next to the pad (the prize orb stands on the pad itself), on the side
-- facing the horn; or a clear spot in the middle when the pad's corner is closed.
local function landingSpot(): Vector3
	if pad then
		local zone = MapInfo.ZoneAt(pad.Position)
		if zone == "Center" or not ZoneService.IsClosed(zone) then
			local origin = MapInfo.Origin()
			local toHorn = Vector3.new(origin.X - pad.Position.X, 0, origin.Z - pad.Position.Z)
			local side = if toHorn.Magnitude > 0.1 then toHorn.Unit else Vector3.xAxis
			local spot = pad.Position + side * (math.max(pad.Size.X, pad.Size.Z) / 2 + 4)
			return groundAt(spot.X, spot.Z)
		end
	end
	local origin = MapInfo.Origin()
	local angle = rng:NextNumber(0, math.pi * 2)
	local r = MapInfo.CenterRadius() * 0.6
	return groundAt(origin.X + math.cos(angle) * r, origin.Z + math.sin(angle) * r)
end

local function makeCrate(): Model
	local m: Model
	if template then
		m = template:Clone()
	else
		m = Instance.new("Model")
		local p = Instance.new("Part")
		p.Size = Vector3.new(3.5, 3.5, 3.5)
		p.Color = Color3.fromRGB(120, 80, 45)
		p.Material = Enum.Material.Wood
		p.Parent = m
		m.PrimaryPart = p
	end
	local all: { Instance } = m:GetDescendants()
	table.insert(all, m)
	for _, d in all do
		for _, tag in CollectionService:GetTags(d) do CollectionService:RemoveTag(d, tag) end
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		end
	end
	m:ScaleTo(m:GetScale() * Config.SupplyDropScale)
	m.Name = "Crate"
	return m
end

local function clear()
	if current then current:Destroy() end
	current = nil
	landed = nil
end

local function open(holder: Model, ground: Vector3, f: FighterService.Fighter?): boolean
	if current ~= holder or not playing() then return false end
	if not (f and f.alive and f.inMatch) then return false end
	clear()
	fx:FireAllClients("CrateOpen", ground + Vector3.new(0, 2, 0))
	local weapon = Config.SupplyWeapons[rng:NextInteger(1, #Config.SupplyWeapons)]
	LootService.Drop("Weapon", ground + Vector3.new(0, 0, 3), weapon)
	LootService.Drop("Potion", ground + Vector3.new(2.6, 0, -1.5), nil)
	LootService.Drop("Bandage", ground + Vector3.new(-2.6, 0, -1.5), nil)
	notify:FireAllClients("SupplyOpened", f.name)
	return true
end

local function launch()
	clear()
	local ground = landingSpot()
	local holder = Instance.new("Model")
	holder.Name = "SupplyDrop"
	current = holder

	-- the gold light column that shows where it lands (gone once it is opened)
	local column = Instance.new("Part")
	column.Name = "Column"
	column.Anchored = true
	column.CanCollide = false
	column.CanQuery = false
	column.CanTouch = false
	column.CastShadow = false
	column.Shape = Enum.PartType.Cylinder
	column.Material = Enum.Material.Neon
	column.Color = GOLD
	column.Transparency = 0.6
	column.Size = Vector3.new(Config.SupplyDropHeight, 1.2, 1.2)
	column.CFrame = CFrame.new(ground + Vector3.new(0, Config.SupplyDropHeight / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	column.Parent = holder

	local crate = makeCrate()
	local box, size = crate:GetBoundingBox()
	local lift = crate:GetPivot().Position.Y - (box.Position.Y - size.Y / 2)
	local landing = CFrame.new(ground + Vector3.new(0, lift, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	crate:PivotTo(landing + Vector3.new(0, Config.SupplyDropHeight, 0))
	crate.Parent = holder

	local body = crate.PrimaryPart or crate:FindFirstChildWhichIsA("BasePart", true)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Open"
	prompt.ObjectText = "SUPPLY DROP"
	prompt.HoldDuration = Config.SupplyDropHold
	prompt.MaxActivationDistance = 11
	prompt.RequiresLineOfSight = false
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.Enabled = false
	prompt.Parent = body
	prompt.Triggered:Connect(function(player: Player) open(holder, ground, FighterService.FromPlayer(player)) end)

	holder.Parent = workspace
	notify:FireAllClients("SupplyIncoming")

	-- drift down, slowing near the ground
	local value = Instance.new("CFrameValue")
	value.Value = landing + Vector3.new(0, Config.SupplyDropHeight, 0)
	value.Parent = holder
	value.Changed:Connect(function(cf: CFrame)
		if crate.Parent then crate:PivotTo(cf) end
	end)
	local tween = TweenService:Create(value, TweenInfo.new(Config.SupplyDropFall, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Value = landing })
	tween.Completed:Connect(function()
		if current ~= holder then return end
		prompt.Enabled = true
		landed = ground
		fx:FireAllClients("CrateOpen", ground + Vector3.new(0, 1, 0))
		notify:FireAllClients("SupplyLanded")
	end)
	tween:Play()
end

-- BOTS (BotService): where the landed crate stands (nil when there is none to open), and opening it. A bot has to
-- stand by it for Config.SupplyDropHold first, like a player holding the prompt (BotService times that).
function SupplyDropService.BotTarget(): Vector3?
	return if playing() then landed else nil
end
function SupplyDropService.BotOpen(f: FighterService.Fighter): boolean
	local holder, ground = current, landed
	if not holder or not ground or (f.root.Position - ground).Magnitude > 12 then return false end
	return open(holder, ground, f)
end

-- ADMIN: send a supply drop now (AdminService). False when no match is being played.
function SupplyDropService.AdminLaunch(): boolean
	if not playing() then return false end
	launch()
	return true
end

function SupplyDropService.Init()
	match = ReplicatedStorage:WaitForChild("Match")
	notify = Remotes.Get("Notify")
	fx = Remotes.Get("Fx")
	for _, p in CollectionService:GetTagged("SupplyDrop") do
		if p:IsA("BasePart") and p:IsDescendantOf(MapInfo.Map()) then pad = p break end
	end
	if not pad then warn("[SupplyDropService] the map has no SupplyDrop pad: drops land in the middle") end
	-- the crate's look: a copy of the map's steel crate, taken before LootService adds its prompts
	local best: Model? = nil
	for _, part in CollectionService:GetTagged("LootSpawn") do
		local model = part:FindFirstAncestorOfClass("Model")
		if model and model ~= MapInfo.Map() and model.Parent ~= MapInfo.Map() then
			if not best or model.Name:find("acier") then best = model end
		end
	end
	if best then template = best:Clone() end
end

function SupplyDropService.Start()
	nextAt = Config.SupplyDropEvery
	match:GetAttributeChangedSignal("State"):Connect(function()
		local state = match:GetAttribute("State")
		if state == "Countdown" or state == "Lobby" or state == "Results" then
			clear()
			nextAt = Config.SupplyDropEvery
		end
	end)
	match:GetAttributeChangedSignal("Elapsed"):Connect(function()
		if not playing() then return end
		local elapsed = (match:GetAttribute("Elapsed") :: number?) or 0
		-- launch early so it lands on the mark; skip any marks jumped over (Studio skip)
		if elapsed >= nextAt - Config.SupplyDropFall then
			local landsAt = nextAt
			while elapsed >= nextAt - Config.SupplyDropFall do nextAt += Config.SupplyDropEvery end
			if landsAt < Config.HardCap then launch() end
		end
	end)
end

return SupplyDropService
