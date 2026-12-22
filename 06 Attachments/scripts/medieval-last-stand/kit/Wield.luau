--!strict
-- Wield: one call that puts a weapon in a rig's hand, loads its animations and wires its swing trail.
--   local w = Wield.new(rig, weaponModelClone, "Sword")
--   w:Equip()                 -- equip flourish, then the idle hold
--   w:Play(w:NextLight())     -- walks the light combo chain
--   w:Play("Heavy")
--   w.Anim:OnMarker("Hit", function() ... end)   -- the combat system decides what a hit does
--   w:Destroy()
-- Presentation only: no damage, hit detection, cooldowns or input here.
local WeaponConfig = require(script.Parent.WeaponConfig)
local WeaponMount = require(script.Parent.WeaponMount)
local WeaponAnimator = require(script.Parent.WeaponAnimator)
local WeaponVFX = require(script.Parent.WeaponVFX)
local VFXCore = require(script.Parent.VFXCore)

local Wield = {}
Wield.__index = Wield

local COMBO_RESET = 0.9 -- seconds without a light attack before the chain starts over

export type Wield = typeof(setmetatable({} :: {
	Rig: Model,
	WeaponType: string,
	Config: WeaponConfig.WeaponType,
	Mount: WeaponMount.Mounted,
	Anim: WeaponAnimator.WeaponAnimator,
	Trail: WeaponVFX.TrailHandle?,
	_combo: number,
	_lastLight: number,
}, Wield))

function Wield.new(rig: Model, weapon: Instance, weaponType: string): Wield
	local config = WeaponConfig.Get(weaponType)
	local mount = WeaponMount.Attach(rig, weapon, weaponType)
	local anim = WeaponAnimator.new(rig, weaponType)
	local trail: WeaponVFX.TrailHandle? = nil
	if config.trail then
		local t = WeaponVFX.SwingTrail(mount.Base, mount.Tip, config.trail)
		trail = t
		anim:OnMarker("TrailOn", function() t:SetActive(true) end)
		anim:OnMarker("TrailOff", function() t:SetActive(false) end)
	end
	-- the big arc / thrust / spin shape of each attack, and the ground slam of the heavy ones
	local root = rig:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		anim:OnMarker("TrailOn", function(name: string)
			local arc = config.arcs[name]
			if arc then WeaponVFX.SlashArc(root.CFrame, arc, weaponType) end
		end)
		anim:OnMarker("Hit", function(name: string)
			local arc = config.arcs[name]
			if arc and arc.slam then
				local ground = VFXCore.Ground((root.CFrame * CFrame.new(0, 0, -4)).Position, { rig })
				WeaponVFX.GroundSlam(ground.Position, weaponType, arc.slam)
			end
		end)
	end
	return setmetatable({
		Rig = rig, WeaponType = weaponType, Config = config, Mount = mount, Anim = anim, Trail = trail,
		_combo = 0, _lastLight = 0,
	}, Wield)
end

function Wield.Play(self: Wield, name: string, fadeTime: number?, speed: number?): AnimationTrack?
	return self.Anim:Play(name, fadeTime, speed)
end

function Wield.Stop(self: Wield, name: string, fadeTime: number?)
	self.Anim:Stop(name, fadeTime)
end

-- Equip flourish, then settle into the idle hold.
function Wield.Equip(self: Wield)
	self.Anim:Play("Idle")
	self.Anim:Play("Equip")
end

-- Name of the next light attack in the chain ("Light1" -> "Light2" -> ...), restarting after a pause.
function Wield.NextLight(self: Wield): string?
	local lights = self.Config.lights
	if #lights == 0 then return nil end
	local now = os.clock()
	-- slow weapons (greatsword, scythe) get a longer window: the last swing's length plus the usual pause
	local last = lights[self._combo]
	local window = COMBO_RESET + (if last then self.Anim:Length(last) else 0)
	if now - self._lastLight > window then self._combo = 0 end
	self._combo = self._combo % #lights + 1
	self._lastLight = now
	return lights[self._combo]
end

-- Where a hit spark should appear when there is no real hit point yet: the weapon tip.
function Wield.TipPosition(self: Wield): Vector3
	return self.Mount.Tip.WorldPosition
end

function Wield.Destroy(self: Wield, destroyWeapon: boolean?)
	if self.Trail then self.Trail:Destroy() end
	self.Anim:Destroy()
	self.Mount:Destroy(destroyWeapon)
end

return Wield
