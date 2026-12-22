--!strict
-- PaintService (server): the paint shop, a coin sink after the cars. Looks only, never pay-to-win.
-- The client sends { action, id } on the "Paint" remote, always about the vehicle the player drives now (data.taxi):
--   buy   a coin paint (Shared.PaintConfig) for this vehicle, once (price x the vehicle's fare); it is put on at once
--   use   a paint this vehicle already has, a Paint Studio paint (Pass_PaintStudio), or "Factory" (the model's own look)
--   glow  underglow on/off for this vehicle (Pass_PaintStudio): one PointLight under the hull
--   flame the turbo flame colour (Pass_TurboFlames), for every vehicle
-- Saved in the profile as data.paints = { [vehicleId] = { on, have = { [paintId] = true }, glow }, flame = id }.
-- Mirrored for the client as player attributes "Paints" (JSON) and "Flame" ("Fire" unless the pass is owned).
-- The paint is set on the server copy in Workspace.PlayerTaxis, so everyone sees it, on every spawn.
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PaintConfig = require(ReplicatedStorage.Shared.PaintConfig)
local TaxiConfig = require(ReplicatedStorage.Shared.TaxiConfig)
local RemoteGuard = require(script.Parent.Parent.Lib.RemoteGuard)
local PlayerData = require(script.Parent.PlayerData)

local PaintService = {}
local remote: RemoteEvent

local function studio(player: Player): boolean return player:GetAttribute("Pass_PaintStudio") == true end
local function flames(player: Player): boolean return player:GetAttribute("Pass_TurboFlames") == true end
-- Starter Pack, or the paint's own unlock attribute (Friend Yellow: FriendGift)
local function starter(player: Player, p: PaintConfig.Paint?): boolean return player:GetAttribute(if p and p.unlock then p.unlock else "Starter") == true end
local function flameOk(player: Player, id: any): boolean return flames(player) or (id == "Green" and starter(player)) end

local function paints(data: { [string]: any }): { [string]: any }
	if type(data.paints) ~= "table" then data.paints = {} end
	return data.paints
end

local function entry(data: { [string]: any }, vehicle: string): { [string]: any }
	local all = paints(data)
	if type(all[vehicle]) ~= "table" then all[vehicle] = { have = {} } end
	return all[vehicle]
end

-- paint one vehicle model; the factory look of each painted part is kept in attributes so "Factory" can put it back
local function apply(model: Model, e: { [string]: any }?, studioOk: boolean, starterOk: boolean)
	local p = if e then PaintConfig.paint(e.on) else nil
	if p and ((p.studio and not studioOk) or (p.starter and not starterOk)) then p = nil end
	local ref = model:FindFirstChild("Paint") or model:FindFirstChild("Body")
	local refColor = if ref and ref:IsA("BasePart") then (ref:GetAttribute("FactoryColor") or ref.Color) else nil
	for _, d in model:GetDescendants() do
		if not d:IsA("BasePart") then continue end
		-- a roof the same colour as the body is a body panel too (most cars); a black roof stays black
		if d:GetAttribute("FactoryColor") == nil and (PaintConfig.PARTS[d.Name] or (d.Name == "Roof" and d.Color == refColor)) then
			d:SetAttribute("FactoryColor", d.Color)
			d:SetAttribute("FactoryMat", d.Material.Name)
			d:SetAttribute("FactoryRefl", d.Reflectance)
		end
		local fc = d:GetAttribute("FactoryColor")
		if typeof(fc) ~= "Color3" then continue end
		local mat = (Enum.Material :: any)[d:GetAttribute("FactoryMat")] :: Enum.Material
		local refl = d:GetAttribute("FactoryRefl") :: number
		d.Color = if p then p.color else fc
		d.Material = if p and p.material then p.material else mat
		d.Reflectance = if p and p.reflect then p.reflect else refl
	end
	local hull = model.PrimaryPart
	if not hull then return end
	local glow = hull:FindFirstChild("Underglow")
	if e and e.glow == true and studioOk then
		if not glow then
			glow = Instance.new("Attachment")
			glow.Name = "Underglow"
			glow.Position = Vector3.new(0, -hull.Size.Y / 2, 0)
			local light = Instance.new("PointLight")
			light.Range = 9; light.Brightness = 3; light.Shadows = false
			light.Parent = glow
			glow.Parent = hull
		end
		((glow :: Instance):FindFirstChildOfClass("PointLight") :: PointLight).Color = if p then p.color else Color3.fromRGB(0, 190, 200)
	elseif glow then
		glow:Destroy()
	end
end

local function taxiOf(player: Player): Model?
	local folder = Workspace:FindFirstChild("PlayerTaxis")
	if not folder then return nil end
	for _, m in folder:GetChildren() do
		if m:IsA("Model") and m:GetAttribute("Owner") == player.UserId then return m end
	end
	return nil
end

local function refresh(player: Player)
	local data = PlayerData.Get(player)
	if not data then return end
	local all = paints(data)
	player:SetAttribute("Paints", HttpService:JSONEncode(all))
	player:SetAttribute("Flame", if flameOk(player, all.flame) and type(all.flame) == "string" then all.flame else "Fire")
	local m = taxiOf(player)
	local e = all[data.taxi]
	if m then apply(m, e, studio(player), starter(player, if type(e) == "table" then PaintConfig.paint(e.on) else nil)) end
end

local function reply(player: Player, msg: { [string]: any }) remote:FireClient(player, msg) end

local function handle(player: Player, msg: { [string]: any })
	local data = PlayerData.Get(player)
	if not data or type(data.taxi) ~= "string" or not data.taxis[data.taxi] then return end
	local e = entry(data, data.taxi)
	if type(e.have) ~= "table" then e.have = {} end
	local p = PaintConfig.paint(msg.id)
	if msg.action == "buy" then
		if not p or p.studio or p.starter then return end
		if e.have[p.id] then e.on = p.id
		elseif not PlayerData.Spend(player, PaintConfig.price(p, (TaxiConfig.taxi(data.taxi) or {} :: any).fare)) then reply(player, { type = "Result", ok = false, why = "coins" }) return
		else e.have[p.id] = true; e.on = p.id end
	elseif msg.action == "use" then
		if msg.id == "Factory" then e.on = nil
		elseif p and (e.have[p.id] or (p.studio and studio(player)) or (p.starter and starter(player, p))) then e.on = p.id
		else reply(player, { type = "Result", ok = false, why = if p and p.studio then "pass" elseif p and p.unlock then "friend" elseif p and p.starter then "starter" else "locked" }) return end
	elseif msg.action == "glow" then
		if not studio(player) then reply(player, { type = "Result", ok = false, why = "pass" }) return end
		e.glow = not (e.glow == true)
	elseif msg.action == "flame" then
		local ok = false
		for _, f in PaintConfig.FLAMES do if f.id == msg.id then ok = true end end
		if not ok then return end
		if not flameOk(player, msg.id) then reply(player, { type = "Result", ok = false, why = "pass" }) return end
		paints(data).flame = msg.id
	else
		return
	end
	refresh(player)
	reply(player, { type = "Result", ok = true, action = msg.action, id = msg.id })
end

function PaintService.Init()
	remote = Remotes.Init({ "Paint" }):FindFirstChild("Paint") :: RemoteEvent
end

function PaintService.Start()
	RemoteGuard.Bind(remote, {
		minInterval = 0.25,
		validate = function(_, msg: any)
			return type(msg) == "table" and RemoteGuard.IsString(msg.action, 10) and (msg.id == nil or RemoteGuard.IsString(msg.id, 20))
		end,
		handler = handle,
	})
	local function ready(player: Player)
		local t0 = os.clock()
		while not player:GetAttribute("DataLoaded") and os.clock() - t0 < 30 and player.Parent do task.wait(0.2) end
		if not player.Parent then return end
		refresh(player)
		-- a pass bought (or granted) mid-game unlocks at once (a new taxi is painted by ChildAdded below)
		for _, attr in { "Pass_PaintStudio", "Pass_TurboFlames", "Starter", "FriendGift" } do
			player:GetAttributeChangedSignal(attr):Connect(function() refresh(player) end)
		end
	end
	Players.PlayerAdded:Connect(ready)
	for _, p in Players:GetPlayers() do task.spawn(ready, p) end
	-- every new taxi (first spawn, respawn, showroom swap) gets its owner's paint
	task.spawn(function()
		local folder = Workspace:WaitForChild("PlayerTaxis", 60)
		if not folder then return end
		folder.ChildAdded:Connect(function(m: Instance)
			task.defer(function()
				local owner = Players:GetPlayerByUserId(m:GetAttribute("Owner") :: number? or 0)
				if owner and m.Parent then refresh(owner) end
			end)
		end)
	end)
end

return PaintService
