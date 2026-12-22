--!strict
-- CameraFeel: owner, Update 5, "when the player is walking the camera motion feels cool and smooth". In first person on foot, the view leans a little into
-- sideways moves and eases back when you stop or turn. Owner, Update 5 follow-up: keep the lean, no head bob (it read as screen shake). It sits on top of
-- Roblox's camera every frame without adding up, and stays out of the way of cutscenes, the Barn view (Scriptable camera), seats and the Settings shake toggle.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Fx = require(script.Parent.Fx)

local CameraFeel = {}

local player = Players.LocalPlayer
local LEAN = math.rad(2.2) -- the most the view tilts when moving sideways

local lean = 0

local function step(dt: number)
	local cam = workspace.CurrentCamera
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local on = Fx.Shake and cam ~= nil and hum ~= nil and root ~= nil and cam.CameraType == Enum.CameraType.Custom
		and player.CameraMode == Enum.CameraMode.LockFirstPerson and (hum :: Humanoid).SeatPart == nil
	local side = 0
	if on then
		local h = hum :: Humanoid
		local r = root :: BasePart
		local v = Vector3.new(r.AssemblyLinearVelocity.X, 0, r.AssemblyLinearVelocity.Z)
		if h.FloorMaterial ~= Enum.Material.Air and v.Magnitude > 1 then
			-- how much of the move is sideways, as the camera sees it
			side = math.clamp(v:Dot(cam.CFrame.RightVector) / math.max(h.WalkSpeed, 1), -1, 1)
		end
	end
	lean += (-side * LEAN - lean) * math.min(dt * 5, 1)
	if not on or not cam or math.abs(lean) < 0.0005 then return end
	cam.CFrame = cam.CFrame * CFrame.Angles(0, 0, lean)
end

function CameraFeel.Init() end

function CameraFeel.Start()
	-- just after Roblox's camera has placed itself, and before the held tool is drawn on top of it
	RunService:BindToRenderStep("StsCameraFeel", Enum.RenderPriority.Camera.Value + 1, step)
end

return CameraFeel
