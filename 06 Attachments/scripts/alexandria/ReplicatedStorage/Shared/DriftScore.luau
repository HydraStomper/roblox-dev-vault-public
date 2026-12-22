--!strict
-- DriftScore: the drift combo's rules, shared so the server (TrickService, which pays) and the driver's screen
-- (TrickController, which shows it at once) count exactly the same way. Feed it the car's velocity and facing
-- every frame; it says when a combo starts, grows and ends. Numbers live in TaxiConfig.DRIFT.
local TaxiConfig = require(script.Parent.TaxiConfig)
local D = TaxiConfig.DRIFT

export type State = { time: number, points: number, gap: number, active: boolean, mult: number }
export type Event = "start" | "step" | "bank" | "drop" | nil

local DriftScore = {}

function DriftScore.new(): State
	return { time = 0, points = 0, gap = 0, active = false, mult = 1 }
end

-- is the car sliding sideways fast enough to count? velocity in studs/s, look = the way the car points
function DriftScore.sliding(velocity: Vector3, look: Vector3): boolean
	local v = Vector3.new(velocity.X, 0, velocity.Z)
	local l = Vector3.new(look.X, 0, look.Z)
	if v.Magnitude < D.MIN_SPEED or l.Magnitude < 0.01 or math.abs(velocity.Y) > 15 then return false end
	local angle = math.deg(math.acos(math.clamp(v.Unit:Dot(l.Unit), -1, 1)))
	return angle >= D.MIN_ANGLE and angle <= D.MAX_ANGLE
end

-- advance one frame. Returns what happened: "start" (a combo began), "step" (the multiplier went up),
-- "bank" (the combo ended and pays DriftScore.payout), "drop" (it ended too short to pay), or nil.
function DriftScore.step(s: State, dt: number, sliding: boolean): Event
	if sliding then
		local event: Event = if s.active then nil else "start"
		s.active = true
		s.gap = 0
		s.time += dt
		local mult = math.min(D.MAX_MULT, 1 + math.floor(s.time / D.STEP))
		if mult > s.mult then event = "step" end
		s.mult = mult
		s.points = math.min(D.CAP, s.points + D.RATE * mult * dt)
		return event
	elseif s.active then
		s.gap += dt
		if s.gap >= D.GAP then
			return DriftScore.finish(s)
		end
	end
	return nil
end

-- end the combo now (also when the driver gets out). Returns "bank" or "drop"; read the payout before resetting.
function DriftScore.finish(s: State): Event
	if not s.active then return nil end
	local event: Event = if s.time >= D.MIN_TIME then "bank" else "drop"
	s.active = false
	return event
end

function DriftScore.payout(s: State): number
	return if s.time >= D.MIN_TIME then math.floor(s.points + 0.5) else 0
end

function DriftScore.reset(s: State)
	s.time = 0; s.points = 0; s.gap = 0; s.active = false; s.mult = 1
end

return DriftScore
