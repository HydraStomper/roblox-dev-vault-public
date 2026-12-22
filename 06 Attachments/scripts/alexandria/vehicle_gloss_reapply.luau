--!strict
-- Alexandria models overhaul (2026-11-20): one execute_luau call that re-applies the gloss step on top of the saved
-- v348 look (wheels, trims, SurfaceAppearances already there). Safe to run twice. Run it, then save at once.
-- Why: Roblox ignores Roughness/Metalness maps without a ColorMap, and a ColorMap hides part Color, so each SA gets a
-- white ColorMap tinted by SA.Color, and PaintSync keeps SA.Color = part Color when PaintService repaints.
local WHITE = "rbxassetid://97262955336207"
local R008 = "rbxassetid://120308292605030"
local PAINT = { Body = true, Paint = true, SteerPaint = true, Pillars = true, Mirrors = true, SeaStripe = true, Stripe = true, Indicators = true }
local SYNC = [[--!strict
-- PaintSync (models-overhaul, 2026-11-20): a SurfaceAppearance with a ColorMap ignores the part's Color, so copy
-- Color into SurfaceAppearance.Color, now and whenever it changes (PaintService paints part Color as before).
for _, p in script.Parent:GetDescendants() do
	if p:IsA("BasePart") then
		local sa = p:FindFirstChildOfClass("SurfaceAppearance")
		if sa then
			sa.Color = p.Color
			p:GetPropertyChangedSignal("Color"):Connect(function() sa.Color = p.Color end)
		end
	end
end
]]

local SS, RS = game:GetService("ServerStorage"), game:GetService("ReplicatedStorage")
-- 2026-11-20 owner brief "bright, chunky, glossy": chunky 5-spoke wheel set (alexandria_wheels_v4.py) and a bold
-- factory colour on the beige Sport600 (part Color is the factory colour PaintService resets to)
local WHEELS = game:GetService("InsertService"):LoadAsset(116712247032671)
local function wheel(n: string): MeshPart
	local m = WHEELS:FindFirstChild(n, true)
	assert(m and m:IsA("MeshPart"), "wheel set lacks " .. n)
	return m
end
local BIKE_RED = Color3.fromRGB(230, 45, 45)
local models = {
	SS.Taxis.ClassicSaloon, SS.TestVehicles.Taxi_ClassicSaloon, RS.TaxiModels.ClassicSaloon,
	SS.Bikes.Sport600, SS.TestVehicles.Sport600, RS.TaxiModels.Sport600,
}
local report = {}
for _, m in models do
	local n = 0
	local bike = m:FindFirstChild("TyreF") ~= nil
	local ref = (m.PrimaryPart or m:FindFirstChild("Body") or m:FindFirstChild("Paint")) :: BasePart
	for _, p in m:GetDescendants() do
		if not p:IsA("MeshPart") then continue end
		if p.Name:match("^Tyre") or p.Name:match("^Rim") then -- same Size and CFrame, so the rig is untouched
			local size, cf = p.Size, p.CFrame
			local name
			if bike then name = if p.Name:match("^Tyre") then "BikeTyre" else "BikeRim"
			elseif p.Name:match("^Tyre") then name = "CarTyre"
			else -- the glTF import mirrors x: CarRimP faces part -X
				local outward = ref.CFrame:VectorToObjectSpace(p.Position - ref.Position).X
				local localX = ref.CFrame:VectorToObjectSpace(p.CFrame.XVector).X
				name = if outward * localX > 0 then "CarRimN" else "CarRimP"
			end
			p:ApplyMesh(wheel(name)); p.Size = size; p.CFrame = cf
		end
		if bike and (p.Name == "Paint" or p.Name == "SteerPaint") then p.Color = BIKE_RED end
		if bike and p.Name == "Stripe" then p.Color = Color3.fromRGB(245, 245, 245) end
		local sa = p:FindFirstChildOfClass("SurfaceAppearance")
		if sa then
			sa.ColorMap = WHITE; sa.Color = p.Color; n += 1
			if PAINT[p.Name] then sa.RoughnessMap = R008 end
		end
		if p.Name == "Glass" then p.Transparency = 0.2; p.Color = Color3.fromRGB(32, 44, 54) end
	end
	if not m:FindFirstChild("PaintSync") then
		local s = Instance.new("Script"); s.Name = "PaintSync"; s.Source = SYNC; s.Parent = m
	end
	table.insert(report, m:GetFullName() .. " SA=" .. n)
	task.wait()
end
WHEELS:Destroy()
for _, n in { "MO_Review" } do local f = workspace:FindFirstChild(n); if f then f:Destroy() end end
local src = SS:FindFirstChild("MO_Src"); if src then src:Destroy() end -- temporary asset copies, no longer needed
workspace:SetAttribute("Mode", "Lobby")
return table.concat(report, "\n")
