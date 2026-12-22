--!strict
-- Looks (part of BotService, SERVER): what a bot looks like and what it is called (owner 2026-11-21).
--   * A random friend of a random real player in the match: the friend's avatar on the standard blocky body (the
--     same body every player gets, so armor sits right) and the friend's display name. No friend twice in a
--     match, never a friend who is in this server. Friends lists are read once per player per server.
--   * Fallback (nobody has friends to borrow, a list can't be read, Roblox errors): a made-up look from free Roblox
--     catalog items (Config.BotHair / BotShirts / BotPants, skin tones) and a made-up player-like name.
--   * Building a body takes 1-2 s, so bodies are made in the lobby before a match (Prepare) and taken at the start
--     (Take). If none is ready, Quick gives a plain body at once.
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local AvatarService = require(script.Parent.Parent.AvatarService)

local Looks = {}

export type Look = { model: Model, name: string, friend: boolean }
type Friend = { id: number, name: string }

Looks.UseFriends = true -- the admin's BOT LOOKS switch (made-up looks only when false)

local friendCache: { [number]: { Friend } } = {}
local usedFriends: { [number]: boolean } = {}
local usedNames: { [string]: boolean } = {}
local ready: { Look } = {}
local building = 0
local rng = Random.new()

local function friendsOf(userId: number): { Friend }
	local cached = friendCache[userId]
	if cached then return cached end
	local list: { Friend } = {}
	if userId > 0 then
		local ok, pages = pcall(function() return Players:GetFriendsAsync(userId) end)
		if ok and pages then
			for page = 1, 2 do
				for _, entry in pages:GetCurrentPage() do
					local id = entry.Id
					local name = entry.DisplayName or entry.Username
					if type(id) == "number" and type(name) == "string" and name ~= "" then table.insert(list, { id = id, name = name }) end
				end
				if page == 2 or pages.IsFinished then break end
				if not pcall(function() pages:AdvanceToNextPageAsync() end) then break end
			end
		end
	end
	friendCache[userId] = list
	return list
end

-- One unused friend of a random player in `players`, or nil.
local function pickFriend(players: { Player }): Friend?
	local inServer: { [number]: boolean } = {}
	for _, p in Players:GetPlayers() do inServer[p.UserId] = true end
	local order = table.clone(players)
	rng:Shuffle(order)
	for _, player in order do
		local pool = {}
		for _, friend in friendsOf(player.UserId) do
			if not usedFriends[friend.id] and not inServer[friend.id] then table.insert(pool, friend) end
		end
		if #pool > 0 then
			local friend = pool[rng:NextInteger(1, #pool)]
			usedFriends[friend.id] = true
			return friend
		end
	end
	return nil
end

local function madeUpName(): string
	local names = Config.BotNames
	for _ = 1, 10 do
		local name = names[rng:NextInteger(1, #names)]
		if not usedNames[name] then
			usedNames[name] = true
			return name
		end
	end
	return names[rng:NextInteger(1, #names)] .. rng:NextInteger(1, 99)
end

local function madeUpLook(): HumanoidDescription
	local desc = Instance.new("HumanoidDescription")
	local skin = Config.BotSkinTones[rng:NextInteger(1, #Config.BotSkinTones)]
	desc.HeadColor, desc.TorsoColor, desc.LeftArmColor, desc.RightArmColor, desc.LeftLegColor, desc.RightLegColor = skin, skin, skin, skin, skin, skin
	desc.HairAccessory = tostring(Config.BotHair[rng:NextInteger(1, #Config.BotHair)])
	desc.Shirt = Config.BotShirts[rng:NextInteger(1, #Config.BotShirts)]
	desc.Pants = Config.BotPants[rng:NextInteger(1, #Config.BotPants)]
	return desc
end

-- A body from a look: the standard blocky R15 body, server-driven (no Animate script: BotService animates).
local function build(desc: HumanoidDescription): Model?
	AvatarService.Blocky(desc)
	local ok, model = pcall(function() return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15) end)
	if not ok or not model then return nil end
	for _, d in model:GetDescendants() do
		if d:IsA("LuaSourceContainer") then d:Destroy() end
	end
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	return model
end

local function makeOne(players: { Player }): Look?
	if Looks.UseFriends then
		local friend = pickFriend(players)
		if friend then
			local ok, desc = pcall(function() return Players:GetHumanoidDescriptionFromUserId(friend.id) end)
			local model = if ok and desc then build(desc) else nil
			if model then return { model = model, name = friend.name, friend = true } end
		end
	end
	local model = build(madeUpLook())
	if model then return { model = model, name = madeUpName(), friend = false } end
	return nil
end

-- Make `count` bodies ahead, in the background (call when the lobby countdown starts). Bodies already made stay.
function Looks.Prepare(count: number, players: { Player })
	local need = count - #ready - building
	for _ = 1, need do
		building += 1
		task.spawn(function()
			local ok, look = pcall(makeOne, players)
			building -= 1
			if ok and look then table.insert(ready, look) end
		end)
	end
end

-- A body made ahead, or nil.
function Looks.Take(): Look?
	return table.remove(ready, 1)
end

-- A plain body right now (the old bot template in a random skin tone), when none was made ahead.
function Looks.Quick(): Look?
	local template = ServerStorage:FindFirstChild("BotRig")
	if not template then return nil end
	local model = template:Clone() :: Model
	local colors = model:FindFirstChildOfClass("BodyColors")
	if colors then
		local skin = Config.BotSkinTones[rng:NextInteger(1, #Config.BotSkinTones)]
		colors.HeadColor3, colors.TorsoColor3, colors.LeftArmColor3, colors.RightArmColor3 = skin, skin, skin, skin
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then d.Anchored = false end
	end
	return { model = model, name = madeUpName(), friend = false }
end

-- A new match: every friend and made-up name may be used again.
function Looks.NewMatch()
	table.clear(usedFriends)
	table.clear(usedNames)
end

-- Bodies waiting (for the admin's bot list).
function Looks.ReadyCount(): number
	return #ready
end

Players.PlayerRemoving:Connect(function(player) friendCache[player.UserId] = nil end)

return Looks
