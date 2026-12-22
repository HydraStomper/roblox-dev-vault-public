--!strict
-- InventoryUI: lobby only (owner, 2026-11-09, reference 09 for layout). Your looks by category: Shears, Wool Pops, Trails, Hats, Tractor.
-- Tap one you own to wear it. Locked ones are bought in the Cosmetic Shop (the Barn).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Store = require(Shared:WaitForChild("Store"))
local IconMap = require(Shared:WaitForChild("IconMap"))
local Kit = require(script.Parent.Kit)
local Notify = require(script.Parent.Notify)

local InventoryUI = {}

local current = "ToolSkins"
local slots: { any } = {}

-- the picture of an item: grey pictures take the item's colour
local GREY = { ToolSkins = "SteelShearsGrey", WoolPops = "WoolBall", ShearTrails = "StarGrey", WagonPaints = "FarmTractor" }
local PLAIN = { ToolSkins = "SteelShears", WoolPops = "WoolBall", ShearTrails = "X", WagonPaints = "FarmTractor" }

function InventoryUI.Picture(img: ImageLabel, cat: string, o: any, default: boolean)
	local g = img:FindFirstChildOfClass("UIGradient")
	if g then g:Destroy() end
	img.ImageColor3 = Color3.new(1, 1, 1)
	if cat == "FarmerHats" then
		local hat = o.hat or ("Hat" .. (Store.Profile.class or "Farmhand"))
		img.Image = IconMap[hat] or ""
		return
	end
	img.Image = IconMap[if default then PLAIN[cat] else GREY[cat]] or IconMap[GREY[cat]] or ""
	if o.seq then
		img.ImageColor3 = Color3.new(1, 1, 1)
		local grad = Instance.new("UIGradient")
		grad.Color = o.seq
		grad.Rotation = 45
		grad.Parent = img
	elseif o.color then
		img.ImageColor3 = o.color
	end
end

local function wearing(cat: string): string
	local p = Store.Profile
	local id = p.looks and p.looks[cat]
	if id then return id end
	if cat == "FarmerHats" and p.passes and p.passes.VIP then return "VIP" end
	return Config.Looks[cat][1].id
end

local function owns(cat: string, o: any, index: number): boolean
	if index == 1 then return true end
	local p = Store.Profile
	if o.pass then return p.passes ~= nil and p.passes[o.pass] == true end
	return p.owned ~= nil and p.owned[cat .. ":" .. o.id] == true
end

local function tint(btn: any, pal: string)
	local p = Kit.Pal[pal]
	local bg = btn:FindFirstChild("Background")
	local g = bg and bg:FindFirstChildOfClass("UIGradient")
	if g then g.Color = ColorSequence.new(Color3.fromHex(p[1]), Color3.fromHex(p[2])) end
	local st = btn:FindFirstChild("Stroke")
	local ss = st and st:FindFirstChildOfClass("UIStroke")
	if ss then ss.Color = Color3.fromHex(p[3]) end
	local label = btn:FindFirstChild("Label")
	local ls = label and label:FindFirstChildOfClass("UIStroke")
	if ls then ls.Color = Color3.fromHex(p[4]) end
	local sh = btn:FindFirstChild("LabelShadow")
	if sh then sh.TextColor3 = Color3.fromHex(p[4]) end
end

local function draw()
	local w = (Kit.Canvas("Inventory") :: any).Window
	local catDef: any = nil
	for _, c in Config.LookCategories do
		local tab = w:FindFirstChild(c.tab .. "Tab")
		if tab then tint(tab, if c.id == current then "orange" else "gray") end
		if c.id == current then catDef = c end
	end
	Kit.Set(w.CategoryLabel, catDef.name)
	local list = Config.Looks[current]
	local on = wearing(current)
	for i, slot in slots do
		local o = list[i]
		slot.Visible = o ~= nil
		if o then
			local mine = owns(current, o, i)
			InventoryUI.Picture(slot.ItemIcon, current, o, i == 1)
			local rar = o.rarity and Config.CosmeticRarities[o.rarity]
			Kit.Restyle(slot.RarityPill, if rar then rar.pal elseif o.pass then "orange" else "gray", if rar then rar.name elseif o.pass then "VIP" else "DEFAULT")
			Kit.Set(slot.NameLabel, o.name)
			slot.LockOverlay.Visible = not mine
			slot.LockIcon.Visible = not mine
			slot.SelectedFrame.Visible = o.id == on
			slot.CheckIcon.Visible = o.id == on and mine
		end
	end
end

local function tap(i: number)
	local o = Config.Looks[current][i]
	if not o then return end
	if owns(current, o, i) then
		if wearing(current) ~= o.id then Remotes.Get("PickLook"):FireServer(current, o.id) end
	elseif o.pass then
		Notify.Show("That one comes with VIP!", "info")
	else
		Notify.Show("Get it at the Cosmetic Shop in the Barn!", "info")
	end
end

function InventoryUI.Start()
	Kit.Closer("Inventory")
	local w = (Kit.Canvas("Inventory") :: any).Window
	-- the cards in reading order, each with every overlay it may need
	local cards = {}
	for _, c in w:GetChildren() do
		if string.sub(c.Name, 1, 5) == "Item_" then table.insert(cards, c) end
	end
	table.sort(cards, function(a, b)
		if math.abs(a.Position.Y.Scale - b.Position.Y.Scale) > 0.01 then return a.Position.Y.Scale < b.Position.Y.Scale end
		return a.Position.X.Scale < b.Position.X.Scale
	end)
	local lockSrc, selSrc
	for _, c in cards do
		if c:FindFirstChild("LockOverlay") then lockSrc = c end
		if c:FindFirstChild("SelectedFrame") then selSrc = c end
	end
	-- pieces of a card draw in a fixed order: card, picture, words, lock, ticks, the tap area on top
	local ORDER = { Background = 1, ItemIcon = 2, RarityPill = 3, NameLabel = 3, NameLabelShadow = 2, LockOverlay = 4, LockIcon = 5, SelectedFrame = 5, CheckIcon = 6 }
	for i, c in cards do
		c.Name = "Slot" .. i
		for _, n in { "LockOverlay", "LockIcon" } do
			if not c:FindFirstChild(n) and lockSrc then lockSrc[n]:Clone().Parent = c end
		end
		for _, n in { "SelectedFrame", "CheckIcon" } do
			if not c:FindFirstChild(n) and selSrc then selSrc[n]:Clone().Parent = c end
		end
		for _, k in c:GetChildren() do
			local z = ORDER[k.Name]
			if z and k:IsA("GuiObject") then
				k.ZIndex = z
				for _, d in k:GetDescendants() do
					if d:IsA("GuiObject") then d.ZIndex = z end
				end
			end
		end
		local hit = Instance.new("TextButton")
		hit.Name = "TapButton"
		hit.Text = ""
		hit.BackgroundTransparency = 1
		hit.Size = UDim2.fromScale(1, 1)
		hit.ZIndex = 10
		hit.Parent = c
		Kit.Press(hit, function() tap(i) end)
		table.insert(slots, c)
	end
	for _, cat in Config.LookCategories do
		local tab = w:FindFirstChild(cat.tab .. "Tab")
		if tab then
			local hit = Instance.new("TextButton")
			hit.Name = "TapButton"
			hit.Text = ""
			hit.BackgroundTransparency = 1
			hit.Size = UDim2.fromScale(1, 1)
			hit.ZIndex = 10
			hit.Parent = tab
			Kit.Press(hit, function()
				current = cat.id
				draw()
			end)
		end
	end
	Kit.Opened:Connect(function(n) if n == "Inventory" then draw() end end)
	Store.Changed:Connect(function() if Kit.IsOpen("Inventory") then draw() end end)
end

function InventoryUI.Open()
	Kit.Open("Inventory")
end

return InventoryUI
