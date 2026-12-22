--!strict
-- IndexUI: every sheep type and every wool mutation. Two tabs on one grid of twelve tiles. What you have not found stays a question mark.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Store = require(Shared:WaitForChild("Store"))
local IconMap = require(Shared:WaitForChild("IconMap"))
local Kit = require(script.Parent.Kit)

local IndexUI = {}

local tab = "Sheep"

local function gemText(m: any): string
	if m.gems[1] == m.gems[2] then return tostring(m.gems[1]) end
	return m.gems[1] .. "-" .. m.gems[2]
end

local function fieldOf(t: number): string
	if t == Config.SheepByName.MegaRam then return Config.Pastures[8].name end
	for _, def in Config.Pastures do
		for _, m in def.mix do
			if m[1] == t then return def.name end
		end
	end
	return ""
end

local function fill(tile: any, found: boolean, icon: string, name: string, line1: string, line2: string, gems: string?)
	tile.Visible = true
	tile.Icon.Image = IconMap[if found then icon else "Question"] or ""
	Kit.Set(tile.NameLabel, if found then name else "???")
	Kit.Show(tile.MainLabel, found)
	Kit.Show(tile.InfoLabel, found)
	tile.GemIcon.Visible = found and gems ~= nil
	Kit.Show(tile.GemLabel, found and gems ~= nil)
	if found then
		Kit.Set(tile.MainLabel, line1)
		Kit.Set(tile.InfoLabel, line2)
		if gems then Kit.Set(tile.GemLabel, gems) end
	end
end

local function draw()
	local w = (Kit.Canvas("Index") :: any).Window
	local p = Store.Profile
	local found, total = 0, 0
	local shown = 0
	if tab == "Sheep" then
		local book = p.sheepBook or {}
		for t, s in Config.Sheep do
			total += 1
			local has = book[s.id] == true
			if has then found += 1 end
			shown = t
			fill(w:FindFirstChild("Tile" .. t), has, "Type" .. s.id, s.name, s.tufts .. " tufts", fieldOf(t))
		end
	else
		local book = p.woolBook or {}
		for i = 2, #Config.Mutations do
			local m = Config.Mutations[i]
			total += 1
			local has = book[m.id] == true
			if has then found += 1 end
			shown = i - 1
			fill(w:FindFirstChild("Tile" .. shown), has, "Sheep" .. m.id, m.name, "x" .. m.mult .. " coins", m.effect, gemText(m))
		end
	end
	for i = shown + 1, 12 do w:FindFirstChild("Tile" .. i).Visible = false end
	Kit.Set(w.FoundBar.ValueLabel, found .. "/" .. total .. " found")
	w.FoundBar.Fill.Size = UDim2.fromScale(math.max(found / total, 0.012), 1)
	Kit.Restyle(w.SheepTabButton, if tab == "Sheep" then "cyan" else "gray", "Sheep")
	Kit.Restyle(w.WoolTabButton, if tab == "Wool" then "cyan" else "gray", "Wool")
end

function IndexUI.Start()
	Kit.Closer("Index")
	local w = (Kit.Canvas("Index") :: any).Window
	Kit.Press(w.SheepTabButton, function()
		tab = "Sheep"
		draw()
	end)
	Kit.Press(w.WoolTabButton, function()
		tab = "Wool"
		draw()
	end)
	Kit.Opened:Connect(function(n) if n == "Index" then draw() end end)
	Store.Changed:Connect(function() if Kit.IsOpen("Index") then draw() end end)
end

return IndexUI
