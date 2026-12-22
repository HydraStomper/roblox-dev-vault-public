--!strict
-- WeaponAnimator: loads one weapon type's animations onto any rig that has an Animator
-- (Humanoid or AnimationController, R15 joint names) and plays them by name.
-- Animations live in WeaponKit.Animations.<Type>.<Name>. Each Animation keeps its KeyframeSequence "Source":
-- once the owner uploads it and fills AnimationId it plays everywhere; until then it only plays inside Studio.
local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")
local RunService = game:GetService("RunService")
local WeaponConfig = require(script.Parent.WeaponConfig)

local WeaponAnimator = {}
WeaponAnimator.__index = WeaponAnimator

export type WeaponAnimator = typeof(setmetatable({} :: {
	Rig: Model,
	WeaponType: string,
	Animator: Animator,
	Tracks: { [string]: AnimationTrack },
	_connections: { RBXScriptConnection },
}, WeaponAnimator))

local studioIds: { [Animation]: string } = {}
local warned = false

local function resolveId(anim: Animation): string?
	if anim.AnimationId ~= "" then return anim.AnimationId end
	if studioIds[anim] then return studioIds[anim] end
	local source = anim:FindFirstChild("Source")
	if RunService:IsStudio() and source and source:IsA("KeyframeSequence") then
		local id = KeyframeSequenceProvider:RegisterKeyframeSequence(source)
		studioIds[anim] = id
		return id
	end
	if not warned then
		warned = true
		warn("[WeaponKit] animations have no AnimationId yet: upload them and fill the ids (see the project note)")
	end
	return nil
end

local function findAnimator(rig: Model): Animator
	local controller = rig:FindFirstChildOfClass("Humanoid") or rig:FindFirstChildOfClass("AnimationController")
	assert(controller, "[WeaponKit] rig needs a Humanoid or AnimationController")
	local animator = controller:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = controller
	end
	return animator :: Animator
end

function WeaponAnimator.new(rig: Model, weaponType: string): WeaponAnimator
	-- weaponType is any folder under Animations: a weapon, or "Movement", "Action", "Social"
	local folder = script.Parent:WaitForChild("Animations"):FindFirstChild(weaponType)
	assert(folder, "[WeaponKit] no animations for " .. weaponType)
	local animator = findAnimator(rig)
	local tracks: { [string]: AnimationTrack } = {}
	for _, anim in folder:GetChildren() do
		if anim:IsA("Animation") then
			local id = resolveId(anim)
			if id then
				local playable = anim
				if anim.AnimationId == "" then
					playable = Instance.new("Animation")
					playable.Name = anim.Name
					playable.AnimationId = id
				end
				local track = animator:LoadAnimation(playable)
				track.Looped = anim:GetAttribute("Loop") == true
				tracks[anim.Name] = track
			end
		end
	end
	return setmetatable({ Rig = rig, WeaponType = weaponType, Animator = animator, Tracks = tracks, _connections = {} }, WeaponAnimator)
end

-- Is the rig walking or running right now? (Attacks have a full-body version for standing still and an
-- upper-body "<name>Move" version for moving, so the legs never freeze mid-stride.)
local function moving(rig: Model): boolean
	local humanoid = rig:FindFirstChildOfClass("Humanoid")
	if not humanoid then return false end
	local root = rig:FindFirstChild("HumanoidRootPart")
	local speed = if root and root:IsA("BasePart") then (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude else 0
	return humanoid.MoveDirection.Magnitude > 0.1 or speed > 4
end

-- Play by name ("Idle", "Light1", "Heavy", "Draw"...). Returns the track, or nil if this weapon has no such animation.
function WeaponAnimator.Play(self: WeaponAnimator, name: string, fadeTime: number?, speed: number?): AnimationTrack?
	local track = self.Tracks[name]
	if not track then return nil end
	local moveTrack = self.Tracks[name .. "Move"]
	if moveTrack and moving(self.Rig) then track = moveTrack end
	track:Play(fadeTime or WeaponConfig.Fade[name] or WeaponConfig.DEFAULT_FADE, 1, speed or 1)
	return track
end

function WeaponAnimator.Stop(self: WeaponAnimator, name: string, fadeTime: number?)
	local track = self.Tracks[name]
	if track then track:Stop(fadeTime or 0.12) end
	local moveTrack = self.Tracks[name .. "Move"]
	if moveTrack then moveTrack:Stop(fadeTime or 0.12) end
end

function WeaponAnimator.StopAll(self: WeaponAnimator, fadeTime: number?)
	for _, track in self.Tracks do track:Stop(fadeTime or 0.12) end
end

function WeaponAnimator.IsPlaying(self: WeaponAnimator, name: string): boolean
	local track = self.Tracks[name]
	local moveTrack = self.Tracks[name .. "Move"]
	return (track ~= nil and track.IsPlaying) or (moveTrack ~= nil and moveTrack.IsPlaying)
end

-- Length in seconds (0 until the animation has loaded; the authored length is the fallback).
function WeaponAnimator.Length(self: WeaponAnimator, name: string): number
	local track = self.Tracks[name]
	if track and track.Length > 0 then return track.Length end
	local folder = script.Parent.Animations:FindFirstChild(self.WeaponType)
	local anim = folder and folder:FindFirstChild(name)
	return if anim then (anim:GetAttribute("Length") :: number?) or 0 else 0
end

-- Run `fn(animationName)` whenever any of this weapon's animations reaches the marker ("Hit", "TrailOn", "Release"...).
function WeaponAnimator.OnMarker(self: WeaponAnimator, marker: string, fn: (animationName: string) -> ()): () -> ()
	local mine: { RBXScriptConnection } = {}
	for name, track in self.Tracks do
		local base = if #name > 4 and name:sub(-4) == "Move" then name:sub(1, -5) else name -- "Light1Move" is Light1
		local c = track:GetMarkerReachedSignal(marker):Connect(function()
			fn(base)
		end)
		table.insert(mine, c)
		table.insert(self._connections, c)
	end
	return function()
		for _, c in mine do c:Disconnect() end
	end
end

function WeaponAnimator.Destroy(self: WeaponAnimator)
	for _, c in self._connections do c:Disconnect() end
	table.clear(self._connections)
	for _, track in self.Tracks do
		track:Stop(0.1)
		track:Destroy()
	end
	table.clear(self.Tracks)
end

return WeaponAnimator
