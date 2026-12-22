--!strict
-- AvatarService (SERVER, owner 2026-11-19): every player is the standard blocky R15 body, so armor fits and nobody
-- is missing a part. The player's look is kept (shirt, pants, t-shirt, face, skin colours, hats, hair and other
-- accessories), but the body is always the default one:
--   * the six body parts (head, torso, arms, legs) go back to the default blocky parts, so bundles that hide or
--     replace parts (a headless head, a missing leg, a thin or tall body) never show up
--   * every scale goes back to normal (height, width, depth, head 1; body type and proportion 0)
-- Roblox's own spawning is switched off (Players.CharacterAutoLoads = false): this service spawns every character,
-- the first one, after a knockout (FighterService), at the end of a match (MatchService), and as a safety net after
-- any death nobody else respawned. Each spawn is checked: an R15 rig with all 15 body parts.
local Players = game:GetService("Players")

local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))

local AvatarService = {}

local BODY_PARTS = { "Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg" }
local R15_PARTS = { "Head", "UpperTorso", "LowerTorso", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm",
	"RightHand", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot" }

local looks: { [Player]: HumanoidDescription } = {}
local spawning: { [Player]: boolean } = {}

-- The player's look on the standard blocky body.
local function blocky(desc: HumanoidDescription)
	for _, part in BODY_PARTS do
		(desc :: any)[part] = 0
	end
	desc.HeightScale = 1
	desc.WidthScale = 1
	desc.DepthScale = 1
	desc.HeadScale = 1
	desc.BodyTypeScale = 0
	desc.ProportionScale = 0
end

-- The same blocky body for a look that is not a player's own (BotService: a friend's avatar on a bot).
function AvatarService.Blocky(desc: HumanoidDescription)
	blocky(desc)
end

local function lookOf(player: Player): HumanoidDescription
	local cached = looks[player]
	if cached then return cached:Clone() end
	local ok, desc = pcall(function() return Players:GetHumanoidDescriptionFromUserId(math.max(player.UserId, 1)) end)
	local d: HumanoidDescription = if ok and desc then desc else Instance.new("HumanoidDescription")
	blocky(d)
	looks[player] = d
	return d:Clone()
end

-- Every body part there and an R15 rig (a warning in the output otherwise, so it gets noticed in tests).
local function check(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid or not humanoid:IsA("Humanoid") then return end
	if humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		warn("[AvatarService] " .. player.Name .. " spawned as " .. tostring(humanoid.RigType) .. ": the experience's avatar type must be R15")
	end
	local missing = {}
	for _, name in R15_PARTS do
		if not character:FindFirstChild(name) then table.insert(missing, name) end
	end
	if #missing > 0 then warn("[AvatarService] " .. player.Name .. " is missing " .. table.concat(missing, ", ")) end
end

-- Spawn (or respawn) a player as the blocky R15 body with their look. Safe to call twice: one spawn at a time.
function AvatarService.Spawn(player: Player)
	if not player.Parent or spawning[player] then return end
	spawning[player] = true
	local ok, err = pcall(function() player:LoadCharacterWithHumanoidDescription(lookOf(player)) end)
	if not ok then
		warn("[AvatarService] could not load " .. player.Name .. "'s look (" .. tostring(err) .. "): plain blocky body")
		pcall(function() player:LoadCharacterWithHumanoidDescription(Instance.new("HumanoidDescription")) end)
	end
	-- marked here (CharacterAdded may run later: deferred signals)
	local character = player.Character
	if character then character:SetAttribute("BlockyBody", true) end
	spawning[player] = nil
end

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(function(character)
		-- ours (Spawn marks it BlockyBody); one Roblox loaded before this service started is replaced
		task.delay(0.5, function()
			if player.Character ~= character then return end
			if character:GetAttribute("BlockyBody") ~= true and not spawning[player] then
				AvatarService.Spawn(player)
			else
				check(player, character)
			end
		end)
		-- safety net: a death nobody else respawns (the knockout code normally does it sooner)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid and humanoid:IsA("Humanoid") then
			humanoid.Died:Once(function()
				task.delay(Config.RespawnTime + 3, function()
					if player.Parent and player.Character == character then AvatarService.Spawn(player) end
				end)
			end)
		end
	end)
	local current = player.Character
	if not current or current:GetAttribute("BlockyBody") ~= true then task.spawn(AvatarService.Spawn, player) end
end

function AvatarService.Init()
	Players.CharacterAutoLoads = false
end

function AvatarService.Start()
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do onPlayer(player) end
	Players.PlayerRemoving:Connect(function(player)
		looks[player] = nil
		spawning[player] = nil
	end)
end

return AvatarService
