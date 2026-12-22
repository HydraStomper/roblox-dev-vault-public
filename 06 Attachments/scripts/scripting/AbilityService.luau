--!strict
-- AbilityService (SERVER): register abilities once, call Use() from a guarded remote.
-- The server owns cooldowns and results. The client only asks.
local Cooldown = require(script.Parent.Cooldown)

export type Ability = {
	cooldown: number,
	validate: ((player: Player, payload: any) -> boolean)?,
	execute: (player: Player, payload: any) -> (),
}

local AbilityService = {}
local abilities: { [string]: Ability } = {}
local cooldowns: { [string]: any } = {}

function AbilityService.Register(name: string, ability: Ability)
	abilities[name] = ability
	cooldowns[name] = Cooldown.new(ability.cooldown)
end

-- returns true if the ability ran
function AbilityService.Use(player: Player, name: string, payload: any): boolean
	local ability = abilities[name]
	if not ability then return false end
	if ability.validate and not ability.validate(player, payload) then return false end
	if not cooldowns[name]:Try(player) then return false end
	local ok, err = pcall(ability.execute, player, payload)
	if not ok then warn("[AbilityService] " .. name .. " failed:", err) end
	return ok
end

function AbilityService.Remaining(player: Player, name: string): number
	local cd = cooldowns[name]
	return cd and cd:Remaining(player) or 0
end

return AbilityService
