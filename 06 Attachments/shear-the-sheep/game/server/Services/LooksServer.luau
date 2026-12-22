--!strict
-- LooksServer: which hat, skin, wool pop, trail and paint a player has picked. In both places. Looks only: nothing here changes a number.
-- Picks are saved in the profile and shown to everyone through player attributes (Look<Category> = option id).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Signal = require(Shared:WaitForChild("Signal"))
local RemoteGuard = require(ServerScriptService:WaitForChild("Lib"):WaitForChild("RemoteGuard"))
local Progression = require(script.Parent.ProgressionServer)

local Looks = {}
Looks.Changed = Signal.new() -- (player, category)

local GOLD = ColorSequence.new(Color3.fromRGB(255, 214, 80))

local function owned(player: Player, cat: string, opt: any, index: number): boolean
	if index == 1 then return true end
	if opt.pass then
		local p = Progression.Passes[player.UserId]
		return p ~= nil and p[opt.pass] == true
	end
	-- lobby redesign (2026-11-09): each item is bought on its own in the Cosmetic Shop
	local d = Progression.Data(player)
	return d ~= nil and d.owned ~= nil and d.owned[cat .. ":" .. opt.id] == true
end

function Looks.Owns(player: Player, cat: string, id: string): boolean
	for i, o in Config.Looks[cat] or {} do
		if o.id == id then return owned(player, cat, o, i) end
	end
	return false
end

-- What a player shows in a category. A pick they no longer own falls back to the default. VIP wears the VIP hat until they pick another.
function Looks.Pick(player: Player, cat: string): any
	local list = Config.Looks[cat]
	local d = Progression.Data(player)
	local id = d and d.looks[cat]
	if id then
		for i, o in list do
			if o.id == id and owned(player, cat, o, i) then return o end
		end
	end
	local passes = Progression.Passes[player.UserId]
	if cat == "FarmerHats" and passes and passes.VIP then return Config.LookIndex.FarmerHats.VIP end
	return list[1]
end

local function publish(player: Player)
	for cat in Config.Looks do player:SetAttribute("Look" .. cat, Looks.Pick(player, cat).id) end
end

-- After a purchase or a pass check: anything that changed shows at once.
function Looks.Refresh(player: Player)
	publish(player)
	for cat in Config.Looks do Looks.Changed:Fire(player, cat) end
end

-- ---- wearing things
-- Class apron, then the class hat or the hat they picked. The rest of what a player carries is added by the run.
-- Everything is put on at normal size, then the whole player scales up, so gear sits right. extra is what the run adds: the basket on the back.
function Looks.Dress(player: Player, class: string?, extra: Instance?)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not char or not hum then return end
	local walk = hum.WalkSpeed -- ScaleTo scales it too, and walking speed is the game's number
	char:ScaleTo(1)
	for _, a in char:GetChildren() do
		if a:IsA("Accessory") and a:GetAttribute("StsGear") then a:Destroy() end
	end
	local assets = ReplicatedStorage:WaitForChild("Assets")
	local pick = Looks.Pick(player, "FarmerHats")
	local outfit = assets.ClassOutfits:FindFirstChild(class or player:GetAttribute("Class") or "Farmhand")
	for _, o in if outfit then outfit:GetChildren() else {} do
		if o:IsA("Accessory") and not (pick.hat and o.AccessoryType == Enum.AccessoryType.Hat) then Looks.Wear(hum, o) end
	end
	if pick.hat then Looks.Wear(hum, assets.CosmeticHats:FindFirstChild(pick.hat)) end
	Looks.Wear(hum, extra)
	char:ScaleTo(Config.PlayerScale)
	hum.WalkSpeed = if script.Parent:FindFirstChild("LobbyServer") then Config.BaseWalk else walk
end

function Looks.Wear(hum: Humanoid, a: Instance?)
	if not a then return end
	local c = a:Clone() :: Accessory
	c:SetAttribute("StsGear", true)
	hum:AddAccessory(c)
end

-- A tint needs a grey copy of the texture. Assets.PaintMaps holds one SurfaceAppearance per model. No colour means back to the plain texture.
function Looks.Paint(parts: { BasePart }, model: string, color: Color3?)
	local maps = ReplicatedStorage:WaitForChild("Assets"):FindFirstChild("PaintMaps")
	local map = maps and maps:FindFirstChild(model) :: SurfaceAppearance?
	for _, p in parts do
		local old = p:FindFirstChildOfClass("SurfaceAppearance")
		if old then old:Destroy() end
		if color and map then
			local sa = map:Clone()
			sa.Color = color
			sa.Parent = p
		end
	end
end

-- The main tool: its skin and its trail. Gold is kept for the two things that earn it, and a picked colour wins over it.
function Looks.Tool(player: Player, tool: Tool)
	local parts = {}
	for _, p in tool:GetChildren() do
		if p:IsA("MeshPart") then table.insert(parts, p) end
	end
	Looks.Paint(parts, tool.Name, Looks.Pick(player, "ToolSkins").color)
	local h = tool:FindFirstChild("Handle") :: BasePart?
	local old = h and h:FindFirstChild("ShearTrail")
	if old then old:Destroy() end
	if not h then return end
	local pick = Looks.Pick(player, "ShearTrails")
	local gold = tool.Name == "GoldenClipper" or player:GetAttribute("Class") == "GoldenFleece"
	local seq = pick.seq or (pick.color and ColorSequence.new(pick.color)) or (gold and GOLD) or nil
	if not seq then return end
	local a, b = h:FindFirstChild("TrailA") :: Attachment?, h:FindFirstChild("TrailB") :: Attachment?
	if not a or not b then
		a, b = Instance.new("Attachment"), Instance.new("Attachment");
		(a :: Attachment).Name, (b :: Attachment).Name = "TrailA", "TrailB";
		(a :: Attachment).Position, (b :: Attachment).Position = Vector3.new(0, 0.7, 0), Vector3.new(0, -0.7, 0);
		(a :: Attachment).Parent, (b :: Attachment).Parent = h, h
	end
	local t = Instance.new("Trail")
	t.Name = "ShearTrail"
	t.Attachment0, t.Attachment1 = a, b
	t.Lifetime = 0.25
	t.Color = seq
	t.Transparency = NumberSequence.new(0.2, 1)
	t.LightInfluence = 0
	t.Parent = h
end

function Looks.Init() end

function Looks.Start()
	local lobby = script.Parent:FindFirstChild("LobbyServer") ~= nil
	local function arrived(player: Player)
		publish(player)
		if lobby then
			local function dressSoon()
				task.wait(1)
				Looks.Dress(player)
			end
			if player.Character then task.spawn(dressSoon) end
			player.CharacterAdded:Connect(dressSoon)
		end
	end
	Progression.Loaded:Connect(arrived)
	for _, p in Players:GetPlayers() do
		if Progression.Data(p) then task.spawn(arrived, p) end
	end
	if lobby then
		Progression.ClassChanged:Connect(function(player: Player) Looks.Dress(player) end)
		Looks.Changed:Connect(function(player: Player, cat: string)
			if cat == "FarmerHats" then Looks.Dress(player) end
		end)
	end
	RemoteGuard.Bind(Remotes.Get("PickLook"), {
		minInterval = 0.15,
		validate = function(_, cat, id)
			return type(cat) == "string" and Config.LookIndex[cat] ~= nil and type(id) == "string" and Config.LookIndex[cat][id] ~= nil
		end,
		handler = function(player, cat, id)
			local d = Progression.Data(player)
			if not d then return end
			for i, o in Config.Looks[cat] do
				if o.id == id and owned(player, cat, o, i) then
					d.looks[cat] = id
					publish(player)
					Progression.Sync(player)
					Looks.Changed:Fire(player, cat)
				end
			end
		end,
	})
end

return Looks
