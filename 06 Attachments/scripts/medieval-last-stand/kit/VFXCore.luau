--!strict
-- VFXCore (CLIENT): building blocks shared by WeaponVFX and GameVFX.
--   Tex        texture ids taken from the owner's "VFX PACK" texture board
--   Emit       one-shot particle emitter on a carrier
--   Mesh       a tinted neon effect mesh (from the owner's "VFX" folder) that grows, spins and fades
--   Template   a ready-made emitter set from the pack, re-tinted and burst once
--   Attach     the same, but left running on a part until destroyed
-- Everything is capped (MAX_ACTIVE) and cleans itself up.
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local Assets = script.Parent:WaitForChild("VFXAssets")
local Meshes = Assets:WaitForChild("Meshes")
local Emitters = Assets:WaitForChild("Emitters")

local Core = {}

local function id(n: number): string return "rbxassetid://" .. n end
Core.Tex = {
	Star = id(1084970835), Crescent = id(8096189152), CrescentThin = id(8084911316), Flare = id(14684195806),
	Ring = id(10847253852), SoftRing = id(8271495905), Rays = id(1084975295), Ray = id(1053548563),
	Glow = id(4509687978), Glow2 = id(6673021984), Burst = id(6490035152), SpikyRing = id(9573351641),
	Dot = id(9918912100), Vortex = id(6700005265), Spinny = id(917189380),
	-- Roblox built-in smoke: the only texture here with real transparency, so it is the one used for dust and debris.
	Smoke = "rbxasset://textures/particles/smoke_main.dds",
}
-- The pack textures are painted on black, so they must always be drawn as additive glow (LightEmission 1).
-- Emit enforces that for everything except Smoke.

local WHITE = Color3.new(1, 1, 1)
Core.WHITE = WHITE
Core.GOLD = Color3.fromRGB(255, 215, 90)
local NSK, CSK = NumberSequenceKeypoint.new, ColorSequenceKeypoint.new

function Core.fade(from: number, to: number): NumberSequence
	return NumberSequence.new({ NSK(0, from), NSK(1, to) })
end
-- grows fast to `peak` then shrinks to nothing
function Core.pop(peak: number): NumberSequence
	return NumberSequence.new({ NSK(0, peak * 0.35), NSK(0.25, peak), NSK(1, 0) })
end
function Core.grad(...: Color3): ColorSequence
	local colors = { ... }
	if #colors == 1 then return ColorSequence.new(colors[1]) end
	local keys = {}
	for i, c in colors do table.insert(keys, CSK((i - 1) / (#colors - 1), c)) end
	return ColorSequence.new(keys)
end
function Core.pale(c: Color3, amount: number?): Color3
	return c:Lerp(WHITE, amount or 0.55)
end

local MAX_ACTIVE = 40 -- v3: simple effects, lower cap
local active = 0
function Core.SetMaxActive(n: number) MAX_ACTIVE = n end
function Core.ActiveCount(): number return active end

local folder: Folder? = nil
function Core.Folder(): Folder
	if folder and folder.Parent then return folder end
	local f = Instance.new("Folder")
	f.Name = "WeaponKitFX"
	f.Parent = workspace
	folder = f
	return f
end

local function track(inst: Instance, life: number): boolean
	if active >= MAX_ACTIVE then
		inst:Destroy()
		return false
	end
	active += 1
	inst.Destroying:Once(function() active -= 1 end)
	Debris:AddItem(inst, life)
	return true
end

-- CFrame at `position` whose -Z (front) looks along `normal`.
function Core.Facing(position: Vector3, normal: Vector3?): CFrame
	local n = if normal and normal.Magnitude > 0.01 then normal.Unit else Vector3.yAxis
	local up = if math.abs(n.Y) > 0.98 then Vector3.zAxis else Vector3.yAxis
	return CFrame.lookAt(position, position + n, up)
end

-- Invisible anchored carrier. Returns its attachment, or nil when the cap is reached.
function Core.Carrier(name: string, cframe: CFrame, life: number): Attachment?
	local part = Instance.new("Part")
	part.Name = "FX_" .. name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.new(0.2, 0.2, 0.2)
	part.CFrame = cframe
	local att = Instance.new("Attachment")
	att.Parent = part
	if not track(part, life) then return nil end
	part.Parent = Core.Folder()
	return att
end

function Core.Emit(parent: Instance, count: number, props: { [string]: any }): ParticleEmitter
	local pe = Instance.new("ParticleEmitter")
	pe.Rate = 0
	pe.Enabled = false
	pe.LightInfluence = 0
	pe.LightEmission = 0.4
	pe.Speed = NumberRange.new(0)
	for k, v in props do (pe :: any)[k] = v end
	if pe.Texture ~= Core.Tex.Smoke then pe.LightEmission = 1 end
	pe.Parent = parent
	if count > 0 then pe:Emit(count) end
	return pe
end

export type MeshOptions = {
	color: Color3?, size: number, from: number?, life: number?, spin: number?, alpha: number?,
	stretch: Vector3?, rise: number?, delay: number?, material: Enum.Material?,
}

-- Effect mesh: starts at `from` x size (default 0.3), grows to `size` (largest side, studs), spins `spin` degrees
-- around its own Y, optionally rises, and fades out over `life` seconds.
function Core.Mesh(name: string, cframe: CFrame, o: MeshOptions)
	local function go()
		local src = Meshes:FindFirstChild(name)
		if not (src and src:IsA("MeshPart")) then return end
		local m = src:Clone()
		local base = src.Size
		local unit = base / math.max(base.X, base.Y, base.Z)
		if o.stretch then unit *= o.stretch end
		local life = o.life or 0.3
		m.Size = unit * o.size * (o.from or 0.3)
		m.CFrame = cframe
		m.Color = o.color or WHITE
		m.Material = o.material or Enum.Material.Neon
		m.Transparency = o.alpha or 0.1
		if not track(m, life + 0.1) then return end
		m.Parent = Core.Folder()
		local goal = cframe * CFrame.new(0, o.rise or 0, 0) * CFrame.Angles(0, math.rad(o.spin or 0), 0)
		TweenService:Create(m, TweenInfo.new(life, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Size = unit * o.size, CFrame = goal }):Play()
		TweenService:Create(m, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
	end
	if o.delay then task.delay(o.delay, go) else go() end
end

local function prepare(e: ParticleEmitter, color: Color3?, scale: number?)
	if color then e.Color = ColorSequence.new(color) end
	if scale and scale ~= 1 then
		local keys = {}
		for _, k in e.Size.Keypoints do table.insert(keys, NSK(k.Time, k.Value * scale, k.Envelope * scale)) end
		e.Size = NumberSequence.new(keys)
		e.Speed = NumberRange.new(e.Speed.Min * scale, e.Speed.Max * scale)
	end
end

-- Burst a ready-made emitter set from the pack once at `cframe`.
function Core.Template(name: string, cframe: CFrame, color: Color3?, scale: number?)
	local src = Emitters:FindFirstChild(name)
	if not (src and src:IsA("BasePart")) then return end
	local part = src:Clone()
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.CFrame = cframe
	local longest = 0.3
	local list: { ParticleEmitter } = {}
	for _, d in part:GetDescendants() do
		if d:IsA("ParticleEmitter") then
			d.Enabled = false
			prepare(d, color, scale)
			longest = math.max(longest, d.Lifetime.Max)
			table.insert(list, d)
		elseif d:IsA("Decal") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Light") then
			d:Destroy()
		end
	end
	if not track(part, longest + 0.3) then return end
	part.Parent = Core.Folder()
	for _, e in list do e:Emit((e:GetAttribute("EmitCount") :: number?) or 1) end
end

export type Handle = { Destroy: (self: Handle) -> (), SetEnabled: (self: Handle, on: boolean) -> () }

-- Keep a pack emitter set running on `parent` (a part or attachment) until Destroy().
function Core.Attach(name: string, parent: Instance, color: Color3?, scale: number?): Handle
	local made: { ParticleEmitter } = {}
	local src = Emitters:FindFirstChild(name)
	if src then
		for _, d in src:GetDescendants() do
			if d:IsA("ParticleEmitter") then
				local e = d:Clone()
				prepare(e, color, scale)
				e.Enabled = true
				e.Parent = parent
				table.insert(made, e)
			end
		end
	end
	local handle = {} :: any
	function handle.SetEnabled(_self: Handle, on: boolean)
		for _, e in made do e.Enabled = on end
	end
	function handle.Destroy(_self: Handle)
		for _, e in made do
			e.Enabled = false
			Debris:AddItem(e, e.Lifetime.Max + 0.1)
		end
		table.clear(made)
	end
	return handle :: Handle
end

-- A long-lived emitter you build yourself, wrapped in the same handle.
function Core.Loop(parent: Instance, rate: number, props: { [string]: any }): ParticleEmitter
	local pe = Core.Emit(parent, 0, props)
	pe.Rate = rate
	pe.Enabled = true
	return pe
end

-- Ground point under `position` (upright CFrame), or the position itself when nothing is below.
function Core.Ground(position: Vector3, ignore: { Instance }?): CFrame
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local list: { Instance } = { Core.Folder() }
	if ignore then for _, i in ignore do table.insert(list, i) end end
	params.FilterDescendantsInstances = list
	local hit = workspace:Raycast(position + Vector3.new(0, 2, 0), Vector3.new(0, -14, 0), params)
	return CFrame.new(if hit then hit.Position + Vector3.new(0, 0.08, 0) else position)
end

return Core

