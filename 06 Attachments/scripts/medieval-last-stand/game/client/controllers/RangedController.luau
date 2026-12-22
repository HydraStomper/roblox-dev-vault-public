--!strict
-- RangedController (CLIENT): bow, crossbow and throwing knives on your own character, and every projectile's flight.
--   Attack (click / Attack button) with a ranged weapon in hand:
--     Bow: hold to draw (the character faces where you aim), let go to shoot; the longer the draw, the harder.
--     Crossbow: click to shoot, then it reloads.   Knives: click to throw.
--   You aim with the middle of the screen (the HUD's crosshair). The server flies the projectile and decides hits
--   (RangedService); this only draws: the flight from Fx "Shot", the spark from Fx "ShotHit".
--   Feel (2026-11-20): while drawing, an arrow sits on the string and follows the drawing hand back to the cheek,
--   the view narrows a little; every shot kicks the camera (bows a little, crossbows more).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Kit = ReplicatedStorage:WaitForChild("WeaponKit")
local WeaponVFX = require(Kit:WaitForChild("WeaponVFX"))
local Placeholders = Kit:WaitForChild("Placeholders")
local Projectiles = Kit:FindFirstChild("Projectiles") -- the owner's arrows, javelin, axes, knives (MLS Library pass)
local RigController = require(script.Parent:WaitForChild("RigController"))
local CameraController = require(script.Parent:WaitForChild("CameraController"))

local RangedController = {}

local player = Players.LocalPlayer
local shootRemote: RemoteEvent
local readyAt = 0
local drawing = false
local drawStart = 0
local charge: any = nil -- WeaponVFX.BowCharge handle while drawing
local faceConn: RBXScriptConnection? = nil
local nocked: Model? = nil -- the arrow on the string while drawing
local nockConn: RBXScriptConnection? = nil

type Flight = { model: Model, trail: any, position: Vector3, velocity: Vector3, gravity: number, spin: boolean, age: number, tip: number, offset: Vector3 }
local flights: { [number]: Flight } = {}
local folder: Folder

-- The weapon type in your hand when it is a ranged one, else nil.
function RangedController.Holding(): string?
	local w = RigController.Weapon()
	if w and Config.Ranged[w.WeaponType] then return w.WeaponType end
	return nil
end

local function parts(): (Model?, BasePart?, Humanoid?)
	local character = player.Character
	if not character or character:GetAttribute("Down") == true then return nil, nil, nil end
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not (root and root:IsA("BasePart") and humanoid) or humanoid.Health <= 0 then return nil, nil, nil end
	return character, root, humanoid
end

-- Where the middle of the screen points, from roughly where the shot starts.
local function aim(character: Model, root: BasePart): Vector3
	local camera = workspace.CurrentCamera
	local ray = camera:ViewportPointToRay(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.RespectCanCollide = true
	params.FilterDescendantsInstances = { character, folder }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 400, params)
	local target = if hit then hit.Position else ray.Origin + ray.Direction * 400
	local origin = root.Position + Vector3.new(0, 1.4, 0) + root.CFrame.LookVector * 1.6
	local direction = target - origin
	return if direction.Magnitude > 0.1 then direction.Unit else root.CFrame.LookVector
end

local function faceAim(root: BasePart)
	local look = workspace.CurrentCamera.CFrame.LookVector * Vector3.new(1, 0, 1)
	if look.Magnitude > 0.1 and not root.Anchored then
		root.CFrame = CFrame.lookAt(root.Position, root.Position + look)
	end
end

local function holdFacing(on: boolean)
	local _, root, humanoid = parts()
	if faceConn then
		faceConn:Disconnect()
		faceConn = nil
	end
	if humanoid then humanoid.AutoRotate = not on end
	if on and root then
		faceConn = RunService.RenderStepped:Connect(function()
			if root.Parent then faceAim(root) end
		end)
	end
end

-- The arrow on the string: its tail at the drawing hand, pointing at the bow's arrow rest.
local function clearNock()
	if nockConn then
		nockConn:Disconnect()
		nockConn = nil
	end
	if nocked then
		nocked:Destroy()
		nocked = nil
	end
end

local function showNock(w: any, after: number)
	clearNock()
	local character = player.Character
	local hand = character and character:FindFirstChild("RightHand")
	local grip = hand and hand:FindFirstChild("RightGripAttachment")
	local rest = w.Mount.Model:FindFirstChild("ArrowRest", true)
	local source = (if Projectiles then Projectiles:FindFirstChild("Arrow") else nil) or Placeholders:FindFirstChild("Arrow")
	if not (grip and grip:IsA("Attachment") and rest and rest:IsA("Attachment") and source) then return end
	local model = source:Clone() :: Model
	local pivot = model:GetPivot()
	local back = 0 -- how far behind the pivot the tail is
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
			local rel = pivot:ToObjectSpace(p.CFrame)
			local h = p.Size / 2
			for _, c in { Vector3.new(h.X, h.Y, h.Z), Vector3.new(-h.X, -h.Y, -h.Z), Vector3.new(h.X, -h.Y, h.Z), Vector3.new(-h.X, h.Y, -h.Z) } do
				back = math.max(back, (rel * c).Z)
			end
		end
	end
	local shown = os.clock() + after
	nockConn = RunService.RenderStepped:Connect(function()
		if not (grip.Parent and rest.Parent) then
			clearNock()
			return
		end
		if os.clock() < shown then return end
		if not model.Parent then model.Parent = folder end
		local tail = grip.WorldPosition
		local tip = rest.WorldPosition
		if (tip - tail).Magnitude < 0.05 then return end
		model:PivotTo(CFrame.lookAt(tail, tip) * CFrame.new(0, 0, -back))
	end)
	nocked = model
end

local function fire(weaponType: string, strength: number)
	local character, root = parts()
	if not (character and root) then return end
	faceAim(root)
	shootRemote:FireServer(aim(character, root), strength)
	local style = Config.Ranged[weaponType].style
	CameraController.Recoil(if style == "draw" then 0.8 + strength * 0.8 elseif style == "throw" then 0.5 elseif weaponType == "HeavyCrossbow" then 3.2 else 2.2)
	readyAt = os.clock() + Config.Ranged[weaponType].reload
end

local function stopDraw(w: any)
	drawing = false
	if charge then
		charge:Release()
		charge = nil
	end
	w:Stop("AimHold", 0.05)
	w:Stop("Draw", 0.05)
	clearNock()
	CameraController.Aim(0)
	holdFacing(false)
end

-- bolts left in the clip (the Repeater), counted here for the reload animation; the server counts for real
local clipLeft: { [string]: number } = {}

-- Attack pressed (down = true) or let go (down = false) while a ranged weapon is in hand. By Config.Ranged style:
--   draw  (Bow, Longbow): hold to draw, let go to shoot; the Longbow plays the bow's draw slower (its longer draw)
--   bolt  (Crossbow, Hand Crossbow, Heavy Crossbow): click to shoot, then the reload plays (stretched to the reload)
--   clip  (Repeater): click for each bolt; after the last one the long reload plays
--   throw (Knives, Throwing Axes, Javelin): click to throw
function RangedController.Press(down: boolean)
	local w = RigController.Weapon()
	if not w then return end
	local weaponType = w.WeaponType
	local r = Config.Ranged[weaponType]
	if not r or not parts() then return end
	local now = os.clock()
	if r.style == "draw" then
		if down then
			if drawing or now < readyAt then return end
			drawing = true
			drawStart = now
			-- the draw animation was made for the bow's 0.8 s: play it slower for a longer draw
			w:Play("Draw", nil, 0.8 / (r.drawTime or 0.8))
			local rest = w.Mount.Root:FindFirstChild("ArrowRest")
			charge = WeaponVFX.BowCharge(rest or w.Mount.Tip)
			holdFacing(true)
			-- the arrow appears on the string when the hand brings it from the quiver (Nock at 0.3 s of the 0.8 s draw)
			showNock(w, 0.3 * (r.drawTime or 0.8) / 0.8)
			task.spawn(function()
				while drawing do
					local t = math.clamp((os.clock() - drawStart) / (r.drawTime or 0.8), 0, 1)
					if charge then charge:Set(t * 0.99) end
					CameraController.Aim(t)
					if t >= 1 then
						w:Play("AimHold")
						if charge then charge:Set(1) end
						break
					end
					task.wait()
				end
			end)
		elseif drawing then
			local strength = math.clamp((now - drawStart) / (r.drawTime or 0.8), 0.15, 1)
			stopDraw(w)
			w:Play("Release")
			fire(weaponType, strength)
		end
	elseif down and now >= readyAt then
		if r.style == "bolt" then
			w:Play("Fire")
			fire(weaponType, 1)
			-- the reload animation fills the reload time (slow for the heavy crossbow, quick for the hand crossbow)
			task.delay(0.3, function()
				if RigController.Weapon() == w then
					local track = w:Play("Reload")
					if track and track.Length > 0 then track:AdjustSpeed(math.clamp(track.Length / math.max(0.3, r.reload - 0.35), 0.4, 2.5)) end
				end
			end)
		elseif r.style == "clip" then
			w:Play("Fire")
			fire(weaponType, 1)
			local left = (clipLeft[weaponType] or r.clip or 1) - 1
			if left <= 0 then
				left = r.clip or 1
				readyAt = now + (r.clipReload or r.reload)
				task.delay(0.2, function()
					if RigController.Weapon() == w then w:Play("Reload") end
				end)
			end
			clipLeft[weaponType] = left
		elseif weaponType ~= "Thrown" then
			-- throwing axes and the javelin: a wind-up and a big throw (their own animations); the one in the hand
			-- is gone until the next is ready
			w:Play("Throw")
			readyAt = now + r.reload
			local release = if weaponType == "Javelin" then 0.3 else 0.18
			task.delay(release, function()
				fire(weaponType, 1)
				for _, p in w.Mount.Model:GetDescendants() do
					if p:IsA("BasePart") then p.LocalTransparencyModifier = 1 end
				end
				task.delay(math.max(0.25, r.reload - release - 0.1), function()
					for _, p in w.Mount.Model:GetDescendants() do
						if p:IsA("BasePart") then p.LocalTransparencyModifier = 0 end
					end
				end)
			end)
		else
			-- knives: a quick throw; the knife in the hand disappears for a moment
			w:Play("QuickThrow")
			readyAt = now + r.reload
			task.delay(0.12, function()
				fire(weaponType, 1)
				for _, p in w.Mount.Model:GetDescendants() do
					if p:IsA("BasePart") then p.LocalTransparencyModifier = 1 end
				end
				task.delay(math.max(0.2, r.reload - 0.1), function()
					for _, p in w.Mount.Model:GetDescendants() do
						if p:IsA("BasePart") then p.LocalTransparencyModifier = 0 end
					end
				end)
			end)
		end
	end
end

-- Switching weapons or being knocked out mid-draw: let the string go without shooting.
function RangedController.Cancel()
	local w = RigController.Weapon()
	if drawing and w then
		stopDraw(w)
	else
		drawing = false
		clearNock()
		CameraController.Aim(0)
		holdFacing(false)
	end
end

------------------------------------------------------------------------------------------------
-- Every projectile's flight (all fighters)
-- (2026-11-20) What you threw is what you see: the model leaves from the thrower's hand and settles onto the
-- server's flight line within a moment; its TIP rides the line (the models' pivot is the tail, so before the tip
-- flew up to 6 studs ahead of where the hit really was); knives and axes tumble around their middle. Where it
-- lands it sticks in, tip first: in the ground or a wall for a few seconds, on a fighter it hit for a moment,
-- then it fades.
------------------------------------------------------------------------------------------------
local SPINS = { Knife = true, ThrowingAxe = true } -- these tumble in flight
local TRAIL_COLOR = { FireArrow = Color3.fromRGB(255, 150, 70) }
local SETTLE = 0.15 -- seconds from the hand onto the flight line
local STICK_WORLD, STICK_FIGHTER = 5, 1.2 -- seconds a landed projectile stays
local stuck: { Model } = {}

-- how far in front of the pivot (the tail) the tip is, per model
local tipCache: { [string]: number } = {}
local function tipOf(name: string, model: Model): number
	if tipCache[name] then return tipCache[name] end
	local pivot = model:GetPivot()
	local tip = 0
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			local rel = pivot:ToObjectSpace(p.CFrame)
			local h = p.Size / 2
			for sx = -1, 1, 2 do
				for sy = -1, 1, 2 do
					for sz = -1, 1, 2 do
						tip = math.min(tip, (rel * Vector3.new(h.X * sx, h.Y * sy, h.Z * sz)).Z)
					end
				end
			end
		end
	end
	tipCache[name] = -tip
	return -tip
end

-- where the model goes for a tip at `at` moving along `velocity` (tumbling `spin` radians about its middle)
local function placeAt(f: Flight, at: Vector3, velocity: Vector3, spin: number): CFrame
	local base = CFrame.lookAt(at, at + velocity)
	if spin ~= 0 then
		local half = f.tip / 2
		return base * CFrame.new(0, 0, half) * CFrame.Angles(spin, 0, 0) * CFrame.new(0, 0, half)
	end
	return base * CFrame.new(0, 0, f.tip)
end

local function onShot(id: number, weaponType: string, origin: Vector3, velocity: Vector3, gravity: number, owner: Model?, projectile: string?)
	-- the owner's models (WeaponKit.Projectiles: Arrow, FireArrow, Javelin, ThrowingAxe, Knife), else the placeholders
	local name = projectile or (if weaponType == "Thrown" then "Knife" else "Arrow")
	local source = (if Projectiles then Projectiles:FindFirstChild(name) else nil)
		or Placeholders:FindFirstChild(if weaponType == "Thrown" then "Thrown" else "Arrow")
	if not source then return end
	local model = source:Clone() :: Model
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
		end
	end
	-- it leaves from the thrower's hand (or the weapon in it) and eases onto the flight line
	local start = origin
	if owner then
		local hand = owner:FindFirstChild("RightHand")
		if hand and hand:IsA("BasePart") and (hand.Position - origin).Magnitude < 6 then start = hand.Position end
	end
	local f: Flight = { model = model, trail = nil, position = origin, velocity = velocity, gravity = gravity, spin = SPINS[name] == true,
		age = 0, tip = tipOf(name, model), offset = start - origin }
	model:PivotTo(placeAt(f, start, velocity, 0))
	model.Parent = folder
	WeaponVFX.Launch(CFrame.lookAt(start, start + velocity), TRAIL_COLOR[name])
	f.trail = WeaponVFX.ArrowTrail(model, TRAIL_COLOR[name])
	flights[id] = f
end

local function fadeAway(model: Model, after: number)
	task.delay(after, function()
		if not model.Parent then return end
		local parts = {}
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") then table.insert(parts, p) end
		end
		for i = 1, 10 do
			for _, p in parts do p.LocalTransparencyModifier = i / 10 end
			task.wait(0.03)
		end
		model:Destroy()
		local i = table.find(stuck, model)
		if i then table.remove(stuck, i) end
	end)
end

local function land(id: number, position: Vector3?, normal: Vector3?, weaponType: string?, hitFighter: boolean?)
	local f = flights[id]
	if f then
		flights[id] = nil
		pcall(function() f.trail:Destroy() end)
		if position then
			-- stick in, tip first, a little way into what it hit
			local dir = if f.velocity.Magnitude > 0.1 then f.velocity.Unit else Vector3.new(0, -1, 0)
			f.model:PivotTo(CFrame.lookAt(position, position + dir) * CFrame.new(0, 0, f.tip - 0.35))
			local weldTo: BasePart? = nil
			if hitFighter then
				-- ride along with the fighter it hit
				local params = OverlapParams.new()
				params.FilterType = Enum.RaycastFilterType.Exclude
				params.FilterDescendantsInstances = { folder }
				local best, bestD = nil, math.huge
				for _, part in workspace:GetPartBoundsInRadius(position, 2, params) do
					local m = part:FindFirstAncestorOfClass("Model")
					if m and m:FindFirstChildOfClass("Humanoid") and part.Name ~= "HumanoidRootPart" then
						local d = (part.Position - position).Magnitude
						if d < bestD then best, bestD = part, d end
					end
				end
				weldTo = best
			end
			if weldTo then
				local primary: BasePart? = nil
				for _, p in f.model:GetDescendants() do
					if p:IsA("BasePart") then
						p.Anchored = false
						p.Massless = true
						if not primary then primary = p end
					end
				end
				for _, p in f.model:GetDescendants() do
					if p:IsA("BasePart") and p ~= primary then
						local w = Instance.new("WeldConstraint")
						w.Part0 = primary
						w.Part1 = p
						w.Parent = p
					end
				end
				if primary then
					local w = Instance.new("WeldConstraint")
					w.Part0 = weldTo
					w.Part1 = primary
					w.Parent = primary
				end
			end
			table.insert(stuck, f.model)
			-- keep it tidy: at most 30 stuck in the world at once
			if #stuck > 30 then
				local oldest = table.remove(stuck, 1)
				if oldest then oldest:Destroy() end
			end
			fadeAway(f.model, if hitFighter then STICK_FIGHTER else STICK_WORLD)
		else
			f.model:Destroy()
		end
	end
	if position then WeaponVFX.Hit(position, weaponType, normal, hitFighter == true) end
end

local function stepFlights(dt: number)
	for id, f in flights do
		local velocity = f.velocity - Vector3.new(0, f.gravity * dt, 0)
		f.position += (f.velocity + velocity) * 0.5 * dt
		f.velocity = velocity
		f.age += dt
		local blend = math.max(0, 1 - f.age / SETTLE)
		local at = f.position + f.offset * blend * blend
		f.model:PivotTo(placeAt(f, at, velocity, if f.spin then -f.age * 22 else 0))
		if f.age > 6 then land(id, nil, nil, nil, nil) end
	end
end

function RangedController.Init()
	shootRemote = Remotes.Get("Shoot")
	local f = Instance.new("Folder")
	f.Name = "Projectiles"
	f.Parent = workspace
	folder = f
end

function RangedController.Start()
	Remotes.Get("Fx").OnClientEvent:Connect(function(kind: string, a: any, b: any, c: any, d: any, e: any, f: any, g: any)
		if kind == "Shot" then
			onShot(a, b, c, d, e, f, g)
		elseif kind == "ShotHit" then
			land(a, b, c, d, e)
		end
	end)
	RunService.RenderStepped:Connect(stepFlights)
	-- a new character, or a different weapon in hand: never stay stuck mid-draw
	player.CharacterAdded:Connect(function() RangedController.Cancel() end)
	task.spawn(function()
		local last: any = nil
		while true do
			task.wait(0.2)
			local w = RigController.Weapon()
			if w ~= last then
				if drawing then
					drawing = false
					if charge then
						charge:Release()
						charge = nil
					end
					clearNock()
					CameraController.Aim(0)
					holdFacing(false)
				end
				last = w
			end
		end
	end)
end

return RangedController
