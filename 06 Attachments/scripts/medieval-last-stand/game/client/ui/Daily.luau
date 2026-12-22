--!strict
-- Daily (StarterPlayerScripts.UI): the DAILY REWARDS window and the lobby's DAILY and WATCH buttons.
-- (2026-11-21, owner: "redo the UIs ... in Figma first, then on Studio") The window is the imported screen
-- "DailyRewards" (Figma frame 115:2, game style): seven day cards, today's card has the crimson TODAY tag and a
-- gold outline, claimed days are dimmed with a gold tick, one big CLAIM button (easy on a phone) that counts down
-- to the next reward. Day 2 and day 7 are weapon skins only the daily reward gives (Rust Fang, Solar): their
-- cards show the real 3D model. Data: Cosmetics.Daily; the server checks everything (EconomyService "Daily");
-- attributes DailyDay (next day 1..7) and DailyAt (os.time it can be claimed).
-- Lobby buttons (cloned from SETTINGS, so they match the design's tiles): DAILY (gift, red dot when a reward is
-- waiting) and WATCH (spyglass: spectate the match that is on right now), on the right side of the screen.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cosmetics = require(Shared:WaitForChild("Cosmetics"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Swords = require(Shared:WaitForChild("Swords"))
local UIAnim = require(script.Parent.UIAnim)
local Screens = require(script.Parent.Screens)
local SwordMenus = require(script.Parent.SwordMenus)
local Popups = require(script.Parent.Popups)
local HudController = require(script.Parent.Parent:WaitForChild("Controllers"):WaitForChild("HudController"))

local Daily = {}

local player = Players.LocalPlayer
local GOLD_HI = Color3.fromRGB(246, 220, 156)
local GOLD_DEEP = Color3.fromRGB(169, 132, 74)
local GIFT_IMAGE = "rbxassetid://123946288836787" -- AI icon sheet 112:2 (gift chest)
local SPYGLASS_IMAGE = "rbxassetid://75368622927610" -- AI icon sheet 112:2 (spyglass)

local function find(root: Instance, name: string): any
	return root:FindFirstChild(name, true)
end

local canvas: GuiObject
local claimButton: GuiObject
local claimLabel: TextLabel
local dot: GuiObject? = nil

local function day(): number
	local v = player:GetAttribute("DailyDay")
	return if type(v) == "number" then v else 1
end
local function readyAt(): number
	local v = player:GetAttribute("DailyAt")
	return if type(v) == "number" then v else math.huge
end
local function ready(): boolean
	return os.time() >= readyAt()
end

-- a card's own outline (the import may have lifted it onto the card's texture picture "Art")
local function strokeOf(card: Instance): UIStroke?
	local s = card:FindFirstChildOfClass("UIStroke")
	if s then return s end
	local art = card:FindFirstChild("Art")
	return if art then art:FindFirstChildOfClass("UIStroke") else nil
end

local function tint(button: GuiObject, color: Color3)
	if button:IsA("ImageButton") or button:IsA("ImageLabel") then button.ImageColor3 = color end
	local art = button:FindFirstChild("Art")
	if art and art:IsA("ImageLabel") then art.ImageColor3 = color end
end

local function draw()
	if not canvas then return end
	local today = day()
	local can = ready()
	for i = 1, #Cosmetics.Daily do
		local card = find(canvas, "Day" .. i) :: GuiObject?
		if not card then continue end
		local done = (i < today) or (i == today and not can)
		local current = i == today and can
		local doneCover = find(canvas, "Day" .. i .. "Done") :: GuiObject?
		if doneCover then doneCover.Visible = done end
		local todayTag = find(canvas, "Day" .. i .. "Today") :: GuiObject?
		if todayTag then todayTag.Visible = current end
		local s = strokeOf(card)
		-- imported outlines are sized relative to the card: change them only through UIAnim.StrokeTo
		if s and i ~= #Cosmetics.Daily then UIAnim.StrokeTo(s, if current then 2 else 1, if current then GOLD_HI else GOLD_DEEP, 0) end
	end
	if can then
		claimLabel.Text = "CLAIM DAY " .. today
		tint(claimButton, Color3.new(1, 1, 1))
	else
		local left = math.max(0, readyAt() - os.time())
		claimLabel.Text = string.format("NEXT IN %dH %02dM", left // 3600, (left % 3600) // 60)
		tint(claimButton, Color3.fromRGB(120, 110, 100))
	end
	if dot then dot.Visible = can end
end

function Daily.Open()
	if Screens.IsOpen("DailyRewards") then return end
	Screens.Open("DailyRewards")
	draw()
	for i = 1, #Cosmetics.Daily do
		local card = find(canvas, "Day" .. i) :: GuiObject?
		if card then UIAnim.Pop(card, 0.12 + 0.05 * i, 0.5) end
	end
end

function Daily.Close()
	if Screens.IsOpen("DailyRewards") then Screens.Close("DailyRewards") end
end

local function setup()
	local s = Screens.Get("DailyRewards")
	canvas = s.canvas
	claimButton = find(canvas, "ClaimButton")
	claimLabel = find(claimButton, "ClaimButtonLabel")
	UIAnim.Button(find(canvas, "CloseButton"), Daily.Close)
	UIAnim.Button(claimButton :: GuiButton, function()
		if ready() then
			Remotes.Get("Shop"):FireServer("Daily")
		else
			UIAnim.Shake(claimButton)
		end
	end)
	-- the cards say what the data says; skin days show the real skin turning in 3D
	for i, r in Cosmetics.Daily do
		local amount = find(canvas, "Day" .. i .. "Amount") :: TextLabel?
		if amount then
			amount.Text = if r.kind == "Coins" then tostring(r.amount) .. " COINS" elseif r.kind == "Gems" then tostring(r.amount) .. " GEMS"
				elseif r.kind == "Skin" then (if i == #Cosmetics.Daily then "LEGENDARY SKIN" else "SKIN") else "CRATE"
		end
		if r.kind == "Skin" and r.skin then
			local skin = Swords.Skin(r.skin)
			local name = find(canvas, "Day" .. i .. "Name") :: TextLabel?
			if name then name.Text = r.skin:upper() end
			local icon = find(canvas, "Day" .. i .. "Icon") :: ImageLabel?
			if icon and skin then
				icon.Image = ""
				SwordMenus.Viewport(icon, skin.name)
			end
		end
	end
end

-- the DAILY and WATCH buttons on the right of the lobby (design LobbyHUD: MenuDaily, MenuWatch)
local function lobbyButtons()
	local lobby = Screens.Get("LobbyHUD").canvas
	local src = lobby:FindFirstChild("SettingsButton") :: GuiObject?
	if not src then return end
	local function make(name: string, text: string, image: string, y: number): GuiObject
		local b = src:Clone()
		b.Name = name
		-- the design's right column: x 1768..1884, tiles 128 px apart from y 236 (centres, 1920x1080); UI.Layout
		-- places it from DesignRect (the same group as the settings button, so the column stays one piece)
		local r = src:GetAttribute("DesignRect")
		if typeof(r) == "Rect" then
			local w, h = r.Width, r.Height
			b:SetAttribute("DesignRect", Rect.new(1826 - w / 2, y - h / 2, 1826 + w / 2, y + h / 2))
			-- their own column, pinned to the top right (the settings button's group is the left column)
			b:SetAttribute("GroupRect", Rect.new(1826 - w / 2, 294 - h / 2, 1826 + w / 2, 422 + h / 2))
			b:SetAttribute("GroupAnchor", Vector2.new(1, 0))
		else
			b.Position = UDim2.fromScale(1826 / 1920, y / 1080)
		end
		for _, d in b:GetDescendants() do
			if d:IsA("TextLabel") then d.Text = text end
			if d:IsA("ImageLabel") and d.Name:match("Icon$") then d.Image = image end
			if d:GetAttribute("ShadowFor") then d:Destroy() end
		end
		b.Parent = src.Parent
		return b
	end
	local dailyB = make("DailyButton", "DAILY", GIFT_IMAGE, 294)
	local watchB = make("WatchButton", "WATCH", SPYGLASS_IMAGE, 422)
	-- the red dot (design MenuDailyDot): a reward is waiting
	local d = Instance.new("Frame")
	d.Name = "Dot"
	d.AnchorPoint = Vector2.new(0.5, 0.5)
	d.Position = UDim2.fromScale(0.94, 0.06)
	d.Size = UDim2.fromScale(0.24, 0.24)
	d.BackgroundColor3 = Color3.fromRGB(226, 59, 50)
	d.ZIndex = dailyB.ZIndex + 10
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.Parent = d
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = d
	local st = Instance.new("UIStroke")
	st.Thickness = 3
	st.Color = Color3.fromRGB(26, 19, 12)
	st.Parent = d
	d.Parent = dailyB
	dot = d
	UIAnim.Button(dailyB :: GuiButton, Daily.Open)
	UIAnim.Button(watchB :: GuiButton, function()
		local match = ReplicatedStorage:FindFirstChild("Match")
		if match and match:GetAttribute("State") == "Playing" then
			HudController.SpectateAction:Fire("Start")
		else
			Popups.Note("NO FIGHT RIGHT NOW", "Tap WATCH while a match is on to see the fighters!")
		end
	end)
	-- the dot breathes so it is noticed
	task.spawn(function()
		while dailyB.Parent do
			if d.Visible then UIAnim.Bump(d, 1.3) end
			task.wait(1.2)
		end
	end)
end

function Daily.Init()
	setup()
	lobbyButtons()
	for _, a in { "DailyDay", "DailyAt" } do
		player:GetAttributeChangedSignal(a):Connect(draw)
	end
	-- the countdown on the button
	task.spawn(function()
		while true do
			task.wait(20)
			draw()
		end
	end)
	-- open by itself in the lobby when a reward is ready (once per visit to the lobby)
	local shown = false
	local function maybe()
		if shown or player:GetAttribute("DataLoaded") ~= true or player:GetAttribute("InMatch") == true then return end
		if not ready() or Screens.Current() ~= nil or Screens.IsOpen("Spectate") then return end -- never over spectating
		shown = true
		task.delay(2.5, function()
			if player:GetAttribute("InMatch") ~= true and Screens.Current() == nil and not Screens.IsOpen("Spectate") then Daily.Open() end
		end)
	end
	player:GetAttributeChangedSignal("DataLoaded"):Connect(maybe)
	player:GetAttributeChangedSignal("DailyAt"):Connect(maybe)
	player:GetAttributeChangedSignal("InMatch"):Connect(function()
		if player:GetAttribute("InMatch") == true then
			Daily.Close()
			shown = false
		else
			task.delay(4, maybe)
		end
	end)
	task.delay(3, maybe)
	draw()
end

-- the server's answer to a claim: the card bursts, the reward flies in (crates open with the crate reel, skins go
-- to the showcase room)
function Daily.Claimed(dayNumber: number, kind: string, amount: number, burst: (kind: string, amount: number) -> ())
	local card = find(canvas, "Day" .. dayNumber) :: GuiObject?
	if card then
		UIAnim.Bump(card, 1.2)
		local s = strokeOf(card)
		if s then
			s.Color = Color3.new(1, 1, 1)
			TweenService:Create(s, TweenInfo.new(0.6), { Color = GOLD_DEEP }):Play()
		end
	end
	if kind == "Coins" or kind == "Gems" then
		burst(kind, amount)
	else
		task.delay(0.6, Daily.Close) -- the crate reel / the showcase takes over
	end
	draw()
end

return Daily
