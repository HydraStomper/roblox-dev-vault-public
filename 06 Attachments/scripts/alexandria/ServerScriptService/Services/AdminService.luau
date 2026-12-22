--!strict
-- AdminService (server, every mode): the owner's test panel. Only the user ids in ADMINS (and anyone in Studio)
-- get the player attribute IsAdmin, and the server checks the id again on every action, so a client can never
-- use it by faking the attribute. A player who used any action gets the attribute AdminTouched: their scores
-- from then on never go on a public best list (Bike and Racing check it).
-- Other services add their own buttons with AdminService.Register(id, label, fn) in Init; the client asks for the
-- list. Remote "Admin": client -> { action = id } ; server -> { type = "List", actions } | { type = "Done", text }.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlaceConfig = require(ReplicatedStorage.Shared.PlaceConfig)
local TaxiConfig = require(ReplicatedStorage.Shared.TaxiConfig)
local RoadSpec = require(ReplicatedStorage.Shared.RoadSpec)
local RemoteGuard = require(script.Parent.Parent.Lib.RemoteGuard)
local PlayerData = require(script.Parent.PlayerData)

local AdminService = {}
local ADMINS: { [number]: boolean } = { [0] = true } -- replace 0 with your Roblox user id; add more ids for other admins
type Action = { id: string, label: string, fn: (Player) -> string? }
local actions: { Action } = {}
local byId: { [string]: Action } = {}
local remote: RemoteEvent

local function isAdmin(player: Player): boolean
	return ADMINS[player.UserId] == true or RunService:IsStudio()
end

-- add a button; fn returns the short text shown after it ran
function AdminService.Register(id: string, label: string, fn: (Player) -> string?)
	if byId[id] then return end
	local a = { id = id, label = label, fn = fn }
	table.insert(actions, a)
	byId[id] = a
end

local function taxiOf(player: Player): Model?
	local f = Workspace:FindFirstChild("PlayerTaxis")
	local m = f and f:FindFirstChild(player.Name .. "_Taxi")
	return if m and m:IsA("Model") then m else nil
end

-- stand the player (or their taxi, if they are driving) on road piece i of the slice
local function goTo(player: Player, index: number): string
	local slice = Workspace:FindFirstChild("SeaFrontSlice")
	local road = slice and slice:FindFirstChild("Road")
	local piece: Model? = nil
	if road then
		for _, m in road:GetChildren() do
			if m:IsA("Model") and m:GetAttribute("Index") == index then piece = m end
		end
	end
	if not piece then return "No road here" end
	local at = piece:GetPivot() * CFrame.new(RoadSpec.LANE_OUTER, 4, 0)
	local taxi = taxiOf(player)
	local seat = taxi and taxi:FindFirstChild("DriveSeat")
	local character = player.Character
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	if taxi and seat and seat:IsA("VehicleSeat") and hum and seat.Occupant == hum then
		taxi:PivotTo(at)
		for _, p in taxi:GetDescendants() do
			if p:IsA("BasePart") then p.AssemblyLinearVelocity = Vector3.zero; p.AssemblyAngularVelocity = Vector3.zero end
		end
	elseif character then
		character:PivotTo(at * CFrame.new(0, 2, 0))
	end
	return "Moved"
end

local function builtIns()
	AdminService.Register("coins", "+1000 COINS", function(p)
		PlayerData.AddCoins(p, 1000)
		return "+1000 coins"
	end)
	AdminService.Register("nocoins", "COINS TO 0", function(p)
		PlayerData.AddCoins(p, -PlayerData.Coins(p))
		return "Coins are 0"
	end)
	AdminService.Register("tutorial", "RESET TUTORIAL", function(p)
		PlayerData.Set(p, "tutorial", false)
		return "Tutorial shows next join"
	end)
	if PlaceConfig.runs("ShopService") then
		AdminService.Register("fuel", "FILL FUEL", function(p)
			local t = taxiOf(p)
			if not t then return "No taxi" end
			t:SetAttribute("Fuel", 1)
			return "Tank full"
		end)
		AdminService.Register("taxis", "ALL TAXIS", function(p)
			for _, info in TaxiConfig.TAXIS do PlayerData.GiveTaxi(p, info.id) end
			return "All taxis yours"
		end)
		AdminService.Register("turbo", "MAX TURBO", function(p)
			PlayerData.Set(p, "turbo", #TaxiConfig.TURBO_PRICES)
			return "Turbo maxed"
		end)
		AdminService.Register("newtaxi", "NEW TAXI", function(p)
			local ok, Shop = pcall(require, script.Parent:FindFirstChild("ShopService") :: ModuleScript)
			if ok and Shop.Respawn then Shop.Respawn(p) return "New taxi parked" end
			return "No showroom here"
		end)
		AdminService.Register("go_fort", "GO: FORT", function(p) return goTo(p, 4) end)
		AdminService.Register("go_raml", "GO: RAML", function(p) return goTo(p, 21) end)
		AdminService.Register("go_end", "GO: FAR END", function(p) return goTo(p, 40) end)
	end
end

function AdminService.Init()
	remote = Remotes.Init({ "Admin" }):FindFirstChild("Admin") :: RemoteEvent
	builtIns()
end

function AdminService.Start()
	local function join(p: Player)
		if isAdmin(p) then p:SetAttribute("IsAdmin", true) end
	end
	Players.PlayerAdded:Connect(join)
	for _, p in Players:GetPlayers() do join(p) end
	RemoteGuard.Bind(remote, {
		minInterval = 0.25,
		validate = function(player: Player, msg: any)
			return isAdmin(player) and type(msg) == "table" and RemoteGuard.IsString(msg.action, 30)
		end,
		handler = function(player: Player, msg: any)
			if msg.action == "list" then
				local list = {}
				for _, a in actions do table.insert(list, { id = a.id, label = a.label }) end
				remote:FireClient(player, { type = "List", actions = list })
				return
			end
			local a = byId[msg.action]
			if not a then return end
			player:SetAttribute("AdminTouched", true)
			local ok, text = pcall(a.fn, player)
			remote:FireClient(player, { type = "Done", text = if ok then (text or "Done") else "Failed" })
			if not ok then warn("[Admin]", a.id, text) end
		end,
	})
end

return AdminService
