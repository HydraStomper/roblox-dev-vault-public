--!strict
-- TravelService (server, Free Roam): TRAVEL on the city map. The player picks one of Shared.TravelSpots; the server
-- moves them there, in their car if they are driving one (the same way TaxiService's tow moves a car: the server takes
-- the car's physics for a moment, moves it, and gives it back). Not while a passenger is boarding or riding, and not
-- more than once every COOLDOWN seconds. Fuel does not drain: TaxiService skips any jump over 200 studs.
-- Remote "Travel": client -> { spot = 1..#TravelSpots }   server -> { ok = true, name } | { ok = false, why = "busy"|"wait"|"error", wait? }
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local RoadSpec = require(ReplicatedStorage.Shared.RoadSpec)
local TravelSpots = require(ReplicatedStorage.Shared.TravelSpots)
local RemoteGuard = require(script.Parent.Parent.Lib.RemoteGuard)
local TaxiService = require(script.Parent.TaxiService)

local TravelService = {}
-- QuestService sets this: quest events (player, "travel", 1)
TravelService.onEvent = nil :: ((player: Player, kind: string, value: number) -> ())?
local COOLDOWN = 8
local ROADS = { K01 = true, K08 = true } -- straight road pieces only (no junctions, no bridge ramps)
local targets: { [number]: CFrame } = {}
local last: { [Player]: number } = {}
local remote: RemoteEvent

-- the road piece nearest to a point: a car stands on its driving lane, facing along the road
local function roadNear(p: Vector3, within: Instance): CFrame?
	local best, bestD = nil :: Model?, math.huge
	for _, d in within:GetDescendants() do
		if d:IsA("Model") and ROADS[d:GetAttribute("Kit") :: string] then
			local dist = (d:GetPivot().Position - p).Magnitude
			if dist < bestD then best, bestD = d, dist end
		end
	end
	if not best then return nil end
	local lane = if best:GetAttribute("Kit") == "K01" then RoadSpec.LANE_MID else 0
	return best:GetPivot() * CFrame.new(lane, 3.2, 0)
end

local function resolve(s: TravelSpots.Spot): CFrame?
	local within: Instance = if s.folder then Workspace:FindFirstChild(s.folder) or Workspace else Workspace
	if s.piece then
		local road = Workspace:FindFirstChild("SeaFrontSlice") and (Workspace :: any).SeaFrontSlice:FindFirstChild("Road")
		for _, m in (if road then road:GetChildren() else {}) do
			if m:GetAttribute("Index") == s.piece and m:IsA("Model") then return m:GetPivot() * CFrame.new(RoadSpec.LANE_MID, 3.2, 0) end
		end
		return nil
	end
	local at = s.point
	if s.kit then
		for _, d in Workspace:GetDescendants() do
			if d:IsA("Model") and d:GetAttribute("Kit") == s.kit then
				at = d:GetPivot().Position
				break
			end
		end
	end
	return if at then roadNear(at, within) else nil
end

local function vehicleOf(player: Player): Model?
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	local model = seat and seat.Parent
	if seat and seat.Name == "DriveSeat" and model and model:IsA("Model") and CollectionService:HasTag(model, "Vehicle") then return model end
	return nil
end

local function travel(player: Player, i: number)
	local now = os.clock()
	local cf = targets[i]
	local character = player.Character
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	if not cf or not character or not hum or hum.Health <= 0 then
		remote:FireClient(player, { ok = false, why = "error" })
		return
	end
	if TaxiService.Busy(player) then
		remote:FireClient(player, { ok = false, why = "busy" })
		return
	end
	local wait = COOLDOWN - (now - (last[player] or -math.huge))
	if wait > 0 then
		remote:FireClient(player, { ok = false, why = "wait", wait = math.ceil(wait) })
		return
	end
	last[player] = now
	pcall(function() player:RequestStreamAroundAsync(cf.Position, 5) end)
	local car = vehicleOf(player)
	local hull = car and car.PrimaryPart
	if car and hull then
		pcall(function() hull:SetNetworkOwner(nil) end)
		hull.AssemblyLinearVelocity = Vector3.zero
		hull.AssemblyAngularVelocity = Vector3.zero
		car:PivotTo(cf)
		task.wait(0.3)
		if vehicleOf(player) == car then pcall(function() hull:SetNetworkOwner(player) end) end
	else
		character:PivotTo(cf)
	end
	remote:FireClient(player, { ok = true, name = TravelSpots[i].name })
	if TravelService.onEvent then TravelService.onEvent(player, "travel", 1) end
end

function TravelService.Init()
	remote = Remotes.Init({ "Travel" }):FindFirstChild("Travel") :: RemoteEvent
end

function TravelService.Start()
	for i, s in TravelSpots do
		local cf = resolve(s)
		if cf then targets[i] = cf else warn("TravelService: no road for " .. s.name) end
	end
	RemoteGuard.Bind(remote, {
		minInterval = 1,
		validate = function(_, msg: any)
			return type(msg) == "table" and RemoteGuard.IsNumber(msg.spot, 1, #TravelSpots)
		end,
		handler = function(player: Player, msg: any)
			travel(player, math.floor(msg.spot))
		end,
	})
	Players.PlayerRemoving:Connect(function(p) last[p] = nil end)
end

return TravelService
