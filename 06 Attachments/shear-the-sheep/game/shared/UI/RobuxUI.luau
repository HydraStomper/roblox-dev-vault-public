--!strict
-- RobuxUI: passes, boosts and cosmetics. Prices are shown once and clearly, with no timers and nothing random.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Store = require(Shared:WaitForChild("Store"))
local Kit = require(script.Parent.Kit)
local LooksUI = require(script.Parent.LooksUI)

local RobuxUI = {}
local place = "run"
local BOOSTS = { "CoinBoost", "ShearBoost" } -- they only do anything during a run

local function name(s: string): string
	return (string.gsub(s, "[^%w]", ""))
end

local function draw()
	local p = Store.Profile
	local w = (Kit.Canvas("RobuxStore") :: any).Window
	local more = (Kit.Canvas("RobuxStore_More") :: any).Window
	for _, pass in Config.Passes do
		-- 2X Luck sits on the More page (lobby redesign, 2026-11-09)
		local card = w:FindFirstChild("Card_" .. name(pass.name)) or more:FindFirstChild("Card_" .. name(pass.name))
		if card then
			if p.passes and p.passes[pass.id] then
				Kit.Restyle(card.BuyButton, "gray", "OWNED")
			else
				Kit.Restyle(card.BuyButton, "magenta", pass.price, "Robux")
			end
		end
	end
	if place == "lobby" then
		for _, id in BOOSTS do
			local card = more:FindFirstChild(id .. "Card")
			if card then Kit.Restyle(card.BuyButton, "gray", "In Game", "Lock") end
		end
	end
	for _, c in Config.Cosmetics do
		local card = more:FindFirstChild(name(c.name) .. "Card")
		if card then
			if p.cosmetics and p.cosmetics[c.id] then
				Kit.Restyle(card.BrowseButton, "cyan", "Browse")
			else
				Kit.Restyle(card.BrowseButton, "magenta", c.price, "Robux")
			end
		end
	end
end

function RobuxUI.Start(where: string)
	place = where
	Kit.Closer("RobuxStore")
	Kit.Closer("RobuxStore_More")
	LooksUI.Start()
	local w = (Kit.Canvas("RobuxStore") :: any).Window
	local more = (Kit.Canvas("RobuxStore_More") :: any).Window
	for _, pass in Config.Passes do
		local card = w:FindFirstChild("Card_" .. name(pass.name)) or more:FindFirstChild("Card_" .. name(pass.name))
		if card then Kit.Press(card.BuyButton, function() Remotes.Get("PromptBuy"):FireServer("pass", pass.id) end) end
	end
	for _, c in Config.Cosmetics do
		local card = more:FindFirstChild(name(c.name) .. "Card")
		if card then Kit.Press(card.BrowseButton, function() LooksUI.Open(c.id) end) end
	end
	for _, id in BOOSTS do
		local card = more:FindFirstChild(id .. "Card")
		if card then
			Kit.Press(card.BuyButton, function()
				if place ~= "lobby" then Remotes.Get("PromptBuy"):FireServer("product", id) end
			end)
		end
	end
	-- owner, Update 2: the Shop only sells Robux items. Tools and baskets are in the Barn.
	for _, win in { w, more } do
		Kit.Press(win.PassesTabButton, function() Kit.Open("RobuxStore", true) end)
		Kit.Press(win.MoreTabButton, function() Kit.Open("RobuxStore_More", true) end)
	end
	Kit.Opened:Connect(function(n) if n == "RobuxStore" or n == "RobuxStore_More" then draw() end end)
	Store.Changed:Connect(function() if Kit.IsOpen("RobuxStore") or Kit.IsOpen("RobuxStore_More") then draw() end end)
end

return RobuxUI
