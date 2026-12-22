--!strict
-- DriveInput (client): shared driving state. The on-screen buttons (TaxiController) write the pressed flags;
-- VehicleController reads them and writes back what the HUD and camera show. No logic here.
local DriveInput = {
	-- held on-screen buttons
	gas = false, brake = false, drift = false, turbo = false,
	-- bikes: the WHEELIE button
	wheelie = false,
	steerAssist = 0, -- bike mode: a soft lane-keeping push added to the steering (-1..1); 0 everywhere else
	-- "chase" or "inside"
	cam = "chase",
	-- written by VehicleController each frame while driving
	driving = false, speed = 0, topSpeed = 1, turboMeter = 1, turboOn = false, drifting = false, fuel = 1,
	pitch = 0, -- a bike's wheelie angle in radians (0 = both wheels down)
	hull = nil :: BasePart?, seat = nil :: VehicleSeat?,
	getOut = nil :: (() -> ())?, -- set by VehicleController: leave the seat
}
return DriveInput
