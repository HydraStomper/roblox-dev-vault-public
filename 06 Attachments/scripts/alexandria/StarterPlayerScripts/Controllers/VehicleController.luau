--!strict
-- VehicleController (client): while the local player sits in a tagged vehicle, read input and run its VehicleSim.
-- Also the driver's own feel: turbo (meter, flame, whoosh), engine and skid sound, horn, camera key, and the fuel
-- cut-off (an empty tank gives no throttle; TaxiService tows the car). Shares state with the HUD through DriveInput.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VehicleSim = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("VehicleSim"))
local TaxiConfig = require(ReplicatedStorage.Shared:WaitForChild("TaxiConfig"))
local Remotes = require(ReplicatedStorage.Shared:WaitForChild("Remotes"))
local PaintConfig = require(ReplicatedStorage.Shared:WaitForChild("PaintConfig"))
local DriveInput = require(script.Parent:WaitForChild("DriveInput"))

-- Creator Store sounds, not yet auditioned by the owner (the AI cannot listen)
local ENGINE_SOUND = "rbxassetid://116815666457202" -- engine loop
local SKID_SOUND = "rbxassetid://112851268328371" -- tyre skid on asphalt
local TURBO_SOUND = "rbxassetid://133820081532712" -- the kit's UI swoosh (Roblox's built-in swoosh.wav is not approved)
local LAND_SOUND = "rbxassetid://3765689841" -- the kit's soft cartoon bonk: landing after more than 0.3 s in the air

local VehicleController = {}
local player = Players.LocalPlayer
local sim: VehicleSim.VehicleSim? = nil
local seat: VehicleSeat? = nil
local handbrake = false
local wheelie = false
local input: VehicleSim.Input = { throttle = 0, steer = 0, handbrake = false }
local turboKey = false
local turboMeter = 1
local turboWas = false
local airTime = 0 -- seconds with no wheel on the ground (landing thud)
local turboSpent = false -- the meter ran dry: turbo stays off until it has refilled a little (no on/off flicker at empty)
local fx: { engine: Sound?, skid: Sound?, flames: { ParticleEmitter } } = { flames = {} }

-- TEST HOOK: automated drive tests set TestThrottle / TestSteer / TestHandbrake / TestWheelie / TestTurbo on the seat.
-- Read only inside Studio, so a live player can never drive a car by attributes.
local TEST_HOOK = RunService:IsStudio()
local function testAttr(seat: VehicleSeat, name: string): any
	return if TEST_HOOK then seat:GetAttribute(name) else nil
end

local function onTurbo(_: string, state: Enum.UserInputState): Enum.ContextActionResult
	turboKey = state == Enum.UserInputState.Begin
	return Enum.ContextActionResult.Sink
end

local function onHorn(_: string, state: Enum.UserInputState): Enum.ContextActionResult
	if state == Enum.UserInputState.Begin then Remotes.Get("Horn"):FireServer() end
	return Enum.ContextActionResult.Sink
end

local function onCamera(_: string, state: Enum.UserInputState): Enum.ContextActionResult
	if state == Enum.UserInputState.Begin then DriveInput.cam = if DriveInput.cam == "chase" then "inside" else "chase" end
	return Enum.ContextActionResult.Sink
end

local function loopSound(parent: Instance, id: string, volume: number): Sound
	local s = Instance.new("Sound")
	s.SoundId = id; s.Looped = true; s.Volume = volume; s.RollOffMaxDistance = 120
	s.Parent = parent
	s:Play()
	return s
end

-- local-only effects on the car being driven (other players hear the horn through the server)
local function startFx(model: Model)
	local hull = model.PrimaryPart
	if not hull then return end
	fx.engine = loopSound(hull, ENGINE_SOUND, 0.35)
	fx.skid = loopSound(hull, SKID_SOUND, 0)
	fx.flames = {}
	for _, x in { -1.8, 1.8 } do -- two flames out of the back, low down
		local a = Instance.new("Attachment")
		a.Name = "TurboFlame"
		a.Position = Vector3.new(x, -0.5, hull.Size.Z / 2 + 0.6)
		a.Parent = hull
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/fire_main.dds"
		e.Color = PaintConfig.flame(player:GetAttribute("Flame")) -- Turbo Flames pass colour (PaintService), else fire
		e.LightEmission = 1; e.Rate = 80; e.Lifetime = NumberRange.new(0.12, 0.22); e.Speed = NumberRange.new(14, 20)
		e.Size = NumberSequence.new(1.4, 0.2); e.Transparency = NumberSequence.new(0.1, 1)
		e.EmissionDirection = Enum.NormalId.Back; e.SpreadAngle = Vector2.new(8, 8); e.Enabled = false
		e.Parent = a
		table.insert(fx.flames, e)
	end
end

local function stopFx()
	if fx.engine then fx.engine:Destroy() end
	if fx.skid then fx.skid:Destroy() end
	for _, e in fx.flames do if e.Parent then e.Parent:Destroy() end end
	fx = { flames = {} }
end

local function oneShot(parent: Instance, id: string, volume: number)
	local s = Instance.new("Sound")
	s.SoundId = id; s.Volume = volume; s.Parent = parent
	s:Play()
	s.Ended:Once(function() s:Destroy() end)
	task.delay(5, function() if s.Parent then s:Destroy() end end) -- a sound that never loads never ends
end

local function onHandbrake(_: string, state: Enum.UserInputState): Enum.ContextActionResult
	handbrake = state == Enum.UserInputState.Begin
	return Enum.ContextActionResult.Sink -- also keeps Space from jumping out of the seat
end

local function onWheelie(_: string, state: Enum.UserInputState): Enum.ContextActionResult
	wheelie = state == Enum.UserInputState.Begin
	return Enum.ContextActionResult.Sink
end

-- get out of the seat. Not Humanoid.Jump: Roblox's control script writes Jump every frame and wiped it, so F did nothing.
local function getOut()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or not humanoid.SeatPart then return end
	humanoid.Sit = false
	humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
end

local function onExit(_: string, state: Enum.UserInputState): Enum.ContextActionResult
	if state == Enum.UserInputState.Begin then getOut() end
	return Enum.ContextActionResult.Sink
end

local function leave()
	if not sim then return end
	sim = nil
	seat = nil
	handbrake = false
	ContextActionService:UnbindAction("Handbrake")
	ContextActionService:UnbindAction("ExitVehicle")
	ContextActionService:UnbindAction("Wheelie")
	ContextActionService:UnbindAction("Turbo")
	ContextActionService:UnbindAction("Horn")
	ContextActionService:UnbindAction("Camera")
	wheelie = false
	turboKey = false
	stopFx()
	DriveInput.driving = false; DriveInput.hull = nil; DriveInput.seat = nil; DriveInput.turboOn = false
end

local function enter(newSeat: VehicleSeat, model: Model, character: Model)
	leave()
	local s = VehicleSim.new(model)
	s.params.FilterDescendantsInstances = { model, character }
	sim = s
	seat = newSeat
	local high = Enum.ContextActionPriority.High.Value
	ContextActionService:BindActionAtPriority("Handbrake", onHandbrake, true, high, Enum.KeyCode.Space, Enum.KeyCode.ButtonX)
	ContextActionService:SetTitle("Handbrake", "Drift")
	ContextActionService:BindActionAtPriority("ExitVehicle", onExit, true, high, Enum.KeyCode.F, Enum.KeyCode.ButtonY)
	ContextActionService:SetTitle("ExitVehicle", "Exit")
	if s.config.bike then
		ContextActionService:BindActionAtPriority("Wheelie", onWheelie, true, high, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonR1)
		ContextActionService:SetTitle("Wheelie", "Wheelie")
	else
		-- on a phone the HUD's own big buttons do these, so no small default buttons
		ContextActionService:BindActionAtPriority("Turbo", onTurbo, false, high, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonR1)
	end
	ContextActionService:BindActionAtPriority("Horn", onHorn, false, high, Enum.KeyCode.H, Enum.KeyCode.ButtonL1)
	ContextActionService:BindActionAtPriority("Camera", onCamera, false, high, Enum.KeyCode.V, Enum.KeyCode.DPadUp)
	startFx(model)
	DriveInput.driving = true; DriveInput.hull = model.PrimaryPart; DriveInput.seat = newSeat
	DriveInput.topSpeed = s.config.topSpeed
end

local function watch(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid or not humanoid:IsA("Humanoid") then return end
	local function update()
		local part = humanoid.SeatPart
		local model = part and part.Parent
		if part and part:IsA("VehicleSeat") and model and model:IsA("Model") and CollectionService:HasTag(model, "Vehicle") then
			enter(part, model, character)
		else
			leave()
		end
	end
	humanoid:GetPropertyChangedSignal("SeatPart"):Connect(update)
	update()
end

local function step(dt: number)
	local s, st = sim, seat
	if not s or not st then return end
	-- TEST HOOK (Studio only, see testAttr)
	local tt, ts, tb = testAttr(st, "TestThrottle"), testAttr(st, "TestSteer"), testAttr(st, "TestHandbrake")
	local throttle = if DriveInput.brake then -1 elseif DriveInput.gas then 1 else st.ThrottleFloat
	input.throttle = if typeof(tt) == "number" then tt else throttle
	input.steer = if typeof(ts) == "number" then ts else st.SteerFloat
	input.steer = math.clamp(input.steer + DriveInput.steerAssist, -1, 1)
	input.handbrake = if typeof(tb) == "boolean" then tb else (handbrake or DriveInput.drift)
	local tw = testAttr(st, "TestWheelie")
	input.wheelie = if typeof(tw) == "boolean" then tw else (wheelie or DriveInput.wheelie)
	-- fuel: an empty tank gives no power (brakes and steering still work)
	local model = s.model
	local fuel = model:GetAttribute("Fuel")
	DriveInput.fuel = if typeof(fuel) == "number" then fuel else 1
	if DriveInput.fuel <= 0 then input.throttle = math.min(input.throttle, 0) end
	-- turbo: hold to burn the meter; it refills slowly, faster while drifting
	local tturbo = testAttr(st, "TestTurbo")
	local want = if typeof(tturbo) == "boolean" then tturbo else (turboKey or DriveInput.turbo)
	-- an empty meter used to flick turbo on and off every frame while held (a new whoosh sound each time: the lag)
	if turboMeter <= 0.02 then turboSpent = true elseif turboMeter > 0.25 then turboSpent = false end
	local on = want and not turboSpent and input.throttle > 0.1 and DriveInput.fuel > 0 and not s.config.bike
	-- turbo upgrades (showroom): each level makes the meter last longer and refill faster
	local level = player:GetAttribute("TurboLevel")
	local lv = if typeof(level) == "number" then level else 0
	local drain = TaxiConfig.TURBO_DRAIN * (1 - TaxiConfig.TURBO_LAST_PER_LEVEL * lv)
	local refill = TaxiConfig.TURBO_REFILL * (1 + TaxiConfig.TURBO_REFILL_PER_LEVEL * lv)
	turboMeter = math.clamp(turboMeter + dt * (if on then -drain
		else refill + (if s.drifting then TaxiConfig.TURBO_DRIFT_REFILL else 0)), 0, 1)
	input.boost = if on then TaxiConfig.TURBO_ACCEL else 1
	input.topBoost = if on then TaxiConfig.TURBO_TOP else 1
	if on and not turboWas and s.hull then oneShot(s.hull, TURBO_SOUND, 0.6) end
	turboWas = on
	for _, e in fx.flames do e.Enabled = on end
	s:step(math.min(dt, 1 / 30), input)
	-- sound follows the car
	local speed = math.abs(s.speed)
	local t = math.clamp(speed / s.config.topSpeed, 0, 1.3)
	if s.grounded == 0 then
		airTime += dt
	elseif airTime > 0 then
		if airTime > 0.3 and s.hull then oneShot(s.hull, LAND_SOUND, math.clamp(0.25 + airTime * 0.4, 0.25, 0.6)) end
		airTime = 0
	end
	if fx.engine then
		-- a bike is lighter: the same loop, higher and quieter
		local bike = s.config.bike
		fx.engine.PlaybackSpeed = (if bike then 1.05 else 0.7) + 0.8 * t + (if on then 0.15 else 0)
		fx.engine.Volume = (if bike then 0.18 else 0.25) + 0.2 * math.abs(input.throttle)
	end
	if fx.skid then
		local target = if s.drifting then 0.45 else 0
		fx.skid.Volume += (target - fx.skid.Volume) * math.min(1, dt * 10)
	end
	DriveInput.speed = speed; DriveInput.turboMeter = turboMeter; DriveInput.turboOn = on; DriveInput.drifting = s.drifting
	DriveInput.pitch = s.pitch
end

function VehicleController.Start()
	DriveInput.getOut = getOut -- the HUD's OUT button
	if player.Character then task.spawn(watch, player.Character) end
	player.CharacterAdded:Connect(watch)
	RunService.PreSimulation:Connect(step)
end

return VehicleController
