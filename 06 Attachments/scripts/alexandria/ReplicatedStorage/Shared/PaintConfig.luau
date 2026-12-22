--!strict
-- PaintConfig: the paint shop's colours and the turbo flame colours (Services.PaintService, Controllers.PaintController,
-- Controllers.VehicleController). Looks only: paint and flames never change speed, grip or a race.
-- Coin paints are bought once per vehicle; Paint Studio paints are free on every vehicle with Pass_PaintStudio;
-- flame colours need Pass_TurboFlames.
-- starter: free on every vehicle once the Starter Pack is bought (attribute "Starter"); the pack also unlocks the Green flame
-- unlock: a starter-style paint freed by another player attribute instead (Friend Yellow: "FriendGift", ReferralService)
export type Paint = { id: string, name: string, color: Color3, price: number, studio: boolean?, starter: boolean?, unlock: string?, material: Enum.Material?, reflect: number? }
export type Flame = { id: string, name: string, color: Color3, seq: ColorSequence }

local rgb = Color3.fromRGB
local PaintConfig = {}

PaintConfig.PAINTS = {
	{ id = "White", name = "WHITE", color = rgb(240, 240, 236), price = 150 },
	{ id = "Black", name = "BLACK", color = rgb(30, 30, 34), price = 150 },
	{ id = "Red", name = "RED", color = rgb(220, 40, 40), price = 200 },
	{ id = "Orange", name = "ORANGE", color = rgb(255, 130, 20), price = 200 },
	{ id = "Yellow", name = "YELLOW", color = rgb(255, 210, 30), price = 250 },
	{ id = "Lime", name = "LIME", color = rgb(150, 220, 40), price = 250 },
	{ id = "Green", name = "GREEN", color = rgb(30, 150, 70), price = 300 },
	{ id = "Teal", name = "TEAL", color = rgb(0, 180, 180), price = 300 },
	{ id = "Sky", name = "SKY BLUE", color = rgb(90, 180, 255), price = 350 },
	{ id = "Blue", name = "BLUE", color = rgb(30, 70, 210), price = 400 },
	{ id = "Purple", name = "PURPLE", color = rgb(130, 50, 200), price = 500 },
	{ id = "Pink", name = "PINK", color = rgb(255, 100, 170), price = 600 },
	-- Paint Studio pass
	{ id = "Gold", name = "GOLD", color = rgb(230, 180, 50), price = 0, studio = true, material = Enum.Material.Metal, reflect = 0.25 },
	{ id = "Silver", name = "SILVER", color = rgb(190, 195, 205), price = 0, studio = true, material = Enum.Material.Metal, reflect = 0.25 },
	{ id = "Chrome", name = "CHROME", color = rgb(225, 230, 240), price = 0, studio = true, material = Enum.Material.SmoothPlastic, reflect = 0.6 },
	{ id = "NeonPink", name = "NEON PINK", color = rgb(255, 60, 200), price = 0, studio = true, material = Enum.Material.Neon },
	{ id = "NeonGreen", name = "NEON GREEN", color = rgb(60, 255, 90), price = 0, studio = true, material = Enum.Material.Neon },
	{ id = "NeonBlue", name = "NEON BLUE", color = rgb(40, 170, 255), price = 0, studio = true, material = Enum.Material.Neon },
	-- Starter Pack
	{ id = "StarterGreen", name = "STARTER", color = rgb(70, 190, 90), price = 0, starter = true, material = Enum.Material.SmoothPlastic, reflect = 0.15 },
	-- the welcome gift of a friend who came through an invite (ReferralService)
	{ id = "FriendYellow", name = "FRIEND", color = rgb(255, 222, 70), price = 0, starter = true, unlock = "FriendGift", material = Enum.Material.SmoothPlastic, reflect = 0.2 },
} :: { Paint }

local function seq(a: Color3, b: Color3): ColorSequence return ColorSequence.new(a, b) end
PaintConfig.FLAMES = {
	{ id = "Fire", name = "FIRE", color = rgb(255, 140, 30), seq = seq(rgb(255, 220, 90), rgb(255, 90, 20)) },
	{ id = "Blue", name = "BLUE", color = rgb(60, 150, 255), seq = seq(rgb(190, 235, 255), rgb(40, 110, 255)) },
	{ id = "Green", name = "GREEN", color = rgb(60, 220, 80), seq = seq(rgb(210, 255, 160), rgb(30, 200, 60)) },
	{ id = "Purple", name = "PURPLE", color = rgb(170, 70, 255), seq = seq(rgb(235, 190, 255), rgb(150, 40, 255)) },
	{ id = "Rainbow", name = "RAINBOW", color = rgb(255, 80, 120), seq = ColorSequence.new({
		ColorSequenceKeypoint.new(0, rgb(255, 60, 60)), ColorSequenceKeypoint.new(0.2, rgb(255, 160, 30)),
		ColorSequenceKeypoint.new(0.4, rgb(255, 235, 50)), ColorSequenceKeypoint.new(0.6, rgb(60, 220, 80)),
		ColorSequenceKeypoint.new(0.8, rgb(50, 140, 255)), ColorSequenceKeypoint.new(1, rgb(170, 70, 255)) }) },
} :: { Flame }

-- the body panels a paint covers (vehicle models name their parts by look; glass, tyres, rims and trim stay)
PaintConfig.PARTS = { Body = true, Paint = true, SteerPaint = true, Mirrors = true, Pillars = true } :: { [string]: boolean }

function PaintConfig.paint(id: any): Paint?
	for _, p in PaintConfig.PAINTS do if p.id == id then return p end end
	return nil
end

-- a coin paint costs more on a better vehicle (its fare multiplier, x1 Classic .. x5 Supercar), rounded to 10,
-- so paint stays a real coin sink all the way up the garage ladder
function PaintConfig.price(p: Paint, fare: number?): number
	return math.floor(p.price * (fare or 1) / 10 + 0.5) * 10
end

function PaintConfig.flame(id: any): ColorSequence
	for _, f in PaintConfig.FLAMES do if f.id == id then return f.seq end end
	return PaintConfig.FLAMES[1].seq
end

return PaintConfig
