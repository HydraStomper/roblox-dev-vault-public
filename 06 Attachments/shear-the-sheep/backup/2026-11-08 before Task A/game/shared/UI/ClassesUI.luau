--!strict
-- ClassesUI: lobby only (owner, Update 2). The class roll, the same as Make a Burger's: SPIN costs Gems and never Robux, the card flicks through the classes
-- until the server answers, slows down, and lands with a flash. A spin replaces your class. One storage slot keeps a class safe, and Use swaps it back.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Store = require(Shared:WaitForChild("Store"))
local IconMap = require(Shared:WaitForChild("IconMap"))
local Kit = require(script.Parent.Kit)

local ClassesUI = {}

local player = Players.LocalPlayer
local FLICK = 0.06 -- a class every this many seconds until the server answers
local SLOW_STEPS = 12
local spinning = false
local answer: string? = nil
local answered = false
local play: (string, any) -> () = function() end
local pressStand: ((boolean) -> ())? = nil

local function sound(name: string, pitch: number?)
	play(name, { pitch = pitch or 1 })
end

local function def(id: string): any
	return Config.Classes[Config.ClassIndex[id] or 1]
end

local function pill(p: any, rarity: number)
	local r = Config.Rarities[rarity]
	Kit.Restyle(p, r.pal, r.name)
end

-- The big card on the left: the class you have, or the class flicking past during a spin.
local function showCard(id: string)
	local w = (Kit.Canvas("Classes") :: any).Window
	local card = w.YourCard
	local c = def(id)
	card.HatIcon.Image = IconMap["Hat" .. c.id] or ""
	Kit.Set(card.NameLabel, c.name)
	pill(card.RarityPill, c.rarity)
	Kit.Set(card.PerkLabel, c.text)
end

local function draw()
	local w = (Kit.Canvas("Classes") :: any).Window
	local p = Store.Profile
	local box = w.TitleBar:FindFirstChild("GemBox")
	if box then Kit.Set(box.ValueLabel, Kit.Num(p.gems or 0)) end
	local mine = p.class or "Farmhand"
	if not spinning then showCard(mine) end
	for _, c in Config.Classes do
		local card = w:FindFirstChild("Card_" .. string.gsub(c.name, "[^%w]", ""))
		if card then card.YouIcon.Visible = c.id == mine end
	end
	local card = w.YourCard
	local left = math.max(Config.PityAfter - (p.pity or 0), 1)
	Kit.Set(card.PityLabel, "RARE or better in " .. left .. (if left == 1 then " spin!" else " spins!"))
	Kit.Restyle(card.SpinButton, if spinning then "gray" else "purple", "SPIN " .. Config.SpinCost, "Gem")
	local row = card.StoreRow
	local stored = p.classStore or ""
	row.StoredIcon.Image = if stored ~= "" then IconMap["Hat" .. stored] or "" else IconMap.Lock or ""
	Kit.Set(row.StoredLabel, if stored ~= "" then def(stored).name else "Empty slot")
	if stored ~= "" then
		Kit.Restyle(row.StoreButton, "green", "USE")
	else
		Kit.Restyle(row.StoreButton, "cyan", "STORE")
	end
end

local function shake(g: any)
	local base = g.Rotation
	for i = 1, 8 do
		g.Rotation = base + (if i % 2 == 0 then 3 else -3) * (1 - i / 8)
		task.wait(0.04)
	end
	g.Rotation = base
end

local function flash(card: any)
	local f = card.FlashFrame
	f.Visible = true
	f.BackgroundTransparency = 0
	local tw = TweenService:Create(f, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 })
	tw:Play()
	tw.Completed:Once(function() f.Visible = false end)
end

local function reel()
	spinning = true
	answered = false
	draw()
	local w = (Kit.Canvas("Classes") :: any).Window
	local card = w.YourCard
	if pressStand then pressStand(true) end
	local i = math.random(1, #Config.Classes)
	local started = os.clock()
	while not answered and os.clock() - started < 8 do
		i = i % #Config.Classes + 1
		showCard(Config.Classes[i].id)
		sound("UIHover", 1.15)
		task.wait(FLICK)
	end
	local id = answer
	if not id then
		-- no gems, or no answer: the card goes back to what you have
		spinning = false
		if pressStand then pressStand(false) end
		draw()
		return
	end
	for step = 1, SLOW_STEPS do
		i = i % #Config.Classes + 1
		if step == SLOW_STEPS then
			showCard(id)
		else
			showCard(Config.Classes[i].id)
		end
		sound("UIHover", 0.95 + 0.45 * step / SLOW_STEPS)
		task.wait(FLICK + 0.3 * (step / SLOW_STEPS) ^ 2)
	end
	if pressStand then pressStand(false) end
	local c = def(id)
	flash(card)
	Kit.Pop(card, 1.1)
	sound(if c.rarity >= 3 then "Milestone" else "Upgrade")
	if c.rarity >= 4 then shake(card) end
	spinning = false
	draw()
end

-- The wheel on the stand turns while you spin.
local function hookStand()
	local stations = workspace:FindFirstChild("Lobby") and workspace.Lobby:FindFirstChild("Stations")
	local stand = stations and stations:FindFirstChild("ClassStand")
	local wheel = stand and stand:FindFirstChild("Wheel") :: BasePart?
	if not wheel then return end
	local hub = wheel.Position
	local base = wheel.CFrame
	local token = 0
	pressStand = function(on: boolean)
		token += 1
		local mine = token
		if not on then return end
		task.spawn(function()
			local a = 0
			while mine == token do
				a += 0.35
				wheel.CFrame = CFrame.new(hub) * CFrame.Angles(0, 0, -a) * CFrame.new(-hub) * base
				task.wait()
			end
		end)
	end
end

function ClassesUI.Start(playSound: (string, any) -> ())
	play = playSound
	Kit.Closer("Classes")
	local w = (Kit.Canvas("Classes") :: any).Window
	local card = w.YourCard
	card.FlashFrame.Visible = false
	for _, c in Config.Classes do
		local tile = w:FindFirstChild("Card_" .. string.gsub(c.name, "[^%w]", ""))
		if tile then
			tile.HatIcon.Image = IconMap["Hat" .. c.id] or ""
			pill(tile.RarityPill, c.rarity)
			Kit.Set(tile.OddsLabel, string.format("%g%%", Config.ClassOdds(c.id) * 100))
		end
	end
	Kit.Press(card.SpinButton, function()
		if spinning then return end
		if (player:GetAttribute("Gems") or 0) < Config.SpinCost then
			Remotes.Get("SpinClass"):FireServer() -- the server says how many more
			sound("Error")
			return
		end
		answer = nil
		answered = false
		task.spawn(reel)
		Remotes.Get("SpinClass"):FireServer()
	end)
	Kit.Press(card.StoreRow.StoreButton, function()
		if spinning then return end
		if (Store.Profile.classStore or "") ~= "" then
			Remotes.Get("EquipClass"):FireServer()
		else
			Remotes.Get("StoreClass"):FireServer()
		end
	end)
	Remotes.Get("SpinResult").OnClientEvent:Connect(function(id)
		answer = id
		answered = true
	end)
	task.spawn(hookStand)
	Kit.Opened:Connect(function(n) if n == "Classes" then draw() end end)
	Store.Changed:Connect(function() if Kit.IsOpen("Classes") then draw() end end)
end

return ClassesUI
