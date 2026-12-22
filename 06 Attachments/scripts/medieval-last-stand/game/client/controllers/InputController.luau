--!strict
-- InputController (CLIENT): turns keys, mouse, gamepad and the touch buttons into actions.
-- Every action plays on your own screen at once (animation, speed), then asks the server.
--   Attack: left mouse / R2 / Attack button        Heavy: Q / R1 / Heavy button
--   Block (hold, needs a shield): F / L2 / Block   Sprint: hold Left Shift / L3 / Run button
--   Crouch (toggle): C or Left Ctrl / B / Crouch   Switch weapon: X / Y, or 1 2 3 for a slot
--   Heal: 4 bandage, 5 potion (or the bag buttons on the HUD)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Swords = require(Shared:WaitForChild("Swords"))
local Cosmetics = require(Shared:WaitForChild("Cosmetics"))
local RigController = require(script.Parent.RigController)
local HudController = require(script.Parent.HudController)
local RangedController = require(script.Parent.RangedController)
local SoundController = require(script.Parent.SoundController)

local InputController = {}

local player = Players.LocalPlayer
local BUFFER = 0.3 -- a press this close to the end of an attack is kept and played next

local attackRemote: RemoteEvent
local blockRemote: RemoteEvent
local moveRemote: RemoteEvent
local switchRemote: RemoteEvent
local useRemote: RemoteEvent

local sprinting, crouching, blocking = false, false, false
local lockedUntil = 0
local buffered: string? = nil

local function parts(): (Model?, Humanoid?, BasePart?)
	local character = player.Character
	if not character or character:GetAttribute("Down") == true then return nil, nil, nil end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then return nil, nil, nil end
	return character, humanoid, root
end

local function applySpeed()
	local character, humanoid = parts()
	local adminSpeed = (player:GetAttribute("AdminSpeed") :: number?) or 0 -- the admin WALK SPEED
	-- behind a shield: that shield's speed (Config.Shields); a two-handed blade block keeps the normal block speed
	local offhand = if character then character:GetAttribute("Offhand") else nil
	local weapon = if character then character:GetAttribute("Weapon") else nil
	local shield = if type(offhand) == "string" and not Config.TwoHandedMelee[tostring(weapon)] then Config.Shields[offhand] else nil
	if humanoid then
		humanoid.WalkSpeed = if adminSpeed > 0 then adminSpeed else Config.SpeedFor(sprinting, crouching, blocking, if shield then shield.speed else nil)
	end
end

local function applyMove()
	local character = parts()
	if not character then return end
	character:SetAttribute("Sprinting", sprinting)
	character:SetAttribute("Crouching", crouching)
	applySpeed()
	moveRemote:FireServer(sprinting, crouching)
end

-- Turn to where the camera looks, so swings go where the player is looking. (2026-11-21) Not a snap any more: the
-- body turns over a short time (0.06 s for a small turn, up to 0.16 s for a full about-face) while the wind-up
-- starts, like a real fighter turning into the swing (RenderStepped below).
local turnGoal: Vector3? = nil
local turnLeft = 0
local function faceCamera(root: BasePart)
	local camera = workspace.CurrentCamera
	local look = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
	if root.Anchored or look.Magnitude < 0.1 then return end
	local goal = look.Unit
	local now = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	local angle = if now.Magnitude > 0.01 then math.acos(math.clamp(now.Unit:Dot(goal), -1, 1)) else 0
	turnGoal = goal
	turnLeft = 0.06 + 0.1 * angle / math.pi
end
local function stepTurn(dt: number)
	local goal = turnGoal
	if not goal then return end
	local _, _, root = parts()
	if not root or root.Anchored then
		turnGoal = nil
		return
	end
	local now = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	if now.Magnitude < 0.01 then now = goal end
	local t = math.clamp(dt / math.max(turnLeft, dt), 0, 1)
	turnLeft -= dt
	-- turn the shorter way round, by angle (a straight blend would cut through the middle on an about-face)
	local a0 = math.atan2(now.X, now.Z)
	local a1 = math.atan2(goal.X, goal.Z)
	local d = (a1 - a0 + math.pi) % (2 * math.pi) - math.pi
	local a = a0 + d * t
	root.CFrame = CFrame.lookAt(root.Position, root.Position + Vector3.new(math.sin(a), 0, math.cos(a)))
	if turnLeft <= 0 then turnGoal = nil end
end

local function attack(kind: string)
	local _, _, root = parts()
	local weapon = RigController.Weapon()
	if not root or not weapon or blocking then return end
	local now = os.clock()
	if now < lockedUntil then
		if lockedUntil - now <= BUFFER then buffered = kind end
		return
	end
	local name = if kind == "Heavy" then weapon.Config.heavy else weapon:NextLight()
	local stats = Config.Weapons[weapon.WeaponType]
	local info = if name and stats then stats.attacks[name] else nil
	if not name or not info then return end
	-- mastery: up to 10% faster swings with the weapon you grind (the server uses the same number)
	local xp = player:GetAttribute("Mastery_" .. weapon.WeaponType)
	local speed = if type(xp) == "number" then Swords.MasteryBoost((Cosmetics.MasteryFor(xp))) else 1
	lockedUntil = now + info.lock / speed
	faceCamera(root)
	weapon:Play(name, nil, speed * Config.TempoOf(weapon.WeaponType)) -- the weapon's combo pace (Config.Tempo)
	local swingName, swingPitch = SoundController.SwingFor(weapon.WeaponType, info.heavy)
	SoundController.PlayAt(swingName, root.Position, swingPitch)
	attackRemote:FireServer(name)
end

local function setBlock(on: boolean)
	-- the shield, or a greatsword / scythe blocking with its blade
	local shield = RigController.Blocker()
	if not shield or not parts() then on = false end
	if blocking == on then return end
	blocking = on
	if shield then
		if on then
			shield:Play("BlockRaise")
			task.delay(0.14, function()
				if blocking then shield:Play("BlockHold") end
			end)
		else
			shield:Stop("BlockRaise", 0.15)
			shield:Stop("BlockHold", 0.15)
		end
	end
	applySpeed()
	blockRemote:FireServer(on)
end

local function act(name: string, down: boolean)
	-- a bow, crossbow or knives in hand: Attack draws / shoots / throws (RangedController), Heavy does nothing
	if (name == "Attack" or name == "Heavy") and RangedController.Holding() then
		if name == "Attack" then RangedController.Press(down) end
		return
	end
	if name == "Attack" then
		if down then attack("Light") end
	elseif name == "Heavy" then
		if down then attack("Heavy") end
	elseif name == "Block" then
		setBlock(down)
	elseif name == "Sprint" then
		if sprinting ~= down then
			sprinting = down
			applyMove()
		end
	elseif name == "SprintToggle" then
		if down then
			sprinting = not sprinting
			applyMove()
		end
	elseif name == "Crouch" then
		if down then
			crouching = not crouching
			applyMove()
		end
	elseif name == "Switch" then
		if down and os.clock() >= lockedUntil then
			lockedUntil = os.clock() + 0.35
			switchRemote:FireServer()
		end
	elseif name == "Slot1" or name == "Slot2" or name == "Slot3" then
		if down and os.clock() >= lockedUntil then
			lockedUntil = os.clock() + 0.35
			switchRemote:FireServer(tonumber(string.sub(name, 5)))
		end
	elseif name == "UseBandage" or name == "UsePotion" then
		if down then useRemote:FireServer(if name == "UsePotion" then "Potion" else "Bandage") end
	end
end

local KEYS: { [Enum.KeyCode]: string } = {
	[Enum.KeyCode.Q] = "Heavy", [Enum.KeyCode.ButtonR1] = "Heavy",
	[Enum.KeyCode.ButtonR2] = "Attack",
	[Enum.KeyCode.F] = "Block", [Enum.KeyCode.ButtonL2] = "Block",
	[Enum.KeyCode.LeftShift] = "Sprint", [Enum.KeyCode.ButtonL3] = "SprintToggle",
	[Enum.KeyCode.C] = "Crouch", [Enum.KeyCode.LeftControl] = "Crouch", [Enum.KeyCode.ButtonB] = "Crouch",
	[Enum.KeyCode.X] = "Switch", [Enum.KeyCode.ButtonY] = "Switch",
	[Enum.KeyCode.One] = "Slot1", [Enum.KeyCode.Two] = "Slot2", [Enum.KeyCode.Three] = "Slot3",
	[Enum.KeyCode.Four] = "UseBandage", [Enum.KeyCode.Five] = "UsePotion",
}

local function onInput(input: InputObject, processed: boolean, down: boolean)
	if processed and down then return end -- typing in chat or pressing a button; releases always count
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		act("Attack", down)
		return
	end
	local name = KEYS[input.KeyCode]
	if name then act(name, down) end
end

local function onCharacter(character: Model)
	sprinting, crouching, blocking = false, false, false
	lockedUntil = 0
	buffered = nil
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid and humanoid:IsA("Humanoid") then
		humanoid.StateChanged:Connect(function(_old, new)
			-- jumping stands you up
			if new == Enum.HumanoidStateType.Jumping and crouching then
				crouching = false
				applyMove()
			end
		end)
	end
end

function InputController.Init()
	attackRemote = Remotes.Get("Attack")
	blockRemote = Remotes.Get("Block")
	moveRemote = Remotes.Get("Move")
	switchRemote = Remotes.Get("Switch")
	useRemote = Remotes.Get("UseItem")
end

function InputController.Start()
	UserInputService.InputBegan:Connect(function(input, processed) onInput(input, processed, true) end)
	UserInputService.InputEnded:Connect(function(input, processed) onInput(input, processed, false) end)
	HudController.Action:Connect(act)
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then task.spawn(onCharacter, player.Character) end
	RunService.RenderStepped:Connect(stepTurn)
	RunService.Heartbeat:Connect(function()
		if buffered and os.clock() >= lockedUntil then
			local kind = buffered
			buffered = nil
			attack(kind)
		end
	end)
end

return InputController
