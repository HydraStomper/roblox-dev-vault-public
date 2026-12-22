--!strict
-- sts_update4: Studio-only world edits for Update 4 (owner's list, 2026-11-06), In Game place. Run the parts with execute_luau in Edit mode.
-- 1. gearShed(): builds workspace.GearShed from the Barn's own meshes, with a real lift and both tractors inside, items tagged BarnItem on the "gear"
--    board so BarnClient's buy view works unchanged. The server (GearShedServer) moves it to the newest open field, to RunState "ShedAt<p>".
-- 2. clearBarns(): takes the "Lifts and Tractors" and "Game Passes" boards out of all 8 Barns.
-- Done by hand in Studio, not in this file: the shed's spot in each field is the CFrame attribute At1..At8 on workspace.GearShed (beside each field's
-- Barn and Press, checked on screen; Field 6's is on the far side of its Barn). Two decoration rocks were moved out of the way and carry the attribute
-- MovedForShed (Field 3 Rock1, Field 4 Rock2). Each item's Face attribute is set by WorldServer whenever the shed moves (the shed turns per field).
local CS = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)

local S = {}
local SCALE = 1.35

local function noPhysics(m: Instance)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanTouch = false
			if d:IsA("Seat") or d:IsA("VehicleSeat") then d.Disabled = true end
		end
	end
end

local function viewSpot(item: Model, at: Vector3)
	local spot = Instance.new("Part")
	spot.Name = "ViewSpot"
	spot.Size = Vector3.one
	spot.Transparency = 1
	spot.Anchored = true
	spot.CanCollide = false
	spot.CanQuery = false
	spot.CanTouch = false
	spot.CFrame = CFrame.new(at)
	spot.Parent = item
end

local function item(parent: Instance, kind: string, id: string, order: number, model: Model, at: CFrame, face: Vector3, dist: number, look: Vector3): Model
	model.Name = kind .. "_" .. id
	model:PivotTo(at)
	noPhysics(model)
	model:SetAttribute("Kind", kind)
	model:SetAttribute("Id", id)
	model:SetAttribute("Board", "gear")
	model:SetAttribute("Order", order)
	model:SetAttribute("Face", face)
	model:SetAttribute("ViewDist", dist)
	viewSpot(model, look)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	CS:AddTag(model, "BarnItem")
	model.Parent = parent
	return model
end

function S.gearShed(at: CFrame): Model
	local old = workspace:FindFirstChild("GearShed")
	if old then old:Destroy() end
	local barn = workspace.Farm.Pasture1_Meadow.Working.Barn1
	local bcf = barn:GetPivot()
	local shed = Instance.new("Model")
	shed.Name = "GearShed"
	shed.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local root = barn.Root:Clone()
	root.Parent = shed
	shed.PrimaryPart = root
	for _, n in { "Barn", "Roof", "Title" } do
		local c = barn[n]:Clone()
		c.CFrame = bcf:ToObjectSpace(c.CFrame)
		c.Parent = shed
	end
	for _, lamp in barn:GetChildren() do
		if lamp.Name == "Lamp" then
			local c = lamp:Clone()
			c.CFrame = bcf:ToObjectSpace(c.CFrame)
			c.Parent = shed
		end
	end
	-- the parts above were moved into the barn's local frame around the origin; put the frame at the origin, then the whole shed where it goes
	root.CFrame = CFrame.identity
	for _, d in shed:GetChildren() do
		if d:IsA("BasePart") and d ~= root then d.Anchored = true end
	end
	local title = shed:FindFirstChild("Title") :: Part
	for _, g in title:GetDescendants() do
		if g:IsA("TextLabel") then g.Text = "GEAR SHED" end
	end
	-- the Barn's door is 26 studs wide: too tight for a lift and two full-size tractors side by side, so the shed is a bigger copy
	shed:ScaleTo(SCALE)
	-- the board prompt sits at the front, in the middle
	local board = Instance.new("Part")
	board.Name = "BoardGear"
	board.Size = Vector3.one
	board.Transparency = 1
	board.Anchored = true
	board.CanCollide = false
	board.CanQuery = false
	board.CanTouch = false
	board.CFrame = CFrame.new(0, 13, -6) -- owner, Update 5: higher and further inside, so it is not missed
	board.Parent = shed
	local pr = Instance.new("ProximityPrompt")
	pr.Name = "BoardPrompt"
	pr.ActionText = "Buy Gear"
	pr.ObjectText = ""
	pr.MaxActivationDistance = 24
	pr.RequiresLineOfSight = false
	pr:SetAttribute("Board", "gear")
	pr.Parent = board
	local items = Instance.new("Folder")
	items.Name = "Items"
	items.Parent = shed
	-- owner, Update 5: left to right as you face the shed (its +X is your left): lift, Tractor, Cloud Tractor. (the Barn's look direction). Face points from an item toward the viewer.
	local face = Vector3.new(0, 0, -1)
	local floor = 4.6 * SCALE -- the barn mesh's floor above its pivot (measured at 4.6 before scaling; the door spans x -13 to 13 then)
	-- the lift: its deck on a short post, so it reads as a lift and not a table
	local lift = RS.Assets.Gear.FarmLift:Clone()
	local post = lift:FindFirstChild("Post") :: BasePart
	local deck = lift:FindFirstChild("Deck") :: BasePart
	local short = 4.5
	-- the pivot is the Root part at the post's foot, so the deck and rail come down to a short post above it (moving the pivot would undo this)
	local rail = lift:FindFirstChild("Rail") :: BasePart
	local piv = lift:GetPivot()
	local dy = piv.Y + short + deck.Size.Y / 2 - deck.Position.Y
	deck.CFrame += Vector3.new(0, dy, 0)
	rail.CFrame += Vector3.new(0, dy, 0)
	post.Size = Vector3.new(post.Size.X, short, post.Size.Z)
	post.CFrame = CFrame.new(post.Position.X, piv.Y + short / 2, post.Position.Z) * post.CFrame.Rotation
	item(items, "lift", "FarmLift", 1, lift, CFrame.new(12.5, floor, 0), face, 16, Vector3.new(12.5, floor + short + 2, 0))
	-- the two tractors, nose out of the door
	local function tractor(id: string, x: number, order: number, skin: Color3?)
		local m = RS.Assets.Wagons.FarmTractor:Clone()
		for _, s in { "Seat1", "Seat2", "Seat3" } do
			local seat = m:FindFirstChild(s)
			if seat then seat:Destroy() end
		end
		if skin then
			local map = RS.Assets.PaintMaps:FindFirstChild("FarmTractor") :: SurfaceAppearance
			for _, d in m:GetChildren() do
				if d:IsA("MeshPart") then
					local keep = false
					for _, skip in Config.PaintSkips do
						if string.sub(d.Name, 1, #skip) == skip then keep = true end
					end
					if not keep then
						local sa = map:Clone()
						sa.Color = skin
						sa.Parent = d
					end
				end
			end
		end
		-- the asset's front is -Z of its pivot: turned to face out of the shed, wheels on the floor
		item(items, "wagon", id, order, m, CFrame.new(x, floor + 1.85, 1) * CFrame.Angles(0, 0, 0), face, 24, Vector3.new(x, floor + 4, 1))
	end
	tractor("FarmTractor", 0, 2, nil)
	tractor("CloudTractor", -12, 3, Config.Wagons[Config.WagonIndex.CloudTractor].skin)
	-- where a bought tractor appears: in front of the door
	local spawn = Instance.new("Attachment")
	spawn.Name = "WagonSpawn"
	spawn.Position = Vector3.new(0, 3, -40)
	spawn.Parent = root
	shed:PivotTo(at)
	shed.Parent = workspace
	return shed
end

function S.clearBarns(): number
	local n = 0
	for p = 1, 8 do
		local barn = workspace.Farm[Config.Pastures[p].folder].Working["Barn" .. p]
		for _, name in { "BoardGear", "BoardPasses" } do
			local b = barn:FindFirstChild(name)
			if b then b:Destroy() n += 1 end
		end
		for _, m in barn.Items:GetChildren() do
			local board = m:GetAttribute("Board")
			if board == "gear" or board == "passes" then m:Destroy() n += 1 end
		end
	end
	return n
end

return S
