--!strict
-- Menus (StarterPlayerScripts.UI): what happens inside each window.
--   Loadout  tap a slot (Primary / Secondary), tap a weapon to put it there; Ready sends it to the server
--   Locker   tap armor to see it big, Equip to wear it (looks only; saving comes with the cosmetics pass)
--   Settings sliders and switches; AFK MODE is the real AFK switch
--   Shop     tabs swap Crates / Spins / Passes; crates and the wheel are a PREVIEW (no gems are taken yet)
--   Mastery  tap a weapon to see its mastery card
--   CrateReveal  rays turn, the card flips in, sparkles twinkle
-- Nothing here buys anything: the shop, mastery and locker show the design until those systems exist.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local UIAnim = require(script.Parent.UIAnim)
local Screens = require(script.Parent.Screens)
local Popups = require(script.Parent.Popups)

local Menus = {}

local player = Players.LocalPlayer
local PICKED = Color3.fromRGB(246, 220, 156)
local PLAIN = Color3.fromRGB(169, 132, 74)

local function find(root: Instance, name: string): any
	return root:FindFirstChild(name, true)
end

local function titleCase(s: string): string
	return (s:lower():gsub("^%l", string.upper))
end

local function strokeOf(o: Instance): UIStroke?
	return o:FindFirstChildOfClass("UIStroke")
end

local function setPicked(card: GuiObject, on: boolean)
	local stroke = strokeOf(card)
	if stroke then
		UIAnim.Tween(stroke, 0.2, { Color = if on then PICKED else PLAIN })
	end
end

-- Invisible button over a frame, so plain frames can be tapped and animated like buttons.
local function hitbox(frame: GuiObject): TextButton
	local b = Instance.new("TextButton")
	b.Name = "Hit"
	b.Text = ""
	b.BackgroundTransparency = 1
	b.Size = UDim2.fromScale(1, 1)
	b.ZIndex = 50
	b.Parent = frame
	return b
end

------------------------------------------------------------------------------------------------
-- Loadout
------------------------------------------------------------------------------------------------
type WeaponCard = { button: GuiButton, key: string, icon: string, cost: number, locked: boolean, tick: GuiObject }

local cards: { WeaponCard } = {}
local activeSlot = "Primary"
local picked = { Primary = Config.DefaultPrimary, Secondary = Config.DefaultSecondary }

Menus.WeaponIcons = {} :: { [string]: string }

local function cardFor(key: string): WeaponCard?
	for _, c in cards do
		if c.key == key then return c end
	end
	return nil
end

local function setupLoadout()
	local w = Screens.Get("Loadout").window :: GuiObject
	local grid = w:WaitForChild("WeaponGrid")
	local template: GuiObject? = find(grid, "Weapon1Equipped")
	for i = 1, 20 do
		local b = grid:FindFirstChild("Weapon" .. i .. "Button")
		if not (b and b:IsA("GuiButton")) then continue end
		-- a "coming soon" card has no name or price
		local nameLabel = find(b, "Weapon" .. i .. "Name") :: TextLabel?
		local key = if nameLabel then titleCase(nameLabel.Text) else "Soon"
		local icon = find(b, "Weapon" .. i .. "Icon") :: ImageLabel?
		local image = if icon then icon.Image else ""
		local amountLabel = find(b, "Weapon" .. i .. "Amount") :: TextLabel?
		local amount = if amountLabel then amountLabel.Text else ""
		local tick: GuiObject? = find(b, "Weapon" .. i .. "Equipped")
		if not tick and template then
			tick = template:Clone()
			tick.Name = "Weapon" .. i .. "Equipped"
			tick.Parent = b
		end
		local usable = table.find(Config.Primaries, key) ~= nil or table.find(Config.Secondaries, key) ~= nil
		local card: WeaponCard = {
			button = b, key = key, icon = image, cost = tonumber(amount:match("%d+")) or 1,
			locked = not usable or b:FindFirstChild("Weapon" .. i .. "Lock") ~= nil, tick = tick :: GuiObject,
		}
		Menus.WeaponIcons[key] = image
		table.insert(cards, card)
	end

	local slots = {
		Primary = { frame = w:WaitForChild("PrimarySlot") :: GuiObject },
		Secondary = { frame = w:WaitForChild("SecondarySlot") :: GuiObject },
	}
	local pointsValue = find(w, "PointsValue") :: TextLabel
	local pointsFill = find(w, "PointsBarFill") :: GuiObject
	local hint = find(w, "LoadoutHint") :: TextLabel

	local function draw(animate: boolean)
		for _, c in cards do
			local on = c.key == picked.Primary or c.key == picked.Secondary
			setPicked(c.button, on)
			if on and not c.tick.Visible and animate then
				c.tick.Visible = true
				UIAnim.Pop(c.tick, 0, 0.2)
			else
				c.tick.Visible = on
			end
		end
		local total = 0
		for slotName, slot in slots do
			local key = picked[slotName]
			local c = cardFor(key)
			local icon = find(slot.frame, slotName .. "SlotIcon") :: ImageLabel
			local name = find(slot.frame, slotName .. "SlotName") :: TextLabel
			local amount = find(slot.frame, slotName .. "SlotAmount") :: TextLabel
			if c then
				if icon.Image ~= c.icon and animate then UIAnim.Pop(icon, 0, 0.5) end
				icon.Image = c.icon
				total += c.cost
				amount.Text = c.cost .. (if c.cost == 1 then " POINT" else " POINTS")
			end
			name.Text = key:upper()
			local stroke = strokeOf(slot.frame)
			if stroke then
				UIAnim.Tween(stroke, 0.2, { Color = if activeSlot == slotName then PICKED else PLAIN, Thickness = if activeSlot == slotName then 3 else 1.5 })
			end
		end
		pointsValue.Text = total .. " / 4"
		UIAnim.Fill(pointsFill, total / 4, 0.35)
		hint.Text = if activeSlot == "Primary" then "Tap a weapon for your main hand." else "Tap a weapon for your other hand."
	end

	for slotName, slot in slots do
		UIAnim.Button(hitbox(slot.frame), function()
			activeSlot = slotName
			draw(true)
		end, slot.frame)
	end

	for _, c in cards do
		UIAnim.Button(c.button, function()
			local allowed = if activeSlot == "Primary" then Config.Primaries else Config.Secondaries
			if c.locked or not table.find(allowed, c.key) then
				UIAnim.Shake(c.button)
				if not c.locked then
					Popups.Note(c.key:upper(), if activeSlot == "Primary" then "Goes in the other hand only." else "Goes in the main hand only.")
				end
				return
			end
			local other = if activeSlot == "Primary" then "Secondary" else "Primary"
			if picked[other] == c.key then
				-- swap hands when the weapon is already in the other one
				local old = picked[activeSlot]
				if not table.find(if other == "Primary" then Config.Primaries else Config.Secondaries, old) then
					UIAnim.Shake(c.button)
					return
				end
				picked[other] = old
			end
			picked[activeSlot] = c.key
			activeSlot = other
			draw(true)
		end)
	end

	local save = find(w, "SaveButton") :: GuiButton
	UIAnim.Button(save, function()
		Remotes.Get("Loadout"):FireServer(picked.Primary, picked.Secondary)
		Screens.Close("Loadout")
	end)

	Screens.Opened:Connect(function(name: string)
		if name ~= "Loadout" then return end
		picked.Primary = (player:GetAttribute("Primary") :: string?) or Config.DefaultPrimary
		picked.Secondary = (player:GetAttribute("Secondary") :: string?) or Config.DefaultSecondary
		activeSlot = "Primary"
		draw(false)
	end)
	draw(false)
end

------------------------------------------------------------------------------------------------
-- Tabs (shop and locker)
------------------------------------------------------------------------------------------------
local function setTab(tab: GuiButton, on: boolean)
	local stroke = strokeOf(tab)
	if stroke then UIAnim.Tween(stroke, 0.18, { Transparency = if on then 0 else 0.53, Color = if on then PICKED else Color3.fromRGB(201, 164, 92) }) end
	UIAnim.Tween(tab, 0.18, { BackgroundTransparency = if on then 0 else 0.22 }, Enum.EasingStyle.Quad)
	local trim = tab:FindFirstChild("Trim")
	if trim and trim:IsA("GuiObject") then trim.Visible = on end
	for _, d in tab:GetChildren() do
		-- the design keeps every tab label fully bright; the open tab is the lighter gold
		if d:IsA("TextLabel") then UIAnim.Tween(d, 0.18, { TextTransparency = 0, TextColor3 = if on then PICKED else Color3.fromRGB(231, 196, 123) }, Enum.EasingStyle.Quad) end
	end
end

------------------------------------------------------------------------------------------------
-- Shop
------------------------------------------------------------------------------------------------
local SHOP_TABS = { CratesTabButton = "ShopCrates", SpinsTabButton = "ShopSpin", PassesTabButton = "ShopPasses" }

local function setupShop()
	for _, screenName in { "ShopCrates", "ShopSpin", "ShopPasses" } do
		local w = Screens.Get(screenName).window :: GuiObject
		UIAnim.Button(find(w, "CloseButton"), function() Screens.Close() end)
		for tabName, target in SHOP_TABS do
			local tab = find(w, tabName) :: GuiButton
			UIAnim.Button(tab, function()
				if target ~= screenName then Screens.Open(target, true) end
			end)
		end
		UIAnim.Button(find(w, "CosmeticsTabButton"), function()
			Popups.Note("COSMETICS", "This shop opens soon!")
		end)
		local add = find(w, "ShopGemsAddButton")
		if add then UIAnim.Button(add, function() Screens.Open("ShopPasses", true) end) end
	end

	-- crates: pick one, see its odds, open it (preview)
	local cw = Screens.Get("ShopCrates").window :: GuiObject
	local ratesFor = find(cw, "RatesFor") :: TextLabel
	local crates: { GuiButton } = {}
	for i = 1, 3 do table.insert(crates, find(cw, "Crate" .. i .. "Button")) end
	local chosen = 2
	local function drawCrates()
		for i, b in crates do
			setPicked(b, i == chosen)
			UIAnim.ScaleTo(b, if i == chosen then 1.03 else 1, 0.25, Enum.EasingStyle.Back)
		end
		local crateName = titleCase((find(crates[chosen], "Crate" .. chosen .. "Name") :: TextLabel).Text)
		ratesFor.Text = (crateName:gsub(" (%l)", function(c: string) return " " .. c:upper() end))
	end
	for i, b in crates do
		UIAnim.Button(b, function()
			chosen = i
			drawCrates()
		end)
	end
	UIAnim.Button(find(cw, "OpenButton"), function()
		Menus.Reveal(chosen)
	end)
	Screens.Opened:Connect(function(name: string)
		if name == "ShopCrates" then task.delay(0.5, drawCrates) end
	end)

	-- spin wheel (preview): spins with a long, smooth slow-down and lands on a prize
	local sw = Screens.Get("ShopSpin").window :: GuiObject
	local rim = find(sw, "WheelRim") :: GuiObject
	local pointer = find(sw, "WheelPointer") :: GuiObject
	local spinning = false
	local function spin()
		if spinning then return end
		spinning = true
		local prize = math.random(1, 8)
		local label = find(rim, "Prize" .. prize .. "Text") :: TextLabel
		local base = rim.Rotation - rim.Rotation % 360
		local goal = base + 360 * 6 - (prize - 1) * 45
		local t = UIAnim.Tween(rim, 4.2, { Rotation = goal }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		-- pointer ticks while the wheel turns
		task.spawn(function()
			local last = math.floor(rim.Rotation / 45)
			while spinning do
				local now = math.floor(rim.Rotation / 45)
				if now ~= last then
					last = now
					pointer.Rotation = -14
					UIAnim.Tween(pointer, 0.12, { Rotation = 0 }, Enum.EasingStyle.Back)
				end
				task.wait()
			end
		end)
		t.Completed:Once(function()
			spinning = false
			rim.Rotation = goal % 360
			UIAnim.Bump(label, 1.5)
			local text = label.Text
			local nice = if tonumber(text) then (if prize == 2 or prize == 6 then text .. " GEMS" else text .. " COINS") else text
			Popups.Note("YOU WON " .. nice:upper() .. "!", "Preview spin: real prizes come soon.")
		end)
	end
	UIAnim.Button(find(sw, "SpinButton"), spin)
	UIAnim.Button(find(sw, "FreeSpinButton"), spin)
	for _, n in { "Lucky1xButton", "Lucky15xButton", "Lucky30xButton", "OddsButton" } do
		UIAnim.Button(find(sw, n), function() Popups.Note("LUCKY SPINS", "Coming soon!") end)
	end

	local pw = Screens.Get("ShopPasses").window :: GuiObject
	for _, d in pw:GetDescendants() do
		if d:IsA("GuiButton") and d.Name ~= "CloseButton" and not d.Name:match("TabButton$") and d.Name ~= "ShopGemsAddButton" then
			UIAnim.Button(d, function() Popups.Note("SHOP", "Passes and gem packs open soon!") end)
		end
	end

	-- the open tab is lit
	for _, screenName in { "ShopCrates", "ShopSpin", "ShopPasses" } do
		local w = Screens.Get(screenName).window :: GuiObject
		for tabName, target in SHOP_TABS do setTab(find(w, tabName), target == screenName) end
		setTab(find(w, "CosmeticsTabButton"), false)
	end
end

------------------------------------------------------------------------------------------------
-- Crate reveal
------------------------------------------------------------------------------------------------
local stopRays: (() -> ())? = nil
local revealCrate = 2

function Menus.Reveal(crate: number)
	revealCrate = crate
	Screens.Open("CrateReveal")
	local c = Screens.Get("CrateReveal").canvas
	local rays = c:FindFirstChild("Rays") :: ImageLabel
	local card = c:FindFirstChild("RevealCard") :: GuiObject
	local title = c:FindFirstChild("RevealTitle") :: GuiObject
	local kind = c:FindFirstChild("RevealType") :: GuiObject
	if stopRays then stopRays() end
	stopRays = UIAnim.Spin(rays, 18)
	rays.ImageTransparency = 1
	UIAnim.Tween(rays, 0.6, { ImageTransparency = 0.62 }, Enum.EasingStyle.Quad)
	UIAnim.SetScale(rays, 0.4)
	UIAnim.ScaleTo(rays, 1, 0.9, Enum.EasingStyle.Quint)
	-- the card spins in like a coin and lands with a bounce
	UIAnim.SetScale(card, 0.1)
	card.Rotation = -25
	UIAnim.ScaleTo(card, 1, 0.65, Enum.EasingStyle.Back)
	UIAnim.Tween(card, 0.65, { Rotation = 0 }, Enum.EasingStyle.Back)
	UIAnim.Pop(title, 0.35, 0.3)
	UIAnim.Pop(kind, 0.5, 0.5)
	for _, n in { "RevealSparkLeft", "RevealSparkRight" } do
		local s = c:FindFirstChild(n) :: GuiObject?
		if s then UIAnim.Pop(s, 0.55, 0) end
	end
	UIAnim.Pop(c:FindFirstChild("OpenAgainButton") :: GuiObject, 0.7, 0.6)
	UIAnim.Pop(c:FindFirstChild("ClaimButton") :: GuiObject, 0.78, 0.6)
end

local function setupReveal()
	local c = Screens.Get("CrateReveal").canvas
	UIAnim.Button(c:FindFirstChild("ClaimButton") :: GuiButton, function()
		Screens.Close("CrateReveal")
		Popups.Note("PREVIEW", "Crates open for real soon!")
	end)
	UIAnim.Button(c:FindFirstChild("OpenAgainButton") :: GuiButton, function()
		Menus.Reveal(revealCrate)
	end)
	Screens.Closed:Connect(function(name: string)
		if name == "CrateReveal" and stopRays then
			stopRays()
			stopRays = nil
		end
	end)
	-- sparkles twinkle while the screen is open
	task.spawn(function()
		while true do
			task.wait(0.9)
			if Screens.IsOpen("CrateReveal") then
				for _, n in { "RevealSparkLeft", "RevealSparkRight" } do
					local s = c:FindFirstChild(n) :: GuiObject?
					if s then UIAnim.Bump(s, 1.25) end
					task.wait(0.25)
				end
			end
		end
	end)
end

------------------------------------------------------------------------------------------------
-- Locker
------------------------------------------------------------------------------------------------
local function setupLocker()
	local w = Screens.Get("Locker").window :: GuiObject
	UIAnim.Button(find(w, "CloseButton"), function() Screens.Close() end)
	local grid = w:WaitForChild("ItemGrid")
	local preview = find(w, "Preview") :: GuiObject
	local figure = find(preview, "PreviewFigure") :: ImageLabel
	local pname = find(preview, "PreviewName") :: TextLabel
	local prarity = find(preview, "PreviewRarity") :: GuiObject
	local prarityText = find(preview, "PreviewRarityText") :: TextLabel
	local equipButton = find(w, "EquipButton") :: GuiButton
	local equipLabel: TextLabel? = equipButton:FindFirstChildWhichIsA("TextLabel", true)
	local template: GuiObject? = find(grid, "Armor1Equipped")
	type Item = { button: GuiButton, name: string, locked: boolean, tick: GuiObject }
	local items: { Item } = {}
	for i = 1, 30 do
		local b = grid:FindFirstChild("Armor" .. i .. "Button")
		if not (b and b:IsA("GuiButton")) then continue end
		local tick: GuiObject? = find(b, "Armor" .. i .. "Equipped")
		if not tick and template then
			tick = template:Clone()
			tick.Name = "Armor" .. i .. "Equipped"
			tick.Parent = b
		end
		table.insert(items, {
			button = b, name = (find(b, "Armor" .. i .. "Name") :: TextLabel).Text,
			locked = b:FindFirstChild("Armor" .. i .. "Lock") ~= nil, tick = tick :: GuiObject,
		})
	end
	local selected, equipped = 4, 1
	local function draw(animate: boolean)
		for i, it in items do
			setPicked(it.button, i == selected)
			it.tick.Visible = i == equipped
		end
		local it = items[selected]
		local idx = it.button.Name:match("%d+") or "1"
		local icon = find(it.button, "Armor" .. idx .. "Icon") :: ImageLabel
		local rarity = find(it.button, "Armor" .. idx .. "Rarity") :: GuiObject
		figure.Image = icon.Image
		pname.Text = it.name .. " ARMOR"
		prarityText.Text = (find(rarity, "Armor" .. idx .. "RarityText") :: TextLabel).Text
		prarity.BackgroundColor3 = rarity.BackgroundColor3
		local g1, g2 = rarity:FindFirstChildOfClass("UIGradient"), prarity:FindFirstChildOfClass("UIGradient")
		if g1 and g2 then g2.Color = g1.Color end
		if equipLabel then equipLabel.Text = if it.locked then "LOCKED" elseif selected == equipped then "EQUIPPED" else "EQUIP" end
		if animate then
			UIAnim.Pop(figure, 0, 0.7)
			figure.Rotation = -8
			UIAnim.Tween(figure, 0.5, { Rotation = 0 }, Enum.EasingStyle.Back)
		end
	end
	for i, it in items do
		UIAnim.Button(it.button, function()
			if selected ~= i then
				selected = i
				draw(true)
			end
			if it.locked then UIAnim.Shake(it.button) end
		end)
	end
	UIAnim.Button(equipButton, function()
		local it = items[selected]
		if it.locked then
			UIAnim.Shake(equipButton)
			return
		end
		equipped = selected
		draw(false)
		UIAnim.Pop(it.tick, 0, 0.2)
		player:SetAttribute("Armor", it.name)
	end)
	local tabs = { find(w, "ArmorTabButton"), find(w, "BannersTabButton"), find(w, "TitlesTabButton") }
	for i, tab in tabs do
		setTab(tab, i == 1)
		UIAnim.Button(tab, function()
			if i ~= 1 then Popups.Note((tab:FindFirstChildWhichIsA("TextLabel") :: TextLabel).Text, "Coming soon!") end
		end)
	end
	draw(false)
end

------------------------------------------------------------------------------------------------
-- Mastery
------------------------------------------------------------------------------------------------
local function setupMastery()
	local w = Screens.Get("Mastery").window :: GuiObject
	UIAnim.Button(find(w, "CloseButton"), function() Screens.Close() end)
	local list = w:WaitForChild("WeaponList")
	local focus = find(w, "MasteryFocus") :: GuiObject
	local focusIcon: ImageLabel? = nil
	local focusName: TextLabel? = nil
	for _, d in focus:GetDescendants() do
		if d:IsA("ImageLabel") and d.Name:match("Icon$") then focusIcon = d end
		if d:IsA("TextLabel") then focusName = d end
	end
	local rows: { GuiButton } = {}
	for i = 1, 30 do
		local b = list:FindFirstChild("Weapon" .. i .. "Button")
		if b and b:IsA("GuiButton") then table.insert(rows, b) end
	end
	local function pick(i: number, animate: boolean)
		for j, b in rows do setPicked(b, j == i) end
		local row = rows[i]
		local icon: ImageLabel? = nil
		local name: TextLabel? = nil
		for _, d in row:GetDescendants() do
			if d:IsA("ImageLabel") and d.Name:match("Icon$") and not icon then icon = d end
			if d:IsA("TextLabel") and not name then name = d end
		end
		if focusIcon and icon then focusIcon.Image = icon.Image end
		if focusName and name then focusName.Text = name.Text end
		if animate and focusIcon then UIAnim.Pop(focusIcon, 0, 0.6) end
	end
	for i, b in rows do UIAnim.Button(b, function() pick(i, true) end) end
	pick(1, false)
end

------------------------------------------------------------------------------------------------
-- Settings
------------------------------------------------------------------------------------------------
local function setupSettings()
	local w = Screens.Get("Settings").window :: GuiObject
	UIAnim.Button(find(w, "CloseButton"), function() Screens.Close() end)
	UIAnim.Button(find(w, "DoneButton"), function() Screens.Close() end)
	local list = w:WaitForChild("SettingsList")

	local function apply(name: string, value: any)
		player:SetAttribute("Set" .. name, value)
		if name == "Music" or name == "Sounds" then
			local group = SoundService:FindFirstChild(if name == "Music" then "Music" else "SFX")
			if group and group:IsA("SoundGroup") then group.Volume = value end
		end
	end

	-- sliders: drag anywhere on the bar or the knob
	for i = 1, 2 do
		local row = list:FindFirstChild("Setting" .. i) :: GuiObject
		local key = if i == 1 then "Music" else "Sounds"
		local bar = find(row, "Setting" .. i .. "Slider") :: GuiObject
		local fill = find(row, "Setting" .. i .. "SliderFill") :: GuiObject
		local knob = find(row, "Setting" .. i .. "Knob") :: GuiObject
		local label = find(row, "Setting" .. i .. "Value") :: TextLabel
		local left = bar.Position.X.Scale - bar.AnchorPoint.X * bar.Size.X.Scale
		local width = bar.Size.X.Scale
		knob.Position = UDim2.new(knob.Position.X.Scale + (0.5 - knob.AnchorPoint.X) * knob.Size.X.Scale, 0, knob.Position.Y.Scale, knob.Position.Y.Offset)
		knob.AnchorPoint = Vector2.new(0.5, knob.AnchorPoint.Y)
		local function set(v: number, smooth: boolean)
			v = math.clamp(v, 0, 1)
			local t = if smooth then 0.25 else 0.05
			UIAnim.Fill(fill, v, t)
			UIAnim.Tween(knob, t, { Position = UDim2.new(left + width * v, 0, knob.Position.Y.Scale, knob.Position.Y.Offset) })
			label.Text = math.floor(v * 100 + 0.5) .. "%"
			apply(key, v)
		end
		set(tonumber(label.Text:match("%d+")) and (tonumber(label.Text:match("%d+")) :: number) / 100 or 0.8, false)
		local dragging = false
		local function fromInput(input: InputObject)
			local x = (input.Position.X - bar.AbsolutePosition.X) / math.max(1, bar.AbsoluteSize.X)
			set(x, false)
		end
		local hit = Instance.new("TextButton")
		hit.Name = "Drag"
		hit.Text = ""
		hit.BackgroundTransparency = 1
		hit.AnchorPoint = Vector2.new(0, 0.5)
		hit.Position = UDim2.new(left - 0.02, 0, bar.Position.Y.Scale + (0.5 - bar.AnchorPoint.Y) * bar.Size.Y.Scale, 0)
		hit.Size = UDim2.new(width + 0.04, 0, 0.9, 0)
		hit.ZIndex = 60
		hit.Parent = row
		hit.InputBegan:Connect(function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				UIAnim.ScaleTo(knob, 1.25, 0.12)
				fromInput(input)
			end
		end)
		UserInputService.InputChanged:Connect(function(input: InputObject)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				fromInput(input)
			end
		end)
		UserInputService.InputEnded:Connect(function(input: InputObject)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
				dragging = false
				UIAnim.ScaleTo(knob, 1, 0.25, Enum.EasingStyle.Back)
			end
		end)
	end

	-- switches: the knob slides, the track lights up
	local keys = { [3] = "Shake", [4] = "CameraFx", [5] = "LowGraphics", [6] = "AFK" }
	local onColor, offColor = Color3.fromRGB(214, 168, 72), Color3.fromRGB(58, 48, 40)
	local switches: { [number]: (boolean, boolean) -> () } = {}
	for i = 3, 6 do
		local toggle = find(list, "Setting" .. i .. "ToggleButton") :: GuiButton
		local knob = find(toggle, "Setting" .. i .. "ToggleKnob") :: GuiObject
		local onX = math.max(knob.Position.X.Scale, 1 - knob.Position.X.Scale)
		local offX = 1 - onX
		local state = knob.Position.X.Scale > 0.5
		local function set(on: boolean, smooth: boolean)
			state = on
			local t = if smooth then 0.28 else 0
			UIAnim.Tween(knob, t, { Position = UDim2.new(if on then onX else offX, knob.Position.X.Offset, knob.Position.Y.Scale, knob.Position.Y.Offset) }, Enum.EasingStyle.Back)
			UIAnim.Tween(toggle, t, { BackgroundColor3 = if on then onColor else offColor }, Enum.EasingStyle.Quad)
		end
		switches[i] = set
		UIAnim.Button(toggle, function()
			set(not state, true)
			if keys[i] == "AFK" then
				Remotes.Get("Afk"):FireServer(state)
			else
				apply(keys[i], state)
			end
		end)
		if keys[i] ~= "AFK" then
			set(state, false)
			apply(keys[i], state)
		end
	end
	local function syncAfk()
		local set = switches[6]
		if set then set(player:GetAttribute("AFK") == true, true) end
	end
	player:GetAttributeChangedSignal("AFK"):Connect(syncAfk)
	syncAfk()
end

------------------------------------------------------------------------------------------------
function Menus.Init()
	for _, n in { "Loadout" } do
		UIAnim.Button(find(Screens.Get(n).window :: GuiObject, "CloseButton"), function() Screens.Close() end)
	end
	setupLoadout()
	setupShop()
	setupReveal()
	setupLocker()
	setupMastery()
	setupSettings()
end

return Menus
