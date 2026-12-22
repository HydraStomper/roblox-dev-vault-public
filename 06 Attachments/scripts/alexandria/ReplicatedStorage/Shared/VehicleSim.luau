--!strict
-- VehicleSim: arcade raycast car. Runs on whoever owns the car's physics: the driver's client while driving,
-- the server while an empty car rolls to a stop. Each step casts one ray per wheel, pushes the hull with
-- spring, grip and engine impulses, and poses the wheel meshes. Models are prepared by ServerStorage.Tools.VehicleRigger.
local Workspace = game:GetService("Workspace")
local VehicleConfig = require(script.Parent.VehicleConfig)

-- boost / topBoost multiply engine force and top speed (turbo); both default to 1
export type Input = { throttle: number, steer: number, handbrake: boolean, wheelie: boolean?, boost: number?, topBoost: number? }
type Wheel = { front: boolean, rest: CFrame, weld: Weld, spring: VectorForce, radius: number, lastX: number, spin: number, smoke: ParticleEmitter? }

local RAY_LIFT = 0.6 -- rays start this far above the wheel hub, inside the body
local LAT_RESPONSE = 0.6 -- share of sideways wheel speed removed per step, before the grip limit

local VehicleSim = {}
VehicleSim.__index = VehicleSim

export type VehicleSim = typeof(setmetatable({} :: {
	model: Model, hull: BasePart, config: VehicleConfig.Config, wheels: { Wheel }, params: RaycastParams,
	steer: number, rearGrip: number, speed: number, slip: number, grounded: number, drifting: boolean, flipTime: number, yawInertia: number,
	lean: number, pitch: number, balance: AlignOrientation?, leanWeld: Weld?, steerWeld: Weld?,
}, VehicleSim))

function VehicleSim.new(model: Model): VehicleSim
	local hull = model.PrimaryPart
	assert(hull, "vehicle has no PrimaryPart")
	local config = VehicleConfig.get(model:GetAttribute("Config"))
	local wheels: { Wheel } = {}
	local names: { string } = {} -- cars have WheelFL/FR/RL/RR, bikes WheelF/R
	for _, c in hull:GetChildren() do
		if c:IsA("Weld") and c.Name:sub(1, 5) == "Wheel" then table.insert(names, c.Name:sub(6)) end
	end
	table.sort(names)
	for _, k in names do
		local weld = hull:FindFirstChild("Wheel" .. k)
		assert(weld and weld:IsA("Weld"), "vehicle is missing Wheel" .. k)
		local spring = hull:FindFirstChild("Spring" .. k)
		assert(spring and spring:IsA("VectorForce"), "vehicle is missing Spring" .. k)
		local smokeAtt = hull:FindFirstChild("Smoke" .. k)
		local smoke = smokeAtt and smokeAtt:FindFirstChild("Smoke")
		table.insert(wheels, {
			front = weld:GetAttribute("Front") == true,
			rest = weld:GetAttribute("Rest") :: CFrame,
			weld = weld,
			spring = spring,
			radius = weld:GetAttribute("Radius") :: number,
			lastX = config.springTravel,
			spin = 0,
			smoke = if smoke and smoke:IsA("ParticleEmitter") then smoke else nil,
		})
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { model }
	params.RespectCanCollide = true
	-- wheels never land on street furniture (the Vehicle group passes through Breakable; BreakableService sets it up)
	pcall(function() params.CollisionGroup = "Vehicle" end)
	return setmetatable({
		model = model, hull = hull, config = config, wheels = wheels, params = params,
		steer = 0, rearGrip = config.gripRear, speed = 0, slip = 0, grounded = 0, drifting = false, flipTime = 0,
		lean = 0, pitch = 0,
		balance = hull:FindFirstChild("Balance") :: AlignOrientation?,
		leanWeld = hull:FindFirstChild("Lean") :: Weld?,
		steerWeld = hull:FindFirstChild("Steer") :: Weld?,
		yawInertia = hull.AssemblyMass * (hull.Size.X ^ 2 + hull.Size.Z ^ 2) / 12,
	}, VehicleSim)
end

function VehicleSim.step(self: VehicleSim, dt: number, input: Input)
	local hull, cfg = self.hull, self.config
	if dt <= 0 or hull.Anchored then return end -- an anchored body reports endless mass, which would turn every force into NaN
	local cf = hull.CFrame
	local up, look = cf.UpVector, cf.LookVector
	local mass = hull.AssemblyMass
	local mq = mass / #self.wheels
	local nFront = 0
	for _, w in self.wheels do
		if w.front then nFront += 1 end
	end
	local nRear = #self.wheels - nFront
	local vel = hull.AssemblyLinearVelocity
	local fwdSpeed = vel:Dot(look)
	self.speed = fwdSpeed

	-- steering: wide lock when slow, narrow when fast, eased so it never snaps
	local t = math.clamp(math.abs(fwdSpeed) / cfg.topSpeed, 0, 1)
	local beta = if vel.Magnitude > 15 and fwdSpeed > 0 then math.atan2(vel:Dot(cf.RightVector), fwdSpeed) else 0 -- slide angle
	local maxSteer = math.rad(cfg.steerLow + (cfg.steerHigh - cfg.steerLow) * t) + math.min(math.abs(beta), math.rad(25)) -- extra lock to catch a slide
	self.steer += (-input.steer * maxSteer - self.steer) * math.min(1, cfg.steerRate * dt)

	-- handbrake drops rear grip at once; it comes back gradually so a drift can be held and caught
	local gripTarget = if input.handbrake then cfg.gripHandbrake else cfg.gripRear
	local recover = cfg.gripRecover * (if self.drifting and input.throttle > 0.3 then 0.5 else 1) -- on the power, a drift holds longer
	self.rearGrip = if gripTarget < self.rearGrip then gripTarget else math.min(gripTarget, self.rearGrip + recover * dt)

	-- engine and brakes as total forces along the car
	local th = math.clamp(input.throttle, -1, 1)
	local drive, brake = 0, 0
	if th > 0.01 then
		if fwdSpeed < -2 then
			brake = cfg.brake * mass * th
		else
			local top = cfg.topSpeed * (input.topBoost or 1)
			drive = th * cfg.accel * (input.boost or 1) * mass * math.max(0, 1 - (math.max(fwdSpeed, 0) / top) ^ 2)
		end
	elseif th < -0.01 then
		if fwdSpeed > 2 then
			brake = cfg.brake * mass * -th
		else
			drive = th * cfg.accel * 0.6 * mass * math.max(0, 1 - (math.max(-fwdSpeed, 0) / cfg.reverseSpeed) ^ 2)
		end
	else
		brake = cfg.engineBrake * mass
	end
	local hold = math.abs(th) <= 0.01 and math.abs(fwdSpeed) < 3
	local driveFront = (if cfg.drive == "front" then 1 elseif cfg.drive == "all" then 0.5 else 0) / math.max(nFront, 1)
	local driveRear = (if cfg.drive == "rear" then 1 elseif cfg.drive == "all" then 0.5 else 0) / math.max(nRear, 1)

	local travel = cfg.springTravel
	local k = mq * Workspace.Gravity / travel -- the car rests with the springs pressed in by `travel`
	local c = cfg.damping * 2 * math.sqrt(k * mq)
	local com = hull.AssemblyCenterOfMass
	local steerCf = CFrame.fromAxisAngle(up, self.steer)
	local grounded, rearSlip = 0, 0
	local sliding = math.abs(beta) > math.rad(10) and input.throttle >= 0 and not hold

	for _, w in self.wheels do
		local hubRest = cf:PointToWorldSpace(w.rest.Position)
		local maxLen = RAY_LIFT + w.radius + travel
		local hit = Workspace:Raycast(hubRest + up * RAY_LIFT, -up * maxLen, self.params)
		if w.front and self.pitch > 0.12 then hit = nil end -- front wheel is in the air during a wheelie
		local offset = -travel
		local rolling = fwdSpeed
		if hit then
			grounded += 1
			local n = hit.Normal
			local x = maxLen - hit.Distance
			local load = if self.pitch > 0.12 then #self.wheels / math.max(nRear, 1) else 1 -- in a wheelie the rear wheel carries the whole bike
			local force = math.clamp((k * x + c * (x - w.lastX) / dt) * load, 0, k * travel * 5 * load)
			if force ~= force then force = 0 end -- never pass NaN on to the physics
			w.lastX = x
			offset = math.clamp(RAY_LIFT + w.radius - hit.Distance, -travel, travel)

			local wl = if w.front then steerCf:VectorToWorldSpace(look) else look
			local flat = wl - n * wl:Dot(n)
			local fwd = if flat.Magnitude > 1e-3 then flat.Unit else look
			local side = fwd:Cross(n)
			local v = hull:GetVelocityAtPosition(hit.Position)
			local vLong, vLat = v:Dot(fwd), v:Dot(side)
			rolling = vLong

			local limit = (if w.front then cfg.gripFront else self.rearGrip) * force
			local fLat = math.clamp(-vLat * mq / dt * LAT_RESPONSE, -limit, limit)
			local fLong = 0
			if input.handbrake and not w.front then
				fLong = -math.sign(vLong) * math.min(math.abs(vLong) * mq / dt, cfg.handbrakeDrag * force)
				rolling = 0
			elseif hold then
				fLong = math.clamp(-vLong * mq / dt * 0.5, -limit, limit)
			else
				fLong = drive * (if w.front then driveFront else driveRear)
				local share = if w.front then 0.6 / nFront else 0.4 / nRear
				fLong -= math.sign(vLong) * math.min(brake * share, math.abs(vLong) * mq / dt)
			end
			local total = math.sqrt(fLong * fLong + fLat * fLat)
			if input.handbrake and not w.front then
				if total > limit and total > 0 then
					fLong *= limit / total
					fLat *= limit / total
				end
			elseif total > limit then
				-- cornering grip first: throttle or brake only get what the turn leaves over, so the gas never swings the tail out
				fLong = math.sign(fLong) * math.min(math.abs(fLong), math.sqrt(math.max(0, limit * limit - fLat * fLat)))
			end
			if not w.front then rearSlip = math.max(rearSlip, math.abs(vLat)) end

			-- grip pushes near the height of the centre of mass, so the body leans a little and never rolls over
			local at = hit.Position + up * ((com - hit.Position):Dot(up) * cfg.rollCentre)
			w.spring.Force = n * force -- a constraint force, so the body does not buzz at low frame rates
			local push = fwd * fLong + side * fLat
			if sliding and v.Magnitude > 1 and not (input.handbrake and not w.front) then
				-- a slide keeps most of its speed: shrink the part of the grip that only slows the car
				local dir = v.Unit
				local along = push:Dot(dir)
				if along < 0 then push -= dir * (along * (1 - cfg.driftDrag)) end
			end
			hull:ApplyImpulseAtPosition(push * dt, at)
		else
			w.lastX = 0
			w.spring.Force = Vector3.zero
		end
		w.spin = (w.spin + rolling / w.radius * dt) % (2 * math.pi)
		w.weld.C0 = CFrame.new(w.rest.Position + Vector3.yAxis * offset)
			* CFrame.Angles(0, if w.front then self.steer else 0, 0)
			* CFrame.Angles(-w.spin, 0, 0)
			* w.rest.Rotation
	end
	self.grounded = grounded
	self.slip = rearSlip

	-- two-wheelers: the physics body stays upright; the visible bike leans into the turn and lifts for a wheelie
	if cfg.bike then
		local yawRate = hull.AssemblyAngularVelocity.Y
		local maxLean = math.rad(cfg.maxLean)
		local leanTarget = math.clamp(math.atan2(fwdSpeed * yawRate, Workspace.Gravity), -maxLean, maxLean)
		self.lean += (leanTarget - self.lean) * math.min(1, 8 * dt)
		local wheelie = input.wheelie == true and input.throttle > 0.5 and fwdSpeed > 15 and grounded >= 1
		self.pitch += ((if wheelie then math.rad(cfg.wheelieAngle) else 0) - self.pitch) * math.min(1, 5 * dt)
		local lw = self.leanWeld
		if lw then
			local h = lw:GetAttribute("Height") :: number
			local rz = lw:GetAttribute("RearZ") :: number
			lw.C0 = CFrame.new(0, -h, rz) * CFrame.Angles(self.pitch, 0, 0) * CFrame.new(0, 0, -rz) * CFrame.Angles(0, 0, self.lean) * CFrame.new(0, h, 0)
		end
		local sw = self.steerWeld
		if sw then sw.C0 = (sw:GetAttribute("Rest") :: CFrame) * CFrame.Angles(0, self.steer, 0) end
		-- on the back wheel alone nothing holds the heading, so the bike would slew off: the turn follows the stick
		-- gently and the sideways slide is damped, so a wheelie goes where the rider points it
		if self.pitch > 0.12 and grounded >= 1 then
			local yaw = hull.AssemblyAngularVelocity:Dot(up)
			hull:ApplyAngularImpulse(up * ((-input.steer * 0.8 - yaw) * 0.5 * self.yawInertia))
			local right = cf.RightVector
			hull:ApplyImpulse(-right * (vel:Dot(right) * mass * 0.3))
		end
	end

	-- drift assist: cap the spin rate and pull the nose back when the slide gets too deep, so a drift never turns into a spin-out
	if grounded >= 2 then
		local yawRate = hull.AssemblyAngularVelocity:Dot(up)
		local correction = 0
		if math.abs(yawRate) > cfg.maxYawRate then
			correction = (math.sign(yawRate) * cfg.maxYawRate - yawRate) * 0.5
		end
		if vel.Magnitude > 15 and fwdSpeed > 0 then
			-- beta is the slide angle worked out above
			local over = math.abs(beta) - math.rad(cfg.slipLimit)
			if over > 0 then correction -= math.sign(beta) * over * cfg.slipAssist * dt end
		end
		if correction ~= 0 then hull:ApplyAngularImpulse(up * (correction * self.yawInertia)) end
	end

	local drifting = grounded >= 2 and rearSlip > cfg.driftSlip and vel.Magnitude > 20
	if drifting ~= self.drifting then
		self.drifting = drifting
		for _, w in self.wheels do
			if w.smoke then w.smoke.Enabled = drifting end
		end
	end

	-- never stuck: a car lying on its side or roof is set back on its wheels
	if not cfg.bike and up.Y < 0.3 and vel.Magnitude < 8 then
		self.flipTime += dt
		if self.flipTime > 1.5 then
			self.flipTime = 0
			local _, yaw = cf:ToOrientation()
			hull.AssemblyLinearVelocity = Vector3.zero
			hull.AssemblyAngularVelocity = Vector3.zero
			hull.CFrame = CFrame.new(cf.Position + Vector3.yAxis * 3) * CFrame.Angles(0, yaw, 0)
		end
	else
		self.flipTime = 0
	end
end

return VehicleSim
