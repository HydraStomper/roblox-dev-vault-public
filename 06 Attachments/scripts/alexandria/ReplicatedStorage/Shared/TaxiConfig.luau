--!strict
-- TaxiConfig: every number of the taxi job in one place (studs, seconds, coins). Shared by server and client.
-- Fares are a first guess for play testing; the economy simulation sets the real ones later.
-- a sea road place (piece, side, z) or a district stop (pos = the kerb lane spot, out = the pavement); TaxiService
-- adds the stops it finds in Workspace.District_*.TaxiStops to PLACES' choices
export type Place = { name: string, piece: number, side: "city" | "sea", z: number, pos: Vector3?, out: Vector3? }
-- a taxi for sale. stats are 0..1 for the showroom's bars (top speed, acceleration, handling, brakes, toughness, seats)
-- class "Bikes" = a two-wheeler (ServerStorage.Bikes); every other class is a car (ServerStorage.Taxis)
-- pass: a gamepass key; the taxi is owned while the player attribute Pass_<pass> is true (never sold for coins)
export type Taxi = { id: string, name: string, class: string, price: number, fare: number, config: string, pass: string?,
	stats: { speed: number, accel: number, handling: number, brakes: number, tough: number, seats: number } }

local TaxiConfig = {
	FARE_BASE = 20, FARE_PER_STUD = 0.06, -- a ride across the slice (about 2,500 studs) pays about 170
	PICKUP_RADIUS = 30, PICKUP_SPEED = 14, -- stop this close and this slow and the passenger walks over
	DROP_RADIUS = 20, DROP_SPEED = 14,
	BOARD_TIME = 1.4, -- seconds the passenger takes to reach the car
	NEXT_DELAY = 1.5, -- seconds between a drop-off and the next passenger
	MIN_RIDE = 600, -- studs between pick-up and drop-off, at least
	TANK_STUDS = 9000, -- studs one full tank lasts
	LOW_FUEL = 0.2, TOW_FILL = 0.3, FILL_RATE = 0.4, -- tank share per second at the pump
	FILL_COST = 20, -- coins for a whole tank; never takes a player below 0
	TURBO_DRAIN = 0.45, TURBO_REFILL = 0.06, TURBO_DRIFT_REFILL = 0.3, -- turbo meter per second
	TURBO_ACCEL = 1.8, TURBO_TOP = 1.3, -- engine force and top speed while turbo is on
	STUDS_PER_METRE = 4,
	PLACES = {} :: { Place },
	PICKUP_PIECES = { min = 4, max = 43 },
	-- first job: a passenger close ahead, a short ride, a fixed fare that buys Turbo 1 (first purchase at about 20 s)
	FIRST_FARE = 60, FIRST_PICKUP = { min = 80, max = 220 }, FIRST_RIDE = { min = 250, max = 600 },
	TAXIS = {} :: { Taxi },
	-- turbo upgrades: price of level 1..5. Each level makes the meter last longer and refill faster.
	TURBO_PRICES = { 50, 90, 150, 250, 400 },
	TURBO_LAST_PER_LEVEL = 0.1, TURBO_REFILL_PER_LEVEL = 0.25,
	-- drift combo (TrickService pays, TrickController shows): a drift is sliding at least MIN_ANGLE degrees off the
	-- way the car points, at MIN_SPEED or more. Drifts closer than GAP seconds apart join one combo; every STEP
	-- seconds of drifting raises the multiplier, up to MAX_MULT. RATE coins a second at x1, CAP coins at most per
	-- combo, nothing for a combo shorter than MIN_TIME. Tuned once in Studio (a taxi slows below 25 while sliding,
	-- so 25 / 14 deg / 1.5 s never reached x2); tune again by a real playtest.
	DRIFT = { MIN_SPEED = 18, MIN_ANGLE = 12, MAX_ANGLE = 100, GAP = 1.0, STEP = 1.0, MAX_MULT = 3, RATE = 2, CAP = 30, MIN_TIME = 1.0 },
}

-- economy: economy_sim.py + ladder check (2026-11-17). A ride pays about 170 x the fare multiplier, about one a minute.
-- Two ladders (cars, bikes), each about 3 h to the top on its own: first buys in 1-2 min, the 2026-11-15 prices
-- kept, then waits grow to about 1 h 15 for the last one (Supercar 60,000, Sport 1000 55,000).
-- Showroom order = this order within each tab.
TaxiConfig.TAXIS = {
	{ id = "ClassicSaloon", name = "Classic Saloon", class = "Classics", price = 0, fare = 1, config = "ClassicSaloon",
		stats = { speed = 0.55, accel = 0.5, handling = 0.55, brakes = 0.6, tough = 0.7, seats = 0.25 } },
	{ id = "CityHatch", name = "City Hatch", class = "Small", price = 250, fare = 1.25, config = "CityHatch",
		stats = { speed = 0.53, accel = 0.52, handling = 0.68, brakes = 0.62, tough = 0.55, seats = 0.25 } },
	{ id = "ModernSaloon", name = "Modern Saloon", class = "Saloons", price = 450, fare = 1.5, config = "ModernSaloon",
		stats = { speed = 0.66, accel = 0.62, handling = 0.62, brakes = 0.66, tough = 0.65, seats = 0.25 } },
	{ id = "FamilyWagon", name = "Family Wagon", class = "Family", price = 800, fare = 1.8, config = "FamilyWagon",
		stats = { speed = 0.56, accel = 0.48, handling = 0.58, brakes = 0.66, tough = 0.75, seats = 0.5 } },
	{ id = "SportCoupe", name = "Sport Coupe", class = "Sport", price = 1200, fare = 2.2, config = "SportCoupe",
		stats = { speed = 0.8, accel = 0.76, handling = 0.75, brakes = 0.72, tough = 0.55, seats = 0.25 } },
	-- Gold VIP Taxi pass: a Classic Saloon in gold and black with a VIP sign; drives and pays like the Sport Coupe
	{ id = "GoldTaxi", name = "Gold VIP Taxi", class = "VIP", price = 0, fare = 2.2, config = "SportCoupe", pass = "GoldTaxi",
		stats = { speed = 0.8, accel = 0.76, handling = 0.75, brakes = 0.72, tough = 0.55, seats = 0.25 } },
	{ id = "Pickup", name = "Pickup", class = "Work", price = 2800, fare = 2.6, config = "Pickup",
		stats = { speed = 0.56, accel = 0.52, handling = 0.58, brakes = 0.7, tough = 0.88, seats = 0.4 } },
	{ id = "DuneBuggy", name = "Dune Buggy", class = "Off-road", price = 6000, fare = 3, config = "DuneBuggy",
		stats = { speed = 0.62, accel = 0.74, handling = 0.8, brakes = 0.66, tough = 0.65, seats = 0.25 } },
	{ id = "Desert4x4", name = "Desert 4x4", class = "Off-road", price = 12000, fare = 3.5, config = "Desert4x4",
		stats = { speed = 0.56, accel = 0.56, handling = 0.78, brakes = 0.74, tough = 0.96, seats = 0.5 } },
	{ id = "Minibus", name = "Minibus", class = "Bus", price = 25000, fare = 4.2, config = "Minibus",
		stats = { speed = 0.48, accel = 0.42, handling = 0.5, brakes = 0.7, tough = 0.9, seats = 1 } },
	{ id = "Supercar", name = "Supercar", class = "Super", price = 60000, fare = 5, config = "Supercar",
		stats = { speed = 1, accel = 1, handling = 0.92, brakes = 0.9, tough = 0.5, seats = 0.25 } },
	-- bike taxis (owner 2026-11-15): one passenger rides behind you. Templates in ServerStorage.Bikes. No turbo, but
	-- wheelies, and they slip through traffic.
	{ id = "ClassicScooter", name = "Scooter", class = "Bikes", price = 200, fare = 1.2, config = "Scooter",
		stats = { speed = 0.37, accel = 0.4, handling = 0.8, brakes = 0.55, tough = 0.3, seats = 0.12 } },
	{ id = "DeliveryScooter", name = "Delivery Scooter", class = "Bikes", price = 350, fare = 1.35, config = "Scooter",
		stats = { speed = 0.37, accel = 0.42, handling = 0.8, brakes = 0.58, tough = 0.4, seats = 0.12 } },
	{ id = "Dirt125", name = "Dirt 125", class = "Bikes", price = 450, fare = 1.45, config = "Dirt125",
		stats = { speed = 0.5, accel = 0.62, handling = 0.84, brakes = 0.58, tough = 0.45, seats = 0.12 } },
	{ id = "Commuter", name = "Moto", class = "Bikes", price = 600, fare = 1.6, config = "Commuter",
		stats = { speed = 0.53, accel = 0.55, handling = 0.8, brakes = 0.6, tough = 0.3, seats = 0.12 } },
	{ id = "Cruiser", name = "Cruiser", class = "Bikes", price = 1000, fare = 2, config = "Cruiser",
		stats = { speed = 0.63, accel = 0.55, handling = 0.7, brakes = 0.6, tough = 0.4, seats = 0.12 } },
	{ id = "StreetNaked", name = "Street Bike", class = "Bikes", price = 1400, fare = 2.3, config = "StreetNaked",
		stats = { speed = 0.74, accel = 0.78, handling = 0.86, brakes = 0.66, tough = 0.3, seats = 0.12 } },
	{ id = "Sport600", name = "Sport Bike", class = "Bikes", price = 1800, fare = 2.6, config = "Sport600",
		stats = { speed = 0.87, accel = 0.85, handling = 0.9, brakes = 0.7, tough = 0.25, seats = 0.12 } },
	{ id = "Dirt450", name = "Dirt 450", class = "Bikes", price = 6000, fare = 3.2, config = "Dirt450",
		stats = { speed = 0.66, accel = 0.86, handling = 0.92, brakes = 0.68, tough = 0.6, seats = 0.12 } },
	{ id = "Adventure", name = "Adventure", class = "Bikes", price = 18000, fare = 4, config = "Adventure",
		stats = { speed = 0.71, accel = 0.72, handling = 0.8, brakes = 0.76, tough = 0.8, seats = 0.2 } },
	{ id = "Sport1000", name = "Sport 1000", class = "Bikes", price = 55000, fare = 5, config = "Sport1000",
		stats = { speed = 1, accel = 1, handling = 0.95, brakes = 0.82, tough = 0.3, seats = 0.12 } },
}

function TaxiConfig.taxi(id: string): Taxi?
	for _, t in TaxiConfig.TAXIS do if t.id == id then return t end end
	return nil
end

-- drop-off places by road piece (BuildSeaFront sets each piece's Index); z runs along the piece, -32..32,
-- and a piece is driven toward its -z
TaxiConfig.PLACES = {
	{ name = "The Fort", piece = 3, side = "sea", z = 0 },
	{ name = "Bus Stop", piece = 12, side = "city", z = 0 },
	{ name = "Sea View", piece = 16, side = "sea", z = 0 },
	{ name = "Raml Station", piece = 21, side = "city", z = 32 },
	{ name = "Sunny Mango", piece = 27, side = "city", z = 0 },
	{ name = "Palm Walk", piece = 31, side = "sea", z = 0 },
	{ name = "Pharaoh Pizza", piece = 36, side = "city", z = 0 },
	{ name = "Corniche Cars", piece = 41, side = "city", z = -32 },
	-- city landmarks on the sea road (PlaceLandmarks)
	{ name = "Memorial Park", piece = 7, side = "sea", z = 0 },
	{ name = "Library on the Sea", piece = 43, side = "sea", z = 32 },
	{ name = "Sea Breeze Mall", piece = 68, side = "city", z = 0 },
	{ name = "Sea Tower Hotel", piece = 71, side = "city", z = 0 },
	{ name = "Palace Gardens", piece = 80, side = "sea", z = 0 },
}

return TaxiConfig
