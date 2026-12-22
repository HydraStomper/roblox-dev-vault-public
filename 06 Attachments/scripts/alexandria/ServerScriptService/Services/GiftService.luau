--!strict
-- GiftService (server; every mode but the Lobby): playtime gifts. Six gifts over 30 min of play a UTC day, each opened
-- with one tap on the HUD gift bar (GiftController). Coins grow with the best vehicle owned (QuestService.scaled, like
-- quests) and are paid as "bonus". Play time counts in any mode and resets at UTC midnight; the clock is the server's.
-- Player attribute PlayMins (whole minutes played today) lets other controllers react (tomorrow card after 30 min).
-- Remote "Gift": client -> { action = "get" | "claim" }; server -> { type = "State", secs, got, at, coins } | { type = "Opened", coins }.
-- Saved in PlayerData as gifts = { day, secs, got } (made here when missing).
-- Paint chips: PaintService has no free-unlock call, so every gift is coins for now.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlaceConfig = require(ReplicatedStorage.Shared.PlaceConfig)
local RemoteGuard = require(script.Parent.Parent.Lib.RemoteGuard)
local PlayerData = require(script.Parent.PlayerData)
local QuestService = require(script.Parent.QuestService)

local DAY = 86400
local TICK = 5
local AT = { 2, 5, 10, 15, 22, 30 } -- minutes played when each gift is ready
local COINS = { 20, 30, 40, 50, 60, 120 } -- before the ladder scale

local GiftService = {}
local remote: RemoteEvent

local function giftsOf(player: Player): { [string]: any }?
	local data = PlayerData.Get(player)
	if not data then return nil end
	local g = data.gifts
	local day = os.time() // DAY
	if type(g) ~= "table" or g.day ~= day then
		g = { day = day, secs = 0, got = 0 }
		data.gifts = g
	end
	return g
end

local function push(player: Player)
	local g = giftsOf(player)
	if not g then return end
	local coins = {}
	for i, c in COINS do coins[i] = QuestService.scaled(player, c) end
	local at = {}
	for i, m in AT do at[i] = m * 60 end
	remote:FireClient(player, { type = "State", secs = g.secs, got = g.got, at = at, coins = coins })
end

local function claim(player: Player)
	local g = giftsOf(player)
	if not g then return end
	local i = g.got + 1
	if not AT[i] or g.secs < AT[i] * 60 then push(player) return end
	g.got = i
	local coins = QuestService.scaled(player, COINS[i])
	PlayerData.AddCoins(player, coins, "bonus")
	remote:FireClient(player, { type = "Opened", coins = coins, n = i })
	push(player)
end

-- tests: add play time (seconds) now
function GiftService.addTime(player: Player, secs: number)
	local g = giftsOf(player)
	if not g then return end
	g.secs += secs
	player:SetAttribute("PlayMins", g.secs // 60)
	push(player)
end

function GiftService.Init()
	Remotes.Init({ "Gift" })
	remote = Remotes.Get("Gift")
end

function GiftService.Start()
	if PlaceConfig.mode() == "Lobby" then return end
	RemoteGuard.Bind(remote, {
		minInterval = 0.4,
		validate = function(_, msg: any) return type(msg) == "table" and (msg.action == "get" or msg.action == "claim") end,
		handler = function(player: Player, msg: any)
			if msg.action == "claim" then claim(player) else push(player) end
		end,
	})
	while true do
		task.wait(TICK)
		for _, p in Players:GetPlayers() do
			local g = giftsOf(p)
			if not g then continue end
			local before = g.secs
			g.secs += TICK
			p:SetAttribute("PlayMins", g.secs // 60)
			local nextAt = AT[g.got + 1]
			if nextAt and before < nextAt * 60 and g.secs >= nextAt * 60 then push(p) end -- a gift just got ready
		end
	end
end

return GiftService
