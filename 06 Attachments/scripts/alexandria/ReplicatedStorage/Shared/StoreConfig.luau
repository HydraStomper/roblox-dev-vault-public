--!strict
-- StoreConfig: every Robux item in one place (server and client). Fair: passes give looks or convenience, never speed,
-- grip or a race result. An id of 0 means the item is not created on Roblox yet: the store shows it but cannot sell it.
-- Other systems read pass ownership only from the player attribute "Pass_<key>" (set by MonetizationService).
-- free: the free way to get the same kind of thing, shown on every card ("or earn it: ...")
export type Pass = { key: string, id: number, price: number, name: string, text: string, icon: string, free: string }
export type Pack = { key: string, id: number, price: number, name: string, text: string, icon: string, coins: number, free: string }

local StoreConfig = {
	PASSES = {
		{ key = "Coins2x", id = 2092484565, price = 199, name = "2x Coins", text = "Double coins from fares, tricks and runs", icon = "rbxassetid://84154303335697", free = "drive with friends for a bonus" },
		{ key = "GoldTaxi", id = 2093852537, price = 349, name = "Gold VIP Taxi", text = "A shiny gold taxi with a VIP sign", icon = "rbxassetid://93777155682934", free = "buy the Sport Coupe with coins" },
		{ key = "PaintStudio", id = 2093744559, price = 149, name = "Paint Studio", text = "Metal, chrome and neon paint, plus underglow", icon = "rbxassetid://119822978594392", free = "12 coin paints in the paint shop" },
		{ key = "TurboFlames", id = 2094374536, price = 79, name = "Turbo Flames", text = "Blue, green, purple and rainbow flames", icon = "rbxassetid://91134002320920", free = "orange fire flames for everyone" },
		{ key = "BigTank", id = 2093906520, price = 49, name = "Big Tank", text = "Your fuel lasts twice as long", icon = "rbxassetid://113404774227893", free = "fill up free at the pumps" },
		-- Fleet Manager: read by the taxi fleet (fleet cap 8 h -> 24 h); convenience only
		{ key = "FleetManager", id = 2092971002, price = 129, name = "Fleet Manager", text = "Your fleet earns for 24 h, not 8 h", icon = "rbxassetid://103933030188547", free = "collect your fleet twice a day" },
	} :: { Pass },
	-- coin packs: about 10 min / 45 min / 2.5 h of taxi earnings at a mid-ladder fare (x3, about 510 coins a minute;
	-- garage ladder 2026-11-17)
	PACKS = {
		{ key = "CoinsSmall", id = 3732692597, price = 25, name = "Coin Pile", text = "5,000 coins", icon = "rbxassetid://93010599636316", coins = 5000, free = "drive taxi fares" },
		{ key = "CoinsMedium", id = 3732692612, price = 99, name = "Coin Bag", text = "22,000 coins", icon = "rbxassetid://138139545619464", coins = 22000, free = "daily gifts and quests" },
		{ key = "CoinsLarge", id = 3732692631, price = 299, name = "Coin Chest", text = "75,000 coins", icon = "rbxassetid://102037881877724", coins = 75000, free = "better cars pay bigger fares" },
	} :: { Pack },
	-- small offers (dev products). Starter: once per player (data.starter), hidden once bought. Rush: 15 min of play
	-- with x2 earned coins (stacks with 2x Coins), the time left is saved so it survives a rejoin.
	OFFERS = {
		{ key = "Starter", id = 3732959145, price = 49, name = "Starter Pack", text = "10,000 coins, Starter Green paint, green flames", icon = "rbxassetid://97351195606363", coins = 10000, free = "daily gifts and quests" },
		{ key = "Rush", id = 3732959158, price = 19, name = "Rush Boost", text = "x2 coins for 15 minutes of play", icon = "rbxassetid://122999465441857", coins = 0, free = "drive with friends for a bonus" },
	} :: { Pack },
	RUSH_SECONDS = 15 * 60,
}

function StoreConfig.pass(key: string): Pass?
	for _, p in StoreConfig.PASSES do if p.key == key then return p end end
	return nil
end

function StoreConfig.pack(key: string): Pack?
	for _, p in StoreConfig.PACKS do if p.key == key then return p end end
	for _, p in StoreConfig.OFFERS do if p.key == key then return p end end
	return nil
end

return StoreConfig
