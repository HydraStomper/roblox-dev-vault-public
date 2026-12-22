--!strict
-- BreakableController (client): when the local player's vehicle drives into street furniture tagged "Breakable",
-- plays the fall at once and asks the server to confirm (Services.BreakableService). Also plays the fall when anyone
-- else knocks a piece over (the model's "Broken" attribute) and the fade-in when it stands up again.
-- Feel: soft bonk, the piece tips over the way the car was going, dust where it lands, a pop, then it fades out.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local SoundKit = require(Shared:WaitForChild("SoundKit"))
local SoundIds = require(Shared:WaitForChild("SoundIds"))
local VFXKit = require(Shared:WaitForChild("VFXKit"))

local TAG = "Breakable"
local MIN_SPEED = 3 -- studs per second
local FALL_TIME = 0.45
local FALL_ANGLE = math.rad(85)
local FADE_TIME = 0.25
local RISE_TIME = 0.4
local UNDO_AFTER = 1.5 -- a predicted fall the server never confirms stands up again

local ns, seq, cs = NumberRange.new, NumberSequence.new, ColorSequence.new
VFXKit.Presets.Dust = { count = 18, props = {
	Texture = "rbxasset://textures/particles/smoke_main.dds", Lifetime = ns(0.6, 1.1), Speed = ns(4, 10),
	SpreadAngle = Vector2.new(180, 180), Rotation = ns(0, 360), RotSpeed = ns(-60, 60), Drag = 3, Acceleration = Vector3.new(0, 3, 0),
	Size = seq({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 5) }),
	Transparency = seq({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) }),
	Color = cs(Color3.fromRGB(222, 205, 170)),
} }

type State = { origin: { [BasePart]: CFrame }?, height: number, down: boolean, playing: boolean, predicted: boolean, conn: RBXScriptConnection? }

local BreakableController = {}
local player = Players.LocalPlayer
local sounds = SoundKit.new(SoundIds)
local models: { Model } = {}
local states: { [Model]: State } = {}
local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Include
local remote: RemoteEvent? = nil

local function stateOf(model: Model): State
	local s = states[model]
	if not s then
		s = { origin = nil, height = 4, down = false, playing = false, predicted = false, conn = nil }
		states[model] = s
	end
	return s
end

-- the visible parts and where they stand; taken once, before the first fall (the server never moves them)
local function origin(model: Model, s: State): { [BasePart]: CFrame }
	local o = s.origin
	if o then return o end
	local made: { [BasePart]: CFrame } = {}
	local base = model:GetPivot().Y
	local top = base
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			local t = p:GetAttribute("BaseTransparency")
			if (if typeof(t) == "number" then t else p.Transparency) < 1 then
				made[p] = p.CFrame
				top = math.max(top, p.Position.Y + p.Size.Y / 2)
			end
		end
	end
	s.origin = made
	s.height = math.max(top - base, 2)
	return made
end

local function fall(model: Model, dir: Vector3)
	local s = stateOf(model)
	if s.down then return end
	s.down = true
	s.playing = true
	local parts = origin(model, s)
	local pivot = model:GetPivot().Position
	local axis = Vector3.yAxis:Cross(dir)
	axis = if axis.Magnitude > 0.01 then axis.Unit else Vector3.xAxis
	sounds:Play("Bonk", { at = model.PrimaryPart })
	VFXKit.Burst("Dust", pivot + Vector3.yAxis, nil, 0.5)
	local t0 = os.clock()
	if s.conn then s.conn:Disconnect() end
	s.conn = RunService.RenderStepped:Connect(function()
		local a = math.clamp((os.clock() - t0) / FALL_TIME, 0, 1)
		local rot = CFrame.new(pivot) * CFrame.fromAxisAngle(axis, FALL_ANGLE * a * a) * CFrame.new(-pivot) -- speeds up like a real fall
		for p, cf in parts do p.CFrame = rot * cf end
		if a < 1 then return end
		if s.conn then s.conn:Disconnect() end
		s.conn = nil
		VFXKit.Burst("Dust", pivot + dir * s.height * 0.7 + Vector3.yAxis, nil, 1)
		sounds:Play("Pop", { at = model.PrimaryPart })
		for p in parts do TweenService:Create(p, TweenInfo.new(FADE_TIME), { Transparency = 1 }):Play() end
		task.delay(FADE_TIME, function() s.playing = false end)
	end)
end

local function stand(model: Model)
	local s = stateOf(model)
	if not s.down then return end
	s.down = false
	s.playing = false
	s.predicted = false
	if s.conn then s.conn:Disconnect() end
	s.conn = nil
	local parts = origin(model, s)
	for p, cf in parts do
		p.CFrame = cf
		p.Transparency = 1
		local base = p:GetAttribute("BaseTransparency")
		TweenService:Create(p, TweenInfo.new(RISE_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Transparency = if typeof(base) == "number" then base else 0 }):Play()
	end
	VFXKit.Burst("Puff", model:GetPivot().Position + Vector3.yAxis * 2, nil, 0.6)
end

local function hide(model: Model)
	local s = stateOf(model)
	s.down = true
	for p in origin(model, s) do p.Transparency = 1 end
end

-- safety net: a piece the server says is standing must never stay hidden on this screen
local function ensureStanding(model: Model)
	local s = stateOf(model)
	if s.playing or s.predicted or model:GetAttribute("Broken") == true then return end
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			local base = p:GetAttribute("BaseTransparency")
			if typeof(base) == "number" and base < 1 and p.Transparency > base + 0.01 then
				s.down = true
				stand(model)
				return
			end
		end
	end
end

local function onBroken(model: Model)
	local s = stateOf(model)
	if model:GetAttribute("Broken") == true then
		if s.predicted then
			s.predicted = false -- this client has already played it
			return
		end
		local dir = model:GetAttribute("FallDir")
		fall(model, if typeof(dir) == "Vector3" then dir else Vector3.xAxis)
	elseif s.down then
		stand(model)
	else
		ensureStanding(model)
	end
end

local function rebuildList()
	overlap.FilterDescendantsInstances = models
end

local function added(inst: Instance)
	if not inst:IsA("Model") or not inst:IsDescendantOf(Workspace) then return end
	table.insert(models, inst)
	rebuildList()
	inst:GetAttributeChangedSignal("Broken"):Connect(function() onBroken(inst) end)
	if inst:GetAttribute("Broken") == true then hide(inst) end -- streamed in while already knocked over
end

local function removed(inst: Instance)
	local i = table.find(models, inst :: any)
	if i then
		table.remove(models, i)
		rebuildList()
	end
	local s = states[inst :: any]
	if s and s.conn then s.conn:Disconnect() end
	states[inst :: any] = nil
end

local function breakableOf(part: BasePart): Model?
	local m = part:FindFirstAncestorOfClass("Model")
	while m and not CollectionService:HasTag(m, TAG) do m = m:FindFirstAncestorOfClass("Model") end
	return m
end

local function myHull(): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	local model = seat and seat.Parent
	if model and model:IsA("Model") and CollectionService:HasTag(model, "Vehicle") then return model.PrimaryPart end
	return nil
end

local function step()
	if #models == 0 then return end
	local hull = myHull()
	if not hull then return end
	local v = hull.AssemblyLinearVelocity
	local flat = Vector3.new(v.X, 0, v.Z)
	if flat.Magnitude < MIN_SPEED then return end
	local dir = flat.Unit
	-- look a little ahead, so the piece starts to go just before the bumper reaches it
	local box = hull.CFrame + dir * math.min(flat.Magnitude * 0.03, 3)
	for _, part in Workspace:GetPartBoundsInBox(box, hull.Size + Vector3.new(1.5, 3, 1.5), overlap) do
		local m = breakableOf(part)
		if m and m:GetAttribute("Broken") ~= true then
			local s = stateOf(m)
			if not s.predicted and not s.down then
				s.predicted = true
				fall(m, dir)
				if remote then remote:FireServer(m, dir) end
				task.delay(UNDO_AFTER, function()
					if s.predicted and m:GetAttribute("Broken") ~= true then stand(m) end
				end)
			end
		end
	end
end

function BreakableController.Start()
	remote = Remotes.Get("BreakHit")
	for _, m in CollectionService:GetTagged(TAG) do added(m) end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(added)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(removed)
	RunService.PostSimulation:Connect(step)
	task.spawn(function()
		while true do
			task.wait(2)
			for _, m in models do ensureStanding(m) end
		end
	end)
end

return BreakableController
