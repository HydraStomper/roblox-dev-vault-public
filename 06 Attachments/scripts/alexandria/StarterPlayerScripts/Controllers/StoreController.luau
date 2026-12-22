--!strict
-- StoreController (client, every mode): a STORE tile in the HUD rail (appears after the first minute, never opens by itself)
-- and one Store screen with three tabs, PASSES, COINS and OFFERS (Rush Boost, Roblox Premium, Starter Pack; the Starter
-- card hides once bought). Each card: icon, name, one-line benefit, the free way ("or earn it: ..."), price and BUY,
-- or a green OWNED tick (from the Pass_<key> attribute). HUD chips on the right edge: Rush Boost time left (RushLeft) and
-- PREMIUM +10% (Premium). The Premium prompt opens only from a tap on its card. BUY only asks the server to open Roblox's own prompt ("Store"
-- remote); the server grants and says "Bought", and this celebrates. Items not created yet (id 0) show SOON.
-- Look: Shared.UITheme (look and layout only; the remote and the rules are unchanged).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local UIKit = require(Shared:WaitForChild("UIKit")) -- confetti only
local UITheme = require(Shared:WaitForChild("UITheme"))
local StoreConfig = require(Shared:WaitForChild("StoreConfig"))
local C = UITheme.c

local SHOW_AFTER = 60 -- seconds after joining before the STORE button appears (give first, ask later)

local StoreController = {}
local player = Players.LocalPlayer

function StoreController.Start()
	local remote = Remotes.Get("Store")
	local gui = UITheme.new("ScreenGui", { Name = "Store", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 6,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
	local panel = UITheme.panel(gui, "STORE", 0.92, 0.92, 1.7)
	local f = panel.frame
	local open = UITheme.rail("\u{1F6D2}", "STORE", C.yellow, 3, function() UITheme.show(panel, not panel.frame.Visible) end)
	open.Visible = false
	task.delay(SHOW_AFTER, function() open.Visible = true end)

	local coinNote: TextLabel? = nil
	local pages: { [string]: GuiObject } = {}
	local tabs: { [string]: TextButton } = {}
	local function showTab(name: string)
		for n, page in pages do
			page.Visible = n == name
			UITheme.setButton(tabs[n], n, if n == name then C.yellow else C.navy3)
		end
		if coinNote then coinNote.Visible = name == "COINS" end
	end

	local function card(page: GuiObject, i: number, cols: number, icon: string, name: string, text: string, free: string): TextButton
		local c = UITheme.card(page, 0, 0, 1, 1) -- the page grid sizes it
		local img = UITheme.new("ImageLabel", { Image = icon, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.02), Size = UDim2.fromScale(0.3, 0.3) }, c)
		UITheme.new("UIAspectRatioConstraint", { AspectRatio = 1 }, img)
		UITheme.label(c, { Text = string.upper(name), Position = UDim2.fromScale(0.05, 0.34), Size = UDim2.fromScale(0.9, 0.12), TextColor3 = C.yellow })
		UITheme.label(c, { Text = text, Position = UDim2.fromScale(0.06, 0.46), Size = UDim2.fromScale(0.88, 0.19), TextColor3 = C.soft, TextWrapped = true }, 20)
		UITheme.label(c, { Text = "or earn it: " .. free, Position = UDim2.fromScale(0.06, 0.65), Size = UDim2.fromScale(0.88, 0.15),
			TextColor3 = Color3.fromRGB(140, 220, 150), TextWrapped = true }, 20)
		local b = UITheme.button(c, "", C.green, function() end)
		b.Position = UDim2.fromScale(0.1, 0.82)
		b.Size = UDim2.fromScale(0.8, 0.15)
		return b
	end

	local function page(name: string): GuiObject
		local p = UITheme.new("ScrollingFrame", { Name = name, BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromScale(0.04, 0.22),
			Size = UDim2.fromScale(0.92, 0.7), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4,
			ScrollBarImageColor3 = C.line }, f)
		UITheme.new("UIGridLayout", { CellSize = UDim2.new(0.31, 0, 0, 190), CellPadding = UDim2.new(0.025, 0, 0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, p)
		pages[name] = p
		local t = UITheme.button(f, name, C.navy3, function() showTab(name) end)
		t.Position = UDim2.fromScale(if name == "PASSES" then 0.25 elseif name == "COINS" then 0.42 else 0.59, 0.04)
		t.Size = UDim2.fromScale(0.16, 0.12)
		tabs[name] = t
		return p
	end

	-- passes: buy once, keep forever
	local passPage = page("PASSES")
	for i, pass in StoreConfig.PASSES do
		local buy = card(passPage, i, 3, pass.icon, pass.name, pass.text, pass.free)
		local attr = "Pass_" .. pass.key
		local function refresh()
			if player:GetAttribute(attr) == true then
				UITheme.setButton(buy, "OWNED \u{2713}", C.green)
			elseif pass.id == 0 then
				UITheme.setButton(buy, "SOON", C.grey)
			else
				UITheme.setButton(buy, "R$ " .. pass.price, C.yellow)
			end
		end
		refresh()
		player:GetAttributeChangedSignal(attr):Connect(refresh)
		buy.Activated:Connect(function()
			if player:GetAttribute(attr) ~= true and pass.id ~= 0 then remote:FireServer({ kind = "pass", key = pass.key }) end
		end)
	end

	-- coin packs: buy any time
	local packPage = page("COINS")
	for i, pack in StoreConfig.PACKS do
		local buy = card(packPage, i, 3, pack.icon, pack.name, pack.text, pack.free)
		UITheme.setButton(buy, if pack.id == 0 then "SOON" else "R$ " .. pack.price, if pack.id == 0 then C.grey else C.yellow)
		buy.Activated:Connect(function()
			if pack.id ~= 0 then remote:FireServer({ kind = "pack", key = pack.key }) end
		end)
	end
	coinNote = UITheme.label(f, { Text = "Coins are always free to earn by driving too!", Position = UDim2.fromScale(0.04, 0.93), Size = UDim2.fromScale(0.92, 0.06),
		TextColor3 = C.soft, Visible = false })

	-- offers: Rush Boost (repeat), Roblox Premium (free perk, Roblox's own prompt), Starter Pack (once, then hidden)
	local offerPage = page("OFFERS")
	local rush = StoreConfig.pack("Rush") :: StoreConfig.Pack
	local rushBuy = card(offerPage, 1, 3, rush.icon, rush.name, rush.text, rush.free)
	UITheme.setButton(rushBuy, "R$ " .. rush.price, C.yellow)
	rushBuy.Activated:Connect(function() remote:FireServer({ kind = "pack", key = "Rush" }) end)
	local premBuy = card(offerPage, 2, 3, "", "Roblox Premium", "+10% coins from fares, tricks and runs", "driving pays everyone")
	UITheme.label(premBuy.Parent :: Frame, { Text = "+10%", Position = UDim2.fromScale(0.1, 0.1), Size = UDim2.fromScale(0.8, 0.3), TextColor3 = C.yellow }, 60)
	local function premRefresh()
		if player:GetAttribute("Premium") == true then UITheme.setButton(premBuy, "ACTIVE \u{2713}", C.green) else UITheme.setButton(premBuy, "GET PREMIUM", C.yellow) end
	end
	premRefresh()
	player:GetAttributeChangedSignal("Premium"):Connect(premRefresh)
	premBuy.Activated:Connect(function()
		if player:GetAttribute("Premium") ~= true then remote:FireServer({ kind = "premium" }) end
	end)
	local starter = StoreConfig.pack("Starter") :: StoreConfig.Pack
	local starterBuy = card(offerPage, 3, 3, starter.icon, starter.name .. " (once)", starter.text, starter.free)
	UITheme.setButton(starterBuy, "R$ " .. starter.price, C.yellow)
	starterBuy.Activated:Connect(function()
		if player:GetAttribute("Starter") ~= true then remote:FireServer({ kind = "pack", key = "Starter" }) end
	end)
	local function starterRefresh() (starterBuy.Parent :: Frame).Visible = player:GetAttribute("Starter") ~= true end
	starterRefresh()
	player:GetAttributeChangedSignal("Starter"):Connect(starterRefresh)
	showTab("PASSES")

	-- HUD chips: top-right stack (UITheme keeps at most 2 visible, by priority)
	local rushSt = UITheme.statusChip(3, C.yellow, "\u{26A1}")
	local function rushTick()
		local left = player:GetAttribute("RushLeft")
		local on = type(left) == "number" and left > 0
		rushSt.want(on)
		if on then rushSt.label.Text = string.format("x2 BOOST %d:%02d", left // 60, left % 60) end
	end
	rushTick()
	player:GetAttributeChangedSignal("RushLeft"):Connect(rushTick)
	local premSt = UITheme.statusChip(5, C.green, "\u{2B50}")
	premSt.label.Text = "PREMIUM +10%"
	local function premChipRefresh() premSt.want(player:GetAttribute("Premium") == true) end
	premChipRefresh()
	player:GetAttributeChangedSignal("Premium"):Connect(premChipRefresh)

	-- celebration after the server granted something
	local thanks = UITheme.label(gui, { Text = "", Visible = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3),
		Size = UDim2.fromScale(0.6, 0.1), TextColor3 = C.yellow, ZIndex = 30 }, 48)
	local thanksScale = UITheme.new("UIScale", {}, thanks)
	remote.OnClientEvent:Connect(function(msg: any)
		if type(msg) ~= "table" or msg.type ~= "Bought" then return end
		local pass = StoreConfig.pass(msg.key)
		thanks.Text = if pass then pass.name .. " is yours!" elseif msg.key == "Rush" then "RUSH BOOST: x2 COINS!"
			elseif msg.key == "Starter" then "STARTER PACK is yours!" else "+" .. tostring(msg.coins) .. " COINS!"
		thanks.Visible = true
		UITheme.pop(thanksScale, true)
		UITheme.sounds:Play("Purchase")
		UITheme.sounds:Play("Fanfare")
		UIKit.confetti(gui :: any)
		task.delay(2.5, function() thanks.Visible = false end)
	end)
end

return StoreController
