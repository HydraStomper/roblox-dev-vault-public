--!nonstrict
-- Placeholders (EDIT-TIME TOOL): simple stand-in weapons for testing the kit. Not final art.
-- Every model follows the kit's grip convention: pivot = grip point, +Y to the tip, -Z = leading edge / front.
local P = {}

local STEEL = Color3.fromRGB(208, 218, 232)
local GOLD = Color3.fromRGB(255, 200, 60)
local WOOD = Color3.fromRGB(124, 84, 52)
local LEATHER = Color3.fromRGB(92, 62, 44)
local RUBY, SAPPHIRE, EMERALD, AMETHYST = Color3.fromRGB(255, 70, 90), Color3.fromRGB(70, 150, 255), Color3.fromRGB(60, 220, 130), Color3.fromRGB(180, 100, 255)

local function new(name, hand)
	local m = Instance.new("Model")
	m.Name = name
	m:SetAttribute("Hand", hand or "Right")
	m:SetAttribute("Placeholder", true)
	local h = Instance.new("Part")
	h.Name = "Handle"
	h.Size = Vector3.new(0.2, 0.2, 0.2)
	h.Transparency = 1
	h.CanCollide = false; h.CanQuery = false; h.CanTouch = false; h.Massless = true
	h.Parent = m
	m.PrimaryPart = h
	return m
end

local function part(m, name, size, cframe, color, shape, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.Massless = true; p.CastShadow = false
	p.Parent = m
	local w = Instance.new("WeldConstraint")
	w.Part0 = m.PrimaryPart; w.Part1 = p; w.Parent = p
	return p
end

local function att(m, name, cframe)
	local a = Instance.new("Attachment")
	a.Name = name
	a.CFrame = cframe
	a.Parent = m.PrimaryPart
	return a
end

local V, C = Vector3.new, CFrame.new
local function gem(m, pos, color, size)
	return part(m, "Gem", V(size or 0.34, size or 0.34, size or 0.34), C(pos), color, Enum.PartType.Ball, Enum.Material.Neon)
end

local BUILD = {}

function BUILD.Sword()
	local m = new("Sword")
	part(m, "Grip", V(0.26, 1.0, 0.26), C(0, 0, 0), LEATHER)
	gem(m, V(0, -0.62, 0), RUBY)
	part(m, "Guard", V(0.28, 0.2, 1.3), C(0, 0.6, 0), GOLD)
	part(m, "Blade", V(0.12, 3.3, 0.5), C(0, 2.35, 0), STEEL)
	att(m, "TrailBase", C(0, 0.9, 0)); att(m, "TrailTip", C(0, 4.0, 0))
	return m
end

function BUILD.Axe()
	local m = new("Axe")
	part(m, "Shaft", V(0.26, 3.4, 0.26), C(0, 1.1, 0), WOOD)
	part(m, "Head", V(0.2, 1.2, 1.3), C(0, 2.25, -0.6), STEEL)
	part(m, "Cap", V(0.38, 0.5, 0.38), C(0, 2.3, 0), GOLD)
	gem(m, V(0, 2.25, 0.28), EMERALD)
	att(m, "TrailBase", C(0, 1.6, -1.25)); att(m, "TrailTip", C(0, 2.9, -1.25))
	return m
end

function BUILD.Spear()
	local m = new("Spear")
	part(m, "Shaft", V(0.2, 7, 0.2), C(0, 1.5, 0), WOOD)
	part(m, "Collar", V(0.32, 0.3, 0.32), C(0, 5.0, 0), GOLD)
	part(m, "Point", V(0.1, 1.1, 0.42), C(0, 5.65, 0), STEEL)
	gem(m, V(0, 4.7, 0), SAPPHIRE, 0.3)
	att(m, "TrailBase", C(0, 5.1, 0)); att(m, "TrailTip", C(0, 6.2, 0))
	return m
end

function BUILD.Mace()
	local m = new("Mace")
	part(m, "Shaft", V(0.26, 2.8, 0.26), C(0, 0.9, 0), WOOD)
	part(m, "Head", V(1.15, 1.15, 1.15), C(0, 2.6, 0), STEEL, Enum.PartType.Ball)
	part(m, "Band", V(0.4, 0.3, 0.4), C(0, 1.95, 0), GOLD)
	gem(m, V(0, 3.2, 0), AMETHYST)
	att(m, "TrailBase", C(0, 2.0, 0)); att(m, "TrailTip", C(0, 3.2, 0))
	return m
end

function BUILD.Dagger()
	local m = new("Dagger")
	part(m, "Grip", V(0.22, 0.7, 0.22), C(0, 0, 0), LEATHER)
	gem(m, V(0, -0.45, 0), EMERALD, 0.26)
	part(m, "Guard", V(0.24, 0.14, 0.7), C(0, 0.42, 0), GOLD)
	part(m, "Blade", V(0.1, 1.3, 0.34), C(0, 1.14, 0), STEEL)
	att(m, "TrailBase", C(0, 0.5, 0)); att(m, "TrailTip", C(0, 1.8, 0))
	return m
end

function BUILD.Thrown()
	local m = new("Thrown")
	part(m, "Grip", V(0.18, 0.6, 0.18), C(0, 0, 0), LEATHER)
	part(m, "Ring", V(0.24, 0.12, 0.4), C(0, 0.36, 0), GOLD)
	part(m, "Blade", V(0.08, 1.0, 0.36), C(0, 0.92, 0), STEEL)
	att(m, "TrailBase", C(0, 0.35, 0)); att(m, "TrailTip", C(0, 1.42, 0))
	return m
end

-- Left arm. Outer side of the arm is -X, the forearm runs along +Z.
function BUILD.Shield()
	local m = new("Shield", "Left")
	part(m, "Rim", V(0.22, 3.3, 3.3), C(-0.42, 0, 0.6), GOLD, Enum.PartType.Cylinder)
	part(m, "Face", V(0.3, 2.9, 2.9), C(-0.46, 0, 0.6), Color3.fromRGB(60, 110, 200), Enum.PartType.Cylinder)
	gem(m, V(-0.62, 0, 0.6), RUBY, 0.6)
	att(m, "Face", C(-0.7, 0, 0.6))
	return m
end

-- Left hand. Limbs along Y, string toward +Z (the archer), arrows leave along -Z.
function BUILD.Bow()
	local m = new("Bow", "Left")
	part(m, "Riser", V(0.24, 0.9, 0.3), C(0, 0, 0), LEATHER)
	part(m, "UpperLimb", V(0.16, 1.7, 0.2), C(0, 1.2, 0.2) * CFrame.Angles(math.rad(18), 0, 0), WOOD)
	part(m, "LowerLimb", V(0.16, 1.7, 0.2), C(0, -1.2, 0.2) * CFrame.Angles(math.rad(-18), 0, 0), WOOD)
	part(m, "TipA", V(0.22, 0.3, 0.26), C(0, 2.0, 0.47), GOLD)
	part(m, "TipB", V(0.22, 0.3, 0.26), C(0, -2.0, 0.47), GOLD)
	part(m, "String", V(0.05, 4.0, 0.05), C(0, 0, 0.5), Color3.fromRGB(240, 240, 230))
	gem(m, V(0, 0.55, -0.1), SAPPHIRE, 0.26)
	att(m, "Nock", C(0, 0.15, 0.5)); att(m, "ArrowRest", C(0, 0.15, -0.2))
	return m
end

-- Right hand. Points along +Y like every other weapon, top side is +Z.
function BUILD.Crossbow()
	local m = new("Crossbow")
	part(m, "Stock", V(0.3, 2.6, 0.36), C(0, 0.5, 0), WOOD)
	part(m, "Prod", V(2.6, 0.16, 0.2), C(0, 1.6, 0.1), STEEL)
	part(m, "String", V(2.4, 0.05, 0.05), C(0, 1.2, 0.22), Color3.fromRGB(240, 240, 230))
	part(m, "Bolt", V(0.08, 1.3, 0.08), C(0, 1.3, 0.24), GOLD)
	gem(m, V(0, -0.2, 0.2), RUBY, 0.26)
	att(m, "Muzzle", C(0, 1.95, 0.24))
	return m
end

-- Arrow / bolt projectile: flies along -Z of its pivot.
function BUILD.Arrow()
	local m = new("Arrow")
	part(m, "Shaft", V(0.08, 0.08, 2.6), C(0, 0, 0), WOOD)
	part(m, "Head", V(0.06, 0.26, 0.4), C(0, 0, -1.45), STEEL)
	part(m, "Fletch", V(0.05, 0.36, 0.5), C(0, 0, 1.1), Color3.fromRGB(230, 60, 70))
	return m
end

function P.BuildAll(folder)
	folder:ClearAllChildren()
	for name, fn in BUILD do
		local m = fn()
		m.Parent = folder
	end
end

return P

