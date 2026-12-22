--!strict
-- CameraController (CLIENT): the game's own shift lock and the camera effects. Both are switches in Settings.
--   Shift lock (setting "ShiftLock", player attribute SetShiftLock): the mouse stays in the middle (hidden; the
--     game's crosshair dot shows instead), the camera sits over the right shoulder and the fighter always faces
--     where the camera looks. Works on phones too (the fighter faces the camera). Roblox's own shift lock stays
--     off (StarterPlayer.EnableMouseLockOption = false), so its icon never shows.
--     Any open window (shop, settings...) frees the mouse until it closes. Keyboard: Left Alt toggles it.
--   Camera effects (setting "CameraFx"): a slightly wider view while sprinting and a small kick when you are hit.
--   Aiming (2026-11-20): drawing a bow narrows the view a little (CameraController.Aim 0..1); every shot kicks the
--   camera up and settles (CameraController.Recoil), so shooting feels like it has weight.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local UI = script.Parent.Parent:WaitForChild("UI")
local Screens = require(UI:WaitForChild("Screens"))
local UIAnim = require(UI:WaitForChild("UIAnim"))

local CameraController = {}

local player = Players.LocalPlayer
local SHOULDER = Vector3.new(1.75, 0.25, 0)
local BASE_FOV = 70
local SPRINT_FOV = 78

local locked = false -- the setting
local active = false -- the lock is really on this frame
local offset = Vector3.zero
local fov = BASE_FOV
local kick = 0
local aim, aimGoal = 0, 0 -- bow draw zoom
local recoil = 0 -- shot kick (degrees up)
local dot: Frame? = nil

local function setting(key: string, default: boolean): boolean
	local v = player:GetAttribute("Set" .. key)
	return if type(v) == "boolean" then v else default
end

local function parts(): (BasePart?, Humanoid?)
	local ch = player.Character
	if not ch or ch:GetAttribute("Down") == true then return nil, nil end
	local root = ch:FindFirstChild("HumanoidRootPart")
	local hum = ch:FindFirstChildOfClass("Humanoid")
	if not (root and root:IsA("BasePart") and hum) or hum.Health <= 0 then return nil, nil end
	return root, hum
end

-- A window that needs the mouse is open: free it.
local function menuOpen(): boolean
	if Screens.Current() ~= nil then return true end
	local popups = player.PlayerGui:FindFirstChild("Popups")
	if popups and popups:IsA("ScreenGui") and popups.Enabled then
		for _, n in { "LevelUpWindow", "AfkWindow" } do
			local w = popups:FindFirstChild(n, true)
			if w and w:IsA("GuiObject") and w.Visible then return true end
		end
	end
	return false
end

-- The middle dot outside a match (the match HUD has its own crosshair).
local function makeDot()
	local gui = Instance.new("ScreenGui")
	gui.Name = "ShiftLockDot"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 4
	gui.Parent = player:WaitForChild("PlayerGui")
	local source = nil
	local ok, hud = pcall(Screens.Get, "MatchHUD")
	if ok and hud then source = hud.canvas:FindFirstChild("Crosshair") end
	local d: Frame
	if source and source:IsA("Frame") then
		d = source:Clone()
		d.Size = UDim2.fromOffset(math.max(6, source.AbsoluteSize.X), math.max(6, source.AbsoluteSize.Y))
	else
		d = Instance.new("Frame")
		d.Size = UDim2.fromOffset(8, 8)
		d.BackgroundColor3 = Color3.fromRGB(246, 220, 156)
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = d
	end
	d.AnchorPoint = Vector2.new(0.5, 0.5)
	d.Position = UDim2.fromScale(0.5, 0.5)
	d.Visible = false
	d.Parent = gui
	dot = d
end

local function matchHudOn(): boolean
	local ok, hud = pcall(Screens.Get, "MatchHUD")
	local ok2, phone = pcall(Screens.Get, "MatchHUDPhone")
	return (ok and hud.gui.Enabled) or (ok2 and phone.gui.Enabled)
end

local function step(dt: number)
	local root, hum = parts()
	local want = locked and root ~= nil and not menuOpen()
	if want ~= active then
		active = want
		if not active then
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			UserInputService.MouseIconEnabled = true
			if hum and hum:GetAttribute("LockTurned") then
				hum.AutoRotate = true
				hum:SetAttribute("LockTurned", nil)
			end
		end
		if dot then
			dot.Visible = active and not matchHudOn()
			if dot.Visible then UIAnim.Pop(dot, 0, 0.3) end
		end
	end
	local camera = workspace.CurrentCamera
	if active and root and hum then
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		UserInputService.MouseIconEnabled = false
		hum.AutoRotate = false
		hum:SetAttribute("LockTurned", true)
		local look = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
		if look.Magnitude > 0.1 and not root.Anchored then
			-- turn quickly but not in one snap, so it reads smooth
			local goal = CFrame.lookAt(root.Position, root.Position + look)
			root.CFrame = root.CFrame:Lerp(goal, math.clamp(dt * 22, 0, 1))
		end
		if dot then dot.Visible = not matchHudOn() end
	end
	-- shoulder offset eases in and out
	local goalOffset = if active then SHOULDER else Vector3.zero
	offset = offset:Lerp(goalOffset, math.clamp(dt * 10, 0, 1))
	if hum then hum.CameraOffset = offset end
	-- camera effects: sprint widens the view, a hit kicks it
	local fx = setting("CameraFx", true)
	local ch = player.Character
	local sprinting = ch ~= nil and ch:GetAttribute("Sprinting") == true and hum ~= nil and hum.MoveDirection.Magnitude > 0.1
	local goalFov = if fx and sprinting then SPRINT_FOV else BASE_FOV
	fov += (goalFov - fov) * math.clamp(dt * 6, 0, 1)
	kick = math.max(0, kick - dt * 5)
	aim += (aimGoal - aim) * math.clamp(dt * 8, 0, 1)
	if camera.CameraType == Enum.CameraType.Custom then
		camera.FieldOfView = fov + (if fx then kick * 4 else 0) - aim * 9
		if recoil > 0.01 and fx then camera.CFrame *= CFrame.Angles(math.rad(recoil), 0, 0) end
	end
	recoil = math.max(0, recoil - dt * recoil * 10 - dt)
end

CameraController.LockChanged = Instance.new("BindableEvent") -- fires (on) whenever the lock is switched

function CameraController.Start()
	-- Roblox's own shift lock stays off through StarterPlayer.EnableMouseLockOption = false (a client script may not set
	-- it): the game's lock replaces it
	makeDot()
	locked = setting("ShiftLock", false)
	player:GetAttributeChangedSignal("SetShiftLock"):Connect(function()
		locked = setting("ShiftLock", false)
		CameraController.LockChanged:Fire(locked)
	end)
	RunService:BindToRenderStep("MLSCamera", Enum.RenderPriority.Camera.Value + 1, step)
	UserInputService.InputBegan:Connect(function(input: InputObject, typing: boolean)
		if typing then return end
		if input.KeyCode == Enum.KeyCode.LeftAlt then
			CameraController.SetLocked(not locked, true)
		end
	end)
	-- a hit on you kicks the camera a little
	local function watch(ch: Model)
		local hum = ch:WaitForChild("Humanoid", 10)
		if not (hum and hum:IsA("Humanoid")) then return end
		local last = hum.Health
		hum.HealthChanged:Connect(function(h: number)
			if h < last - 0.5 then kick = 1 end
			last = h
		end)
	end
	player.CharacterAdded:Connect(watch)
	if player.Character then task.spawn(watch, player.Character) end
end

-- Bow draw zoom: 0 = none, 1 = full draw.
function CameraController.Aim(t: number)
	aimGoal = math.clamp(t, 0, 1)
end

-- A shot: kick the camera up by `degrees` (it settles by itself).
function CameraController.Recoil(degrees: number)
	recoil = math.max(recoil, degrees)
end

-- Turn the lock on or off from code (Settings uses the attribute; `save` also stores it on the server).
function CameraController.SetLocked(on: boolean, save: boolean?)
	locked = on
	if save then Remotes.Get("Shop"):FireServer("Setting", { "ShiftLock", on }) end
	CameraController.LockChanged:Fire(on)
end

-- Is the shift lock on? (the phone HUD's lock button shows it)
function CameraController.IsLocked(): boolean
	return locked
end

return CameraController
