--!strict
-- RushHourService (server, Free Roam only): every 12 min a 2 min RUSH HOUR where every fare pays x2. The schedule comes
-- from UTC time, so every Free Roam server has it at the same moment. Workspace attributes for everyone:
--   RushHour = 2 while on (1 otherwise; TaxiService multiplies the fare by it), RushAt = os.time() of the next start,
--   RushEnd = os.time() when the current one ends.
-- Studio only: Workspace attribute RushForce = true keeps it on (tests).
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PlaceConfig = require(ReplicatedStorage.Shared.PlaceConfig)

local CYCLE, LENGTH, MULT = 12 * 60, 2 * 60, 2

local RushHourService = {}

-- seconds into the cycle -> on?, next start, current end
function RushHourService.at(t: number): (boolean, number, number)
	local into = t % CYCLE
	local start = t - into + (CYCLE - LENGTH) -- the window is the last LENGTH seconds of each cycle
	local on = into >= CYCLE - LENGTH
	return on, if on then start + CYCLE else start, start + CYCLE
end

function RushHourService.Init()
	-- self-check: on for exactly LENGTH seconds per cycle
	local n = 0
	for t = 0, CYCLE - 1 do if (RushHourService.at(t)) then n += 1 end end
	assert(n == LENGTH, "RushHourService: bad window")
end

function RushHourService.Start()
	if PlaceConfig.mode() ~= "FreeRoam" then return end
	while true do
		local now = os.time()
		local on, nextAt, endAt = RushHourService.at(now)
		if RunService:IsStudio() and Workspace:GetAttribute("RushForce") == true then on = true; endAt = now + 60 end
		Workspace:SetAttribute("RushHour", if on then MULT else 1)
		Workspace:SetAttribute("RushAt", nextAt)
		Workspace:SetAttribute("RushEnd", endAt)
		task.wait(1)
	end
end

return RushHourService
