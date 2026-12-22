--!strict
-- Stats: turns what a player owns into the numbers the game uses. Server and client share it, so feedback matches the rules.
local Config = require(script.Parent.Config)

local Stats = {}

export type Profile = {
	perks: { [string]: number },
	class: string,
	passes: { [string]: boolean },
	boosts: { [string]: number },
}
export type RunPlayer = {
	tool: string,
	carrier: string,
	upgrades: { [string]: number },
}

local function class(profile: Profile): any
	return Config.Classes[Config.ClassIndex[profile.class] or 1]
end

local function upgrade(id: string): any
	for _, u in Config.Upgrades do
		if u.id == id then return u end
	end
	error("no upgrade " .. id)
end

function Stats.Power(p: Profile, r: RunPlayer, now: number): number
	local tool = Config.Tools[Config.ToolIndex[r.tool] or 1]
	local c = class(p)
	local mult = 1 + (r.upgrades.Sharpness or 0) * upgrade("Sharpness").each + (c.power or 0)
	if (p.boosts.ShearBoost or 0) > now then mult += 1 end
	return tool.power * mult
end

function Stats.SnipRate(p: Profile, r: RunPlayer): number
	local tool = Config.Tools[Config.ToolIndex[r.tool] or 1]
	local c = class(p)
	return tool.snips * (1 + (r.upgrades.SnipSpeed or 0) * upgrade("SnipSpeed").each + (c.snip or 0))
end

function Stats.CutRadius(r: RunPlayer): number
	local tool = Config.Tools[Config.ToolIndex[r.tool] or 1]
	return tool.radius + (r.upgrades.CutRadius or 0) * upgrade("CutRadius").each
end

-- How far from a sheep's edge you can shear
function Stats.Reach(p: Profile, r: RunPlayer): number
	local u = upgrade("Reach")
	local extra = u.extra[(r.upgrades.Reach or 0) + 1]
	if p.passes.SuperReach then extra = math.max(extra, Config.SuperReach) end
	return Config.Shear.range + extra
end

function Stats.Carry(p: Profile, r: RunPlayer): number
	local base = Config.Carriers[Config.CarrierIndex[r.carrier] or 1].capacity
	local c = class(p)
	return base + (p.perks.BiggerBasket or 0) * 10 + (c.carry or 0)
end

function Stats.Walk(p: Profile, r: RunPlayer): number
	local c = class(p)
	return Config.BaseWalk * (1 + (r.upgrades.WalkSpeed or 0) * upgrade("WalkSpeed").each + (c.walk or 0))
end

-- GDD payout: balls x base value x mutation multiplier x (1 + Sell Value perk + class Sell bonus) x 2 if 2X COINS.
-- Coin Boost "stacks with pass", so it doubles again.
function Stats.SellMultiplier(p: Profile, now: number): number
	local c = class(p)
	local m = 1 + (p.perks.SellValue or 0) * 0.10 + (c.sell or 0)
	if p.passes.TwoXCoins then m *= 2 end
	if (p.boosts.CoinBoost or 0) > now then m *= 2 end
	return m
end

function Stats.GemMultiplier(p: Profile): number
	return 1 + (p.perks.GemFinder or 0) * 0.15
end

function Stats.Luck(p: Profile): number
	local c = class(p)
	return 1 + (p.perks.MutationLuck or 0) * 0.10 + (c.luck or 0)
end

return Stats
