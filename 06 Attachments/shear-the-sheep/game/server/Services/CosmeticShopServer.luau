--!strict
-- CosmeticShopServer: lobby only (owner, 2026-11-09). The Barn sells cosmetics for gems. Every 30 minutes 6 items come up, the same in every server
-- (Config.ShopRotation). Stock is for this whole server: one buy takes one for everyone, and rarer items have less (Config.CosmeticRarities).
-- Clients read what is left from ReplicatedStorage.CosmeticShop's attributes: Period, and S_<Category>_<Id> = items left.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local RemoteGuard = require(ServerScriptService:WaitForChild("Lib"):WaitForChild("RemoteGuard"))
local Progression = require(script.Parent.ProgressionServer)
local Looks = require(script.Parent.LooksServer)

local Shop = {}

local period = -1
local stock: { [string]: number } = {}
local folder: Folder

local ICON = { ToolSkins = "SteelShearsGrey", WoolPops = "WoolBall", ShearTrails = "StarGrey", WagonPaints = "FarmTractor" }

local function itemOf(key: string): (string?, any)
	local cat, id = string.match(key, "^(%w+):(%w+)$")
	if not cat or not Config.Looks[cat] then return nil, nil end
	for _, o in Config.Looks[cat] do
		if o.id == id then return cat, o end
	end
	return nil, nil
end

local function publish()
	for name in folder:GetAttributes() do folder:SetAttribute(name, nil) end
	folder:SetAttribute("Period", period)
	for key, left in stock do
		folder:SetAttribute("S_" .. string.gsub(key, ":", "_"), left)
	end
end

-- a new 30-minute period: new items, full stock
local function refresh()
	local now = Config.ShopPeriod()
	if now == period then return end
	period = now
	table.clear(stock)
	for _, key in Config.ShopRotation(period) do
		local _, o = itemOf(key)
		if o then stock[key] = Config.CosmeticRarities[o.rarity].stock end
	end
	publish()
end

local function toast(player: Player, text: string, kind: string?)
	Remotes.Get("Toast"):FireClient(player, text, kind or "info")
end

local function buy(player: Player, key: string)
	refresh()
	local d = Progression.Data(player)
	local cat, o = itemOf(key)
	if not d or not cat or not o then return end
	local left = stock[key]
	if left == nil then
		toast(player, "That one is not in the shop now.")
		return
	end
	if Looks.Owns(player, cat, o.id) then
		toast(player, "You have it already!")
		return
	end
	if left <= 0 then
		toast(player, "Sold out! New items soon.", "warn")
		return
	end
	local price = Config.CosmeticRarities[o.rarity].price
	if d.gems < price then
		toast(player, "You need " .. (price - d.gems) .. " more gems!", "warn")
		return
	end
	d.gems -= price
	d.owned = d.owned or {}
	d.owned[key] = true
	local Analytics = require(script.Parent.AnalyticsServer)
	Analytics.Gems(player, "out", price, "Cosmetic", key)
	Analytics.Funnel(player, "Cosmetics", 2, key, "Rarity " .. o.rarity)
	stock[key] = left - 1
	publish()
	-- worn straight away: a kid sees what they bought (they can change it in the Inventory)
	d.looks[cat] = o.id
	Looks.Refresh(player)
	Progression.Sync(player)
	Remotes.Get("Reward"):FireClient(player, "cosmetic", Config.LookName(cat, o), o.hat or ICON[cat] or "Gift")
end

function Shop.Init() end

function Shop.Start()
	if not script.Parent:FindFirstChild("LobbyServer") then return end
	folder = Instance.new("Folder")
	folder.Name = "CosmeticShop"
	folder.Parent = ReplicatedStorage
	refresh()
	RemoteGuard.Bind(Remotes.Get("BuyCosmetic"), {
		minInterval = 0.4,
		validate = function(_, key) return RemoteGuard.IsString(key, 40) end,
		handler = buy,
	})
	task.spawn(function()
		while true do
			task.wait(2)
			refresh()
		end
	end)
	Players.PlayerAdded:Connect(function() refresh() end)
end

return Shop
