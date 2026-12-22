--!strict
-- BuildTramRoad (edit-time tool): the tram road, District R's avenue from the sea road at Raml Square (piece 22) straight
-- inland to the canal road. Two tracks (standard gauge, one in each lane) set into the road, and tram stops: the approved
-- L07 shelter on the pavement, a pair half way (outside Main Station) and one at each end, each facing the road.
-- Frame: the entry piece's (as BuildDistrict's District R): u inland, v west. Lanes at v = +-7 (street kit), the pavement's
-- road edge at |v| 14. The folder's attributes Start / Finish are the tracks' ends (for a tram later) and Lanes the
-- lane offsets.
-- Run after BuildDistrict("R"). A second run replaces Workspace.TramRoad.
-- Command bar: print(require(game.ServerStorage.Tools.BuildTramRoad:Clone())())
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local ENTRY = 22 -- District R's sea road piece
local U0, U1 = 50, 880 -- from just inside the avenue's mouth to the canal road's junction
local LANE = 7
local GAUGE = 5.74 -- 1.435 m
local RAIL_W, RAIL_H = 0.35, 0.08
local STEEL = Color3.fromRGB(172, 176, 184) -- light, so the tracks read on dark asphalt
-- shelters: u along the avenue, side (1 = west, -1 = east)
local STOPS = { { u = 150, side = -1 }, { u = 470, side = 1 }, { u = 470, side = -1 }, { u = 800, side = 1 } }

return function(): string
	local kit = ServerStorage:FindFirstChild("CityKit")
	assert(kit, "no ServerStorage.CityKit")
	local shelter = kit:FindFirstChild("L07_BusStop")
	assert(shelter and shelter:IsA("Model"), "no L07_BusStop template")
	local slice = Workspace:FindFirstChild("SeaFrontSlice")
	assert(slice and Workspace:FindFirstChild("District_R"), "build District R first")
	local cf: CFrame? = nil
	for _, r in (slice:FindFirstChild("Road") :: Instance):GetChildren() do
		if r:IsA("Model") and r:GetAttribute("Index") == ENTRY then cf = r:GetPivot() end
	end
	assert(cf, "no sea road piece " .. ENTRY)
	local D = (cf :: CFrame) - Vector3.new(0, (cf :: CFrame).Y, 0)
	local function at(u: number, v: number, y: number?): CFrame return D * CFrame.new(u, y or 0, v) end

	local old = Workspace:FindFirstChild("TramRoad")
	if old then old:Destroy() end
	local root = Instance.new("Folder")
	root.Name = "TramRoad"
	local rails = Instance.new("Folder"); rails.Name = "Rails"; rails.Parent = root
	local stops = Instance.new("Folder"); stops.Name = "Stops"; stops.Parent = root

	-- rails: four long strips flush with the road (no collision, no shadow)
	local len = U1 - U0
	local n = 0
	for _, lane in { -LANE, LANE } do
		for _, s in { -1, 1 } do
			local p = Instance.new("Part")
			p.Name = "Rail"
			p.Size = Vector3.new(len, RAIL_H, RAIL_W)
			-- the strip's long side along u (the frame's X)
			p.CFrame = at((U0 + U1) / 2, lane + s * GAUGE / 2, RAIL_H / 2 - 0.02)
			p.Color = STEEL; p.Material = Enum.Material.Metal
			p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
			p.Parent = rails
			n += 1
		end
	end
	-- shelters on the pavement, 2 studs back from the kerb, facing the road (the model faces its -Z)
	for _, st in STOPS do
		local m = shelter:Clone()
		m.Name = "TramStop"
		local v = st.side * 16.4
		m:PivotTo(at(st.u, v, 0.6) * CFrame.lookAt(Vector3.zero, Vector3.new(0, 0, -st.side)))
		m.Parent = stops
	end
	root:SetAttribute("Start", at(U0, 0).Position)
	root:SetAttribute("Finish", at(U1, 0).Position)
	root:SetAttribute("Lanes", Vector2.new(-LANE, LANE))
	root.Parent = Workspace
	return string.format("Tram road: %d rails of %.0f studs, %d stops", n, len, #STOPS)
end
