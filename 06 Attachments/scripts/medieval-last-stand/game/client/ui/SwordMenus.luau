--!strict
-- SwordMenus (StarterPlayerScripts.UI): the sword parts of the menus (2026-11-19). Menus calls these.
--   Viewport / Icon   a small 3D view of a sword skin in any icon (Loadout cards and slots, HUD slots, Mastery,
--                     crate reveal, packs). Sword types show the skin the player equipped for that type.
--   AddLoadoutCards   one Loadout card per new sword type, right after Sword (cloned from the Sword card)
--   AddMasteryRows    one Mastery row per new sword type
--   Locker            the SWORDS tab: every skin with its rarity, how to get it, and Equip (looks only)
--   SetupPacks        the PACKS shop tab: Robux packs (Shared/Swords.Packs); "coming soon" until a product id exists
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Swords = require(Shared:WaitForChild("Swords"))
local Config = require(Shared:WaitForChild("Config"))
local Cosmetics = require(Shared:WaitForChild("Cosmetics"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local UIAnim = require(script.Parent.UIAnim)
local Screens = require(script.Parent.Screens)
local Popups = require(script.Parent.Popups)

local SwordModels = ReplicatedStorage:WaitForChild("WeaponKit"):WaitForChild("Swords")

local SwordMenus = {}

local player = Players.LocalPlayer
-- Loadout cards the design did not have (cloned from the Sword card): the sword types, then the MLS Library pass types
local NEW_TYPES = { "Katana", "Rapier", "Cleaver", "Greatsword", "Scythe",
	"Halberd", "Pike", "Hammer", "Staff", "Buckler", "TowerShield", "Longbow", "HandCrossbow", "Repeater", "ThrowingAxes", "Javelin" }

local function find(root: Instance, name: string): any
	return root:FindFirstChild(name, true)
end

-- The skin a player shows for a sword type.
function SwordMenus.SkinFor(typeKey: string): string
	local chosen = player:GetAttribute("SwordSkin_" .. typeKey)
	local t = Swords.Type(typeKey)
	return if type(chosen) == "string" then chosen elseif t then t.default else ""
end

-- A 3D picture of a sword skin filling `holder` (the blade drawn corner to corner). Reused when it is already there.
function SwordMenus.Viewport(holder: GuiObject, skinName: string?): ViewportFrame
	local vp = holder:FindFirstChild("SwordView") :: ViewportFrame?
	if not vp then
		local v = Instance.new("ViewportFrame")
		v.Name = "SwordView"
		v.BackgroundTransparency = 1
		v.Size = UDim2.fromScale(1, 1)
		v.Position = UDim2.fromScale(0, 0)
		v.ZIndex = holder.ZIndex + 1
		v.Ambient = Color3.fromRGB(190, 190, 190)
		v.LightColor = Color3.fromRGB(255, 250, 240)
		v.LightDirection = Vector3.new(-0.4, -1, -0.6)
		v.Parent = holder
		vp = v
	end
	local view = vp :: ViewportFrame
	if view:GetAttribute("Skin") == skinName then return view end
	view:SetAttribute("Skin", skinName)
	view:ClearAllChildren()
	local source = if skinName then SwordModels:FindFirstChild(skinName) else nil
	if source and source:IsA("Model") then
		local m = source:Clone()
		-- lay the blade corner to corner; a shield shows its face (its face looks along the grip's -X)
		local skin = Swords.Skin(skinName :: string)
		local t = if skin then Swords.Type(skin.type) else nil
		if t and t.group == "shield" then
			m:PivotTo(CFrame.Angles(0, math.rad(90), 0) * m:GetPivot())
		else
			m:PivotTo(CFrame.Angles(0, 0, math.rad(-45)) * m:GetPivot())
		end
		m.Parent = view
		local cf, size = m:GetBoundingBox()
		local reach = math.max(size.X, size.Y) * 0.5
		local cam = Instance.new("Camera")
		cam.FieldOfView = 30
		cam.CFrame = CFrame.lookAt(cf.Position + Vector3.new(0, 0, reach / math.tan(math.rad(15)) * 1.05), cf.Position)
		cam.Parent = view
		view.CurrentCamera = cam
	end
	return view
end

-- A 3D picture of something worn (MLS Library pass): an armor set (folder "Armor", Cosmetics.Armor model), an extra
-- ("Extras") or gear ("Gear") from ReplicatedStorage.WearKit, seen from the front (the kit keeps the library layout,
-- front toward +Z). Reused when it already shows that item.
function SwordMenus.WearView(holder: GuiObject, folderName: string, modelName: string?): ViewportFrame
	local vp = holder:FindFirstChild("SwordView") :: ViewportFrame?
	if not vp then
		local v = Instance.new("ViewportFrame")
		v.Name = "SwordView"
		v.BackgroundTransparency = 1
		v.Size = UDim2.fromScale(1, 1)
		v.ZIndex = holder.ZIndex + 1
		v.Ambient = Color3.fromRGB(190, 190, 190)
		v.LightColor = Color3.fromRGB(255, 250, 240)
		v.LightDirection = Vector3.new(-0.4, -1, -0.6)
		v.Parent = holder
		vp = v
	end
	local view = vp :: ViewportFrame
	local key = folderName .. "/" .. tostring(modelName)
	if view:GetAttribute("Skin") == key then return view end
	view:SetAttribute("Skin", key)
	view:ClearAllChildren()
	local wear = ReplicatedStorage:FindFirstChild("WearKit")
	local folder = wear and wear:FindFirstChild(folderName)
	local source = if folder and modelName then folder:FindFirstChild(modelName) else nil
	if source and source:IsA("Model") then
		local m = source:Clone()
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then p.Anchored = true end
		end
		m.Parent = view
		local cf, size = m:GetBoundingBox()
		local reach = math.max(size.X, size.Y) * 0.55
		local cam = Instance.new("Camera")
		cam.FieldOfView = 30
		-- a little from the side and above, so it reads as 3D
		local dir = Vector3.new(0.35, 0.2, 1).Unit
		cam.CFrame = CFrame.lookAt(cf.Position + dir * (reach / math.tan(math.rad(15)) * 1.05), cf.Position)
		cam.Parent = view
		view.CurrentCamera = cam
	end
	return view
end

-- icons that show a weapon: redrawn when the player equips another skin
local watched: { [ImageLabel]: string } = {}

-- Put the right picture in a weapon icon: a sword type shows the equipped skin in 3D, anything else its image.
function SwordMenus.Icon(icon: ImageLabel, weaponType: string, image: string?)
	watched[icon] = weaponType
	if Swords.IsSword(weaponType) then
		icon.Image = ""
		SwordMenus.Viewport(icon, SwordMenus.SkinFor(weaponType))
	else
		local vp = icon:FindFirstChild("SwordView")
		if vp then vp:Destroy() end
		if image and image ~= "" then icon.Image = image end
	end
end

function SwordMenus.Watch(icon: ImageLabel, weaponType: string)
	SwordMenus.Icon(icon, weaponType)
end
local function rewatch()
	for icon, w in watched do
		if icon.Parent and watched[icon] == w and Swords.IsSword(w) then SwordMenus.Icon(icon, w) end
	end
end
for _, t in Swords.Types do
	player:GetAttributeChangedSignal("SwordSkin_" .. t.key):Connect(rewatch)
end

-- LOADOUT: one card per new sword type after the Sword card; the Sword card shows its skin too.
function SwordMenus.AddLoadoutCards(grid: Instance)
	local template = grid:FindFirstChild("Weapon1Button") :: GuiObject?
	if not template or grid:FindFirstChild("Weapon11Button") then return end
	for _, c in grid:GetChildren() do
		if c:IsA("GuiObject") then
			local n = tonumber(c.Name:match("^Weapon(%d+)Button$"))
			if n and n > 1 then c.LayoutOrder = 10 + n end
		end
	end
	for i, key in NEW_TYPES do
		local idx = 10 + i
		local b = template:Clone()
		b.Name = "Weapon" .. idx .. "Button"
		b.LayoutOrder = 1 + i
		for _, d in b:GetDescendants() do
			d.Name = (d.Name:gsub("^Weapon1", "Weapon" .. idx))
		end
		local t = Swords.Type(key)
		local nameLabel = find(b, "Weapon" .. idx .. "Name") :: TextLabel?
		if nameLabel and t then
			nameLabel.Text = t.name
			nameLabel.Size = UDim2.new(0.9, 0, nameLabel.Size.Y.Scale, 0)
			nameLabel.Position = UDim2.new(0.05, 0, nameLabel.Position.Y.Scale, 0)
			nameLabel.TextXAlignment = Enum.TextXAlignment.Center
		end
		local amount = find(b, "Weapon" .. idx .. "Amount") :: TextLabel?
		local points = Config.WeaponPoints[key] or 1
		if amount then amount.Text = points .. (if points == 1 then " POINT" else " POINTS") end
		local tick = find(b, "Weapon" .. idx .. "Equipped") :: GuiObject?
		if tick then tick.Visible = false end
		b.Parent = grid
	end
	-- a lock badge (copied from a locked card) so new types show their unlock level
	local badge: GuiObject? = nil
	for _, c in grid:GetDescendants() do
		if c:IsA("GuiObject") and c.Name:match("^Weapon%d+Lock$") then badge = c break end
	end
	for i, key in NEW_TYPES do
		local idx = 10 + i
		local b = grid:FindFirstChild("Weapon" .. idx .. "Button")
		if badge and b then
			local copy = badge:Clone()
			copy.Name = "Weapon" .. idx .. "Lock"
			for _, d in copy:GetDescendants() do
				if d:IsA("TextLabel") then d.Text = "LVL " .. (Config.WeaponUnlock[key] or 1) end
			end
			copy.Visible = false
			copy.Parent = b
		end
	end
end

-- The icon of a Loadout card (Sword and the new types: their skin in 3D).
function SwordMenus.CardIcon(icon: ImageLabel?, key: string)
	if icon and Swords.IsSword(key) then SwordMenus.Watch(icon, key) end
end

-- MASTERY: one row for every mastery weapon the design did not have (Cosmetics.MasteryWeapons order).
function SwordMenus.AddMasteryRows(list: Instance)
	local template = list:FindFirstChild("Weapon1Button") :: GuiObject?
	if not template or list:GetAttribute("SwordRows") then return end
	list:SetAttribute("SwordRows", true)
	-- the Mastery screen reads row n as "Weapon<n>Button" with n = 1, 2, 3...: number the new rows after the last one
	local last = 0
	local have: { [string]: boolean } = {}
	for _, c in list:GetChildren() do
		if c:IsA("GuiObject") then
			local n = tonumber(c.Name:match("^Weapon(%d+)Button$"))
			if n then
				last = math.max(last, n)
				local label = find(c, "Weapon" .. n .. "Name") :: TextLabel?
				local key = if label then Swords.KeyFromName(label.Text) else nil
				if key then have[key] = true end
			end
		end
	end
	-- every row sorted like the mastery list
	local order: { [string]: number } = {}
	for i, w in Cosmetics.MasteryWeapons do order[w] = i end
	local added = 0
	for _, key in Cosmetics.MasteryWeapons do
		if have[key] then continue end
		added += 1
		local idx = last + added
		local b = template:Clone()
		b.Name = "Weapon" .. idx .. "Button"
		for _, d in b:GetDescendants() do
			d.Name = (d.Name:gsub("^Weapon1", "Weapon" .. idx))
		end
		local nameLabel = find(b, "Weapon" .. idx .. "Name") :: TextLabel?
		local t = Swords.Type(key)
		if nameLabel then nameLabel.Text = if t then t.name else key:upper() end
		b.Parent = list
	end
	for _, c in list:GetChildren() do
		local n = tonumber(c.Name:match("^Weapon(%d+)Button$"))
		local nameLabel = if n then find(c, "Weapon" .. n .. "Name") :: TextLabel? else nil
		local rowKey = if nameLabel then Swords.KeyFromName(nameLabel.Text) else nil
		if c:IsA("GuiObject") and rowKey then c.LayoutOrder = order[rowKey] or 99 end
	end
	for _, c in list:GetChildren() do
		local n = tonumber(c.Name:match("^Weapon(%d+)Button$"))
		local nameLabel = if n then find(c, "Weapon" .. n .. "Name") :: TextLabel? else nil
		if nameLabel then
			local key = Swords.KeyFromName(nameLabel.Text) or (nameLabel.Text:lower():gsub("^%l", string.upper))
			for _, d in c:GetDescendants() do
				if d:IsA("ImageLabel") and d.Name:match("Icon$") then
					SwordMenus.CardIcon(d, key)
					break
				end
			end
		end
	end
end

-- The mastery goals of a weapon: stat boosts for everything, plus the type's two skins for sword types.
function SwordMenus.MasteryGoals(weapon: string): { { any } }
	local goals: { { any } } = {}
	local five, ten
	for _, s in Swords.Skins do
		if s.type == weapon and s.source == "Mastery" then
			if s.need == 5 then five = s.name elseif s.need == 10 then ten = s.name end
		end
	end
	table.insert(goals, { 3, "+2% damage and speed" })
	table.insert(goals, { 5, if five then (five .. " skin") else "+4% damage and speed" })
	table.insert(goals, { 8, "+7% damage and speed" })
	table.insert(goals, { 10, if ten then (ten .. " skin (MYTHIC)") else "+9% damage and speed" })
	return goals
end

------------------------------------------------------------------------------------------------
-- LOCKER: the SWORDS tab
------------------------------------------------------------------------------------------------
local function howToGet(s: Swords.Skin): string
	if s.source == "Default" then return "Everyone has it." end
	if s.source == "Level" then return "Reach level " .. tostring(s.need) .. " to unlock it." end
	if s.source == "Mastery" then
		local t = Swords.Type(s.type)
		return "Reach " .. (if t then t.name:lower() else s.type) .. " mastery " .. tostring(s.need) .. " to unlock it."
	end
	if s.source == "Daily" then return "Only from the daily reward, day " .. tostring(s.need) .. ". Come back every day!" end
	if s.source == "Pack" then
		for _, p in Swords.Packs do
			if p.key == s.pack then return "Comes in the " .. p.name .. " (Shop, PACKS)." end
		end
		return "Comes in a pack in the Shop."
	end
	return "Open crates in the Shop to find it."
end

local function sourceTag(s: Swords.Skin): string
	if s.source == "Level" then return "LEVEL " .. tostring(s.need) end
	if s.source == "Mastery" then return "MASTERY " .. tostring(s.need) end
	if s.source == "Pack" then return "PACK" end
	if s.source == "Daily" then return "DAILY " .. tostring(s.need) end
	return "CRATES"
end

local function ownedSet(): { [string]: boolean }
	local set = {}
	for n in string.gmatch((player:GetAttribute("OwnedSwords") :: string?) or "", "[^,]+") do set[n] = true end
	for _, s in Swords.Skins do
		if s.source == "Default" then set[s.name] = true end
	end
	return set
end

export type LockerView = { active: boolean, show: (on: boolean) -> (), sort: (mode: string) -> () }

function SwordMenus.Locker(w: GuiObject, equipButton: GuiButton, equipLabel: TextLabel?): LockerView
	local grid = w:WaitForChild("ItemGrid")
	local template = grid:FindFirstChild("Armor1Button") :: GuiButton
	local preview = find(w, "Preview") :: GuiObject
	local figure = find(preview, "PreviewFigure") :: ImageLabel
	local pname = find(preview, "PreviewName") :: TextLabel
	local prarity = find(preview, "PreviewRarity") :: GuiObject
	local prarityText = find(preview, "PreviewRarityText") :: TextLabel
	local note = find(w, "LockerNote") :: TextLabel?
	local noteText = if note then note.Text else ""
	local figureImage = figure.Image
	local view: LockerView = { active = false, show = function(_on: boolean) end, sort = function(_m: string) end }
	type Card = { button: GuiButton, skin: Swords.Skin, lock: TextLabel, shade: Frame, tick: GuiObject? }
	local cards: { Card } = {}
	local selected = 1
	local built = false

	-- sort: by type (the Loadout order), then rarity
	local order = {}
	for i, t in Swords.Types do order[t.key] = i end
	local skins = table.clone(Swords.Skins)
	table.sort(skins, function(a, b)
		if a.type ~= b.type then return order[a.type] < order[b.type] end
		return Swords.RarityIndex(a.rarity) < Swords.RarityIndex(b.rarity)
	end)

	local function paintRarity(target: GuiObject, label: TextLabel?, rarity: string)
		target.BackgroundColor3 = Swords.RarityColor[rarity] or Color3.new(1, 1, 1)
		local g = target:FindFirstChildOfClass("UIGradient")
		if g then g.Enabled = false end
		if label then label.Text = rarity:upper() end
	end

	local function build()
		if built then return end
		built = true
		for i, s in skins do
			local b = template:Clone()
			b.Name = "Sword" .. i .. "Button"
			b.LayoutOrder = 100 + i
			for _, d in b:GetDescendants() do
				if d.Name:match("Lock") then d:Destroy() end
			end
			for _, d in b:GetDescendants() do d.Name = (d.Name:gsub("^Armor1", "Sword" .. i)) end
			local nameLabel = find(b, "Sword" .. i .. "Name") :: TextLabel?
			if nameLabel then nameLabel.Text = s.name:upper() end
			local rar = find(b, "Sword" .. i .. "Rarity") :: GuiObject?
			if rar then paintRarity(rar, find(rar, "Sword" .. i .. "RarityText"), s.rarity) end
			local icon = find(b, "Sword" .. i .. "Icon") :: ImageLabel?
			if icon then
				icon.Image = ""
				SwordMenus.Viewport(icon, s.name)
			end
			local tick = find(b, "Sword" .. i .. "Equipped") :: GuiObject?
			-- not owned: a dark veil and how to get it
			local shade = Instance.new("Frame")
			shade.Name = "Veil"
			shade.BackgroundColor3 = Color3.new(0, 0, 0)
			shade.BackgroundTransparency = 0.45
			shade.Size = UDim2.fromScale(1, 1)
			shade.ZIndex = 40
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0.06, 0)
			c.Parent = shade
			local lock = Instance.new("TextLabel")
			lock.Name = "HowTo"
			lock.BackgroundTransparency = 1
			lock.Size = UDim2.fromScale(0.8, 0.09)
			lock.Position = UDim2.fromScale(0.1, 0.45)
			lock.Font = Enum.Font.GothamBlack
			lock.TextScaled = true
			lock.TextColor3 = Color3.fromRGB(246, 220, 156)
			lock.TextStrokeTransparency = 0.4
			lock.Text = sourceTag(s)
			lock.ZIndex = 41
			lock.Parent = shade
			shade.Parent = b
			b.Visible = false
			b.Parent = grid
			table.insert(cards, { button = b, skin = s, lock = lock, shade = shade, tick = tick })
		end
	end

	local function draw(animate: boolean)
		local have = ownedSet()
		for i, c in cards do
			local owned = have[c.skin.name] == true
			c.shade.Visible = not owned
			if c.tick then c.tick.Visible = SwordMenus.SkinFor(c.skin.type) == c.skin.name end
			local stroke = c.button:FindFirstChildOfClass("UIStroke")
			if stroke then UIAnim.Tween(stroke, 0.2, { Color = if i == selected then Color3.fromRGB(246, 220, 156) else Color3.fromRGB(169, 132, 74) }) end
		end
		local c = cards[selected]
		if not c then return end
		figure.Image = ""
		SwordMenus.Viewport(figure, c.skin.name)
		pname.Text = c.skin.name:upper()
		paintRarity(prarity, prarityText, c.skin.rarity)
		local owned = have[c.skin.name] == true
		if equipLabel then
			equipLabel.Text = if not owned then sourceTag(c.skin) elseif SwordMenus.SkinFor(c.skin.type) == c.skin.name then "EQUIPPED" else "EQUIP"
		end
		local typeInfo = Swords.Type(c.skin.type)
		if note then note.Text = (if typeInfo then typeInfo.name else c.skin.type:upper()) .. " skin. Looks only: stats come from the type and your mastery." end
		if animate then UIAnim.Pop(figure, 0, 0.7) end
	end

	view.show = function(on: boolean)
		view.active = on
		if on then build() end
		for _, ch in grid:GetChildren() do
			if ch:IsA("GuiButton") then
				local isSword = ch.Name:match("^Sword%d+Button$") ~= nil
				ch.Visible = if on then isSword else (not isSword and ch.Name:match("^Title%d+Button$") == nil)
			end
		end
		if on then
			-- start on the skin shown for the first type
			draw(false)
		else
			local vp = figure:FindFirstChild("SwordView")
			if vp then vp:Destroy() end
			figure.Image = figureImage
			if note then note.Text = noteText end
		end
	end

	-- clicks (only while the tab is open; the armor code ignores the Equip button then)
	local hooked = false
	local function hook()
		if hooked then return end
		hooked = true
		for i, c in cards do
			UIAnim.Button(c.button, function()
				if selected ~= i then
					selected = i
					draw(true)
				end
			end)
		end
	end
	equipButton.Activated:Connect(function()
		if not view.active then return end
		local c = cards[selected]
		if not c then return end
		if not ownedSet()[c.skin.name] then
			UIAnim.Shake(equipButton)
			Popups.Note(c.skin.name:upper(), howToGet(c.skin))
			return
		end
		Remotes.Get("Shop"):FireServer("EquipSword", c.skin.name)
	end)
	local function redraw()
		if view.active then draw(false) end
	end
	player:GetAttributeChangedSignal("OwnedSwords"):Connect(redraw)
	for _, t in Swords.Types do player:GetAttributeChangedSignal("SwordSkin_" .. t.key):Connect(redraw) end
	local show = view.show
	view.show = function(on: boolean)
		show(on)
		if on then hook() end
	end
	-- the Locker's SORT button: RARITY (best first) / RARITY_UP / NAME / OWNED (owned first, then best)
	view.sort = function(mode: string)
		build()
		local have = ownedSet()
		local list = table.clone(cards)
		table.sort(list, function(a, b)
			if mode == "NAME" then return a.skin.name < b.skin.name end
			if mode == "OWNED" then
				local ha, hb = have[a.skin.name] == true, have[b.skin.name] == true
				if ha ~= hb then return ha end
			end
			local ra, rb = Swords.RarityIndex(a.skin.rarity), Swords.RarityIndex(b.skin.rarity)
			if ra ~= rb then
				if mode == "RARITY_UP" then return ra < rb end
				return ra > rb
			end
			return a.skin.name < b.skin.name
		end)
		for i, c in list do c.button.LayoutOrder = 100 + i end
	end
	return view
end

------------------------------------------------------------------------------------------------
-- PACKS (Robux)
------------------------------------------------------------------------------------------------
function SwordMenus.SetupPacks()
	local ok, screen = pcall(Screens.Get, "ShopPacks")
	if not ok then return end
	local w = screen.window :: GuiObject
	local list = find(w, "PackList") :: ScrollingFrame?
	local template = find(w, "PackTemplate") :: GuiObject?
	if not (list and template) then return end
	template.Visible = false
	local prices: { [string]: number } = {}
	for i, pack in Swords.Packs do
		local card = template:Clone()
		card.Name = "Pack" .. i
		card.LayoutOrder = i
		card.Visible = true
		local nameLabel = find(card, "PassVipName") :: TextLabel?
		if nameLabel then
			nameLabel.Text = pack.name
			nameLabel.Size = UDim2.new(0.62, 0, nameLabel.Size.Y.Scale, 0)
			nameLabel.TextXAlignment = Enum.TextXAlignment.Left
		end
		-- three lines: the swords (and the coins and gems of the starter pack)
		local lines = {}
		for _, n in pack.swords do
			local s = Swords.Skin(n)
			table.insert(lines, n .. (if s then " (" .. s.type .. ")" else ""))
		end
		if pack.coins or pack.gems then
			table.insert(lines, 1, string.format("%s coins + %s gems", Popups.Comma(pack.coins or 0), Popups.Comma(pack.gems or 0)))
		end
		for l = 1, 3 do
			local line = find(card, "PassVipLine" .. l) :: TextLabel?
			local tick = find(card, "PassVipTick" .. l) :: GuiObject?
			local text = lines[l]
			if l == 3 and #lines > 3 then text = lines[3] .. " +" .. (#lines - 3) .. " more" end
			if line then
				line.Text = text or ""
				line.Size = UDim2.new(0.55, 0, line.Size.Y.Scale, 0)
				line.TextXAlignment = Enum.TextXAlignment.Left
			end
			if tick then tick.Visible = text ~= nil end
		end
		-- the art: the pack's first sword in 3D
		local art = find(card, "PassVipIcon") :: ImageLabel?
		if art then
			art.Image = ""
			SwordMenus.Viewport(art, pack.swords[1])
		end
		local buy = find(card, "PassVipBuyButton") :: GuiButton?
		local priceLabel = find(card, "PassVipBuyLabel") :: TextLabel?
		if priceLabel then priceLabel.Text = tostring(pack.price) end
		if pack.productId ~= 0 then
			task.spawn(function()
				local okInfo, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, pack.productId, Enum.InfoType.Product)
				if okInfo and info and info.PriceInRobux and priceLabel then
					prices[pack.key] = info.PriceInRobux
					priceLabel.Text = tostring(info.PriceInRobux)
				end
			end)
		end
		local function drawOwned()
			local have = ownedSet()
			local all = true
			for _, n in pack.swords do if not have[n] then all = false end end
			if priceLabel and all and not pack.coins then priceLabel.Text = "OWNED" end
		end
		drawOwned()
		player:GetAttributeChangedSignal("OwnedSwords"):Connect(drawOwned)
		if buy then
			UIAnim.Button(buy, function()
				if pack.productId == 0 then
					Popups.Note(pack.name, "Coming soon!")
					return
				end
				MarketplaceService:PromptProductPurchase(player, pack.productId)
			end)
		end
		card.Parent = list
	end
	local note = find(w, "PacksNote") :: TextLabel?
	if note then note.Text = "Pack swords are looks only. They never make you stronger." end
	-- the wallet at the top of this tab
	local coins = find(w, "ShopCoinsValue") :: TextLabel?
	local gems = find(w, "ShopGemsValue") :: TextLabel?
	local function wallet()
		if coins then coins.Text = Popups.Comma((player:GetAttribute("Coins") :: number?) or 0) end
		if gems then gems.Text = Popups.Comma((player:GetAttribute("Gems") :: number?) or 0) end
	end
	player:GetAttributeChangedSignal("Coins"):Connect(wallet)
	player:GetAttributeChangedSignal("Gems"):Connect(wallet)
	wallet()
end

return SwordMenus
