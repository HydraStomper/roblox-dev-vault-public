--!strict
-- Menus (StarterPlayerScripts.UI): what happens inside each window.
--   Loadout  tap a slot (Primary / Secondary), tap a weapon to put it there; Ready sends it to the server
--   Locker   tap armor to see it big, Equip to wear an owned look (saved by the server)
--   Settings sliders and switches, saved by the server; AFK MODE is the real AFK switch
--   Shop     Crates (coins) and the Lucky Spin (free once a day, then earned gems); Passes and Lucky Spins need
--            Robux and say "coming soon" until the owner makes the products
--   Mastery  each weapon's real mastery level and XP
--   CrateReveal  rays turn, the card flips in with what you got, sparkles twinkle
-- The server (EconomyService) decides every result; this only asks (remote Shop) and shows (Notify).
-- Numbers and the catalogue: Shared/Cosmetics.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local MarketplaceService = game:GetService("MarketplaceService")

-- (2026-11-22) shows the price this player really pays (regional pricing) on a label; keeps the base price
-- written in the design if Roblox does not answer. infoType: Product (developer products) or GamePass.
local function livePrice(label: TextLabel?, id: number, infoType: Enum.InfoType, onPrice: ((string) -> ())?)
	if not label then return end
	task.spawn(function()
		local ok, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, id, infoType)
		local price = if ok and info then (info :: any).PriceInRobux else nil
		if type(price) == "number" then
			if onPrice then onPrice(tostring(price)) else label.Text = tostring(price) end
		end
	end)
end

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Cosmetics = require(Shared:WaitForChild("Cosmetics"))
local UIAnim = require(script.Parent.UIAnim)
local Screens = require(script.Parent.Screens)
local Popups = require(script.Parent.Popups)
local SwordMenus = require(script.Parent.SwordMenus)
local TitleMenus = require(script.Parent.TitleMenus)
local CaseOpen = require(script.Parent.CaseOpen)
local Rewards = require(script.Parent.Rewards)
local Daily = require(script.Parent.Daily)
local SoundController = require(script.Parent.Parent:WaitForChild("Controllers"):WaitForChild("SoundController"))
local Swords = require(Shared:WaitForChild("Swords"))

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
type WeaponCard = {
	button: GuiButton, key: string, shown: string, icon: string, cost: number, locked: boolean, soon: boolean,
	lockFrame: GuiObject?, tick: GuiObject,
}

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
	SwordMenus.AddLoadoutCards(grid) -- the sword types and the MLS Library pass types, after Sword
	local template: GuiObject? = find(grid, "Weapon1Equipped")
	for i = 1, 40 do
		local b = grid:FindFirstChild("Weapon" .. i .. "Button")
		if not (b and b:IsA("GuiButton")) then continue end
		-- a "coming soon" card has no name or price
		local nameLabel = find(b, "Weapon" .. i .. "Name") :: TextLabel?
		local shown = if nameLabel then titleCase(nameLabel.Text) else "Soon"
		-- the card shows the player's word ("Knives", "Hand crossbow"), the game uses the weapon type ("Thrown")
		local key = (if nameLabel then Swords.KeyFromName(nameLabel.Text) else nil) or shown
		for weaponType, word in Config.WeaponNames do
			if word:upper() == shown:upper() then key = weaponType end
		end
		-- every weapon has a card now: the design's spare "coming soon" card goes
		if shown == "Soon" and not table.find(Config.Primaries, key) and not table.find(Config.Secondaries, key) then
			b.Visible = false
			continue
		end
		if nameLabel and Swords.Type(key) then shown = titleCase((Swords.Type(key) :: any).name) end
		-- every card in the catalogue's order (swords, other melee, ranged, shields)
		for order, t in Swords.Types do
			if t.key == key then b.LayoutOrder = order end
		end
		local icon = find(b, "Weapon" .. i .. "Icon") :: ImageLabel?
		local image = if icon then icon.Image else ""
		if Swords.IsSword(key) then
			-- sword types show the player's skin for that type in 3D
			image = ""
			SwordMenus.CardIcon(icon, key)
		end
		local amountLabel = find(b, "Weapon" .. i .. "Amount") :: TextLabel?
		local amount = if amountLabel then amountLabel.Text else ""
		local tick: GuiObject? = find(b, "Weapon" .. i .. "Equipped")
		if not tick and template then
			tick = template:Clone()
			tick.Name = "Weapon" .. i .. "Equipped"
			tick.Parent = b
		end
		local usable = table.find(Config.Primaries, key) ~= nil or table.find(Config.Secondaries, key) ~= nil
		local lockFrame = b:FindFirstChild("Weapon" .. i .. "Lock")
		local card: WeaponCard = {
			button = b, key = key, shown = shown, icon = image,
			cost = Config.WeaponPoints[key] or tonumber(amount:match("%d+")) or 1,
			locked = true, soon = not usable,
			lockFrame = if lockFrame and lockFrame:IsA("GuiObject") then lockFrame else nil, tick = tick :: GuiObject,
		}
		Menus.WeaponIcons[key] = image
		Menus.WeaponIcons[shown] = image
		table.insert(cards, card)
	end

	local slots = {
		Primary = { frame = w:WaitForChild("PrimarySlot") :: GuiObject },
		Secondary = { frame = w:WaitForChild("SecondarySlot") :: GuiObject },
	}
	local pointsValue = find(w, "PointsValue") :: TextLabel
	local pointsFill = find(w, "PointsBarFill") :: GuiObject
	local hint = find(w, "LoadoutHint") :: TextLabel

	-- unlocks follow the player's level (Config.WeaponUnlock); the lock badge shows only while locked
	local function refreshLocks()
		local level = Config.LevelFor((player:GetAttribute("XP") :: number?) or 0)
		for _, c in cards do
			c.locked = c.soon or level < (Config.WeaponUnlock[c.key] or 1)
			if c.lockFrame then c.lockFrame.Visible = c.locked end
		end
	end
	refreshLocks()
	player:GetAttributeChangedSignal("XP"):Connect(refreshLocks)

	local function cost(key: string): number
		local c = cardFor(key)
		return if c then c.cost else (Config.WeaponPoints[key] or 1)
	end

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
				if icon:GetAttribute("Shows") ~= key and animate then UIAnim.Pop(icon, 0, 0.5) end
				icon:SetAttribute("Shows", key)
				SwordMenus.Icon(icon, key, c.icon)
				total += c.cost
				amount.Text = c.cost .. (if c.cost == 1 then " POINT" else " POINTS")
			end
			name.Text = (if c then c.shown else key):upper()
			local stroke = strokeOf(slot.frame)
			if stroke then
				UIAnim.StrokeTo(stroke, if activeSlot == slotName then 2 else 1, if activeSlot == slotName then PICKED else PLAIN)
			end
		end
		pointsValue.Text = total .. " / " .. Config.MaxLoadoutPoints
		UIAnim.Fill(pointsFill, total / Config.MaxLoadoutPoints, 0.35)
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
				if c.locked and not c.soon then
					Popups.Note(c.shown:upper(), "Unlocks at level " .. (Config.WeaponUnlock[c.key] or 1) .. ". Play matches to level up!")
				elseif not c.locked then
					Popups.Note(c.shown:upper(), if activeSlot == "Primary" then "Goes in the other hand only." else "Goes in the main hand only.")
				end
				return
			end
			local other = if activeSlot == "Primary" then "Secondary" else "Primary"
			-- both weapons together may cost Config.MaxLoadoutPoints at most
			if picked[other] ~= c.key and c.cost + cost(picked[other]) > Config.MaxLoadoutPoints then
				UIAnim.Shake(c.button)
				Popups.Note("TOO MANY POINTS", "Your two weapons can cost " .. Config.MaxLoadoutPoints .. " points together.")
				return
			end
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
		refreshLocks()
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
-- the COSMETICS tab of the design is the PACKS tab (Robux sword packs, SwordMenus.SetupPacks)
local SHOP_TABS = { CratesTabButton = "ShopCrates", CosmeticsTabButton = "ShopPacks", SpinsTabButton = "ShopSpin", PassesTabButton = "ShopPasses" }

local function setupShop()
	for _, screenName in { "ShopCrates", "ShopSpin", "ShopPasses", "ShopPacks" } do
		local w = Screens.Get(screenName).window :: GuiObject
		UIAnim.Button(find(w, "CloseButton"), function() Screens.Close() end)
		for tabName, target in SHOP_TABS do
			local tab = find(w, tabName) :: GuiButton
			UIAnim.Button(tab, function()
				if target ~= screenName then Screens.Open(target, true) end
			end)
		end
		local add = find(w, "ShopGemsAddButton")
		if add then UIAnim.Button(add, function() Screens.Open("ShopPasses", true) end) end
	end

	-- crates: pick one, see its odds, open it (preview)
	local cw = Screens.Get("ShopCrates").window :: GuiObject
	local ratesFor = find(cw, "RatesFor") :: TextLabel
	local crates: { GuiButton } = {}
	for i = 1, 3 do table.insert(crates, find(cw, "Crate" .. i .. "Button")) end
	local chosen = 2
	local shopOpenedAt = 0
	local function drawCrates()
		for i, b in crates do
			setPicked(b, i == chosen)
			UIAnim.ScaleTo(b, if i == chosen then 1.03 else 1, 0.25, Enum.EasingStyle.Back)
		end
		local crate = Cosmetics.Crates[chosen]
		ratesFor.Text = crate.name
		-- the drop rates of the picked crate (a Legendary roll is the coin jackpot)
		for _, r in Cosmetics.Rarities do
			local v = find(cw, "Rate" .. r .. "Value") :: TextLabel?
			if v then
				local pct = crate.rates[r] or 0
				v.Text = (if pct == math.floor(pct) then tostring(pct) else string.format("%.1f", pct)) .. "%"
			end
		end
	end
	-- crates cost coins: the price shows the coin, not the gem from the design
	local coinIcon = find(cw, "ShopCoinsIcon") :: ImageLabel?
	for i, crate in Cosmetics.Crates do
		local price = find(cw, "Crate" .. i .. "Price") :: TextLabel?
		if price then price.Text = tostring(crate.price) end
		local icon = find(cw, "Crate" .. i .. "PriceIcon") :: ImageLabel?
		if icon and coinIcon then icon.Image = coinIcon.Image end
	end
	local note = find(cw, "GemNote") :: TextLabel?
	if note then note.Text = "Pay with coins or gems. Gems are rare: win matches to earn them!" end
	for i, b in crates do
		UIAnim.Button(b, function()
			chosen = i
			drawCrates()
		end)
	end
	-- (2026-11-21, Figma round 3) every crate card has its own two buttons: pay with coins, pay with gems
	local coinButtons: { GuiObject } = {}
	for i, crate in Cosmetics.Crates do
		local cb = find(cw, "Crate" .. i .. "CoinsBuyButton") :: GuiButton?
		local gb = find(cw, "Crate" .. i .. "GemsBuyButton") :: GuiButton?
		local cl = find(cw, "Crate" .. i .. "CoinsBuyLabel") :: TextLabel?
		local gl = find(cw, "Crate" .. i .. "GemsBuyLabel") :: TextLabel?
		if cl then cl.Text = Popups.Comma(crate.price) end
		if gl then gl.Text = Popups.Comma(crate.gems) end
		if cb then
			coinButtons[i] = cb
			UIAnim.Button(cb, function()
				chosen = i
				drawCrates()
				Menus.BuyCrate(i, "Coins")
			end)
		end
		if gb then
			UIAnim.Button(gb, function()
				chosen = i
				drawCrates()
				Menus.BuyCrate(i, "Gems")
			end)
		end
	end
	-- keyboard: E opens the picked crate, 1 2 3 pick one (the shop is the only window that uses them)
	UserInputService.InputBegan:Connect(function(input: InputObject, typing: boolean)
		-- the E that opened the shop at the station must not also buy a crate
		if typing or not Screens.IsOpen("ShopCrates") or Screens.IsOpen("CrateReveal") or os.clock() - shopOpenedAt < 0.5 then return end
		local k = input.KeyCode
		if k == Enum.KeyCode.E or k == Enum.KeyCode.ButtonX then
			if coinButtons[chosen] then UIAnim.Bump(coinButtons[chosen], 1.08) end
			Menus.BuyCrate(chosen, "Coins")
		elseif k == Enum.KeyCode.One or k == Enum.KeyCode.Two or k == Enum.KeyCode.Three then
			chosen = if k == Enum.KeyCode.One then 1 elseif k == Enum.KeyCode.Two then 2 else 3
			drawCrates()
		end
	end)
	Screens.Opened:Connect(function(name: string)
		if name == "ShopCrates" then
			shopOpenedAt = os.clock()
			task.delay(0.5, drawCrates)
		end
	end)

	-- Lucky Spin: the server picks the prize slot; the wheel turns with a long, smooth slow-down and lands on it
	local sw = Screens.Get("ShopSpin").window :: GuiObject
	local rim = find(sw, "WheelRim") :: GuiObject
	local pointer = find(sw, "WheelPointer") :: GuiObject
	-- each slot shows its prize's picture (the design had a banner on a coin prize)
	local kindIcon: { [string]: string } = {}
	for i, p in Cosmetics.Spin do
		local icon = find(rim, "Prize" .. i .. "Icon") :: ImageLabel?
		if icon and not kindIcon[p.kind] and not (p.kind == "Coins" and i == 5) then kindIcon[p.kind] = icon.Image end
	end
	for i, p in Cosmetics.Spin do
		local t = find(rim, "Prize" .. i .. "Text") :: TextLabel?
		if t then t.Text = p.label end
		local icon = find(rim, "Prize" .. i .. "Icon") :: ImageLabel?
		if icon and kindIcon[p.kind] then icon.Image = kindIcon[p.kind] end
	end
	-- lucky spins bought with Robux (2026-11-22): used before gems, better odds for the rare prizes
	local owned = find(sw, "SpinsOwned") :: TextLabel?
	local spinLabel = find(sw, "SpinButtonLabel") :: TextLabel?
	local spinIcon = find(sw, "SpinButtonIcon") :: GuiObject?
	local spinLine = find(sw, "FreeSpinText") :: TextLabel?
	if spinLine then spinLine.Size = UDim2.fromScale(0.47, spinLine.Size.Y.Scale) end
	local spinLabelPos = if spinLabel then spinLabel.Position else UDim2.new()
	local spinLabelSize = if spinLabel then spinLabel.Size else UDim2.new()
	local function luckyLeft(): number
		return (player:GetAttribute("LuckySpins") :: number?) or 0
	end
	local function drawSpin()
		if owned then
			owned.RichText = true
			owned.Text = 'You have <font color="#f3c75a">' .. luckyLeft() .. "</font> lucky spin" .. (if luckyLeft() == 1 then "" else "s")
		end
		if spinLabel then
			local free = os.time() >= ((player:GetAttribute("NextFreeSpin") :: number?) or 0)
			local lucky = not free and luckyLeft() > 0
			spinLabel.Text = if free then "FREE" elseif lucky then "LUCKY SPIN" else tostring(Cosmetics.SpinCost)
			if spinIcon then spinIcon.Visible = not (free or lucky) end
			spinLabel.Position = if free or lucky then UDim2.fromScale(0.08, spinLabelPos.Y.Scale) else spinLabelPos
			spinLabel.Size = if free or lucky then UDim2.fromScale(0.84, spinLabelSize.Y.Scale) else spinLabelSize
			if spinLine then
				spinLine.Text = if free then "Your free spin for today!" elseif lucky then "Uses 1 of your lucky spins" else "Pay with gems you earned"
			end
		end
	end
	player:GetAttributeChangedSignal("NextFreeSpin"):Connect(drawSpin)
	player:GetAttributeChangedSignal("LuckySpins"):Connect(drawSpin)
	Screens.Opened:Connect(function(name: string) if name == "ShopSpin" then drawSpin() end end)
	drawSpin()
	local spinning = false
	local waiting = false
	-- the prize pictures and words stay upright while the wheel turns (owner 2026-11-21: they ended up tilted and
	-- upside down after a spin)
	local prizeParts: { GuiObject } = {}
	for i = 1, #Cosmetics.Spin do
		for _, n in { "Prize" .. i .. "Icon", "Prize" .. i .. "Text" } do
			local o = find(rim, n)
			if o and o:IsA("GuiObject") then table.insert(prizeParts, o) end
		end
	end
	local function upright()
		for _, o in prizeParts do o.Rotation = -rim.Rotation end
	end
	rim:GetPropertyChangedSignal("Rotation"):Connect(upright)
	upright()
	-- the wallet shows only the spin's price until the wheel stops, so the prize is not given away early
	-- (UIController draws the wallet from WalletShownCoins / WalletShownGems while WalletHold is in the future)
	local function holdWallet(free: boolean)
		player:SetAttribute("WalletShownCoins", (player:GetAttribute("Coins") :: number?) or 0)
		player:SetAttribute("WalletShownGems", ((player:GetAttribute("Gems") :: number?) or 0) - (if free then 0 else Cosmetics.SpinCost))
		player:SetAttribute("WalletHold", os.clock() + 6)
	end
	local function releaseWallet()
		player:SetAttribute("WalletHold", 0)
	end
	local function spinTo(prize: number, text: string)
		if spinning then return end
		spinning = true
		waiting = false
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
					SoundController.Play("ReelTick", 0.85 + math.random() * 0.2)
					pointer.Rotation = -14
					UIAnim.Tween(pointer, 0.12, { Rotation = 0 }, Enum.EasingStyle.Back)
				end
				task.wait()
			end
		end)
		t.Completed:Once(function()
			spinning = false
			rim.Rotation = goal % 360
			releaseWallet()
			UIAnim.Bump(label, 1.5)
			-- coins and gems shower into the counter; armor and crates get the big sting
			local amount = tonumber(text:match("%d+"))
			local upper = text:upper()
			if amount and upper:find("GEM") then
				Rewards.Burst("Gems", amount)
			elseif amount and upper:find("COIN") then
				Rewards.Burst("Coins", amount)
			else
				SoundController.Play("RewardBig")
				Popups.Note("YOU WON " .. upper .. "!", "It is yours! A free spin comes back every day.")
			end
			drawSpin()
		end)
	end
	Menus.SpinTo = spinTo
	local function ask()
		if spinning or waiting then return end
		local free = os.time() >= ((player:GetAttribute("NextFreeSpin") :: number?) or 0) or luckyLeft() > 0
		if not free and ((player:GetAttribute("Gems") :: number?) or 0) < Cosmetics.SpinCost then
			Popups.Note("NOT ENOUGH GEMS", "A spin costs " .. Cosmetics.SpinCost .. " gems. Win matches to earn gems!")
			return
		end
		waiting = true
		task.delay(3, function()
			-- no answer from the server: show the real wallet again
			if waiting then releaseWallet() end
			waiting = false
		end)
		holdWallet(free)
		Remotes.Get("Shop"):FireServer("Spin")
	end
	UIAnim.Button(find(sw, "SpinButton"), ask)
	UIAnim.Button(find(sw, "FreeSpinButton"), ask)
	for n, productId in Cosmetics.Robux.SpinButtons do
		UIAnim.Button(find(sw, n), function() MarketplaceService:PromptProductPurchase(player, productId) end)
		livePrice(find(sw, (n:gsub("Button$", "Price"))) :: TextLabel?, productId, Enum.InfoType.Product)
	end
	-- See Odds: the real chances of the wheel, by prize kind
	UIAnim.Button(find(sw, "OddsButton"), function()
		local total, byKind = 0, {} :: { [string]: number }
		for _, p in Cosmetics.Spin do
			total += p.weight
			byKind[p.kind] = (byKind[p.kind] or 0) + p.weight
		end
		local parts = {}
		for _, k in { "Coins", "Gems", "Armor", "Crate" } do
			if byKind[k] then table.insert(parts, k .. " " .. math.floor(byKind[k] / total * 100 + 0.5) .. "%") end
		end
		Popups.Note("SPIN ODDS", table.concat(parts, "  ·  "))
	end)

	-- PASSES tab (2026-11-22): the two passes (OWNED once you have one) and the four gem packs
	local pw = Screens.Get("ShopPasses").window :: GuiObject
	local passes = {
		{ button = "PassVipBuyButton", label = "PassVipBuyLabel", id = Cosmetics.Robux.VipPass, owns = function() return player:GetAttribute("PassVIP") == 1 end, attr = "PassVIP" },
		{ button = "PassCoinsBuyButton", label = "PassCoinsBuyLabel", id = Cosmetics.Robux.CoinsPass, owns = function() return player:GetAttribute("Pass2xCoins") == true end, attr = "Pass2xCoins" },
	}
	for _, p in passes do
		local label = find(pw, p.label) :: TextLabel?
		local icon = find(pw, (p.label:gsub("Label$", "Icon"))) :: GuiObject?
		local price = if label then label.Text else ""
		local basePos = if label then label.Position else UDim2.new()
		local baseSize = if label then label.Size else UDim2.new()
		local function draw()
			if not label then return end
			local owns = p.owns()
			label.Text = if owns then "OWNED" else price
			label.Position = if owns then UDim2.fromScale(0.08, basePos.Y.Scale) else basePos
			label.Size = if owns then UDim2.fromScale(0.84, baseSize.Y.Scale) else baseSize
			if icon then icon.Visible = not owns end
		end
		player:GetAttributeChangedSignal(p.attr):Connect(draw)
		draw()
		livePrice(label, p.id, Enum.InfoType.GamePass, function(text: string)
			price = text
			draw()
		end)
		UIAnim.Button(find(pw, p.button), function()
			if p.owns() then
				Popups.Note("OWNED", "You already have this pass. Thank you!")
			else
				MarketplaceService:PromptGamePassPurchase(player, p.id)
			end
		end)
	end
	for n, productId in Cosmetics.Robux.GemButtons do
		UIAnim.Button(find(pw, n), function() MarketplaceService:PromptProductPurchase(player, productId) end)
		livePrice(find(pw, (n:gsub("Button$", "PriceValue"))) :: TextLabel?, productId, Enum.InfoType.Product)
	end

	-- the open tab is lit
	for _, screenName in { "ShopCrates", "ShopSpin", "ShopPasses", "ShopPacks" } do
		local w = Screens.Get(screenName).window :: GuiObject
		for tabName, target in SHOP_TABS do setTab(find(w, tabName), target == screenName) end
	end
end

------------------------------------------------------------------------------------------------
-- Crate reveal
------------------------------------------------------------------------------------------------
local stopRays: (() -> ())? = nil
local revealCrate = 2
local revealCurrency = "Coins"
local fromShop = false
local buying = false

-- Ask the server to open a crate with coins or gems (it takes them).
function Menus.BuyCrate(crate: number, currency: string?)
	if buying or CaseOpen.Busy() then return end
	local c = Cosmetics.Crates[crate]
	if not c then return end
	local gems = currency == "Gems"
	local have = ((player:GetAttribute(if gems then "Gems" else "Coins") :: number?) or 0)
	local cost = if gems then c.gems else c.price
	if have < cost then
		Popups.Note(if gems then "NOT ENOUGH GEMS" else "NOT ENOUGH COINS",
			c.name .. " costs " .. cost .. (if gems then " gems. Win matches to earn gems!" else " coins. Play matches to earn more!"))
		return
	end
	revealCrate = crate
	revealCurrency = if gems then "Gems" else "Coins"
	fromShop = true
	buying = true
	task.delay(2, function() buying = false end)
	Remotes.Get("Shop"):FireServer(if gems then "CrateGems" else "Crate", crate)
end

-- Copy a rarity's colours from the Locker card that has that rarity.
local function rarityLook(rarity: string, target: GuiObject)
	local lw = Screens.Get("Locker").window :: GuiObject
	-- Mythic has no armor card to copy from: plain rarity colour
	local g = target:FindFirstChildOfClass("UIGradient")
	if g then g.Enabled = rarity ~= "Mythic" end
	if rarity == "Mythic" then
		target.BackgroundColor3 = Swords.RarityColor.Mythic
		return
	end
	for i, a in Cosmetics.Armor do
		if a.rarity == rarity then
			local src = find(lw, "Armor" .. i .. "Rarity") :: GuiObject?
			if src then
				target.BackgroundColor3 = src.BackgroundColor3
				local g1, g2 = src:FindFirstChildOfClass("UIGradient"), target:FindFirstChildOfClass("UIGradient")
				if g1 and g2 then g2.Color = g1.Color end
			end
			return
		end
	end
end

-- Show what the crate gave: name, rarity, kind ("ARMOR" / "COINS") and a line (NEW ITEM!, duplicate refund...).
function Menus.ShowReveal(name: string, rarity: string, kind: string, line: string, crate: number?)
	-- (2026-11-20) the crate reel and the showcase room (UI/CaseOpen), after the owner's reference video
	local bought = fromShop
	fromShop = false
	local index = crate or revealCrate
	local c = Cosmetics.Crates[index]
	local cost = if c then (if revealCurrency == "Gems" then c.gems else c.price) else 0
	CaseOpen.Play({ name = name, rarity = rarity, kind = kind, line = line, crate = index }, {
		claim = function() end,
		again = if bought and c then function() Menus.BuyCrate(index, revealCurrency) end else nil,
		againPrice = cost,
		againGems = revealCurrency == "Gems",
	})
	do return end
	local c = Screens.Get("CrateReveal").canvas
	local skin = if kind == "SWORD" then Swords.Skin(name) else nil
	local skinType = if skin then Swords.Type(skin.type) else nil
	;(find(c, "RevealName") :: TextLabel).Text = if kind == "ARMOR" then name:upper() .. " ARMOR"
		elseif skin then name:upper() .. " (" .. (if skinType then skinType.name else skin.type:upper()) .. ")" else name:upper()
	;(find(c, "RevealType") :: TextLabel).Text = line:upper()
	;(find(c, "RevealTitle") :: TextLabel).Text = if line == "NEW ITEM!" then "NEW ITEM!" else (if kind == "COINS" then "JACKPOT!" else "DUPLICATE")
	;(find(c, "RevealCardRarityText") :: TextLabel).Text = rarity:upper()
	rarityLook(rarity, find(c, "RevealCardRarity") :: GuiObject)
	-- the picture: the armor's Locker icon, or the coin for the jackpot
	local icon = find(c, "RevealCardIcon") :: ImageLabel?
	if icon then
		-- a sword: its 3D model on the card
		local view = icon:FindFirstChild("SwordView")
		local armor = if kind == "ARMOR" then Cosmetics.ArmorByName(name) else nil
		local extra = if kind == "EXTRA" then Cosmetics.ExtraByName(name) else nil
		if kind == "SWORD" then
			icon.Image = ""
			if view then view:SetAttribute("Skin", nil) end
			SwordMenus.Viewport(icon, name)
		elseif armor and armor.model then
			-- armor and extras: the real 3D model (MLS Library pass)
			icon.Image = ""
			SwordMenus.WearView(icon, "Armor", armor.model)
		elseif extra then
			icon.Image = ""
			SwordMenus.WearView(icon, "Extras", extra.model)
		else
			if view then view:Destroy() end
			local source = find(Screens.Get("LobbyHUD").canvas, "CoinsIcon") :: ImageLabel?
			if source then icon.Image = source.Image end
		end
	end
	Menus.Reveal(revealCrate)
end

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
		Screens.Open("ShopCrates")
	end)
	UIAnim.Button(c:FindFirstChild("OpenAgainButton") :: GuiButton, function()
		Menus.BuyCrate(revealCrate)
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
	-- MLS Library pass: a card for every armor set the design did not have, then one per extra (helmets, cape, back
	-- banner, belt), cloned from the first card; every card shows the real 3D model (WearKit)
	do
		local first = grid:FindFirstChild("Armor1Button") :: GuiObject?
		local function cardOf(name: string): boolean
			for _, c in grid:GetChildren() do
				local n = c.Name:match("^Armor(%d+)Button$")
				local l = if n then find(c, "Armor" .. n .. "Name") :: TextLabel? else nil
				if l and l.Text:upper() == name:upper() then return true end
			end
			return false
		end
		local last = 0
		for _, c in grid:GetChildren() do
			local n = tonumber(c.Name:match("^Armor(%d+)Button$"))
			if n then last = math.max(last, n) end
		end
		local function add(name: string, rarity: string, extra: boolean)
			if not first or cardOf(name) then return end
			last += 1
			local idx = last
			local b = first:Clone()
			b.Name = "Armor" .. idx .. "Button"
			for _, d in b:GetDescendants() do
				if d.Name:match("^Armor1Lock") then d:Destroy() end
			end
			for _, d in b:GetDescendants() do d.Name = (d.Name:gsub("^Armor1", "Armor" .. idx)) end
			local l = find(b, "Armor" .. idx .. "Name") :: TextLabel?
			if l then l.Text = name:upper() end
			local rar = find(b, "Armor" .. idx .. "Rarity") :: GuiObject?
			if rar then
				rar.BackgroundColor3 = Swords.RarityColor[rarity] or Color3.new(1, 1, 1)
				local g = rar:FindFirstChildOfClass("UIGradient")
				if g then g.Enabled = false end
				local t = find(rar, "Armor" .. idx .. "RarityText") :: TextLabel?
				if t then t.Text = rarity:upper() end
			end
			b.LayoutOrder = first.LayoutOrder + idx
			if extra then b:SetAttribute("Extra", name) end
			b.Parent = grid
		end
		for _, a in Cosmetics.Armor do add(a.name, a.rarity, false) end
		for _, e in Cosmetics.Extras do add(e.name, e.rarity, true) end
	end
	type Item = { button: GuiButton, name: string, locked: boolean, tick: GuiObject, lockFrame: GuiObject?, extra: Cosmetics.Extra? }
	local items: { Item } = {}
	for i = 1, 40 do
		local b = grid:FindFirstChild("Armor" .. i .. "Button")
		if not (b and b:IsA("GuiButton")) then continue end
		local tick: GuiObject? = find(b, "Armor" .. i .. "Equipped")
		if not tick and template then
			tick = template:Clone()
			tick.Name = "Armor" .. i .. "Equipped"
			tick.Parent = b
		end
		local lockFrame = b:FindFirstChild("Armor" .. i .. "Lock")
		local name = (find(b, "Armor" .. i .. "Name") :: TextLabel).Text
		local extraName = b:GetAttribute("Extra")
		local extra = if type(extraName) == "string" then Cosmetics.ExtraByName(extraName) else nil
		-- the card's picture: the armor set or the extra in 3D
		local icon = find(b, "Armor" .. i .. "Icon") :: ImageLabel?
		if icon then
			local armor = Cosmetics.ArmorByName(titleCase(name))
			if extra then
				icon.Image = ""
				SwordMenus.WearView(icon, "Extras", extra.model)
			elseif armor and armor.model then
				icon.Image = ""
				SwordMenus.WearView(icon, "Armor", armor.model)
			end
		end
		table.insert(items, {
			button = b, name = name, locked = true, tick = tick :: GuiObject,
			lockFrame = if lockFrame and lockFrame:IsA("GuiObject") then lockFrame else nil, extra = extra,
		})
	end
	-- crate armor you do not own yet gets the same lock badge as the earned ones, reading CRATES
	local badge: GuiObject? = nil
	for _, it in items do
		if it.lockFrame then badge = it.lockFrame break end
	end
	if badge then
		for _, it in items do
			if it.lockFrame then continue end
			local copy = badge:Clone()
			local idx = it.button.Name:match("%d+") or "0"
			copy.Name = "Armor" .. idx .. "Lock"
			local own = find(it.button, "Armor" .. idx .. "Rarity") :: GuiObject?
			for _, d in copy:GetDescendants() do
				if d:IsA("TextLabel") and d.Name:match("LockText$") then
					d.Name = "Armor" .. idx .. "LockText"
					local e = it.extra
					d.Text = if not e or e.earn == "Crate" then "CRATES"
						elseif e.earn == "Level" then "LEVEL " .. tostring(e.need)
						elseif e.earn == "Wins" then tostring(e.need) .. " WINS"
						else "TOP 3 x" .. tostring(e.need)
				elseif d:IsA("GuiObject") and d.Name:match("Rarity$") then
					-- the badge carries its own rarity tag: show this card's rarity on it
					d.Name = "Armor" .. idx .. "LockRarity"
					if own then
						d.BackgroundColor3 = own.BackgroundColor3
						local g1, g2 = own:FindFirstChildOfClass("UIGradient"), d:FindFirstChildOfClass("UIGradient")
						if g1 and g2 then g2.Color = g1.Color end
						local t1, t2 = own:FindFirstChildWhichIsA("TextLabel"), d:FindFirstChildWhichIsA("TextLabel")
						if t1 and t2 then
							t2.Text = t1.Text
							t2.Name = "Armor" .. idx .. "LockRarityText"
						end
					end
				end
			end
			copy.Parent = it.button
			it.lockFrame = copy
		end
	end
	-- owned looks come from the server (OwnedArmor = "Leather,Scout"); the worn one is the Armor attribute
	local function owned(): { [string]: boolean }
		local set = {}
		for n in string.gmatch((player:GetAttribute("OwnedArmor") :: string?) or "Leather", "[^,]+") do set[n:upper()] = true end
		for n in string.gmatch((player:GetAttribute("OwnedExtras") :: string?) or "", "[^,]+") do set[n:upper()] = true end
		return set
	end
	local function equippedIndex(): number
		local worn = ((player:GetAttribute("Armor") :: string?) or "Leather"):upper()
		for i, it in items do
			if not it.extra and it.name:upper() == worn then return i end
		end
		return 1
	end
	-- an extra is worn when its slot holds it (WearHead / WearBack / WearWaist)
	local function wearing(it: Item): boolean
		local e = it.extra
		return e ~= nil and player:GetAttribute("Wear" .. e.slot) == e.name
	end
	local function refreshOwned()
		local have = owned()
		for _, it in items do
			it.locked = not have[it.name:upper()]
			if it.lockFrame then it.lockFrame.Visible = it.locked end
		end
	end
	refreshOwned()
	local selected, equipped = 1, equippedIndex()
	local function draw(animate: boolean)
		for i, it in items do
			setPicked(it.button, i == selected)
			it.tick.Visible = if it.extra then wearing(it) else i == equipped
		end
		local it = items[selected]
		local idx = it.button.Name:match("%d+") or "1"
		local rarity = find(it.button, "Armor" .. idx .. "Rarity") :: GuiObject
		-- the big picture: the set or the extra in 3D
		figure.Image = ""
		local armor = Cosmetics.ArmorByName(titleCase(it.name))
		if it.extra then
			SwordMenus.WearView(figure, "Extras", it.extra.model)
		elseif armor and armor.model then
			SwordMenus.WearView(figure, "Armor", armor.model)
		end
		pname.Text = if it.extra then it.name else it.name .. " ARMOR"
		prarityText.Text = (find(rarity, "Armor" .. idx .. "RarityText") :: TextLabel).Text
		prarity.BackgroundColor3 = rarity.BackgroundColor3
		local g1, g2 = rarity:FindFirstChildOfClass("UIGradient"), prarity:FindFirstChildOfClass("UIGradient")
		if g1 and g2 then g2.Color = g1.Color end
		if equipLabel then
			local earn = Cosmetics.ArmorByName(titleCase(it.name))
			local fromCrates = if it.extra then it.extra.earn == "Crate" else not (earn and earn.earn)
			local lockedText = if fromCrates then "FROM CRATES" else "LOCKED"
			equipLabel.Text = if it.locked then lockedText
				elseif it.extra then (if wearing(it) then "TAKE OFF" else "WEAR")
				elseif selected == equipped then "EQUIPPED" else "EQUIP"
		end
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
	-- the SWORDS tab (the design's BANNERS tab) lives in SwordMenus and uses the same grid, preview and Equip button
	local swordsView = SwordMenus.Locker(w, equipButton, equipLabel)
	-- (2026-11-21) TITLES is its own imported screen now (TitleMenus): this view is never active here
	local titlesView = { active = false, sort = function(_m: string) end, show = function(_on: boolean) end }
	UIAnim.Button(equipButton, function()
		if swordsView.active or titlesView.active then return end
		local it = items[selected]
		if it.locked then
			UIAnim.Shake(equipButton)
			local a: any = it.extra or Cosmetics.ArmorByName(titleCase(it.name))
			local how = if a and a.earn == "Wins" then ("Win " .. (a.need or 0) .. " matches to unlock it.")
				elseif a and a.earn == "Level" then ("Reach level " .. (a.need or 0) .. " to unlock it.")
				elseif a and a.earn == "Top3" then ("Finish in the top 3 " .. (a.need or 0) .. " times to unlock it.")
				else "Open crates in the Shop to find it."
			Popups.Note(if it.extra then it.name:upper() else it.name:upper() .. " ARMOR", how)
			return
		end
		if it.extra then
			-- extras go on and off on their own, on top of the armor
			Remotes.Get("Shop"):FireServer("EquipExtra", it.extra.name)
			return
		end
		equipped = selected
		draw(false)
		UIAnim.Pop(it.tick, 0, 0.2)
		Remotes.Get("Shop"):FireServer("Equip", titleCase(it.name))
	end)
	for _, a in { "OwnedArmor", "OwnedExtras" } do
		player:GetAttributeChangedSignal(a):Connect(function()
			refreshOwned()
			if not swordsView.active and not titlesView.active then draw(false) end
		end)
	end
	for _, slot in Cosmetics.ExtraSlots do
		player:GetAttributeChangedSignal("Wear" .. slot):Connect(function()
			if not swordsView.active and not titlesView.active then draw(false) end
		end)
	end
	player:GetAttributeChangedSignal("Armor"):Connect(function()
		equipped = equippedIndex()
		if not swordsView.active and not titlesView.active then draw(false) end
	end)
	local tabs = { find(w, "ArmorTabButton"), find(w, "BannersTabButton"), find(w, "TitlesTabButton") }
	local swordsLabel = tabs[2]:FindFirstChildWhichIsA("TextLabel")
	if swordsLabel then swordsLabel.Text = "SKINS" end
	-- SORT (2026-11-20): one big button next to the tabs; each tap changes the order of the open tab's cards
	local SORTS = { { "RARITY", "SORT: BEST" }, { "RARITY_UP", "SORT: COMMON" }, { "NAME", "SORT: A-Z" }, { "OWNED", "SORT: OWNED" } }
	local sortIndex = 1
	local function sortArmor(mode: string)
		local list = table.clone(items)
		local function rarityOf(it: Item): number
			local a: any = it.extra or Cosmetics.ArmorByName(titleCase(it.name))
			return Swords.RarityIndex(if a then a.rarity else "Common")
		end
		table.sort(list, function(a, b)
			if mode == "NAME" then return a.name < b.name end
			if mode == "OWNED" and a.locked ~= b.locked then return not a.locked end
			local ra, rb = rarityOf(a), rarityOf(b)
			if ra ~= rb then
				if mode == "RARITY_UP" then return ra < rb end
				return ra > rb
			end
			return a.name < b.name
		end)
		for i, it in list do it.button.LayoutOrder = i end
	end
	local function applySort()
		local mode = SORTS[sortIndex][1]
		sortArmor(mode)
		if swordsView.active then swordsView.sort(mode) end
		if titlesView.active then titlesView.sort(mode) end
	end
	local sortButton: GuiButton? = nil
	do
		-- (2026-11-21) the designed SORT button (Figma LockerTitles: sort arrows + label), same place in the window
		local t3 = tabs[3] :: GuiObject
		local designed = find(Screens.Get("LockerTitles").window :: GuiObject, "SortButton") :: GuiButton
		local b = designed:Clone()
		for _, d in b:GetDescendants() do
			if d:GetAttribute("ShadowFor") then d:Destroy() end
		end
		local l = find(b, "SortButtonLabel") :: TextLabel?
		if l then l.Text = SORTS[1][2] end
		b.Parent = t3.Parent
		sortButton = b
		UIAnim.Button(b, function()
			sortIndex = sortIndex % #SORTS + 1
			if l then l.Text = SORTS[sortIndex][2] end
			applySort()
		end)
	end
	local function openTab(i: number)
		if i == 3 then
			-- the TITLES screen takes the window's place (same window, no shade flash)
			Screens.Open("LockerTitles", true)
			return
		end
		if not Screens.IsOpen("Locker") then Screens.Open("Locker", true) end
		for j, t in tabs do setTab(t, j == i) end
		swordsView.show(i == 2)
		titlesView.show(i == 3)
		if i == 1 then draw(false) end
		applySort()
	end
	for i, tab in tabs do
		setTab(tab, i == 1)
		UIAnim.Button(tab, function()
			openTab(i)
		end)
	end
	applySort()
	TitleMenus.Setup(openTab)
	Screens.Opened:Connect(function(name: string)
		if name == "Locker" then
			refreshOwned()
			equipped = equippedIndex()
			selected = equipped
			if not swordsView.active and not titlesView.active then draw(false) end
		end
	end)
	draw(false)
end

------------------------------------------------------------------------------------------------
-- Mastery
------------------------------------------------------------------------------------------------
local function setupMastery()
	local w = Screens.Get("Mastery").window :: GuiObject
	UIAnim.Button(find(w, "CloseButton"), function() Screens.Close() end)
	local list = w:WaitForChild("WeaponList")
	SwordMenus.AddMasteryRows(list) -- the new sword types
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
	-- the weapon a row shows (from its name label, "SWORD" -> "Sword")
	local function weaponOf(i: number): string
		local n = find(rows[i], "Weapon" .. i .. "Name") :: TextLabel?
		return if n then (Swords.KeyFromName(n.Text) or titleCase(n.Text)) else (Cosmetics.MasteryWeapons[i] or "Sword")
	end
	local function masteryOf(weapon: string): (number, number, number)
		return Cosmetics.MasteryFor((player:GetAttribute("Mastery_" .. weapon) :: number?) or 0)
	end
	local current = 1
	-- the design draws goal 1 as reached (tick) and the rest as locked (padlock): keep both pictures
	local tickImage = ((find(w, "Unlock1Icon") :: ImageLabel?) or { Image = "" } :: any).Image
	local lockImage = ((find(w, "Unlock2Icon") :: ImageLabel?) or { Image = "" } :: any).Image
	local function drawRows()
		for i in rows do
			local level, into, need = masteryOf(weaponOf(i))
			local tag = find(rows[i], "Weapon" .. i .. "TagText") :: TextLabel?
			if tag then tag.Text = "MASTERY " .. level end
			local fill = find(rows[i], "Weapon" .. i .. "BarFill") :: GuiObject?
			if fill then UIAnim.Fill(fill, into / need, 0.3) end
		end
	end
	local function pick(i: number, animate: boolean)
		current = i
		for j, b in rows do setPicked(b, j == i) end
		local row = rows[i]
		local icon: ImageLabel? = nil
		for _, d in row:GetDescendants() do
			if d:IsA("ImageLabel") and d.Name:match("Icon$") and not icon then icon = d end
		end
		local weapon = weaponOf(i)
		if focusIcon then SwordMenus.Icon(focusIcon, weapon, if icon then icon.Image else nil) end
		local typeInfo = Swords.Type(weapon)
		if focusName then focusName.Text = if typeInfo then typeInfo.name else weapon:upper() end
		local level, into, need = masteryOf(weapon)
		;(find(w, "FocusLevelText") :: TextLabel).Text = "MASTERY " .. level
		;(find(w, "FocusXp") :: TextLabel).Text = Popups.Comma(into) .. " / " .. Popups.Comma(need)
		UIAnim.Fill(find(w, "FocusBarFill") :: GuiObject, into / need, if animate then 0.5 else 0)
		-- the goals on the way: mastery makes you a little stronger with this weapon (+1% damage and speed a level,
		-- up to +10%), and sword types unlock their Mastery 5 and Mastery 10 skins (reached ones are bright)
		local goals = SwordMenus.MasteryGoals(weapon)
		for g, goal in goals do
			local lv = find(w, "Unlock" .. g .. "Level") :: TextLabel?
			local nm = find(w, "Unlock" .. g .. "Name") :: TextLabel?
			local ic = find(w, "Unlock" .. g .. "Icon") :: ImageLabel?
			local reached = level >= goal[1]
			if ic then ic.Image = if reached then tickImage else lockImage end
			if lv then
				lv.Text = "Mastery " .. goal[1]
				lv.TextTransparency = if reached then 0 else 0.35
			end
			if nm then
				nm.Text = goal[2]
				nm.TextTransparency = if reached then 0 else 0.35
			end
		end
		if animate and focusIcon then UIAnim.Pop(focusIcon, 0, 0.6) end
	end
	for i, b in rows do UIAnim.Button(b, function() pick(i, true) end) end
	Screens.Opened:Connect(function(name: string)
		if name == "Mastery" then
			drawRows()
			pick(current, false)
		end
	end)
	drawRows()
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

	-- apply on this device; save() sends it to the server, which keeps it for next time (attribute Set<Name>)
	local function apply(name: string, value: any)
		if name == "Music" or name == "Sounds" then
			for _, groupName in (if name == "Music" then { "Music" } else { "SFX", "UI" }) do
				local group = SoundService:FindFirstChild(groupName)
				if group and group:IsA("SoundGroup") then group.Volume = value end
			end
		elseif name == "LowGraphics" then
			workspace:SetAttribute("LowGraphics", value == true)
		end
	end
	local function save(name: string, value: any)
		Remotes.Get("Shop"):FireServer("Setting", { name, value })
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
		local value = 0.8
		local function set(v: number, smooth: boolean)
			v = math.clamp(v, 0, 1)
			local t = if smooth then 0.25 else 0.05
			UIAnim.Fill(fill, v, t)
			UIAnim.Tween(knob, t, { Position = UDim2.new(left + width * v, 0, knob.Position.Y.Scale, knob.Position.Y.Offset) })
			label.Text = math.floor(v * 100 + 0.5) .. "%"
			value = v
			apply(key, v)
		end
		local saved = player:GetAttribute("Set" .. key)
		set(if type(saved) == "number" then saved else (tonumber(label.Text:match("%d+")) and (tonumber(label.Text:match("%d+")) :: number) / 100 or 0.8), false)
		-- the saved value can arrive after the screen is built
		player:GetAttributeChangedSignal("Set" .. key):Connect(function()
			local v = player:GetAttribute("Set" .. key)
			if type(v) == "number" and math.abs(v - value) > 0.005 then set(v, true) end
		end)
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
				save(key, value)
			end
		end)
	end

	-- switches: the knob slides, the track lights up, the word flips between ON and OFF
	-- (the design draws some switches ON and some OFF, so the ON/OFF looks are set here, not read from the design)
	local goldGradient: UIGradient? = nil
	for i = 3, 6 do
		local g = find(list, "Setting" .. i .. "ToggleButton"):FindFirstChildOfClass("UIGradient")
		if g then goldGradient = g break end
	end
	local ON_TEXT, OFF_TEXT = Color3.fromRGB(20, 12, 0), Color3.fromRGB(239, 227, 200)
	-- row 3 was SCREEN SHAKE in the design (the game has none): it is the game's own SHIFT LOCK now
	local keys = { [3] = "ShiftLock", [4] = "CameraFx", [5] = "LowGraphics", [6] = "AFK" }
	local defaults: { [string]: boolean } = { ShiftLock = false, CameraFx = true, LowGraphics = false }
	local row3 = find(list, "Setting3Name") :: TextLabel?
	if row3 then row3.Text = "SHIFT LOCK" .. (if UserInputService.KeyboardEnabled then "  (ALT)" else "") end
	local onColor, offColor = Color3.fromRGB(214, 168, 72), Color3.fromRGB(58, 48, 40)
	local switches: { [number]: (boolean, boolean) -> () } = {}
	for i = 3, 6 do
		local toggle = find(list, "Setting" .. i .. "ToggleButton") :: GuiButton
		local knob = find(toggle, "Setting" .. i .. "ToggleKnob") :: GuiObject
		local word = find(toggle, "Setting" .. i .. "ToggleText") :: TextLabel?
		local gap = 0.033
		local onX, offX = 1 - knob.Size.X.Scale - gap, gap
		local gradient = toggle:FindFirstChildOfClass("UIGradient")
		if not gradient and goldGradient then
			gradient = goldGradient:Clone()
			gradient.Parent = toggle
		end
		local state = false
		local function set(on: boolean, smooth: boolean)
			state = on
			local t = if smooth then 0.28 else 0
			UIAnim.Tween(knob, t, { Position = UDim2.new(if on then onX else offX, knob.Position.X.Offset, knob.Position.Y.Scale, knob.Position.Y.Offset) }, Enum.EasingStyle.Back)
			UIAnim.Tween(toggle, t, { BackgroundColor3 = if on then onColor else offColor }, Enum.EasingStyle.Quad)
			if gradient then gradient.Enabled = on end
			if word then
				word.Text = if on then "ON" else "OFF"
				word.TextColor3 = if on then ON_TEXT else OFF_TEXT
				-- the word sits on the side the knob is not on
				word.Position = UDim2.new(if on then 0.136 else 0.62, 0, word.Position.Y.Scale, word.Position.Y.Offset)
				word.Size = UDim2.new(0.294, 0, word.Size.Y.Scale, word.Size.Y.Offset)
				word.TextXAlignment = Enum.TextXAlignment.Center
				if smooth then
					word.TextTransparency = 1
					UIAnim.Tween(word, 0.2, { TextTransparency = 0 }, Enum.EasingStyle.Quad)
				end
			end
		end
		switches[i] = set
		UIAnim.Button(toggle, function()
			set(not state, true)
			if keys[i] == "AFK" then
				Remotes.Get("Afk"):FireServer(state)
			else
				apply(keys[i], state)
				save(keys[i], state)
			end
		end)
		if keys[i] ~= "AFK" then
			local key = keys[i]
			local saved = player:GetAttribute("Set" .. key)
			if type(saved) == "boolean" then state = saved elseif defaults[key] ~= nil then state = defaults[key] :: boolean end
			set(state, false)
			apply(key, state)
			player:GetAttributeChangedSignal("Set" .. key):Connect(function()
				local v = player:GetAttribute("Set" .. key)
				if type(v) == "boolean" and v ~= state then
					set(v, true)
					apply(key, v)
				end
			end)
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
	SwordMenus.SetupPacks()
	setupReveal()
	setupLocker()
	setupMastery()
	setupSettings()
	CaseOpen.SetSound(SoundController.Play)
	Rewards.SetSound(SoundController.Play)
	Daily.Init()
	-- what the server says back about the shop
	Remotes.Get("Notify").OnClientEvent:Connect(function(kind: string, a: any, b: any, c: any, d: any, e: any)
		if kind == "Reveal" then
			Menus.ShowReveal(tostring(a), tostring(b), tostring(c), tostring(d), if type(e) == "number" then e else nil)
		elseif kind == "Daily" then
			Daily.Claimed(a :: number, tostring(b), (c :: number?) or 0, Rewards.Burst)
			-- a daily-only skin: straight to the showcase room
			local skin = if b == "Skin" and type(e) == "string" then Swords.Skin(e) else nil
			if skin then
				task.delay(0.8, function()
					CaseOpen.Play({ name = skin.name, rarity = skin.rarity, kind = "SWORD", line = "DAILY REWARD!", skipReel = true }, { claim = function() end })
				end)
			end
		elseif kind == "Spin" then
			if Menus.SpinTo then Menus.SpinTo(a :: number, tostring(b)) end
		elseif kind == "ShopNo" then
			Popups.Note("NOT ENOUGH " .. tostring(a), "Play matches to earn more!")
		elseif kind == "Unlocked" then
			Popups.Note("NEW ARMOR: " .. tostring(a):upper() .. "!", "You earned it! Wear it from the Locker.")
		elseif kind == "UnlockedSword" then
			Popups.Note("NEW SWORD: " .. tostring(a):upper() .. "!", "Unlocked at " .. tostring(c):lower() .. ". Equip it in the Locker (SKINS).")
		elseif kind == "Announce" then
			Popups.Note("ANNOUNCEMENT", tostring(a))
		elseif kind == "PackBought" then
			Popups.Note("THANK YOU!", "Your new swords are in the Locker (SKINS).")
		elseif kind == "RobuxBought" then
			if a == "Gems" then
				Rewards.Burst("Gems", b :: number)
			else
				SoundController.Play("RewardBig")
				Popups.Note("THANK YOU!", tostring(b) .. " lucky spin" .. (if b == 1 then "" else "s") .. " added. Spin the wheel in the Shop (SPINS)!")
			end
		elseif kind == "VipGems" then
			Rewards.Burst("Gems", a :: number)
		elseif kind == "PassBought" then
			SoundController.Play("RewardBig")
			Popups.Note("THANK YOU!", if a == Cosmetics.Robux.VipPass then "VIP is yours: free gems every day and the gold VIP title (Locker > TITLES)." else "2x Coins is yours: double coins from every match.")
		end
	end)
end

return Menus
