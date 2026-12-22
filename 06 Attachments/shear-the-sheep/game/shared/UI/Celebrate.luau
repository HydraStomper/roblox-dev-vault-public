--!strict
-- Celebrate: Task B (owner, 2026-11-08: "add clear responses for purchases, upgrades, and completed tasks"). One big moment in the middle of the screen:
-- the thing's icon, a big word ("NEW TOOL!", "UPGRADED!", "FIELD CLEARED!"), one short line under it, a burst of stars and a sound. Used in both places.
-- Several in a row wait their turn. Start(place) listens for what the server says happened (Spent, Reward) and, in a run, for a field being cleared.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local IconMap = require(Shared:WaitForChild("IconMap"))
local Store = require(Shared:WaitForChild("Store"))
local Kit = require(script.Parent.Kit)

local Celebrate = {}

local player = Players.LocalPlayer
local FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
local GOLD = Color3.fromRGB(255, 214, 60)
local GREEN = Color3.fromRGB(120, 255, 120)
local CYAN = Color3.fromRGB(110, 220, 255)
local PINK = Color3.fromRGB(255, 120, 220)
local HOLD = 1.7
local STARS = 12

type Item = { title: string, sub: string, icon: string?, colour: Color3, sound: string? }
local queue: { Item } = {}
local busy = false
local playSound: (name: string) -> () = function() end
local gui: ScreenGui
local box: Frame
local scale: UIScale
local icon: ImageLabel
local title: TextLabel
local sub: TextLabel
local stars: { ImageLabel } = {}

local function label(name: string, y: number, h: number, stroke: number): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.AnchorPoint = Vector2.new(0.5, 0)
	l.Position = UDim2.fromScale(0.5, y)
	l.Size = UDim2.fromScale(1, h)
	l.BackgroundTransparency = 1
	l.FontFace = FONT
	l.TextScaled = true
	l.TextColor3 = Color3.new(1, 1, 1)
	local s = Instance.new("UIStroke")
	s.Thickness = stroke
	s.Color = Color3.fromRGB(20, 20, 30)
	s.Parent = l
	l.Parent = box
	return l
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "Celebrate"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 15
	gui.Enabled = false
	box = Instance.new("Frame")
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.33)
	box.Size = UDim2.fromScale(0.46, 0.3)
	box.BackgroundTransparency = 1
	box.Parent = gui
	scale = Instance.new("UIScale")
	scale.Parent = box
	icon = Instance.new("ImageLabel")
	icon.AnchorPoint = Vector2.new(0.5, 0)
	icon.Position = UDim2.fromScale(0.5, 0)
	icon.Size = UDim2.fromScale(0.3, 0.42)
	icon.BackgroundTransparency = 1
	icon.ScaleType = Enum.ScaleType.Fit
	icon.ZIndex = 2
	icon.Parent = box
	title = label("Title", 0.42, 0.34, 4)
	sub = label("Sub", 0.78, 0.18, 2.5)
	for i = 1, STARS do
		local s = Instance.new("ImageLabel")
		s.AnchorPoint = Vector2.new(0.5, 0.5)
		s.BackgroundTransparency = 1
		s.Image = IconMap.FxStar or ""
		s.Size = UDim2.fromScale(0.06, 0.09)
		s.Visible = false
		s.Parent = box
		stars[i] = s
	end
	gui.Parent = player:WaitForChild("PlayerGui")
end

-- stars fly out from the icon and fade, in the moment's colour
local function burst(colour: Color3)
	for i, s in stars do
		local a = (i / STARS) * math.pi * 2 + math.random() * 0.4
		local d = 0.32 + math.random() * 0.18
		s.Position = UDim2.fromScale(0.5, 0.2)
		s.ImageColor3 = if i % 2 == 0 then Color3.new(1, 1, 1) else colour
		s.ImageTransparency = 0
		s.Rotation = math.random(0, 360)
		s.Visible = true
		local info = TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(s, info, { Position = UDim2.fromScale(0.5 + math.cos(a) * d, 0.2 + math.sin(a) * d * 1.2), Rotation = s.Rotation + 180, ImageTransparency = 1 }):Play()
	end
end

local function nextOne()
	local it = table.remove(queue, 1)
	if not it then
		busy = false
		gui.Enabled = false
		return
	end
	busy = true
	icon.Image = (it.icon and IconMap[it.icon]) or ""
	icon.Visible = icon.Image ~= ""
	title.Text = it.title
	title.TextColor3 = it.colour
	sub.Text = it.sub
	for _, l in { title, sub } do
		l.TextTransparency = 0;
		(l:FindFirstChildOfClass("UIStroke") :: UIStroke).Transparency = 0
	end
	icon.ImageTransparency = 0
	gui.Enabled = true
	scale.Scale = 0.3
	TweenService:Create(scale, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	burst(it.colour)
	if it.sound then playSound(it.sound) end
	task.delay(HOLD, function()
		local out = TweenInfo.new(0.25)
		for _, l in { title, sub } do
			TweenService:Create(l, out, { TextTransparency = 1 }):Play()
			TweenService:Create(l:FindFirstChildOfClass("UIStroke") :: UIStroke, out, { Transparency = 1 }):Play()
		end
		TweenService:Create(icon, out, { ImageTransparency = 1 }):Play()
		TweenService:Create(scale, out, { Scale = 0.85 }):Play()
		task.delay(0.3, nextOne)
	end)
end

function Celebrate.Show(titleText: string, subText: string, iconName: string?, colour: Color3?, sound: string?)
	if not gui then return end
	if #queue >= 3 then table.remove(queue, 1) end
	table.insert(queue, { title = titleText, sub = subText, icon = iconName, colour = colour or GOLD, sound = sound })
	if not busy then nextOne() end
end

local function find(list: { any }, id: string): any
	for _, x in list do
		if x.id == id then return x end
	end
	return nil
end

-- what a purchase gave you, in a kid's words
local function spent(kind: string, id: string)
	if kind == "tool" then
		local t = Config.Tools[Config.ToolIndex[id]]
		if t then Celebrate.Show("NEW TOOL!", t.name, t.id, GOLD, "Upgrade") end
	elseif kind == "carrier" then
		local c = Config.Carriers[Config.CarrierIndex[id]]
		if c then Celebrate.Show("BIGGER BASKET!", c.name .. ": holds " .. c.capacity .. " wool", c.id, CYAN, "Upgrade") end
	elseif kind == "helper" then
		-- pre-ads audit: phones have no number keys (same words as PopupsUI's lift hint)
		Celebrate.Show("NEW HELPER!", if Kit.IsPhone() then "Fluff Bomb: tap its button to throw it" else "Fluff Bomb: press 2 to throw it", "FluffBomb", PINK, "Upgrade")
	elseif kind == "upgrade" then
		local u = find(Config.Upgrades, id)
		local run = Store.Run
		local level = ((run.upgrades and run.upgrades[id]) or 0) + 1
		if u then Celebrate.Show("UPGRADED!", u.name .. " level " .. level, u.icon, GREEN, "LevelUp") end
	elseif kind == "lift" then
		Celebrate.Show("LIFT BOUGHT!", if Kit.IsPhone() then "Tap the lift button to go up" else "Press 3 to stand on it and go up", "ArrowUp", CYAN, "Upgrade")
	elseif kind == "wagon" then
		Celebrate.Show("TRACTOR BOUGHT!", "Get it at the Gear Shed", "FarmTractor", GOLD, "Upgrade")
	elseif kind == "perk" then
		local p = find(Config.Perks, id)
		local perks = Store.Profile.perks or {}
		local level = (perks[id] or 0) + 1
		if p then Celebrate.Show("PERK UP!", p.name .. " level " .. level, "Upgrade", GREEN, "LevelUp") end
	end
end

local function reward(kind: string, a: any, b: any)
	if kind == "badge" then
		Celebrate.Show("BADGE!", tostring(a), "GoldBadge", GOLD, "Milestone")
	elseif kind == "daily" then
		Celebrate.Show("DAY " .. tostring(a) .. " REWARD!", "+" .. tostring(b) .. " gems", "Gift", PINK, "ChestOpen")
	elseif kind == "group" then
		Celebrate.Show("THANKS FOR JOINING!", "+" .. tostring(a) .. " gems", "Gift", PINK, "ChestOpen")
	elseif kind == "robux" then
		Celebrate.Show("THANK YOU!", "You got " .. tostring(a) .. "!", "Robux", GREEN, "Purchase")
	elseif kind == "cosmetic" then
		-- a Cosmetic Shop buy: a is the item's name, b its icon. It is worn straight away.
		Celebrate.Show("NEW LOOK!", tostring(a) .. ", you're wearing it!", tostring(b or "Gift"), PINK, "Purchase")
	end
end

-- a run: every sheep in the newest field sheared
local function watchFields()
	local state = ReplicatedStorage:WaitForChild("RunState")
	local last: { [number]: number } = {}
	for p = 1, 8 do last[p] = (state:GetAttribute("Left" .. p) or 1) :: number end
	state.AttributeChanged:Connect(function(a)
		local p = tonumber(string.match(a, "^Left(%d)$"))
		if not p then return end
		local now = (state:GetAttribute(a) or 0) :: number
		if now == 0 and last[p] > 0 and p == state:GetAttribute("Pasture") then
			Celebrate.Show("FIELD CLEARED!", "Every sheep in " .. Config.Pastures[p].name .. " is sheared!", "Trophy", GOLD, "Fanfare")
		end
		last[p] = now
	end)
end

function Celebrate.Start(place: string, sound: (name: string) -> ())
	playSound = sound
	build()
	Remotes.Get("Spent").OnClientEvent:Connect(spent)
	Remotes.Get("Reward").OnClientEvent:Connect(reward)
	if place == "run" then task.spawn(watchFields) end
end

return Celebrate
