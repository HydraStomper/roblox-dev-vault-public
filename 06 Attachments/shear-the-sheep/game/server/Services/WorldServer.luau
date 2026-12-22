--!strict
-- WorldServer: field gates and their prices, the labels over everything you can use, and the checks that keep players on the map.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Lib = ServerScriptService:WaitForChild("Lib")
local MovementCheck = require(Lib:WaitForChild("MovementCheck"))
local Interact = require(Lib:WaitForChild("Interact"))
local RunManager = require(script.Parent.RunManager)

local World = {}

local FALL_LIMIT = 40 -- this far below the ground under a field means a player got out of the map
local gates: { [number]: Model } = {}
local gateTags: { [number]: BasePart } = {}
local gateSpots: { [number]: BasePart } = {}
local fieldTags: { [number]: boolean } = {}

-- Ground above the head means someone got under the map. The ground is a mesh with one side, so the ray goes down from high up and compares.
local underParams = RaycastParams.new()
underParams.FilterType = Enum.RaycastFilterType.Include
local function underGround(pos: Vector3): boolean
	underParams.FilterDescendantsInstances = { workspace.Farm.Ground }
	local hit = workspace:Raycast(pos + Vector3.new(0, 300, 0), Vector3.new(0, -600, 0), underParams)
	return hit ~= nil and hit.Position.Y > pos.Y + 5
end

local function money(n: number): string
	local s = string.reverse(tostring(n)):gsub("(%d%d%d)", "%1,"):reverse()
	return (string.gsub(s, "^,", ""))
end

local function setSign(p: number)
	local g = gates[p]
	if not g then return end
	local face = g:FindFirstChild("SignFace")
	local gui = face and face:FindFirstChildOfClass("SurfaceGui")
	local label = gui and gui:FindFirstChildOfClass("TextLabel")
	if label then label.Text = if RunManager.IsOpen(p + 1) then "OPEN!" else "Shear all sheep + " .. money(Config.Pastures[p].gate) .. " coins" end
end

local function openDoors(g: Model, instant: boolean)
	local blocker = g:FindFirstChild("GateBlocker") :: BasePart?
	if blocker then blocker.CanCollide = false end
	local root = g:FindFirstChild("Root") :: BasePart
	for side, sign in { L = 1, R = -1 } do
		local door = g:FindFirstChild("Gate" .. side) :: BasePart?
		local hinge = root:FindFirstChild("Hinge" .. side) :: Attachment?
		if door and hinge then
			local pivot = CFrame.new(hinge.WorldPosition) * door.CFrame.Rotation
			local off = pivot:ToObjectSpace(door.CFrame)
			local goal = pivot * CFrame.Angles(0, math.rad(100) * sign, 0) * off
			door.CanCollide = false
			if instant then
				door.CFrame = goal
			else
				TweenService:Create(door, TweenInfo.new(1.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = goal }):Play()
			end
		end
	end
end

-- The press and the Barn of a field get their labels when the field opens, and its way out gets its price.
local function labelField(p: number)
	if fieldTags[p] then return end
	fieldTags[p] = true
	local work = workspace.Farm:FindFirstChild(Config.Pastures[p].folder):FindFirstChild("Working") :: Folder
	local pad = work:FindFirstChild("DropPad" .. p) :: Model?
	if pad then Interact.Add("Sell" .. p, pad:GetPivot().Position + Vector3.new(0, 16, 0), "SELL", "green", "Coin") end
	local barn = work:FindFirstChild("Barn" .. p) :: Model?
	if barn then Interact.Add("Barn" .. p, (barn:GetPivot() * CFrame.new(0, 34, -8)).Position, "UPGRADES", "orange", nil, 160) end
	local g = gates[p]
	if g and not RunManager.IsOpen(p + 1) then
		local at = g:GetPivot().Position + Vector3.new(0, 24, 0)
		local tag = Interact.Add("Gate" .. p, at, money(Config.Pastures[p].gate), "orange", "Coin", 170)
		-- the prompt hangs low, in the middle of the gate: a prompt only shows while its point is on screen, and the label is too high for that up close
		local spot = Interact.Add("GateSpot" .. p, g:GetPivot().Position + Vector3.new(0, 6, 0), "", "orange", nil, 1)
		local pr = Instance.new("ProximityPrompt")
		pr.Name = "GatePrompt"
		pr.ActionText = "Unlock " .. money(Config.Pastures[p].gate)
		pr.ObjectText = Config.Pastures[p + 1].name
		pr.MaxActivationDistance = 22
		pr.RequiresLineOfSight = false
		pr.Parent = spot
		pr.Triggered:Connect(function(player) RunManager.OpenGate(player, p) end)
		gateTags[p] = tag
		gateSpots[p] = spot
	end
end

-- Owner, Update 4: one Gear Shed (lift, Tractor, Cloud Tractor) stands in the newest open field. Its spot in each field is the attribute At<p> on it,
-- picked in Studio beside that field's Barn and Press (studio/sts_update4.luau).
local shedField = 0
local shedTag: BasePart? = nil
local function moveShed(p: number)
	local shed = workspace:FindFirstChild("GearShed") :: Model?
	local at = shed and shed:GetAttribute("At" .. p) :: CFrame?
	if not shed or not at or p <= shedField then return end
	shedField = p
	shed:PivotTo(at)
	-- the buy view's camera stands in front of each item: "in front" turns with the shed, which faces another way in each field
	local items = shed:FindFirstChild("Items")
	if items then
		for _, m in items:GetChildren() do m:SetAttribute("Face", at:VectorToWorldSpace(Vector3.new(0, 0, -1))) end
	end
	local marks = ReplicatedStorage:FindFirstChild("RunState")
	if marks then
		marks:SetAttribute("ShedField", p)
		marks:SetAttribute("Shed", (at * CFrame.new(0, 0, -24)).Position)
	end
	if shedTag then shedTag:Destroy() end
	shedTag = Interact.Add("Shed", (at * CFrame.new(0, 44, -10)).Position, "GEAR", "cyan", nil, 160)
end

local function open(p: number, instant: boolean)
	local def = Config.Pastures[p]
	local pf = workspace.Farm:FindFirstChild(def.folder)
	local next = pf and pf:FindFirstChild("NextSheep")
	if next then next:Destroy() end
	labelField(p)
	moveShed(p)
	if p > 1 and gates[p - 1] then
		openDoors(gates[p - 1], instant)
		setSign(p - 1)
		local tag = gateTags[p - 1]
		if tag then
			tag:Destroy()
			gateTags[p - 1] = nil
		end
		local spot = gateSpots[p - 1]
		if spot then
			spot:Destroy()
			gateSpots[p - 1] = nil
		end
	end
end

function World.Init() end

function World.Start()
	local function go()
		-- where things are, for the guide: a phone may have far models streamed out, and their pivots with them
		local marks = ReplicatedStorage:WaitForChild("RunState")
		for p, def in Config.Pastures do
			local pf = workspace.Farm:FindFirstChild(def.folder) :: Folder
			local gf = pf:FindFirstChild("Gates")
			if gf then
				for _, g in gf:GetChildren() do
					if g:IsA("Model") and g:GetAttribute("FromPasture") == p then
						gates[p] = g
						marks:SetAttribute("Gate" .. p, g:GetPivot().Position)
					end
				end
			end
			local zone = pf:FindFirstChild("SheepZone") :: BasePart?
			if zone then marks:SetAttribute("Field" .. p, zone.Position) end
			local work = pf:FindFirstChild("Working") :: Folder
			local pad = work:FindFirstChild("DropPad" .. p) :: Model?
			if pad then marks:SetAttribute("Press" .. p, pad:GetPivot().Position) end
			local barn = work:FindFirstChild("Barn" .. p) :: Model?
			if barn then
				marks:SetAttribute("Barn" .. p, (barn:GetPivot() * CFrame.new(0, 0, -4)).Position)
				marks:SetAttribute("BarnAt" .. p, barn:GetPivot())
				local items = barn:FindFirstChild("Items")
				local steel = items and items:FindFirstChild("tool_SteelShears") :: Model?
				if steel and p == 1 then marks:SetAttribute("Steel", steel:GetPivot().Position) end
				-- the boards, for the guide
				for _, n in { "BoardTools", "BoardBaskets" } do
					local spot = barn:FindFirstChild(n) :: BasePart?
					if spot then marks:SetAttribute(n .. p, spot.Position) end
				end
			end
			setSign(p)
		end
		for p = 1, 8 do
			if RunManager.IsOpen(p) then open(p, true) end
		end
	end
	if RunManager.Run.begun then go() else RunManager.Started:Connect(go) end
	RunManager.GateOpened:Connect(function(p) open(p, false) end)
	-- safety: nobody ends up in a field that is still closed, under the map, or moving faster than the game allows. Admin fly and noclip skip all of it.
	local mover = MovementCheck.new({ maxSpeed = 70, tolerance = 1.6, strikesToFlag = 4 })
	local lastGood: { [Player]: Vector3 } = {}
	task.spawn(function()
		while true do
			task.wait(1)
			for _, plr in Players:GetPlayers() do
				local r = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
				if r and hum then
					local spawn = workspace.Farm:FindFirstChild("SpawnLocation") :: BasePart
					local home = spawn.Position + Vector3.new(0, 4, 0)
					for p, def in Config.Pastures do
						if not RunManager.IsOpen(p) then
							local z = (workspace.Farm:FindFirstChild(def.folder) :: Folder):FindFirstChild("SheepZone") :: BasePart
							local l = z.CFrame:PointToObjectSpace(r.Position)
							if math.abs(l.X) < z.Size.X / 2 - 4 and math.abs(l.Z) < z.Size.Z / 2 - 4 then
								plr.Character:PivotTo(CFrame.new(lastGood[plr] or home))
								mover:Reset(plr)
							end
						end
					end
					local free = plr:GetAttribute("AdminFly") == true or plr:GetAttribute("AdminNoclip") == true
					if free then
						mover:Reset(plr)
					elseif r.Position.Y < -FALL_LIMIT or underGround(r.Position) then
						plr.Character:PivotTo(CFrame.new(lastGood[plr] or home))
						mover:Reset(plr)
					elseif hum.FloorMaterial ~= Enum.Material.Air and hum.Sit == false then
						lastGood[plr] = r.Position + Vector3.new(0, 3, 0)
					end
					if not free and mover:Check(plr, r.Position, os.clock()) then
						warn("[World] speed flag " .. plr.UserId)
						plr.Character:PivotTo(CFrame.new(home))
						mover:Reset(plr)
					end
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		mover:Reset(p)
		lastGood[p] = nil
	end)
end

return World
