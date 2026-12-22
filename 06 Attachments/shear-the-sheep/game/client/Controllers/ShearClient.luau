--!strict
-- ShearClient: first person shearing. The patch that comes off next is outlined as you look around. Press or hold anywhere on a sheep and that patch goes:
-- no precise aiming, the nearest wool in reach is always the one. A full basket stops the shears until you sell. Tall sheep's top wool needs a lift.
-- The snip's feel plays at once. The tuft itself comes off when the server says so, so what you see is always what counts.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Stats = require(Shared:WaitForChild("Stats"))
local Store = require(Shared:WaitForChild("Store"))
local Cursor = require(Shared:WaitForChild("UI"):WaitForChild("Cursor"))
local Kit = require(Shared:WaitForChild("UI"):WaitForChild("Kit"))
local FlockClient = require(script.Parent.FlockClient)
local WoolClient = require(script.Parent.WoolClient)
local ViewmodelClient = require(script.Parent.ViewmodelClient)
local Fx = require(script.Parent.Fx)

local ShearClient = {}

local player = Players.LocalPlayer
local press: InputObject? = nil -- the one finger or mouse button that is shearing
local pointer = Vector2.zero
local lastSnip = 0
local combo, comboAt, snipCount = 0, 0, 0
local highlight: Highlight
local patchModel: Model
local patchRig: any = nil
local patchParts: { BasePart } = {}
local tooHighAt = 0

local function view(): any
	local p = Store.Profile
	return { perks = p.perks or {}, class = p.class or "Farmhand", passes = p.passes or {}, boosts = p.boosts or {} }
end

local function reach(): number
	return (player:GetAttribute("Reach") or Config.Shear.range) :: number
end

local function isFull(): boolean
	return ((player:GetAttribute("Carry") or 0) :: number) >= ((player:GetAttribute("CarryMax") or 1) :: number)
end

-- distance along the ground: a lift never counts against you
local function flat(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function canReach(tuft: BasePart, root: BasePart, mega: boolean): boolean
	local to = tuft.Position - root.Position
	if mega then return to.Magnitude < Config.Shear.megaReach end
	return to.Y <= Config.ReachUp and to.Y >= -Config.ReachDown
end

-- Where you look: the middle of the screen, or where the free cursor is, or the finger on a phone.
local function lookPoint(): Vector2
	local cam = workspace.CurrentCamera
	if press and press.UserInputType == Enum.UserInputType.Touch then return pointer end
	if Cursor.IsFree() then return UserInputService:GetMouseLocation() end
	return cam.ViewportSize / 2
end

-- The live tuft nearest the line you look along, on the sheep under it. A look between tufts snaps to the nearest.
local function aimRay(r: BasePart, at: Vector2): (number?, number?, boolean)
	local cam = workspace.CurrentCamera
	if not cam then return nil, nil, false end
	local ray = cam:ViewportPointToRay(at.X, at.Y)
	local far = reach() + 2
	local bestId, bestI, bestScore, high = nil, nil, math.huge, false
	for id, v in FlockClient.Views do
		local rig = v.rig
		if rig and v.wool > 0 then
			local s = Config.Sheep[v.t].scale
			local assist = Config.Shear.aimRadius * math.max(s, 1)
			local mega = id == Config.MegaId
			if mega or flat(v.pos, r.Position) < far + 4 * math.max(s, 1) then
				for i, tuft in rig.tufts do
					if rig.live[i] then
						local to = (tuft :: BasePart).Position - ray.Origin
						local along = to:Dot(ray.Direction)
						if along > 0 then
							local miss = (to - ray.Direction * along).Magnitude
							-- the sparkling tuft (Task A) is easier to hit: a kid aiming near it gets it
							local gold = i == v.g and Config.Test.Sparkle
							if miss < assist * (if gold then 1.6 else 1) then
								if canReach(tuft :: BasePart, r, mega) then
									local score = (along + miss * 3) * (if gold then 0.2 else 1)
									if score < bestScore then bestId, bestI, bestScore = id, i, score end
								else
									high = true
								end
							end
						end
					end
				end
			end
		end
	end
	return bestId, bestI, high
end

-- Not looking at a sheep: the nearest sheep in reach, nearest tuft first. No precision needed on a phone.
local function aimNear(r: BasePart): (number?, number?)
	local bestV, bd = nil, math.huge
	for id, v in FlockClient.Views do
		if v.rig and v.wool > 0 and id ~= Config.MegaId then
			local d = flat(v.pos, r.Position) - 4 * math.max(Config.Sheep[v.t].scale, 1)
			if d < bd and d < reach() then bestV, bd = v, d end
		end
	end
	-- on or beside the Mega Ram: the nearest tuft in reach
	local mega = FlockClient.Views[Config.MegaId]
	if not bestV and mega and mega.rig and mega.wool > 0 then bestV = mega end
	if not bestV then return nil, nil end
	local rig = bestV.rig
	local isMega = bestV.id == Config.MegaId
	local bestI, best = nil, math.huge
	for i, tuft in rig.tufts do
		if rig.live[i] and canReach(tuft :: BasePart, r, isMega) then
			local d = ((tuft :: BasePart).Position - r.Position).Magnitude
			if d < best then bestI, best = i, d end
		end
	end
	return if bestI then bestV.id else nil, bestI
end

local function aim(at: Vector2): (number?, number?, boolean)
	local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not r then return nil, nil, false end
	local id, i, high = aimRay(r, at)
	if id then return id, i, high end
	local a, b = aimNear(r)
	return a, b, high
end

-- ---- the outline: the tuft that comes off next, and the ones a wide tool takes with it
local function dropPatch()
	if patchRig then
		for _, p in patchParts do
			if p.Parent == patchModel then p.Parent = patchRig.folder end
		end
	end
	table.clear(patchParts)
	patchRig = nil
	highlight.Adornee = nil
end

local function setPatch(id: number?, i: number?)
	local rig = id and FlockClient.Rig(id)
	if not id or not i or not rig or isFull() then
		dropPatch()
		return
	end
	local run = Store.Run
	local rp = { tool = run.tool or "RustyScissors", carrier = run.carrier or "Hands", upgrades = run.upgrades or {} }
	local radius = Stats.CutRadius(rp)
	local centre = (rig.tufts[i] :: BasePart).Position
	local want: { BasePart } = { rig.tufts[i] :: BasePart }
	if radius > 0 then
		for j, t in rig.tufts do
			if j ~= i and rig.live[j] and ((t :: BasePart).Position - centre).Magnitude <= radius then table.insert(want, t :: BasePart) end
		end
	end
	local same = rig == patchRig and #want == #patchParts
	if same then
		for k, p in want do
			if patchParts[k] ~= p then same = false end
		end
	end
	if same then return end
	dropPatch()
	if not rig.folder then rig.folder = rig.model:FindFirstChild("Tufts") end
	patchRig = rig
	patchModel.Parent = rig.model
	for k, p in want do
		patchParts[k] = p
		p.Parent = patchModel
	end
	highlight.Adornee = patchModel
end

local function bump()
	local now = os.clock()
	if now - comboAt > Config.Shear.comboWindow then combo = 0 end
	comboAt = now
	combo += 1
	return combo
end

local function snip(): boolean
	if isFull() then
		Fx.FullNudge()
		ViewmodelClient.FullShake()
		return false
	end
	local id, i, high = aim(lookPoint())
	if not id or not i then
		if high and os.clock() - tooHighAt > 2 then
			tooHighAt = os.clock()
			Fx.TooHigh:Fire()
		end
		return false
	end
	local v = FlockClient.Views[id]
	local pos = FlockClient.TuftPos(id, i) or v.pos
	local rig = v.rig
	FlockClient.Wobble(id, 0.6)
	Fx.Snip(pos)
	ViewmodelClient.Snip()
	if rig and rig.tufts[i] then Fx.Squash(rig.tufts[i]) end
	Remotes.Get("Shear"):FireServer(id, i)
	return true
end

local function tick()
	-- the Barn view, a cutscene or a window has the screen
	if player:GetAttribute("Busy") == true or Kit.AnyOpen() then
		dropPatch()
		press = nil
		ViewmodelClient.Holding(false)
		Fx.ClipperHeld(false, 0)
		return
	end
	-- the outline follows where you look, ten times a second
	local slot = player:GetAttribute("Slot") or 1
	if os.clock() % 0.1 < 0.02 then
		if slot == 1 then
			local id, i = aim(lookPoint())
			setPatch(id, i)
		else
			dropPatch()
		end
	end
	ViewmodelClient.Holding(press ~= nil and slot == 1)
	if not press then return end
	local run = Store.Run
	if not run.tool or slot ~= 1 then return end
	local rp = { tool = run.tool, carrier = run.carrier or "Hands", upgrades = run.upgrades or {} }
	local rate = Stats.SnipRate(view(), rp)
	local now = os.clock()
	if now - lastSnip >= 1 / rate then
		if snip() then
			lastSnip = now
			Fx.ClipperHeld(Config.Tools[Config.ToolIndex[run.tool]].continuous, rate)
		else
			Fx.ClipperHeld(false, 0)
		end
	end
end

local function groundAhead(): Vector3?
	local cam = workspace.CurrentCamera
	local at = lookPoint()
	local ray = cam:ViewportPointToRay(at.X, at.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Farm.Ground }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * Config.Helpers.FluffBomb.throwRange, params)
	return if hit then hit.Position else ray.Origin + ray.Direction * 40
end

local function pressed(pos: Vector2)
	pointer = pos
	if player:GetAttribute("Slot") == 2 then
		-- still recharging: no pretend explosion, a "not yet" buzz and the slot shakes (HudUI dims it until it is ready). Task B.
		if os.clock() < ((player:GetAttribute("BombReady") or 0) :: number) then
			Fx.Sound("Error")
			player:SetAttribute("BombNotYet", os.clock())
			return
		end
		local at = groundAhead()
		if at then
			player:SetAttribute("BombReady", os.clock() + Config.Helpers.FluffBomb.cooldown)
			ViewmodelClient.Snip()
			Remotes.Get("ThrowBomb"):FireServer(at)
			Fx.Bomb(at)
		end
	elseif os.clock() - lastSnip > 0.06 and snip() then
		lastSnip = os.clock()
	end
end

-- the bottom left of a phone screen belongs to the thumbstick: a thumb there walks, it does not shear
local function onThumbstick(at: Vector3): boolean
	local size = workspace.CurrentCamera.ViewportSize
	return at.X < size.X * 0.4 and at.Y > size.Y * 0.3
end

function ShearClient.Init()
	patchModel = Instance.new("Model")
	patchModel.Name = "Patch"
	highlight = Instance.new("Highlight")
	highlight.Name = "NextPatch"
	highlight.FillColor = Color3.new(1, 1, 1)
	highlight.FillTransparency = 0.72
	highlight.OutlineColor = Color3.new(1, 1, 1)
	highlight.OutlineTransparency = 0
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Parent = player:WaitForChild("PlayerGui")
end

function ShearClient.Start()
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or player:GetAttribute("Busy") == true or Kit.AnyOpen() then return end
		if input.UserInputType == Enum.UserInputType.Touch and onThumbstick(input.Position) then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if not press then
				press = input
				pressed(Vector2.new(input.Position.X, input.Position.Y))
			end
		elseif input.KeyCode == Enum.KeyCode.One or input.KeyCode == Enum.KeyCode.Two then
			Remotes.Get("Equip"):FireServer(if input.KeyCode == Enum.KeyCode.One then 1 else 2)
		end
	end)
	-- A phone has several fingers on the glass: only the finger that started shearing moves the aim or ends it, never the thumbstick.
	UserInputService.InputChanged:Connect(function(input)
		if input == press then pointer = Vector2.new(input.Position.X, input.Position.Y) end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input == press then
			press = nil
			Fx.ClipperHeld(false, 0)
		end
	end)
	RunService.Heartbeat:Connect(tick)
	Remotes.Get("TuftOff").OnClientEvent:Connect(function(id, i, by)
		local v = FlockClient.Views[id]
		local pos = FlockClient.TuftPos(id, i) or (v and v.pos)
		if patchRig then dropPatch() end
		FlockClient.HideTuft(id, i)
		if not pos then return end
		local m = if v then v.m else 1
		WoolClient.Fly(pos, by, m)
		if by == player.UserId then
			local c = bump()
			Fx.TuftOff(pos, math.min(math.floor(c / 3), Config.Shear.comboMax), m, by)
			Fx.Combo(c)
			Fx.PlusOne:Fire(pos)
			snipCount += 1
			if v and snipCount % Config.Shear.baaEvery == 0 then Fx.Baa(v, pos) end
		else
			FlockClient.Wobble(id, 0.5)
			Fx.TuftOff(pos, 0, 1, by)
		end
	end)
	Remotes.Get("SheepDone").OnClientEvent:Connect(function(id, by)
		local v = FlockClient.Views[id]
		if v then Fx.Sheared(v, by == player.UserId) end
	end)
	-- the server says exactly how long the Fluff Bomb needs (Bomb Blast upgrades make it shorter)
	Remotes.Get("Spent").OnClientEvent:Connect(function(kind, cooldown)
		if kind == "bomb" and type(cooldown) == "number" then player:SetAttribute("BombReady", os.clock() + cooldown) end
	end)
	-- Task A, Phase 2: the sparkle was snipped
	Remotes.Get("SparklePop").OnClientEvent:Connect(function(id, i, by, n)
		local v = FlockClient.Views[id]
		local pos = FlockClient.TuftPos(id, i) or (v and v.pos)
		if pos then Fx.SparklePop(pos, by == player.UserId, n) end
	end)
end

return ShearClient
