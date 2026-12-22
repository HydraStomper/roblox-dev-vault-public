--!strict
-- BossClient: Phase 4, the Mega Ram as a boss (owner, 2026-11-08). MegaServer sends "rear" (it rears up: get ready), "stomp" (a shockwave rolls out
-- across the ground) and "regrow" (a tuft grew back). This screen draws the wave as a ring of glowing blocks with dust, and checks its own player as the
-- ring passes: feet off the ground means "Jumped it!", feet on the ground means a push back (no damage). The ram's back is solid only from above.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Fx = require(script.Parent.Fx)
local FlockClient = require(script.Parent.FlockClient)

local BossClient = {}

local player = Players.LocalPlayer
local ORANGE = Color3.fromRGB(255, 150, 40)
local GREEN = Color3.fromRGB(120, 255, 120)
local FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
local SEGMENTS = 28
local holder: Folder
local popGui: ScreenGui
local popLabel: TextLabel
local popScale: UIScale
local popStamp = 0
local rayParams = RaycastParams.new()
local told: { [string]: boolean } = {}

local function tip(key: string, text: string)
	if told[key] then return end
	told[key] = true
	local Notify = require(Shared.UI.Notify) :: any
	Notify.Show(text, "info")
end

-- a big word in the middle of the screen ("JUMP!", "Jumped it!", "BONK!"), popping in like the game's other big words
local function pop(text: string, colour: Color3, hold: number)
	popStamp += 1
	local stamp = popStamp
	popLabel.Text = text
	popLabel.TextColor3 = colour
	popLabel.TextTransparency = 0
	popGui.Enabled = true
	popScale.Scale = 0.4
	TweenService:Create(popScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(hold, function()
		if popStamp ~= stamp then return end
		TweenService:Create(popLabel, TweenInfo.new(0.25), { TextTransparency = 1 }):Play()
		task.delay(0.26, function()
			if popStamp == stamp then popGui.Enabled = false end
		end)
	end)
end

local function groundBelow(at: Vector3, from: number): number?
	local hit = workspace:Raycast(Vector3.new(at.X, from, at.Z), Vector3.new(0, -400, 0), rayParams)
	return hit and hit.Position.Y
end

-- how high my feet are above the grass right now
local function feetUp(root: BasePart): number
	local hum = (root.Parent :: Instance):FindFirstChildOfClass("Humanoid")
	local feet = root.Position.Y - root.Size.Y / 2 - (if hum then hum.HipHeight else 2)
	local g = groundBelow(root.Position, root.Position.Y + 2)
	return if g then feet - g else 99
end

local function push(root: BasePart, from: Vector3)
	local hum = (root.Parent :: Instance):FindFirstChildOfClass("Humanoid")
	if hum and hum.Sit then return end
	local out = Vector3.new(root.Position.X - from.X, 0, root.Position.Z - from.Z)
	out = if out.Magnitude > 0.1 then out.Unit else Vector3.new(0, 0, 1)
	Fx.Hit:Fire(0) -- the wave counts as a ram hit (KnockoutClient)
	if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
	local p = Config.Boss.bump
	task.defer(function() root.AssemblyLinearVelocity = out * p + Vector3.new(0, p * 0.6, 0) end)
	Fx.Emit("Star", root.Position + Vector3.new(0, 3, 0), 16)
	if Fx.Shake then Fx.CameraShake:Fire(0.7, 0.4) end
end

-- the shockwave: a ring of glowing blocks hugging the ground, rolling out from the ram's feet
local function wave(at: Vector3)
	local cfg = Config.Boss
	local start = 35 -- the ring starts at the ram's feet
	local parts = table.create(SEGMENTS)
	for i = 1, SEGMENTS do
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Color = ORANGE
		p.Transparency = 0.25
		p.Parent = holder
		parts[i] = p
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local dist = if root then Vector3.new(root.Position.X - at.X, 0, root.Position.Z - at.Z).Magnitude else math.huge
	local inReach = dist <= cfg.waveRange and dist >= start * 0.5
	local done = not inReach
	if inReach and root and feetUp(root) < 6 then pop("JUMP!", ORANGE, math.max((dist - start) / ((cfg.waveRange - start) / cfg.waveTime), 0.3)) end
	local t0 = os.clock()
	local dustAt = 0
	local con: RBXScriptConnection
	con = RunService.RenderStepped:Connect(function()
		local k = math.min((os.clock() - t0) / cfg.waveTime, 1)
		local r = start + (cfg.waveRange - start) * k
		for i, p in parts do
			local a = (i / SEGMENTS) * math.pi * 2
			local x, z = at.X + math.cos(a) * r, at.Z + math.sin(a) * r
			local gy = groundBelow(Vector3.new(x, 0, z), at.Y + 60) or at.Y
			p.Size = Vector3.new(r * 2 * math.pi / SEGMENTS + 0.6, cfg.waveHeight, 1.6)
			p.CFrame = CFrame.lookAt(Vector3.new(x, gy + cfg.waveHeight / 2, z), Vector3.new(at.X, gy + cfg.waveHeight / 2, at.Z))
			p.Transparency = 0.25 + 0.7 * k * k
		end
		if os.clock() - dustAt > 0.07 then
			dustAt = os.clock()
			for _ = 1, 6 do
				local a = math.random() * math.pi * 2
				Fx.Dust(Vector3.new(at.X + math.cos(a) * r, at.Y + 0.5, at.Z + math.sin(a) * r), 3)
			end
		end
		-- the ring reaches me: off the ground, I jumped it; on the ground, it pushes me back
		local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not done and me then
			local d = Vector3.new(me.Position.X - at.X, 0, me.Position.Z - at.Z).Magnitude
			if r >= d then
				done = true
				if feetUp(me) > cfg.waveHeight then
					pop("Jumped it!", GREEN, 0.9)
					Fx.Sound("Chime", { pitch = 1.3 })
				else
					pop("BONK!", ORANGE, 0.9)
					push(me, at)
				end
			end
		end
		if k >= 1 then
			con:Disconnect()
			for _, p in parts do p:Destroy() end
		end
	end)
end

local function onEvent(stage: string, at: Vector3?, i: number?)
	if stage == "rear" and at then
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local close = root ~= nil and (root.Position - at).Magnitude < Config.Boss.near + 40
		if not close then return end
		Fx.Sound("Baa", { pitch = 0.35, volume = 1 })
		Fx.Sound("Warn", { pitch = 0.5 })
		if Fx.Shake then Fx.CameraShake:Fire(0.3, Config.Boss.warn) end
		tip("rear", "Too close! Jump over the wave!")
	elseif stage == "stomp" and at then
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local close = root ~= nil and (root.Position - at).Magnitude < Config.Boss.near + 60
		if not close then return end
		Fx.Sound("Bonk", { pitch = 0.4, volume = 1 })
		Fx.Sound("Rumble", { volume = 0.7 })
		Fx.Emit("Dust", at + Vector3.new(0, 1, 0), 40)
		Fx.Emit("Ring", at + Vector3.new(0, 2, 0), 2)
		if Fx.Shake then Fx.CameraShake:Fire(1, 0.6) end
		wave(at)
	elseif stage == "wake" and at then
		-- it wakes from a knockout and shakes itself: anyone standing on its back is thrown off (owner, 2026-11-10)
		FlockClient.Hop(Config.MegaId)
		local body = workspace:FindFirstChild("MegaBody")
		local back = body and body:FindFirstChild("Back") :: BasePart?
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not back or not root then return end
		local l = back.CFrame:PointToObjectSpace(root.Position)
		local onTop = math.abs(l.X) <= back.Size.X / 2 + 3 and math.abs(l.Z) <= back.Size.Z / 2 + 3 and l.Y > -1 and l.Y < 12
		if not onTop then return end
		local hum = root.Parent and (root.Parent :: Instance):FindFirstChildOfClass("Humanoid")
		if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
		local out = Vector3.new(root.Position.X - at.X, 0, root.Position.Z - at.Z)
		out = if out.Magnitude > 0.1 then out.Unit else Vector3.new(1, 0, 0)
		-- a short forced push: a plain speed change is damped by the character's own walking at once
		local p = Config.Boss.wakeFling
		local att = Instance.new("Attachment")
		att.Parent = root
		local lv = Instance.new("LinearVelocity")
		lv.Attachment0 = att
		lv.MaxForce = 1e6
		lv.RelativeTo = Enum.ActuatorRelativeTo.World
		lv.VectorVelocity = out * p + Vector3.new(0, p * 0.6, 0)
		lv.Parent = root
		task.delay(0.6, function()
			lv:Destroy()
			att:Destroy()
		end)
		Fx.Unstick(3) -- a hard throw: make sure they land on top of the grass
		pop("WHOA!", ORANGE, 1)
		Fx.Sound("Bonk", { pitch = 0.6 })
		Fx.Emit("Dust", root.Position, 16)
		if Fx.Shake then Fx.CameraShake:Fire(0.8, 0.4) end
	elseif (stage == "dodge" or stage == "ko") and at then
		-- owner, 2026-11-09: dodge its charges to knock it out
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root or (root.Position - at).Magnitude > Config.Boss.near + 60 then return end
		if stage == "ko" then
			pop("KNOCKED OUT!", GREEN, 1.6)
			Fx.Sound("Fanfare")
			tip("bossko", "It's knocked out! Shear it fast!")
		else
			pop("Dodged! " .. (i or 1) .. "/" .. Config.Boss.dodges, GREEN, 1)
			Fx.Sound("Chime", { pitch = 1.2 })
			tip("bossdodge", "Dodge " .. Config.Boss.dodges .. " charges to knock it out!")
		end
	elseif stage == "regrow" and i then
		local p = FlockClient.TuftPos(Config.MegaId, i)
		if p then
			Fx.Emit("Sparkle", p, 6)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root and (root.Position - p).Magnitude < 150 then tip("regrow", "Keep cutting! Its wool grows back if you stop.") end
		end
	end
end

-- the ram's back is a floor only for feet above it, so a lift rising beside or under it never bumps a head on it
local function backStep()
	local body = workspace:FindFirstChild("MegaBody")
	local back = body and body:FindFirstChild("Back") :: BasePart?
	if not back then return end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local on = false
	if root then
		local hum = (root.Parent :: Instance):FindFirstChildOfClass("Humanoid")
		local feet = root.Position.Y - root.Size.Y / 2 - (if hum then hum.HipHeight else 2)
		on = feet >= back.Position.Y + back.Size.Y / 2 - 1
	end
	if back.CanCollide ~= on then back.CanCollide = on end
end

function BossClient.Init()
	holder = Instance.new("Folder")
	holder.Name = "ClientBoss"
	holder.Parent = workspace
	popGui = Instance.new("ScreenGui")
	popGui.Name = "BossPop"
	popGui.IgnoreGuiInset = true
	popGui.ResetOnSpawn = false
	popGui.DisplayOrder = 8
	popGui.Enabled = false
	popLabel = Instance.new("TextLabel")
	popLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	popLabel.Position = UDim2.fromScale(0.5, 0.36)
	popLabel.Size = UDim2.fromScale(0.5, 0.12)
	popLabel.BackgroundTransparency = 1
	popLabel.FontFace = FONT
	popLabel.TextScaled = true
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 4
	stroke.Parent = popLabel
	popScale = Instance.new("UIScale")
	popScale.Parent = popLabel
	popLabel.Parent = popGui
	popGui.Parent = player:WaitForChild("PlayerGui")
end

function BossClient.Start()
	if not Config.Test.Boss then return end
	local farm = workspace:WaitForChild("Farm")
	rayParams.FilterType = Enum.RaycastFilterType.Include
	rayParams.FilterDescendantsInstances = { farm:WaitForChild("Ground") }
	Remotes.Get("MegaEvent").OnClientEvent:Connect(onEvent)
	RunService.Stepped:Connect(backStep)
	-- the first time you walk up to it: how to beat it
	task.spawn(function()
		while not told.sneak do
			task.wait(1)
			local v = FlockClient.Views[Config.MegaId]
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if v and root and (root.Position - v.pos).Magnitude < Config.Boss.near + 40 then
				tip("sneak", "Sneak up behind the Mega Ram! If it sees you, it charges.")
			end
		end
	end)
end

return BossClient
