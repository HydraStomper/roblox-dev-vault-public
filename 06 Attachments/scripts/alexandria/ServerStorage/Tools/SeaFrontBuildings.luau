--!strict
-- SeaFrontBuildings (edit-time tool): swaps every old K03 apartment along the sea road (SeaFrontSlice) for building-kit
-- copies (B02 shop rows, B01 old flats), repainted, named and trimmed like the districts' buildings (CityPaints).
-- Why: one K03 is about 16,000 triangles and 77 stood in a row, the same block again and again; a B01 is about 3,000,
-- a B02 about 1,500, and they come in three heights and many colours.
-- Each K03 fills a 64-stud slot: pivot = footprint centre, local X along the road, front (shop side) at local z -20
-- facing the road (-Z). Slots that follow on (next pivot = this * (64, 0, 0), turned at most 4 degrees, so the bay's
-- 3-degree bends join a run) form a run; a run of k slots (64k studs) is filled with a random mix of 48-stud B01 and
-- 32-stud B02 copies, fronts on the old front line, each turned like the slot its middle stands in.
-- A B01 reaches 53 studs back (5 more than a B02): where anything other than the sea road stands in that strip
-- (a district right behind), that slot takes B02 only.
-- The bend fillers named Facade (BuildSeaFront, 60 studs tall) are cut down to the lower of the two buildings beside them.
-- Run AFTER BuildSeaFront / ExtendSeaFront (both still place K03). A second run rebuilds the same slots (found again
-- from the road pieces beside its own buildings, attribute SeaFront) with the same seed.
-- Command bar: print(require(game.ServerStorage.Tools.SeaFrontBuildings:Clone())())
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local SLOT = 64
local FRONT = -20 -- K03's front line, local z
local B02 = { ids = { "B02a_ShopRow2", "B02b_ShopRow3", "B02c_ShopRow4" }, w = 32 }
local B01 = { ids = { "B01a_OldFlats4", "B01b_OldFlats6", "B01c_OldFlats7" }, w = 48 }
local DEEP = 53 -- B01 depth in studs (BuildDistrict TYPES)
-- parts that come and go together with an optional part (as BuildDistrict)
local PAIR: { [string]: string } = {
	BalconyRail = "Balcony", WashLine = "Wash", TankStand = "Tank", ShedRoof = "Shed", ShedDoor = "Shed",
	CanopyEdge = "Canopy", CanopyPosts = "Canopy", AwningPosts = "Awning", FlagPoles = "Flags", CourtCap = "CourtWall",
}

type Slot = { cf: CFrame, parent: Instance, deep: boolean }

local rng = Random.new(4207)

-- a building copy: repaint its recolourable looks, write a shop name, leave out some optional parts (as BuildDistrict)
local function dress(m: Model, paints: any, id: string)
	local pick: { [string]: Color3 } = {}
	for look, list in paints.PAINTS do
		local c = list[rng:NextInteger(1, #list)]
		pick[look] = Color3.fromRGB(c[1], c[2], c[3])
	end
	local wall = paints.PAINTS.wallA
	local wc = wall[rng:NextInteger(1, #wall)]
	pick.wallA = Color3.fromRGB(wc[1], wc[2], wc[3]); pick.wallB = pick.wallA
	local drop: { [string]: boolean } = {}
	for _, name in paints.OPTIONAL[id:sub(1, 3)] or {} do
		local root = PAIR[name] or name
		if drop[root] == nil then drop[root] = rng:NextNumber() > 0.6 end
	end
	for _, p in m:GetChildren() do
		if not p:IsA("BasePart") then continue end
		local root = PAIR[p.Name] or p.Name
		if drop[root] then p:Destroy() continue end
		local look = p:GetAttribute("Look")
		if typeof(look) == "string" and pick[look] then p.Color = pick[look] end
		if p.Name == "Sign" then
			local gui = Instance.new("SurfaceGui")
			gui.Face = Enum.NormalId.Front
			gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; gui.PixelsPerStud = 40
			gui.LightInfluence = 0.3; gui.MaxDistance = 300
			local t = Instance.new("TextLabel")
			t.Size = UDim2.fromScale(0.92, 0.78); t.Position = UDim2.fromScale(0.5, 0.5); t.AnchorPoint = Vector2.new(0.5, 0.5)
			t.BackgroundTransparency = 1; t.TextScaled = true; t.Font = Enum.Font.FredokaOne; t.TextColor3 = Color3.new(1, 1, 1)
			t.Text = paints.SIGNS[rng:NextInteger(1, #paints.SIGNS)]
			t.Parent = gui
			gui.Parent = p
		end
	end
end

-- widths for a run of `len` studs: 48s and 32s, random, always ending exactly (16 can never be filled)
local function widths(len: number, deepOk: boolean): { number }
	local out: { number } = {}
	local left = len
	while left > 0 do
		local can48 = deepOk and left >= 48 and (left - 48 == 0 or (left - 48 >= 32 and (left - 48) % 16 == 0))
		local can32 = left >= 32 and (left - 32 == 0 or (left - 32 >= 32 and (left - 32) % 16 == 0))
		local w: number
		if can48 and can32 then w = if rng:NextNumber() < 0.55 then 48 else 32
		elseif can48 then w = 48
		elseif can32 then w = 32
		else error("cannot fill " .. left) end
		table.insert(out, w)
		left -= w
	end
	return out
end

-- something other than the sea road itself stands in the strip a B01 would add behind a slot
local function blocked(slot: CFrame): boolean
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { Workspace:FindFirstChild("SeaFrontSlice") :: Instance, Workspace.Terrain }
	-- from 2 studs behind a B02's back to a B01's back, the slot's width less 1 stud each side
	local depth0, depth1 = FRONT + 48 + 2, FRONT + DEEP + 1
	local centre = slot * CFrame.new(0, 30, (depth0 + depth1) / 2)
	local hits = Workspace:GetPartBoundsInBox(centre, Vector3.new(SLOT - 2, 56, depth1 - depth0), params)
	for _, h in hits do
		if h.CanCollide or h.Transparency < 1 then return true end
	end
	return false
end

return function(): string
	local kit = ServerStorage:FindFirstChild("CityKit")
	assert(kit, "no ServerStorage.CityKit")
	local paints = require((ServerStorage :: any).Tools.CityPaints:Clone())
	local slice = Workspace:FindFirstChild("SeaFrontSlice")
	assert(slice, "no SeaFrontSlice")
	-- the slots: from the old K03 blocks, or (second run) from the buildings this tool placed, found again from the road
	-- piece each stands beside (slot = road piece frame, its front line where the building's front is)
	local slots: { Slot } = {}
	local olds: { Model } = {}
	for _, d in slice:GetDescendants() do
		if d:IsA("Model") and (d.Name == "K03_Apartment" or d:GetAttribute("SeaFront")) then table.insert(olds, d) end
	end
	if #olds == 0 then return "nothing to do: no K03 and no SeaFront buildings in SeaFrontSlice" end
	local pieces: { CFrame } = {}
	for _, r in (slice:FindFirstChild("Road") :: Instance):GetChildren() do
		if r:IsA("Model") and r:GetAttribute("Index") then table.insert(pieces, r:GetPivot()) end
	end
	for _, m in olds do
		local cf: CFrame
		if m.Name == "K03_Apartment" then
			cf = m:GetPivot()
		else
			local front = m:GetPivot().Position
			local best, bd = nil :: CFrame?, math.huge
			for _, p in pieces do
				local lp = p:PointToObjectSpace(front)
				if math.abs(lp.Z) <= 32.5 and lp.X > 0 and math.abs(lp.Z) < bd then best, bd = p, math.abs(lp.Z) end
			end
			assert(best, "no road piece beside " .. m:GetFullName())
			local lp = (best :: CFrame):PointToObjectSpace(front)
			local f = (best :: CFrame) * CFrame.new(lp.X - FRONT, 0, 0) * CFrame.Angles(0, math.rad(90), 0)
			cf = f - Vector3.new(0, f.Position.Y - m:GetPivot().Position.Y, 0)
		end
		local dup = false
		for _, s in slots do
			if (s.cf.Position - cf.Position).Magnitude < 2 then dup = true break end
		end
		if not dup then table.insert(slots, { cf = cf, parent = m.Parent :: Instance, deep = true }) end
	end
	for _, m in olds do m:Destroy() end
	for _, s in slots do s.deep = not blocked(s.cf) end -- after the old blocks are gone

	-- chain slots into runs: the next slot starts where this one ends, turned at most 4 degrees (the bay's bends are 3),
	-- with the same room behind (a slot with a district behind it starts a B02-only run of its own)
	local COS4 = math.cos(math.rad(4))
	local function nextOf(s: Slot): Slot?
		local want = s.cf * CFrame.new(SLOT, 0, 0)
		for _, o in slots do
			if o ~= s and o.parent == s.parent and o.deep == s.deep and (o.cf.Position - want.Position).Magnitude < 8
				and o.cf.LookVector:Dot(want.LookVector) > COS4 then return o end
		end
		return nil
	end
	local hasPrev: { [Slot]: boolean } = {}
	for _, s in slots do
		local n = nextOf(s)
		if n then hasPrev[n] = true end
	end
	local runs: { { Slot } } = {}
	for _, s in slots do
		if not hasPrev[s] then
			local run = { s }
			local cur = nextOf(s)
			while cur do table.insert(run, cur); cur = nextOf(cur) end
			table.insert(runs, run)
		end
	end
	table.sort(runs, function(a, b) return a[1].cf.X < b[1].cf.X end)

	local placed, n01, n02 = 0, 0, 0
	local tops: { { pos: Vector3, top: number } } = {}
	for _, run in runs do
		local deepOk = run[1].deep
		local parent = run[1].parent -- the run keeps its folder (City, or Landmarks.StanleyCove)
		local slotsCf: { CFrame } = {}
		for _, s in run do
			table.insert(slotsCf, s.cf)
		end
		local slots = slotsCf
		local along = -SLOT / 2 -- from the run's start edge, in the first slot's frame
		for _, w in widths(SLOT * #slots, deepOk) do
			local centre = along + w / 2
			local k = math.clamp(math.floor((centre + SLOT / 2) / SLOT), 0, #slots - 1)
			local cf = slots[k + 1] * CFrame.new(centre - k * SLOT, 0, FRONT)
			local list = if w == 48 then B01.ids else B02.ids
			local id = list[rng:NextInteger(1, #list)]
			local m = (kit:FindFirstChild(id) :: Model):Clone()
			m:PivotTo(cf)
			dress(m, paints, id)
			m:SetAttribute("SeaFront", true)
			local walls = m:FindFirstChild("Walls")
			if walls and walls:IsA("BasePart") then
				table.insert(tops, { pos = cf.Position, top = walls.Position.Y + walls.Size.Y / 2 })
			end
			m.Parent = parent
			placed += 1
			if w == 48 then n01 += 1 else n02 += 1 end
			along += w
		end
	end

	-- bend fillers: no taller than the lower building beside them
	local cut = 0
	for _, d in slice:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "Facade" then
			local near: { number } = {}
			for _, t in tops do
				if (Vector3.new(t.pos.X, 0, t.pos.Z) - Vector3.new(d.Position.X, 0, d.Position.Z)).Magnitude < 60 then
					table.insert(near, t.top)
				end
			end
			if #near > 0 then
				table.sort(near)
				local bottom = d.Position.Y - d.Size.Y / 2
				local h = math.clamp(near[1] - bottom - 1, 4, 60) -- 60 = BuildSeaFront's height
				if math.abs(h - d.Size.Y) > 0.01 then
					local cf = d.CFrame
					d.Size = Vector3.new(d.Size.X, h, d.Size.Z)
					d.CFrame = cf + Vector3.new(0, bottom + h / 2 - cf.Position.Y, 0) -- same bottom, same turn
					cut += 1
				end
			end
		end
	end
	return string.format("%d slots (from %d old models) filled with %d buildings (%d B01, %d B02) in %d runs; %d bend fillers resized",
		#slots, #olds, placed, n01, n02, #runs, cut)
end
