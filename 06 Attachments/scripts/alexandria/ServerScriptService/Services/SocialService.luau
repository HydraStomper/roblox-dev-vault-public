--!strict
-- SocialService (server, every mode): the friend bonus. While a Roblox friend is in the same server, the player
-- attribute FriendBonus = BONUS (else 1); PlayerData.AddCoins multiplies earned coins by it. Rechecked when anyone
-- joins or leaves. IsFriendsWith answers are cached per pair (it is a web call). The INVITE button is client-only
-- (SocialController).
local Players = game:GetService("Players")

local BONUS = 1.2
local SocialService = {}
local cache: { [string]: boolean } = {}

-- swap in tests (Studio has one player): is a a Roblox friend of b?
function SocialService.areFriends(a: Player, b: Player): boolean
	local key = math.min(a.UserId, b.UserId) .. ":" .. math.max(a.UserId, b.UserId)
	if cache[key] == nil then
		local ok, yes = pcall(function() return a:IsFriendsWith(b.UserId) end)
		if not ok then return false end -- not cached: asked again next time
		cache[key] = yes
	end
	return cache[key]
end

-- does `me` have a friend among `others`? (pure, so it can be checked without two clients)
local function hasFriend(me: Player, others: { Player }, friends: (Player, Player) -> boolean): boolean
	for _, o in others do
		if o ~= me and friends(me, o) then return true end
	end
	return false
end

function SocialService.refresh()
	local all = Players:GetPlayers()
	for _, p in all do
		task.spawn(function()
			p:SetAttribute("FriendBonus", if hasFriend(p, all, SocialService.areFriends) then BONUS else 1)
		end)
	end
end

function SocialService.Init()
	-- self-check of the pair logic with fake players
	local a, b = {} :: any, {} :: any
	assert(hasFriend(a, { a, b }, function() return true end) and not hasFriend(a, { a }, function() return true end)
		and not hasFriend(a, { a, b }, function() return false end), "SocialService: hasFriend")
end

function SocialService.Start()
	Players.PlayerAdded:Connect(SocialService.refresh)
	Players.PlayerRemoving:Connect(function()
		task.defer(SocialService.refresh) -- after the leaver is gone from GetPlayers
	end)
	SocialService.refresh()
end

return SocialService
