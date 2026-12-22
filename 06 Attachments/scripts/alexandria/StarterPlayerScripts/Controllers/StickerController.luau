--!strict
-- StickerController (client; every mode but the Lobby): the City sticker book. A BOOK button (left column, above PAINT)
-- opens STICKER BOOK: a progress bar "12 / 40", the next milestone reward, four page tabs, and a grid of stickers:
-- found ones in colour with their name, missing ones as dark "?" silhouettes. A new sticker pops a "NEW STICKER!" card
-- (several at once become "+5 NEW STICKERS!"); the BOOK button gets a "!" until the book is opened. Milestones
-- (25 / 50 / 100 %) get a fanfare and confetti. The server ("Sticker" remote) decides everything.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local UIKit = require(Shared:WaitForChild("UIKit"))
local PlaceConfig = require(Shared:WaitForChild("PlaceConfig"))
local StickerConfig = require(Shared:WaitForChild("StickerConfig"))
local C = UIKit.C

local StickerController = {}
local player = Players.LocalPlayer

function StickerController.Start()
	if PlaceConfig.mode() == "Lobby" then return end
	local remote = Remotes.Get("Sticker")
	local gui = UIKit.gui("Stickers", 5)
	local got: { [string]: boolean } = {}
	local page = StickerConfig.PAGES[1]
	local total = #StickerConfig.LIST

	local panel = UIKit.panel(gui, "STICKER BOOK", 0.62, 0.78, 1.35)
	local f = panel.frame
	local barBack = UIKit.box(f, 0.05, 0.18, 0.62, 0.065, C.BLK, { BorderSizePixel = 0 })
	UIKit.round(barBack, 0.5)
	local barFill = UIKit.box(barBack, 0, 0, 0.001, 1, C.GREEN, { BorderSizePixel = 0 })
	UIKit.round(barFill, 0.5)
	local count = UIKit.label(barBack, { Text = "0 / " .. total, Size = UDim2.fromScale(0.9, 0.85), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 3 })
	local nextText = UIKit.label(f, { Text = "", Position = UDim2.fromScale(0.69, 0.18), Size = UDim2.fromScale(0.27, 0.065), TextColor3 = C.YEL })
	local tabs: { [string]: TextButton } = {}
	local grid = UIKit.new("Frame", { Position = UDim2.fromScale(0.05, 0.37), Size = UDim2.fromScale(0.9, 0.58), BackgroundTransparency = 1 }, f)
	UIKit.new("UIGridLayout", { CellSize = UDim2.fromScale(0.19, 0.3), CellPadding = UDim2.fromScale(0.0125, 0.03), SortOrder = Enum.SortOrder.LayoutOrder }, grid)

	local function draw()
		local n = 0
		for _ in got do n += 1 end
		count.Text = n .. " / " .. total
		TweenService:Create(barFill, TweenInfo.new(0.3), { Size = UDim2.fromScale(math.max(n / total, 0.001), 1) }):Play()
		nextText.Text = "ALL DONE! ⭐"
		for _, m in StickerConfig.MILESTONES do
			if n * 100 < m.pct * total then nextText.Text = m.pct .. "%: +" .. m.coins; break end
		end
		for name, b in tabs do UIKit.setButton(b, name, if name == page then C.YEL else C.NAVY2) end
		for _, c in grid:GetChildren() do if c:IsA("Frame") then c:Destroy() end end
		local i = 0
		for _, s in StickerConfig.LIST do
			if s.page ~= page then continue end
			i += 1
			local have = got[s.id] == true
			local cell = UIKit.new("Frame", { LayoutOrder = i, BackgroundColor3 = if have then C.NAVY2 else C.BLK }, grid)
			UIKit.round(cell, 0.15)
			UIKit.stroke(cell, if have then C.YEL else C.GREY, 2)
			UIKit.label(cell, { Text = if have then s.icon else "?", Position = UDim2.fromScale(0.1, 0.05), Size = UDim2.fromScale(0.8, 0.58),
				TextColor3 = if have then C.WHITE else C.GREY })
			UIKit.label(cell, { Text = if have then s.name else "???", Position = UDim2.fromScale(0.05, 0.66), Size = UDim2.fromScale(0.9, 0.28),
				TextColor3 = if have then C.WHITE else C.GREY })
		end
	end
	for k, name in StickerConfig.PAGES do
		tabs[name] = UIKit.button(f, name, 0.05 + (k - 1) * 0.228, 0.25, 0.215, 0.12, C.NAVY2, function() page = name; draw() end)
	end

	local UITheme = require(game:GetService("ReplicatedStorage").Shared.UITheme)
	local open = UITheme.rail("📖", "BOOK", UITheme.c.navy3, 6, function()
		UIKit.show(panel, not panel.frame.Visible)
		draw()
	end)
	local dot = UIKit.label(open, { Text = "!", Position = UDim2.fromScale(0.78, -0.25), Size = UDim2.fromScale(0.3, 0.6), TextColor3 = C.YEL, Visible = false })
	panel.frame:GetPropertyChangedSignal("Visible"):Connect(function() if panel.frame.Visible then dot.Visible = false end end)

	-- "NEW STICKER!" card; new ones while the card is up merge into one card
	local card = UIKit.box(gui, 0.5, 0.3, 0.3, 0.13, C.NAVY, { AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, ZIndex = 20 })
	UIKit.round(card, 0.2)
	UIKit.stroke(card, C.YEL, 3)
	local cardTop = UIKit.label(card, { Text = "NEW STICKER!", Position = UDim2.fromScale(0.05, 0.06), Size = UDim2.fromScale(0.9, 0.4), TextColor3 = C.YEL, ZIndex = 21 })
	local cardName = UIKit.label(card, { Text = "", Position = UDim2.fromScale(0.05, 0.5), Size = UDim2.fromScale(0.9, 0.4), ZIndex = 21 })
	local cardScale = UIKit.new("UIScale", {}, card)
	local fresh: { string } = {}
	local token = 0
	local function showNew()
		if #fresh == 1 then
			local s = StickerConfig.BY_ID[fresh[1]]
			cardTop.Text = "NEW STICKER!"
			cardName.Text = (if s then s.icon .. " " .. s.name else "")
		else
			cardTop.Text = "+" .. #fresh .. " NEW STICKERS!"
			cardName.Text = "OPEN YOUR BOOK"
		end
		card.Visible = true
		UIKit.pop(cardScale, 0.5)
		UIKit.sounds:Play("Pop")
		dot.Visible = not panel.frame.Visible
		token += 1
		local mine = token
		task.delay(2.5, function() if token == mine then card.Visible = false; table.clear(fresh) end end)
	end

	local banner = UIKit.label(gui, { Text = "", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(0.7, 0.1),
		TextColor3 = C.YEL, Visible = false, ZIndex = 30 })

	remote.OnClientEvent:Connect(function(msg: any)
		if type(msg) ~= "table" then return end
		if msg.type == "State" then
			table.clear(got)
			for _, id in msg.got do got[id] = true end
			if panel.frame.Visible then draw() end
		elseif msg.type == "New" then
			table.insert(fresh, msg.id)
			showNew()
		elseif msg.type == "Milestone" then
			UIKit.sounds:Play("Milestone")
			UIKit.sounds:Play("Coin")
			UIKit.confetti(gui)
			banner.Text = "STICKER BOOK " .. msg.pct .. "%! +" .. msg.coins .. " COINS"
			banner.Visible = true
			UIKit.pop(UIKit.new("UIScale", {}, banner), 0.5)
			task.delay(2.5, function() banner.Visible = false end)
		end
	end)

	while not player:GetAttribute("DataLoaded") do player:GetAttributeChangedSignal("DataLoaded"):Wait() end
	remote:FireServer({ action = "get" })
end

return StickerController
