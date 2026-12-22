--!strict
-- MovementAnimator (CLIENT): plays the kit's movement set (Idle, Walk, Run, JumpStart, Fall, Land, CrouchIdle,
-- CrouchWalk) from the Humanoid's own state, with footstep, sprint and landing dust.
-- The movement system only has to set two attributes on the character: "Sprinting" and "Crouching" (booleans).
-- Remove or disable Roblox's default "Animate" script on characters that use this.
local WeaponAnimator = require(script.Parent.WeaponAnimator)
local GameVFX = require(script.Parent.GameVFX)

local MovementAnimator = {}
MovementAnimator.__index = MovementAnimator

export type MovementAnimator = typeof(setmetatable({} :: {
	Character: Model,
	Anim: WeaponAnimator.WeaponAnimator,
	Current: string,
	_speed: number,
	_air: boolean,
	_sprint: GameVFX.Handle,
	_connections: { RBXScriptConnection },
}, MovementAnimator))

local WALK_SPEED = 16 -- studs per second the Walk cycle was made for
local RUN_SPEED = 24

local function feet(character: Model): Vector3
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local humanoid = character:FindFirstChildOfClass("Humanoid") :: Humanoid
	return root.Position - Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)
end

function MovementAnimator.new(character: Model): MovementAnimator
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local self = setmetatable({
		Character = character,
		Anim = WeaponAnimator.new(character, "Movement"),
		Current = "",
		_speed = 0,
		_air = false,
		_sprint = GameVFX.SprintTrail(character),
		_connections = {},
	}, MovementAnimator)
	self._sprint:SetEnabled(false)

	local function refresh()
		if self._air then return end
		local moving = self._speed > 0.5
		local crouch = character:GetAttribute("Crouching") == true
		local sprint = character:GetAttribute("Sprinting") == true and moving and not crouch
		local name = if crouch then (if moving then "CrouchWalk" else "CrouchIdle") elseif sprint then "Run" elseif moving then "Walk" else "Idle"
		self:_switch(name, 0.15)
		local track = self.Anim.Tracks[name]
		if track and moving then
			track:AdjustSpeed(math.clamp(self._speed / (if sprint then RUN_SPEED else WALK_SPEED), 0.5, 1.6))
		end
		self._sprint:SetEnabled(sprint)
	end

	table.insert(self._connections, humanoid.Running:Connect(function(speed: number)
		self._speed = speed
		refresh()
	end))
	table.insert(self._connections, humanoid.StateChanged:Connect(function(_old, new)
		if new == Enum.HumanoidStateType.Jumping then
			self._air = true
			self._sprint:SetEnabled(false)
			self:_switch("JumpStart", 0.05)
		elseif new == Enum.HumanoidStateType.Freefall then
			self._air = true
			self._sprint:SetEnabled(false)
			if self.Current ~= "JumpStart" then self:_switch("Fall", 0.2) else self.Anim:Play("Fall", 0.3) end
		elseif new == Enum.HumanoidStateType.Landed then
			self._air = false
			self.Anim:Stop("Fall", 0.1)
			self:_switch("Land", 0.05)
			GameVFX.LandPuff(feet(character))
			task.delay(0.2, refresh)
		end
	end))
	table.insert(self._connections, character:GetAttributeChangedSignal("Crouching"):Connect(refresh))
	table.insert(self._connections, character:GetAttributeChangedSignal("Sprinting"):Connect(refresh))
	local function step()
		if not self._air then GameVFX.FootstepDust(feet(character), if self.Current == "Run" then 1.3 else 0.8) end
	end
	self.Anim:OnMarker("Step", step)
	self.Anim:OnMarker("Step2", step)
	refresh()
	return self
end

function MovementAnimator._switch(self: MovementAnimator, name: string, fadeTime: number)
	if self.Current == name then return end
	if self.Current ~= "" then self.Anim:Stop(self.Current, fadeTime) end
	self.Current = name
	self.Anim:Play(name, fadeTime)
end

function MovementAnimator.Destroy(self: MovementAnimator)
	for _, c in self._connections do c:Disconnect() end
	table.clear(self._connections)
	self._sprint:Destroy()
	self.Anim:Destroy()
end

return MovementAnimator

