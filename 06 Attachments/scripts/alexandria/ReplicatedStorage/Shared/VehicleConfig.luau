--!strict
-- VehicleConfig: every driving number in one place. Speeds are studs per second.
export type Config = {
	topSpeed: number, reverseSpeed: number, accel: number, brake: number, engineBrake: number,
	steerLow: number, steerHigh: number, steerRate: number, -- steering lock in degrees at standstill and at top speed
	gripFront: number, gripRear: number, gripRecover: number,
	gripHandbrake: number, handbrakeDrag: number, -- rear grip and rear sliding friction while the handbrake is held
	driftSlip: number, -- sideways rear wheel speed that counts as a drift (smoke, slower grip recovery)
	maxYawRate: number, slipLimit: number, slipAssist: number, -- drift assist: spin cap (rad/s), deepest slide (degrees), pull-back strength
	driftDrag: number, -- share of the slowing-down grip that is kept while sliding (lower = a drift keeps more speed)
	springTravel: number, damping: number, rollCentre: number, drive: "rear" | "front" | "all",
	bike: boolean, maxLean: number, wheelieAngle: number, -- two-wheelers: lean and wheelie in degrees
}

local ClassicSaloon: Config = {
	topSpeed = 110, reverseSpeed = 35, accel = 34, brake = 75, engineBrake = 7,
	-- 2026-11-19 owner: "too twitchy / slides" (a plain turn slid 50-82 deg): rear grip above front so cars stay
	-- planted, slower steering ease, slide assist from 18 deg. Handbrake drifts are unchanged.
	steerLow = 34, steerHigh = 8, steerRate = 4.5,
	gripFront = 0.62, gripRear = 0.78, gripRecover = 0.9,
	gripHandbrake = 0.28, handbrakeDrag = 0.2,
	driftSlip = 14,
	maxYawRate = 1.8, slipLimit = 18, slipAssist = 40, driftDrag = 0.35,
	springTravel = 0.5, damping = 0.55, rollCentre = 0.8, drive = "rear",
	bike = false, maxLean = 0, wheelieAngle = 0,
}

local function derive(base: Config, changes: { [string]: any }): Config
	local c = table.clone(base) :: any
	for k, v in changes do c[k] = v end
	return c
end

local Bike = derive(ClassicSaloon, {
	bike = true, maxLean = 40, wheelieAngle = 30, topSpeed = 100, accel = 36, brake = 70, reverseSpeed = 8,
	steerLow = 26, steerHigh = 4, gripFront = 0.7, gripRear = 0.84, gripHandbrake = 0.5, maxYawRate = 1.7, slipLimit = 18, rollCentre = 1,
})

local configs: { [string]: Config } = {
	ClassicSaloon = ClassicSaloon,
	CityHatch = derive(ClassicSaloon, { drive = "front", topSpeed = 100, accel = 30 }),
	FamilyWagon = derive(ClassicSaloon, { topSpeed = 105, accel = 28 }),
	ModernSaloon = derive(ClassicSaloon, { topSpeed = 125, accel = 38 }),
	Desert4x4 = derive(ClassicSaloon, { drive = "all", topSpeed = 100, accel = 32, steerHigh = 9, springTravel = 0.7 }),
	Pickup = derive(ClassicSaloon, { topSpeed = 105, accel = 30 }),
	Minibus = derive(ClassicSaloon, { topSpeed = 90, accel = 24, steerLow = 30 }),
	SportCoupe = derive(ClassicSaloon, { topSpeed = 150, accel = 46, gripFront = 0.7, gripRear = 0.86 }),
	Supercar = derive(ClassicSaloon, { topSpeed = 190, accel = 60, gripFront = 0.8, gripRear = 0.95, steerHigh = 6 }),
	PatrolCar = derive(ClassicSaloon, { topSpeed = 140, accel = 44 }),
	DuneBuggy = derive(ClassicSaloon, { topSpeed = 115, accel = 44, gripRear = 0.7, springTravel = 0.8 }),
	Scooter = derive(Bike, { topSpeed = 70, accel = 26, wheelieAngle = 18 }),
	Commuter = Bike,
	StreetNaked = derive(Bike, { topSpeed = 140, accel = 48 }),
	Cruiser = derive(Bike, { topSpeed = 120, accel = 36, maxLean = 32, wheelieAngle = 15 }),
	Dirt125 = derive(Bike, { topSpeed = 95, accel = 38, springTravel = 0.8, wheelieAngle = 38 }),
	Dirt450 = derive(Bike, { topSpeed = 125, accel = 50, springTravel = 0.8, wheelieAngle = 38 }),
	Sport600 = derive(Bike, { topSpeed = 165, accel = 56, maxLean = 46 }),
	Sport1000 = derive(Bike, { topSpeed = 200, accel = 66, maxLean = 46 }),
	Adventure = derive(Bike, { topSpeed = 135, accel = 42, springTravel = 0.7 }),
}

local VehicleConfig = {}

function VehicleConfig.get(name: unknown): Config
	return (if typeof(name) == "string" then configs[name] else nil) or ClassicSaloon
end

return VehicleConfig
