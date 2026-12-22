--!nonstrict
-- DemoLoop (CLIENT, review only): front row = every weapon's combo chain, heavy and extras; right = movement,
-- actions and social; back row = the rest of the game VFX. Delete the WeaponKitDemo folder after the review.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Kit = ReplicatedStorage:WaitForChild("WeaponKit")
local Wield = require(Kit:WaitForChild("Wield"))
local WeaponVFX = require(Kit:WaitForChild("WeaponVFX"))
local GameVFX = require(Kit:WaitForChild("GameVFX"))
local WeaponAnimator = require(Kit:WaitForChild("WeaponAnimator"))
local Placeholders = Kit:WaitForChild("Placeholders")

local Props = Instance.new("Folder")
Props.Name = "DemoProps"
Props.Parent = workspace

local function wield(rig, weaponType)
	return Wield.new(rig, Placeholders:WaitForChild(weaponType):Clone(), weaponType)
end
local function label(rig, text)
	rig.Humanoid.DisplayName = text
end
local function feet(rig)
	return rig.HumanoidRootPart.Position - Vector3.new(0, rig.Humanoid.HipHeight + rig.HumanoidRootPart.Size.Y / 2, 0)
end
local function forward(rig)
	return rig.HumanoidRootPart.CFrame.LookVector
end

local function shoot(source, origin, direction, weaponType, spin)
	local arrow = source:Clone()
	arrow.PrimaryPart.Anchored = true
	local start = CFrame.lookAt(origin, origin + direction)
	arrow:PivotTo(start)
	arrow.Parent = Props
	WeaponVFX.Launch(start)
	local trail = WeaponVFX.ArrowTrail(arrow)
	local distance, time = 42, 0.5
	local value = Instance.new("NumberValue")
	local conn = value.Changed:Connect(function(a)
		local cf = start * CFrame.new(0, 0, -distance * a)
		if spin then cf *= CFrame.Angles(-a * math.pi * 6, 0, 0) end
		arrow:PivotTo(cf)
	end)
	local tween = TweenService:Create(value, TweenInfo.new(time, Enum.EasingStyle.Linear), { Value = 1 })
	tween.Completed:Once(function()
		conn:Disconnect()
		value:Destroy()
		WeaponVFX.Hit(origin + direction * distance, weaponType, -direction)
		trail:Destroy()
		for _, p in arrow:GetDescendants() do if p:IsA("BasePart") then p.Transparency = 1 end end
		Debris:AddItem(arrow, 0.8)
	end)
	tween:Play()
end

local RUN = {}

local function melee(rig, weaponType)
	local w = wield(rig, weaponType)
	local function spark(heavy)
		WeaponVFX.Hit(w:TipPosition(), weaponType, nil, heavy)
	end
	w.Anim:OnMarker("Hit", function(name) spark(name == "Heavy" or name == "Finisher") end)
	w.Anim:OnMarker("Hit2", function() spark(false) end)
	w.Anim:OnMarker("Hit3", function() spark(false) end)
	while rig.Parent do
		label(rig, weaponType)
		w:Equip()
		task.wait(1.2)
		for i = 1, #w.Config.lights do
			local name = w:NextLight()
			label(rig, weaponType .. " combo " .. i)
			w:Play(name)
			task.wait(w.Anim:Length(name) + 0.05)
		end
		task.wait(0.9)
		label(rig, weaponType .. " heavy")
		w:Play("Heavy")
		task.wait(w.Anim:Length("Heavy") + 1.2)
	end
end
for _, t in { "Sword", "Axe", "Spear", "Mace", "Dagger" } do RUN[t] = melee end

function RUN.Shield(rig)
	local w = wield(rig, "Shield")
	local sword = wield(rig, "Sword")
	sword:Play("Idle")
	local face = w.Mount.Root:FindFirstChild("Face")
	w.Anim:OnMarker("Hit", function()
		WeaponVFX.Hit(face.WorldPosition, "Shield", -face.WorldCFrame.XVector, true)
	end)
	while rig.Parent do
		label(rig, "Shield")
		w:Equip()
		task.wait(1.2)
		label(rig, "Shield block")
		w:Play("BlockRaise")
		task.wait(0.14)
		w:Play("BlockHold")
		for _ = 1, 3 do
			task.wait(0.8)
			w:Play("BlockHit")
			WeaponVFX.Block(face.WorldPosition, -face.WorldCFrame.XVector)
		end
		task.wait(0.6)
		w:Stop("BlockHold", 0.2)
		w:Stop("BlockRaise", 0.2)
		task.wait(0.5)
		label(rig, "Shield bash")
		w:Play("Bash")
		task.wait(1.2)
	end
end

function RUN.Bow(rig)
	local w = wield(rig, "Bow")
	local rest = w.Mount.Root:FindFirstChild("ArrowRest")
	local function loose()
		shoot(Placeholders.Arrow, rest.WorldPosition, forward(rig), "Bow")
	end
	while rig.Parent do
		label(rig, "Bow")
		w:Equip()
		task.wait(1.2)
		label(rig, "Bow draw")
		w:Play("Draw")
		local charge = WeaponVFX.BowCharge(rest)
		local t0 = os.clock()
		while os.clock() - t0 < 0.62 do
			charge:Set((os.clock() - t0) / 0.62 * 0.99)
			task.wait()
		end
		w:Play("AimHold")
		charge:Set(1)
		task.wait(1)
		label(rig, "Bow release")
		w:Play("Release")
		w:Stop("AimHold", 0.05)
		w:Stop("Draw", 0.05)
		charge:Release()
		loose()
		task.wait(1.3)
		label(rig, "Bow quick shots")
		w:Play("AimHold", 0.25)
		task.wait(0.4)
		for _ = 1, 3 do
			w:Play("QuickShot")
			task.wait(0.21)
			loose()
			task.wait(0.3)
		end
		w:Stop("AimHold", 0.3)
		task.wait(1)
	end
end

function RUN.Crossbow(rig)
	local w = wield(rig, "Crossbow")
	local muzzle = w.Mount.Root:FindFirstChild("Muzzle")
	w.Anim:OnMarker("Hit", function() WeaponVFX.Hit(muzzle.WorldPosition, "Crossbow") end)
	w:Equip()
	task.wait(1.2)
	while rig.Parent do
		label(rig, "Crossbow aim + fire")
		w:Play("Aim")
		task.wait(0.9)
		w:Play("Fire")
		shoot(Placeholders.Arrow, muzzle.WorldPosition, forward(rig), "Crossbow")
		task.wait(0.6)
		w:Stop("Aim", 0.2)
		label(rig, "Crossbow reload")
		w:Play("Reload")
		task.wait(w.Anim:Length("Reload") + 0.4)
		label(rig, "Crossbow bash")
		w:Play("Bash")
		task.wait(1)
	end
end

function RUN.Thrown(rig)
	local w = wield(rig, "Thrown")
	local function show(shown)
		for _, p in w.Mount.Model:GetDescendants() do
			if p:IsA("BasePart") and p.Name ~= "Handle" then p.Transparency = if shown then 0 else 1 end
		end
	end
	w.Anim:OnMarker("Release", function()
		show(false)
		shoot(Placeholders.Thrown, w:TipPosition(), forward(rig), "Thrown", true)
		task.delay(0.35, show, true)
	end)
	while rig.Parent do
		label(rig, "Thrown")
		w:Equip()
		task.wait(1.2)
		label(rig, "Throw")
		w:Play("WindUp")
		task.wait(0.24)
		w:Play("WindUpHold")
		task.wait(0.7)
		w:Play("Release")
		w:Stop("WindUpHold", 0.03)
		w:Stop("WindUp", 0.03)
		task.wait(1.2)
		label(rig, "Quick throws")
		for _ = 1, 3 do
			w:Play("QuickThrow")
			task.wait(0.5)
		end
		task.wait(0.8)
	end
end

local function cycle(rig, set, list, hooks)
	local anim = WeaponAnimator.new(rig, set)
	if hooks and hooks.init then hooks.init(anim) end
	while rig.Parent do
		for _, item in list do
			local name, hold = item[1], item[2]
			label(rig, name)
			anim:Play(name, 0.15)
			if hooks and hooks[name] then task.spawn(hooks[name]) end
			task.wait(hold)
			anim:Stop(name, 0.15)
		end
	end
end

function RUN.Movement(rig)
	local sprint = GameVFX.SprintTrail(rig)
	sprint:SetEnabled(false)
	local running = false
	cycle(rig, "Movement", { { "Idle", 3 }, { "Walk", 3.2 }, { "Run", 3.1 }, { "JumpStart", 0.3 }, { "Fall", 1.2 }, { "Land", 0.6 }, { "CrouchIdle", 2.4 }, { "CrouchWalk", 2.7 } }, {
		init = function(anim)
			local function step() GameVFX.FootstepDust(feet(rig), if running then 1.3 else 0.8) end
			anim:OnMarker("Step", step)
			anim:OnMarker("Step2", step)
		end,
		Run = function() running = true; sprint:SetEnabled(true); task.wait(3); sprint:SetEnabled(false); running = false end,
		Land = function() GameVFX.LandPuff(feet(rig)) end,
	})
end

function RUN.Action(rig)
	local chest = function() return rig.HumanoidRootPart.Position + forward(rig) * 1.2 + Vector3.new(0, 0.6, 0) end
	cycle(rig, "Action", { { "HitReact", 1.2 }, { "Stagger", 1.6 }, { "Pickup", 1.3 }, { "DrinkPotion", 2 }, { "Bandage", 2.6 }, { "Death", 2.6 } }, {
		HitReact = function() WeaponVFX.Hit(chest(), "Sword", forward(rig)) end,
		Stagger = function() WeaponVFX.Hit(chest(), "Mace", forward(rig), true) end,
		Pickup = function() task.wait(0.2); GameVFX.CoinPickup(feet(rig) + forward(rig) * 2) end,
		DrinkPotion = function() task.wait(0.5); GameVFX.PotionSparkle(rig) end,
		Bandage = function() task.wait(0.4); GameVFX.HealGlow(rig, 1.2) end,
		Death = function() task.wait(0.9); GameVFX.DeathBurst(rig.HumanoidRootPart.Position) end,
	})
end

function RUN.Social(rig)
	cycle(rig, "Social", { { "Victory", 3.5 }, { "LobbyIdle", 6 }, { "Wave", 2 }, { "Cheer", 1.6 } }, {
		Victory = function() GameVFX.Milestone(rig.HumanoidRootPart.Position + Vector3.new(0, 5, 0)) end,
	})
end

function RUN.Rewards(rig)
	local anim = WeaponAnimator.new(rig, "Social")
	while rig.Parent do
		label(rig, "Level up")
		anim:Play("Cheer")
		GameVFX.LevelUp(rig)
		task.wait(3)
		label(rig, "Gem + coin pickup")
		GameVFX.GemPickup(feet(rig) + forward(rig) * 3 + Vector3.new(0, 2, 0))
		task.wait(0.8)
		GameVFX.CoinPickup(feet(rig) + forward(rig) * 3 + Vector3.new(0, 1, 0))
		task.wait(2)
	end
end

function RUN.VIP(rig)
	label(rig, "VIP aura")
	GameVFX.VIPAura(rig)
	WeaponAnimator.new(rig, "Social"):Play("LobbyIdle")
end

for _, rig in script.Parent:WaitForChild("Rigs"):GetChildren() do
	local fn = RUN[rig.Name]
	if fn then
		task.spawn(function()
			rig:WaitForChild("Humanoid")
			rig:WaitForChild("RightHand")
			rig:WaitForChild("LeftHand")
			fn(rig, rig.Name)
		end)
	end
end

-- Back row: crates, supply drop, zone wall, waterfall mist, ambient life. All props are local to this demo.
local function block(size, cframe, color, transparency)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Transparency = transparency or 0
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.Parent = Props
	return p
end

local Z = -90
for i, rarity in { "Common", "Uncommon", "Rare", "Epic", "Legendary" } do
	task.spawn(function()
		local x = -72 + i * 12
		local crate = block(Vector3.new(3, 3, 3), CFrame.new(x, 1.5, Z), GameVFX.Rarity[rarity].color)
		task.wait(i * 0.5)
		while true do
			crate.Transparency = 0
			task.wait(2)
			crate.Transparency = 1
			GameVFX.CrateOpen(Vector3.new(x, 1.5, Z), rarity)
			local beam = GameVFX.RarityBeam(Vector3.new(x, 0.5, Z), rarity)
			task.wait(4)
			beam:Destroy()
			task.wait(0.6)
		end
	end)
end

task.spawn(function() -- supply drop
	while true do
		local crate = block(Vector3.new(5, 4, 5), CFrame.new(46, 70, Z), Color3.fromRGB(150, 100, 60))
		local beacon = GameVFX.SupplyBeacon(crate)
		local tween = TweenService:Create(crate, TweenInfo.new(4, Enum.EasingStyle.Linear), { CFrame = CFrame.new(46, 2, Z) })
		tween:Play()
		tween.Completed:Wait()
		GameVFX.SupplyLanding(Vector3.new(46, 0, Z))
		task.wait(3)
		beacon:Destroy()
		crate:Destroy()
		task.wait(1)
	end
end)

GameVFX.ZoneWall(CFrame.new(0, 14, Z - 28), Vector3.new(170, 28, 1))
task.spawn(function()
	while true do
		GameVFX.ZoneWarning(Vector3.new(-8, 0, Z - 14), 12)
		task.wait(4)
	end
end)

local pool = block(Vector3.new(10, 1, 6), CFrame.new(64, 0.5, Z), Color3.fromRGB(90, 170, 230))
block(Vector3.new(10, 22, 1), CFrame.new(64, 11, Z - 3.5), Color3.fromRGB(120, 190, 240), 0.2)
GameVFX.WaterfallMist(pool)

local glade = block(Vector3.new(16, 10, 12), CFrame.new(84, 5.5, Z), Color3.new(1, 1, 1), 1)
GameVFX.AmbientLobby(glade, "Fireflies")
local grove = block(Vector3.new(16, 2, 12), CFrame.new(84, 14, Z + 16), Color3.new(1, 1, 1), 1)
GameVFX.AmbientLobby(grove, "Leaves")

