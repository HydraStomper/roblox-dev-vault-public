--!strict
-- CosmeticShopUI: lobby only (owner, 2026-11-09, reference 10 for layout). Step on the Barn's pad: the screen swishes to the shop's stall, where
-- the item turns slowly over the counter. Info on the left, the shop's chances on the right, arrows for the next item, the price at the bottom.
-- 6 items every 30 minutes; stock is for the whole server (ReplicatedStorage.CosmeticShop attributes, kept by CosmeticShopServer).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Store = require(Shared:WaitForChild("Store"))
local Kit = require(script.Parent.Kit)
local Notify = require(script.Parent.Notify)
local Scene = require(script.Parent.Scene)

local CosmeticShopUI = {}

local player = Players.LocalPlayer
local index = 1
local items: { string } = {}
local shown: Model? = nil
local spinConn: RBXScriptConnection? = nil
local play: (string, any) -> () = function() end

local SPARK = "rbxasset://textures/particles/sparkles_main.dds"

local function shop(): Instance?
	return ReplicatedStorage:FindFirstChild("CosmeticShop")
end

local function itemOf(key: string): (string, any)
	local cat, id = string.match(key, "^(%w+):(%w+)$")
	for _, o in Config.Looks[cat :: string] do
		if o.id == id then return cat :: string, o end
	end
	return cat :: string, nil
end

local function catDef(cat: string): any
	for _, c in Config.LookCategories do
		if c.id == cat then return c end
	end
	return Config.LookCategories[1]
end

local function fullName(cat: string, o: any): string
	return Config.LookName(cat, o)
end

local function left(key: string): number
	local s = shop()
	local v = s and s:GetAttribute("S_" .. string.gsub(key, ":", "_"))
	return if type(v) == "number" then v else 0
end

local function owned(key: string): boolean
	local p = Store.Profile
	return p.owned ~= nil and p.owned[key] == true
end

-- ---- the item on the counter
local function particles(parent: BasePart, fx: string?, color: ColorSequence?)
	if not fx and not color then return end
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = SPARK
	pe.LightEmission = 1
	pe.Rate = 8
	pe.Lifetime = NumberRange.new(0.8, 1.4)
	pe.Speed = NumberRange.new(1, 3)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	pe.Color = color or ColorSequence.new(Color3.new(1, 1, 1))
	if fx == "ember" then
		pe.Color = ColorSequence.new(Color3.fromRGB(255, 220, 90), Color3.fromRGB(255, 80, 20))
		pe.Acceleration = Vector3.new(0, 4, 0)
	elseif fx == "snow" then
		pe.Color = ColorSequence.new(Color3.new(1, 1, 1))
		pe.Acceleration = Vector3.new(0, -2, 0)
	elseif fx == "glow" then
		local l = Instance.new("PointLight")
		l.Range = 10
		l.Brightness = 2
		l.Color = Color3.fromRGB(80, 255, 140)
		l.Parent = parent
	elseif fx == "stars" then
		pe.Rate = 14
	end
	pe.Parent = parent
end

local function paint(m: Model, mapName: string, color: Color3?, skip: string?)
	local map = ReplicatedStorage.Assets.ShopDisplay.PaintMaps:FindFirstChild(mapName) :: SurfaceAppearance?
	if not color or not map then return end
	for _, p in m:GetDescendants() do
		if p:IsA("MeshPart") and not (skip and string.find(p.Name, skip)) then
			local sa = map:Clone()
			sa.Color = color
			sa.Parent = p
		end
	end
end

local function model(cat: string, o: any): Model?
	local lib = ReplicatedStorage.Assets.ShopDisplay
	local m: Model?
	if cat == "ToolSkins" or cat == "ShearTrails" then
		m = lib.Shears:Clone()
		if cat == "ToolSkins" then paint(m :: Model, "SteelShears", o.color) end
		;(m :: Model):ScaleTo(1.25)
	elseif cat == "WagonPaints" then
		m = lib.Tractor:Clone()
		paint(m :: Model, "FarmTractor", o.color, "Wheel")
		;(m :: Model):ScaleTo(0.55)
	elseif cat == "WoolPops" then
		m = lib.WoolBall:Clone()
		;(m :: Model):ScaleTo(2.6)
	elseif cat == "FarmerHats" then
		local acc = ReplicatedStorage.Assets.CosmeticHats:FindFirstChild(o.hat)
		local h = acc and acc:FindFirstChild("Handle") :: BasePart?
		if h then
			local mm = Instance.new("Model")
			local c = h:Clone()
			for _, d in c:GetChildren() do
				if d:IsA("Attachment") or d:IsA("Weld") or d:IsA("WeldConstraint") then d:Destroy() end
			end
			c.Anchored = true
			c.Parent = mm
			mm.PrimaryPart = c
			mm:ScaleTo(2.4)
			m = mm
		end
	end
	if not m then return nil end
	for _, p in (m :: Model):GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
		end
	end
	return m
end

local function clearShown()
	if spinConn then
		spinConn:Disconnect()
		spinConn = nil
	end
	if shown then
		shown:Destroy()
		shown = nil
	end
end

local function showItem(key: string)
	clearShown()
	local stage = workspace:FindFirstChild("Showroom") and workspace.Showroom:FindFirstChild("ShopStage")
	local spot = stage and stage:FindFirstChild("Display") :: BasePart?
	local cat, o = itemOf(key)
	if not spot or not o then return end
	local m = model(cat, o)
	if not m then return end
	local centre = spot.Position
	m.Parent = stage
	local anchor = Instance.new("Part")
	anchor.Name = "FxAnchor"
	anchor.Size = Vector3.new(0.5, 0.5, 0.5)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CFrame = CFrame.new(centre)
	anchor.Parent = m
	local seq = o.seq or (o.color and ColorSequence.new(o.color :: Color3)) or nil
	if cat == "WoolPops" then
		particles(anchor, o.fx or "stars", seq)
	elseif cat ~= "ShearTrails" then
		particles(anchor, o.fx, nil)
	end
	-- trails: the shears fly a small loop and leave the trail behind them
	local trail: Trail? = nil
	if cat == "ShearTrails" and seq then
		local blade = m:FindFirstChild("BladeA") :: BasePart
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = Vector3.new(0, 1.5, 0), Vector3.new(0, -1.5, 0)
		a0.Parent, a1.Parent = blade, blade
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1 = a0, a1
		t.Lifetime = 0.5
		t.Color = seq
		t.LightEmission = 0.6
		t.Transparency = NumberSequence.new(0.1, 1)
		t.Parent = blade
		trail = t
		if o.fx then particles(anchor, o.fx, seq) end
	end
	local t0 = os.clock()
	spinConn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local bob = math.sin(t * 2) * 0.25
		if trail then
			local a = t * 2.4
			m:PivotTo(CFrame.new(centre + Vector3.new(math.cos(a) * 1.7, bob, math.sin(a) * 1.0)) * CFrame.Angles(0, -a, 0.5))
		else
			m:PivotTo(CFrame.new(centre + Vector3.new(0, bob, 0)) * CFrame.Angles(0, t * 0.9, 0))
		end
	end)
	shown = m
end

-- ---- the window
local function restockText(): string
	local now = workspace:GetServerTimeNow()
	local rest = math.max(0, Config.ShopRestock - (now % Config.ShopRestock))
	return string.format("New items in %d:%02d", rest // 60, rest % 60)
end

local function draw()
	local cv = Kit.Canvas("CosmeticShop") :: any
	local s = shop()
	local period = (s and s:GetAttribute("Period")) or Config.ShopPeriod()
	items = Config.ShopRotation(period :: number)
	index = math.clamp(index, 1, math.max(#items, 1))
	Kit.Set(cv.GemBox.ValueLabel, Kit.Num(Store.Profile.gems or 0))
	Kit.Set(cv.RestockBox.RestockLabel, restockText())
	local key = items[index]
	if not key then return end
	local cat, o = itemOf(key)
	local rar = Config.CosmeticRarities[o.rarity]
	local ip = cv.InfoPanel
	Kit.Set(ip.NameLabel, fullName(cat, o))
	Kit.Restyle(ip.RarityPill, rar.pal, rar.name)
	Kit.Set(ip.KindLabel, catDef(cat).kind)
	Kit.Set(ip.LookLabel, o.text or "")
	local n = left(key)
	Kit.Set(ip.StockLabel, if n > 0 then n .. " OF " .. rar.stock .. " LEFT" else "SOLD OUT")
	Kit.Set(ip.CountLabel, index .. " / " .. #items)
	if owned(key) then
		Kit.Restyle(cv.BuyButton, "gray", "OWNED")
	elseif n <= 0 then
		Kit.Restyle(cv.BuyButton, "gray", "SOLD OUT")
	else
		Kit.Restyle(cv.BuyButton, "purple", rar.price, "Gem")
	end
end

local function step(d: number)
	if #items == 0 then return end
	index = (index - 1 + d) % #items + 1
	play("UIHover", { pitch = 1 })
	draw()
	showItem(items[index])
end

function CosmeticShopUI.Open()
	index = 1
	Scene.Open("CosmeticShop", clearShown)
end

function CosmeticShopUI.Start(playSound: (string, any) -> ())
	play = playSound
	local cv = Kit.Canvas("CosmeticShop") :: any
	Kit.Press(cv.PrevButton, function() step(-1) end)
	Kit.Press(cv.NextButton, function() step(1) end)
	Kit.Press(cv.CloseButton, function() Scene.Close() end)
	Kit.Press(cv.BuyButton, function()
		local key = items[index]
		if not key then return end
		local _, o = itemOf(key)
		local price = Config.CosmeticRarities[o.rarity].price
		if owned(key) then
			Notify.Show("You have it! Wear it from your Inventory.", "info")
		elseif left(key) <= 0 then
			play("Error", {})
			Notify.Show("Sold out! New items soon.", "warn")
		elseif (player:GetAttribute("Gems") or 0) < price then
			play("Error", {})
			Kit.Pop(cv.BuyButton, 1.12)
			Notify.Show("You need " .. Kit.Num(price - (player:GetAttribute("Gems") or 0)) .. " more gems!", "warn")
		else
			Remotes.Get("BuyCosmetic"):FireServer(key)
		end
	end)
	Kit.Opened:Connect(function(n)
		if n == "CosmeticShop" then
			draw()
			if items[index] then showItem(items[index]) end
		end
	end)
	Store.Changed:Connect(function() if Kit.IsOpen("CosmeticShop") then draw() end end)
	task.spawn(function()
		local s = ReplicatedStorage:WaitForChild("CosmeticShop", 30)
		if not s then return end
		local lastPeriod = s:GetAttribute("Period")
		s.AttributeChanged:Connect(function(name)
			if not Kit.IsOpen("CosmeticShop") then return end
			if name == "Period" and s:GetAttribute("Period") ~= lastPeriod then
				lastPeriod = s:GetAttribute("Period")
				index = 1
				draw()
				if items[index] then showItem(items[index]) end
			else
				draw()
			end
		end)
	end)
	-- the restock clock ticks every second while the shop is open
	task.spawn(function()
		while true do
			task.wait(1)
			if Kit.IsOpen("CosmeticShop") then Kit.Set(cv.RestockBox.RestockLabel, restockText()) end
		end
	end)
end

return CosmeticShopUI
