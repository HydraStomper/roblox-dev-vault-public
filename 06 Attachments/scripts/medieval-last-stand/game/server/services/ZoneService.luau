--!strict
-- ZoneService (SERVER): closes the four quadrants one at a time, then shrinks the plaza, then sudden death.
-- State goes out as attributes on ReplicatedStorage.Match:
--   Zone_NE / Zone_NW / Zone_SE / Zone_SW = "Open" | "Warning" | "Closed"
--   SafeRadius (plaza radius that is still safe), Sudden (boolean), NextZone, NextZoneAt (seconds)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)
local MapInfo = require(Shared.MapInfo)
local FighterService = require(script.Parent.FighterService)

local ZoneService = {}

local folder: Instance
local notify: RemoteEvent
local order: { string } = {}
local closed: { [string]: boolean } = {}
local stage = 0 -- quadrants closed so far
local warned = 0
local finalClosed = false
local sudden = false
local ramp = 0
local tickTime = 0
local rng = Random.new()

local function publishNext()
	local nextQuadrant = order[stage + 1]
	if nextQuadrant then
		folder:SetAttribute("NextZone", nextQuadrant)
		folder:SetAttribute("NextZoneAt", Config.ZoneStages[stage + 1])
	elseif not finalClosed then
		folder:SetAttribute("NextZone", "Center")
		folder:SetAttribute("NextZoneAt", Config.HardCap)
	elseif not sudden then
		folder:SetAttribute("NextZone", "All")
		folder:SetAttribute("NextZoneAt", Config.SuddenDeath)
	else
		folder:SetAttribute("NextZone", "")
		folder:SetAttribute("NextZoneAt", 0)
	end
end

-- Call at the start of every match.
function ZoneService.Reset()
	order = table.clone(MapInfo.Quadrants)
	rng:Shuffle(order)
	table.clear(closed)
	stage, warned, ramp, tickTime = 0, 0, 0, 0
	finalClosed, sudden = false, false
	for _, quadrant in MapInfo.Quadrants do
		folder:SetAttribute("Zone_" .. quadrant, "Open")
	end
	folder:SetAttribute("SafeRadius", MapInfo.CenterRadius())
	folder:SetAttribute("Sudden", false)
	publishNext()
end

function ZoneService.IsClosed(quadrant: string): boolean
	return closed[quadrant] == true
end

-- Call often while a match is played. `elapsed` is match time, `dt` real seconds since the last call.
function ZoneService.Step(elapsed: number, dt: number)
	local nextQuadrant = order[stage + 1]
	if nextQuadrant then
		local at = Config.ZoneStages[stage + 1]
		if warned <= stage and elapsed >= at - Config.ZoneWarning then
			warned = stage + 1
			folder:SetAttribute("Zone_" .. nextQuadrant, "Warning")
			notify:FireAllClients("ZoneWarning", nextQuadrant)
		end
		if elapsed >= at then
			stage += 1
			closed[nextQuadrant] = true
			folder:SetAttribute("Zone_" .. nextQuadrant, "Closed")
			notify:FireAllClients("ZoneClosed", nextQuadrant)
			publishNext()
		end
	elseif not finalClosed then
		if elapsed >= Config.HardCap then
			finalClosed = true
			folder:SetAttribute("SafeRadius", Config.FinalRadius)
			notify:FireAllClients("FinalZone")
			publishNext()
		end
	elseif not sudden and elapsed >= Config.SuddenDeath then
		sudden = true
		folder:SetAttribute("Sudden", true)
		notify:FireAllClients("SuddenDeath")
		publishNext()
	end

	tickTime += dt
	if tickTime < 1 then return end
	tickTime -= 1
	if sudden then ramp += Config.SuddenDeathRamp end
	for _, f in FighterService.All() do
		if f.alive and f.inMatch then
			local zone, distance = MapInfo.ZoneAt(f.root.Position)
			local hurt = sudden
			if zone == "Center" then
				hurt = hurt or (finalClosed and distance > Config.FinalRadius)
			else
				hurt = hurt or closed[zone] == true
			end
			if hurt then
				if f.player then notify:FireClient(f.player, "ZoneHurt") end
				FighterService.Damage(f, Config.ZoneDamage + ramp, nil)
			end
		end
	end
end

function ZoneService.Init()
	folder = ReplicatedStorage:WaitForChild("Match")
	notify = Remotes.Get("Notify")
	ZoneService.Reset()
end

return ZoneService
