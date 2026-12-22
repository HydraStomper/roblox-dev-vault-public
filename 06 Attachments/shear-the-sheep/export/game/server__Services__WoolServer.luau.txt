--!strict
-- WoolServer: owner, 2026-11-05: wool never lands on the grass. Every tuft goes straight to whoever cut it, up to what they can carry.
-- Full means full: the shears stop until they sell. Bags are keyed "pasture|mutation", because that sets the price.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local RunManager = require(script.Parent.RunManager)

local Wool = {}

function Wool.Room(player: Player): number
	local rp = RunManager.RP(player)
	if not rp then return 0 end
	return ((player:GetAttribute("CarryMax") or Config.Carriers[1].capacity) :: number) - rp.carry
end

function Wool.Give(player: Player, p: number, m: number)
	local rp = RunManager.RP(player)
	if not rp then return end
	local key = p .. "|" .. m
	rp.carry += 1
	rp.bags[key] = (rp.bags[key] or 0) + 1
	RunManager.CarryChanged(player)
end

function Wool.Init() end
function Wool.Start() end

return Wool
