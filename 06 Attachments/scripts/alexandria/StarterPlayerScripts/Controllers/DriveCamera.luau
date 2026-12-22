--!strict
-- DriveCamera (client): the camera while driving. "chase": close behind the car, a little above, lagging smoothly
-- (stays close at speed, as the brief asks); "inside": the driver's eyes. The view widens with speed and kicks out
-- when turbo starts. Player attribute "CamFX" = false turns the kicks off (the settings toggle reads/writes it).
-- Back to Roblox's own camera when not driving.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local DriveInput = require(script.Parent:WaitForChild("DriveInput"))

local DriveCamera = {}
local player = Players.LocalPlayer
local BASE_FOV = 70
local active = false
local camPos: Vector3? = nil
local kick = 0
local wasTurbo = false
local hidden: { BasePart } = {}

local function setHeadHidden(hide: boolean)
	for _, p in hidden do p.LocalTransparencyModifier = 0 end
	hidden = {}
	if not hide then return end
	local ch = player.Character
	if not ch then return end
	for _, p in ch:GetDescendants() do
		if p:IsA("BasePart") and (p.Name == "Head" or (p.Parent and p.Parent:IsA("Accessory"))) then
			p.LocalTransparencyModifier = 1
			table.insert(hidden, p)
		end
	end
end

local function step(dt: number)
	local cam = Workspace.CurrentCamera
	local hull = DriveInput.hull
	if not DriveInput.driving or not hull or not hull.Parent then
		if active then
			active = false
			camPos = nil
			setHeadHidden(false)
			cam.CameraType = Enum.CameraType.Custom
			cam.FieldOfView = BASE_FOV
		end
		return
	end
	if not active then
		active = true
		cam.CameraType = Enum.CameraType.Scriptable
	end
	local fxOn = player:GetAttribute("CamFX") ~= false
	if DriveInput.turboOn and not wasTurbo and fxOn then kick = 1 end
	wasTurbo = DriveInput.turboOn
	kick = math.max(0, kick - dt * 2.5)
	local t = math.clamp(DriveInput.speed / math.max(DriveInput.topSpeed, 1), 0, 1.3)
	local fov = BASE_FOV + (if fxOn then 8 * t + 8 * kick + (if DriveInput.turboOn then 4 else 0) else 0)
	cam.FieldOfView += (fov - cam.FieldOfView) * math.min(1, dt * 6)
	local cf = hull.CFrame
	local flatLook = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
	if flatLook.Magnitude < 0.1 then flatLook = Vector3.zAxis * -1 end
	flatLook = flatLook.Unit
	if DriveInput.cam == "inside" and DriveInput.seat then
		setHeadHidden(true)
		local eye = (DriveInput.seat :: VehicleSeat).CFrame * CFrame.new(0, 3.6, -0.2)
		cam.CFrame = CFrame.lookAt(eye.Position, eye.Position + cf.LookVector * 20 - cf.UpVector * 1.5, cf.UpVector)
		camPos = nil
		return
	end
	setHeadHidden(false)
	-- chase: behind and above, pulled in a little at speed so the car stays big on a phone
	local back = 22 - 3 * math.min(t, 1)
	local want = hull.Position - flatLook * back + Vector3.yAxis * 7.5
	-- a jump (bike mode's tunnel loop, a respawn) snaps the camera instead of flying it across the map
	if camPos and ((camPos :: Vector3) - want).Magnitude > 200 then camPos = want end
	camPos = if camPos then (camPos :: Vector3):Lerp(want, math.min(1, dt * 7)) else want
	local focus = hull.Position + flatLook * 10 + Vector3.yAxis * 3
	cam.CFrame = CFrame.lookAt(camPos :: Vector3, focus)
end

function DriveCamera.Start()
	RunService:BindToRenderStep("DriveCamera", Enum.RenderPriority.Camera.Value + 1, step)
end

return DriveCamera
