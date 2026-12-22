--!strict
-- TitleMenus (StarterPlayerScripts.UI): the Locker's TITLES tab.
-- (2026-11-21, owner: "redo the UIs ... in Figma first") It is now its own imported screen "LockerTitles" (Figma
-- frame 118:2): the same Locker window with TITLES picked, a SORT button, and a 2-across scroll list of title cards
-- (scroll picture, the title in its rarity colour, what to do, a progress bar with "3 / 5" or DONE, a WORN tag on the
-- worn one, a padlock while it is locked). The left side shows how the tag looks over your head. Tap a card to
-- pick it, WEAR TITLE to wear it (TAKE OFF on the worn one). The ARMOR and SKINS tabs go back to the Locker screen
-- (the window stays still, like the shop tabs).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Swords = require(Shared:WaitForChild("Swords"))
local Titles = require(Shared:WaitForChild("Titles"))
local UIAnim = require(script.Parent.UIAnim)
local Popups = require(script.Parent.Popups)
local Screens = require(script.Parent.Screens)

local TitleMenus = {}

local player = Players.LocalPlayer
local GOLD_HI = Color3.fromRGB(246, 220, 156)

local function find(root: Instance, name: string): any
	return root:FindFirstChild(name, true)
end
local function hex(n: number): Color3
	return Color3.fromRGB(n // 65536, (n // 256) % 256, n % 256)
end
-- the design's rarity colours (dark edge, bright middle)
local PAIRS: { [string]: { number } } = {
	Common = { 0x8f969f, 0xc9ced6 }, Uncommon = { 0x2f8f4a, 0x62cf7c }, Rare = { 0x1c5fb8, 0x5aa2f2 },
	Epic = { 0x6a2fb0, 0xa873ec }, Legendary = { 0xd98a02, 0xf9d43c }, Mythic = { 0xa0183c, 0xff5078 },
}
local function pair(rarity: string): (Color3, Color3)
	local p = PAIRS[rarity] or PAIRS.Common
	return hex(p[1]), hex(p[2])
end
local function paintTag(tag: Instance, rarity: string)
	local a, b = pair(rarity)
	local g = tag:FindFirstChildOfClass("UIGradient")
	if g then
		g.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, a), ColorSequenceKeypoint.new(0.4, b), ColorSequenceKeypoint.new(0.6, b), ColorSequenceKeypoint.new(1, a) })
	end
	local t = tag:FindFirstChildWhichIsA("TextLabel", true)
	if t then
		t.Text = rarity:upper()
		t.TextColor3 = if rarity == "Legendary" then Color3.fromRGB(20, 12, 0) else Color3.new(1, 1, 1)
		-- the imported label is as wide as the design's sample word: give long words the whole tag
		t.AnchorPoint = Vector2.new(0.5, t.AnchorPoint.Y)
		t.Position = UDim2.new(0.5, 0, t.Position.Y.Scale, t.Position.Y.Offset)
		t.Size = UDim2.new(0.92, 0, t.Size.Y.Scale, t.Size.Y.Offset)
	end
end
-- a card's own outline (the import may have lifted it onto the card's texture picture "Art")
local function strokeOf(card: Instance): UIStroke?
	local s = card:FindFirstChildOfClass("UIStroke")
	if s then return s end
	local art = card:FindFirstChild("Art")
	return if art then art:FindFirstChildOfClass("UIStroke") else nil
end

local SORTS = { { "RARITY", "SORT: BEST" }, { "RARITY_UP", "SORT: COMMON" }, { "NAME", "SORT: A-Z" }, { "OWNED", "SORT: OWNED" } }

type Card = { button: GuiButton, title: Titles.Title }

-- backTo(tab): open the Locker screen on tab 1 (ARMOR) or 2 (SKINS)
function TitleMenus.Setup(backTo: (tab: number) -> ())
	local s = Screens.Get("LockerTitles")
	local w = s.window :: GuiObject
	local grid = w:WaitForChild("TitleGrid") :: ScrollingFrame
	UIAnim.Button(find(w, "CloseButton"), function() Screens.Close() end)
	UIAnim.Button(find(w, "ArmorTabButton"), function() backTo(1) end)
	UIAnim.Button(find(w, "SkinsTabButton"), function() backTo(2) end)
	local equipButton = find(w, "EquipButton") :: GuiButton
	local equipLabel = find(equipButton, "EquipButtonLabel") :: TextLabel?
	local note = find(w, "LockerNote") :: TextLabel?
	local tagTitle = find(w, "TagPreviewTitle") :: TextLabel
	local tagName = find(w, "TagPreviewName") :: TextLabel
	local tagPlate = find(w, "TagPreview") :: GuiObject
	local prarity = find(w, "PreviewRarity") :: GuiObject
	tagName.Text = player.DisplayName

	-- the template: the design's first card (it has the WORN tag), plus a padlock cover from a locked card
	local template = grid:FindFirstChild("Title1Button") :: GuiButton
	local lockTemplate = find(grid, "Title5Lock") :: GuiObject?
	template.Parent = nil
	if lockTemplate then lockTemplate.Parent = nil end
	for _, c in grid:GetChildren() do
		if c:IsA("GuiObject") then c:Destroy() end
	end

	local cards: { Card } = {}
	for i, t in Titles.List do
		local b = template:Clone()
		b.Name = "Title" .. i .. "Button"
		b.LayoutOrder = i
		local _, bright = pair(t.rarity)
		local dark = pair(t.rarity)
		local name = find(b, "Title1Name") :: TextLabel?
		if name then
			name.Text = t.name:upper()
			name.TextColor3 = bright
		end
		local how = find(b, "Title1How") :: TextLabel?
		if how then how.Text = Titles.HowShort(t) end
		-- the imported labels are as wide as the design's sample words: give long titles the card's width (up to the lock)
		for _, l in { name, how } do
			if l then
				l.AnchorPoint = Vector2.new(0, l.AnchorPoint.Y)
				l.Position = UDim2.new(106 / 450, 0, l.Position.Y.Scale, l.Position.Y.Offset)
				l.Size = UDim2.new(0.62, 0, l.Size.Y.Scale, l.Size.Y.Offset)
				l.TextXAlignment = Enum.TextXAlignment.Left
			end
		end
		-- the rarity stripe down the left edge
		for _, d in b:GetDescendants() do
			if d:IsA("UIGradient") and d.Parent and d.Parent:IsA("GuiObject") and (d.Parent :: GuiObject).Size.X.Scale < 0.1 then
				d.Color = ColorSequence.new(bright, dark)
			end
		end
		if lockTemplate then
			local lock = lockTemplate:Clone()
			lock.Name = "Lock"
			lock.Parent = b
		end
		b.Parent = grid
		table.insert(cards, { button = b, title = t })
	end

	local selected = 1
	local function draw(animate: boolean)
		local worn = player:GetAttribute("Title")
		for i, c in cards do
			local has = Titles.Has(player, c.title)
			local lock = c.button:FindFirstChild("Lock") :: GuiObject?
			if lock then lock.Visible = not has end
			local wornTag = find(c.button, "Title1Worn") :: GuiObject?
			if wornTag then wornTag.Visible = worn == c.title.name end
			local now = math.min(Titles.Stat(player, c.title.stat), c.title.need)
			local count = find(c.button, "Title1Count") :: TextLabel?
			if count then count.Text = if has then "DONE" else string.format("%d / %d", now, c.title.need) end
			local fill = find(c.button, "Title1BarFill") :: GuiObject?
			if fill then UIAnim.Fill(fill, if has then 1 else now / math.max(1, c.title.need), if animate then 0.3 else 0) end
			local stroke = strokeOf(c.button)
			-- imported outlines are sized relative to the card: change them only through UIAnim.StrokeTo
			if stroke then UIAnim.StrokeTo(stroke, if i == selected then 2 else 1, if i == selected then GOLD_HI else Color3.fromRGB(169, 132, 74), 0.15) end
		end
		local c = cards[selected]
		if not c then return end
		local _, bright = pair(c.title.rarity)
		tagTitle.Text = c.title.name:upper()
		tagTitle.TextColor3 = bright
		paintTag(prarity, c.title.rarity)
		local has = Titles.Has(player, c.title)
		if equipLabel then
			equipLabel.Text = if not has then "LOCKED" elseif worn == c.title.name then "TAKE OFF" else "WEAR TITLE"
		end
		if note then
			local now = Titles.Stat(player, c.title.stat)
			note.Text = Titles.HowLong(c.title) .. (if has then " Done!" else string.format(" (%d / %d)", math.min(now, c.title.need), c.title.need))
		end
		if animate then UIAnim.Bump(tagPlate, 1.08) end
	end
	for i, c in cards do
		UIAnim.Button(c.button, function()
			if selected ~= i then
				selected = i
				draw(true)
			end
			if not Titles.Has(player, c.title) then UIAnim.Shake(c.button) end
		end)
	end

	-- SORT: each tap changes the order (best first, common first, A-Z, unlocked first)
	local sortIndex = 1
	local sortButton = find(w, "SortButton") :: GuiButton
	local sortLabel = find(sortButton, "SortButtonLabel") :: TextLabel?
	local function applySort()
		local mode = SORTS[sortIndex][1]
		if sortLabel then sortLabel.Text = SORTS[sortIndex][2] end
		local list = table.clone(cards)
		table.sort(list, function(a, b)
			local ra, rb = Swords.RarityIndex(a.title.rarity), Swords.RarityIndex(b.title.rarity)
			if mode == "NAME" then return a.title.name < b.title.name end
			if mode == "OWNED" then
				local ha, hb = Titles.Has(player, a.title), Titles.Has(player, b.title)
				if ha ~= hb then return ha end
			end
			if ra ~= rb then
				if mode == "RARITY_UP" then return ra < rb end
				return ra > rb
			end
			return a.title.name < b.title.name
		end)
		for i, c in list do c.button.LayoutOrder = i end
	end
	UIAnim.Button(sortButton, function()
		sortIndex = sortIndex % #SORTS + 1
		applySort()
		grid.CanvasPosition = Vector2.zero
	end)

	UIAnim.Button(equipButton, function()
		local c = cards[selected]
		if not c then return end
		if not Titles.Has(player, c.title) then
			UIAnim.Shake(equipButton)
			Popups.Note(c.title.name:upper(), Titles.HowLong(c.title))
			return
		end
		Remotes.Get("Shop"):FireServer("EquipTitle", if player:GetAttribute("Title") == c.title.name then "" else c.title.name)
	end)
	player:GetAttributeChangedSignal("Title"):Connect(function()
		if Screens.IsOpen("LockerTitles") then draw(false) end
	end)
	Screens.Opened:Connect(function(name: string)
		if name == "LockerTitles" then
			-- start on the worn title
			local worn = player:GetAttribute("Title")
			for i, c in cards do
				if c.title.name == worn then selected = i end
			end
			applySort()
			draw(false)
		end
	end)
	applySort()
	draw(false)
end

return TitleMenus
