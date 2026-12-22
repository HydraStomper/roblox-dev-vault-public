--!strict
-- ShopService (server): the showroom. Buy a taxi with coins, choose which owned taxi to drive, buy turbo levels.
-- Every player has one taxi of their own (Workspace.PlayerTaxis), cloned from ServerStorage.Taxis, parked on the
-- road beside them; only its owner can drive it. Players spawn on the Raml Station square (a SpawnLocation made
-- here from the slice's road pieces). Coins only, no Robux: the showroom never shows a purchase prompt.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local TaxiConfig = require(ReplicatedStorage.Shared.TaxiConfig)
local RoadSpec = require(ReplicatedStorage.Shared.RoadSpec)
local RemoteGuard = require(script.Parent.Parent.Lib.RemoteGuard)
local PlayerData = require(script.Parent.PlayerData)

local ShopService = {}
local remote: RemoteEvent
local folder: Folder
local owned: { [Player]: Model } = {}
local pieces: { [number]: CFrame } = {}
local HOME_PIECE = 22 -- just past Raml Station: where new players start and taxis appear when far from the road

local function scan()
	local road = Workspace:FindFirstChild("SeaFrontSlice") and (Workspace :: any).SeaFrontSlice:FindFirstChild("Road")
	if not road then return end
	for _, m in road:GetChildren() do
		local i = m:GetAttribute("Index")
		if typeof(i) == "number" and m:IsA("Model") then pieces[i] = m:GetPivot() end
	end
end

-- the city-side kerb lane of the road piece nearest to a point (that side drives toward the piece's -Z). The kerb
-- lane, x = 24, stays free of traffic (TrafficService uses the lanes beside the median), so a parked taxi is safe.
local function laneNear(pos: Vector3): CFrame
	local best, bd = pieces[HOME_PIECE], math.huge
	for i, cf in pieces do
		if i >= 3 and i <= 43 then
			local d = (cf.Position - pos).Magnitude
			if d < bd then best, bd = cf, d end
		end
	end
	if bd > 400 then best = pieces[HOME_PIECE] end
	return best * CFrame.new(RoadSpec.LANE_OUTER, 2.5, 0)
end

local function reply(player: Player, msg: { [string]: any })
	remote:FireClient(player, msg)
end

-- a pass taxi (Gold VIP) is owned while MonetizationService sets Pass_<key>; coin taxis are in the saved list
local function owns(player: Player, data: any, info: TaxiConfig.Taxi): boolean
	if info.pass then return player:GetAttribute("Pass_" .. info.pass) == true end
	return data.taxis[info.id] == true
end

local function spawnTaxi(player: Player, sit: boolean)
	local data = PlayerData.Get(player)
	if not data then return end
	local info = TaxiConfig.taxi(data.taxi)
	if info and info.pass and not owns(player, data, info) then info = TaxiConfig.taxi("ClassicSaloon") end
	local template = info and (ServerStorage.Taxis:FindFirstChild(info.id) or ServerStorage.Bikes:FindFirstChild(info.id))
	if not info or not template or not template:IsA("Model") then return end
	local old = owned[player]
	if old then
		-- unparent first, destroy a moment later: VehicleService's "driver left" handler still needs its PrimaryPart
		old.Parent = nil
		task.delay(1, function() old:Destroy() end)
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local at = laneNear(if root and root:IsA("BasePart") then root.Position else pieces[HOME_PIECE].Position)
	local m = template:Clone()
	m.Name = player.Name .. "_Taxi"
	m:SetAttribute("Owner", player.UserId)
	m:SetAttribute("FareBonus", info.fare)
	m:SetAttribute("Fuel", 1)
	m:SetAttribute("Config", info.config)
	m:SetAttribute("TaxiId", info.id) -- the showroom's DRIVING check (two taxis can share a Config)
	m:PivotTo(at)
	m.Parent = folder
	owned[player] = m
	-- only the owner may drive it
	local seat = m:FindFirstChild("DriveSeat")
	if seat and seat:IsA("VehicleSeat") then
		-- GET IN: the seat sits inside the car's solid body, so walking into it never seats anyone. A prompt does it
		-- (a big button on a phone, E on a keyboard); only the owner can use it, and it hides while someone drives.
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "GetIn"
		prompt.ActionText = "Get in"
		prompt.ObjectText = "Your taxi"
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 16
		prompt.RequiresLineOfSight = false
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
		prompt.Parent = seat
		prompt.Triggered:Connect(function(who: Player)
			if who ~= player or seat.Occupant then return end
			local c = player.Character
			local hum = c and c:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then
				if hum.Sit then hum.Sit = false end
				seat:Sit(hum)
			end
		end)
		seat:GetPropertyChangedSignal("Occupant"):Connect(function()
			local hum = seat.Occupant
			local who = hum and Players:GetPlayerFromCharacter(hum.Parent)
			if hum and who ~= player then task.defer(function() hum.Sit = false end) end
			prompt.Enabled = hum == nil
		end)
		if sit and character then
			local hum = character:FindFirstChildOfClass("Humanoid")
			if hum then task.delay(0.3, function() if seat.Parent then seat:Sit(hum) end end) end
		end
	end
end

-- a fresh taxi parked beside the player (admin panel; also used when a taxi is lost)
function ShopService.Respawn(player: Player)
	spawnTaxi(player, false)
end

local function handle(player: Player, msg: { [string]: any })
	local data = PlayerData.Get(player)
	if not data then return end
	if msg.action == "buy" then
		local info = TaxiConfig.taxi(msg.id)
		if not info or info.pass then return end
		if data.taxis[info.id] then reply(player, { type = "Result", ok = false, why = "owned" }) return end
		if not PlayerData.Spend(player, info.price) then reply(player, { type = "Result", ok = false, why = "coins" }) return end
		PlayerData.GiveTaxi(player, info.id)
		PlayerData.Set(player, "taxi", info.id)
		reply(player, { type = "Result", ok = true, action = "buy", id = info.id })
	elseif msg.action == "drive" then
		local info = TaxiConfig.taxi(msg.id)
		if not info or not owns(player, data, info) then return end
		-- PlayerData resets a saved taxi missing from the list on load; the pass check above still gates it
		if info.pass then PlayerData.GiveTaxi(player, info.id) end
		PlayerData.Set(player, "taxi", info.id)
		spawnTaxi(player, true)
		reply(player, { type = "Result", ok = true, action = "drive", id = info.id })
	elseif msg.action == "turbo" then
		local level = data.turbo :: number
		local price = TaxiConfig.TURBO_PRICES[level + 1]
		if not price then reply(player, { type = "Result", ok = false, why = "max" }) return end
		if not PlayerData.Spend(player, price) then reply(player, { type = "Result", ok = false, why = "coins" }) return end
		PlayerData.Set(player, "turbo", level + 1)
		reply(player, { type = "Result", ok = true, action = "turbo", level = level + 1 })
	end
end

function ShopService.Init()
	remote = Remotes.Init({ "Shop" }):FindFirstChild("Shop") :: RemoteEvent
	folder = Instance.new("Folder")
	folder.Name = "PlayerTaxis"
	folder.Parent = Workspace
end

function ShopService.Start()
	scan()
	-- spawn on the Raml Station square; the old test spawn is switched off
	local old = Workspace:FindFirstChild("SpawnLocation")
	if old and old:IsA("SpawnLocation") then old.Enabled = false end
	if pieces[21] then
		local s = Instance.new("SpawnLocation")
		s.Name = "SquareSpawn"
		s.Size = Vector3.new(10, 1, 10)
		s.CFrame = pieces[21] * CFrame.new(58, 0.2, 20)
		s.Anchored = true; s.CanCollide = false; s.CanQuery = false; s.Transparency = 1; s.Duration = 0
		local decal = s:FindFirstChildOfClass("Decal")
		if decal then decal:Destroy() end
		s.Parent = Workspace
	end
	RemoteGuard.Bind(remote, {
		minInterval = 0.4,
		validate = function(_, msg: any)
			return type(msg) == "table" and RemoteGuard.IsString(msg.action, 10) and (msg.id == nil or RemoteGuard.IsString(msg.id, 30))
		end,
		handler = handle,
	})
	local function ready(player: Player)
		-- once the data is in and the character stands on the square, park their taxi on the road beside them
		local t0 = os.clock()
		while not player:GetAttribute("DataLoaded") and os.clock() - t0 < 30 and player.Parent do task.wait(0.2) end
		if not player.Parent then return end
		if not player.Character then player.CharacterAdded:Wait() end
		task.wait(1)
		spawnTaxi(player, true) -- first minute: seated in the taxi on join, driving within seconds
	end
	Players.PlayerAdded:Connect(ready)
	for _, p in Players:GetPlayers() do task.spawn(ready, p) end
	Players.PlayerRemoving:Connect(function(p)
		local m = owned[p]
		if m then m:Destroy() end
		owned[p] = nil
	end)
	-- a taxi that fell out of the world (or lost its body) is parked again beside its owner
	task.spawn(function()
		while true do
			task.wait(2)
			for player, m in owned do
				local pp = m.Parent and m.PrimaryPart
				if player.Parent and (not pp or pp.Position.Y < -40) then
					local seat = m:FindFirstChild("DriveSeat")
					local hum = seat and seat:IsA("VehicleSeat") and seat.Occupant
					if hum then hum.Sit = false end
					spawnTaxi(player, false)
				end
			end
		end
	end)
end

return ShopService
