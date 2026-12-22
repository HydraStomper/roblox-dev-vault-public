--!strict
-- StickerService (server, every mode): fills the City sticker book (Shared.StickerConfig) from events the game already
-- has. QuestService.record forwards every quest event here (fare, run, race place, shift, plus TaxiService's
-- "rare:<key>" and "place:<name>"); vehicles come from the Taxis attribute. A new sticker sends { type = "New", id };
-- reaching 25 / 50 / 100 % of the book pays bonus coins once ({ type = "Milestone", pct, coins }).
-- Remote "Sticker": client -> { action = "get" }; server -> { type = "State", got = { ids }, paid = { pct } } | New | Milestone.
-- Saved in PlayerData as stickers = { got = { [id] = true }, paid = { [pct as string] = true } } (made here when missing).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local StickerConfig = require(ReplicatedStorage.Shared.StickerConfig)
local RemoteGuard = require(script.Parent.Parent.Lib.RemoteGuard)
local PlayerData = require(script.Parent.PlayerData)

local StickerService = {}
local remote: RemoteEvent

local function bookOf(player: Player): { [string]: any }?
	local data = PlayerData.Get(player)
	if not data then return nil end
	local b = data.stickers
	if type(b) ~= "table" then b = {}; data.stickers = b end
	if type(b.got) ~= "table" then b.got = {} end
	if type(b.paid) ~= "table" then b.paid = {} end
	return b
end

local function push(player: Player)
	local b = bookOf(player)
	if not b then return end
	local got, paid = {}, {}
	for id in b.got do table.insert(got, id) end
	for pct in b.paid do table.insert(paid, tonumber(pct)) end
	remote:FireClient(player, { type = "State", got = got, paid = paid })
end

-- give a sticker (unknown ids are ignored); pays milestones it reaches
function StickerService.give(player: Player, id: string)
	local b = bookOf(player)
	if not b or b.got[id] or not StickerConfig.BY_ID[id] then return end
	b.got[id] = true
	remote:FireClient(player, { type = "New", id = id })
	local n = 0
	for _ in b.got do n += 1 end
	for _, m in StickerConfig.MILESTONES do
		local key = tostring(m.pct)
		if not b.paid[key] and n * 100 >= m.pct * #StickerConfig.LIST then
			b.paid[key] = true
			PlayerData.AddCoins(player, m.coins, "bonus")
			remote:FireClient(player, { type = "Milestone", pct = m.pct, coins = m.coins })
		end
	end
	push(player)
end

-- a quest event (QuestService.record): kind and value as the mode services send them
function StickerService.event(player: Player, kind: string, value: number)
	if kind == "fare" then StickerService.give(player, "mode:FreeRoam")
	elseif kind == "run" then StickerService.give(player, "mode:Bike")
	elseif kind == "race" and value == 1 then StickerService.give(player, "mode:Racing")
	elseif kind == "shift" then StickerService.give(player, "mode:Checkpoint")
	elseif string.sub(kind, 1, 5) == "rare:" or string.sub(kind, 1, 6) == "place:" then StickerService.give(player, kind)
	end
end

local function cars(player: Player)
	local list = player:GetAttribute("Taxis")
	if type(list) ~= "string" then return end
	for _, id in string.split(list, ",") do
		if id ~= "" then StickerService.give(player, "car:" .. id) end
	end
end

local function onJoin(player: Player)
	if player:GetAttribute("DataLoaded") ~= true then player:GetAttributeChangedSignal("DataLoaded"):Wait() end
	if not player.Parent then return end
	cars(player)
	player:GetAttributeChangedSignal("Taxis"):Connect(function() cars(player) end)
end

function StickerService.Init()
	Remotes.Init({ "Sticker" })
	remote = Remotes.Get("Sticker")
	-- self-check: every sticker id is unique (a duplicate would make 100 % unreachable)
	local n = 0
	for _ in StickerConfig.BY_ID do n += 1 end
	assert(n == #StickerConfig.LIST, "StickerService: duplicate sticker ids")
end

function StickerService.Start()
	Players.PlayerAdded:Connect(onJoin)
	for _, p in Players:GetPlayers() do task.spawn(onJoin, p) end
	RemoteGuard.Bind(remote, {
		minInterval = 0.5,
		validate = function(_, msg: any) return type(msg) == "table" and msg.action == "get" end,
		handler = function(player: Player) push(player) end,
	})
end

return StickerService
