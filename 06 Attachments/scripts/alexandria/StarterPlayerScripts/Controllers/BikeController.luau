--!strict
-- BikeController (client, mode Bike): Sea Road Dash on screen.
--   Start card: the name, a safety card (helmet, slow near people) and GO. Before every run.
--   Run: hold GAS (or W) to ride (it used to drive itself; owner 2026-11-15: no auto riding); the stick (or A/D)
--   steers, BRAKE (or S) slows, WHEELIE (or Shift) lifts the front. Top middle: points, distance and best; bottom left: speed. Close passes and wheelies pop up.
--   The far end of the road goes into a dark tunnel: the bike is moved back to the start tunnel with the same speed.
--   Crash (touching a car, getting off, or the bike falling): bonk, puff, stars round the head, a soft fall, a short
--   screen shake if Shake is on, then the result card (points, km, passes, wheelie, coins, NEW BEST) and GO AGAIN.
-- The server keeps the real score (BikeService); the numbers here are the same rules so the screen matches.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local UIKit = require(Shared:WaitForChild("UIKit"))
local VFXKit = require(Shared:WaitForChild("VFXKit"))
local PlaceConfig = require(Shared:WaitForChild("PlaceConfig"))
local DriveInput = require(script.Parent:WaitForChild("DriveInput"))
local TrafficController = require(script.Parent:WaitForChild("TrafficController"))
local C = UIKit.C

local BikeController = {}
local player = Players.LocalPlayer
local STUDS_PER_METRE = 4
local PASS_POINTS = 50
local WHEELIE_POINTS = 20
local LANE_X = require(ReplicatedStorage.Shared.RoadSpec).LANE_MID -- the bike lane centre across a road piece (same as BikeService)
local LOOP_AT = 20 -- studs into the far tunnel (past the road's end) where the bike is moved back to the start tunnel

local remote: RemoteEvent
local pieces: { [number]: CFrame } = {}
local last = 0
type State = "menu" | "riding" | "crashed"
local state: State = "menu"
local run = { dist = 0, passPts = 0, wheelie = 0, started = 0 }
local ui: { [string]: any } = {}

local function scan()
	local slice = Workspace:WaitForChild("SeaFrontSlice", 30)
	local road = slice and slice:WaitForChild("Road", 30)
	if not road then return end
	for _, m in road:GetChildren() do
		local i = m:GetAttribute("Index")
		if typeof(i) == "number" and m:IsA("Model") then
			pieces[i] = m:GetPivot()
			last = math.max(last, i)
		end
	end
end

local function points(): number
	return math.floor(run.dist / STUDS_PER_METRE) + run.passPts + math.floor(run.wheelie * WHEELIE_POINTS)
end

local function km(studs: number): string
	return string.format("%.1f km", studs / STUDS_PER_METRE / 1000)
end

local function popUp(text: string, color: Color3)
	local l = UIKit.label(ui.gui, { Text = text, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3),
		Size = UDim2.fromScale(0.4, 0.07), TextColor3 = color, ZIndex = 8 })
	local s = UIKit.new("UIScale", {}, l)
	UIKit.pop(s, 0.4)
	TweenService:Create(l, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromScale(0.5, 0.22), TextTransparency = 1 }):Play()
	task.delay(0.95, function() l:Destroy() end)
end

-- a big round hold button (finger-sized), writes a DriveInput flag while held
local function holdButton(parent: Instance, text: string, x: number, y: number, size: number, color: Color3, set: (boolean) -> ())
	local b = UIKit.new("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(size, size),
		BackgroundColor3 = color, Text = "", AutoButtonColor = false }, parent)
	UIKit.new("UIAspectRatioConstraint", { AspectRatio = 1, DominantAxis = Enum.DominantAxis.Height }, b)
	UIKit.round(b, 0.5)
	UIKit.stroke(b, C.BLK, 3)
	UIKit.label(b, { Text = text, Size = UDim2.fromScale(0.82, 0.36), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5) })
	local scale = UIKit.new("UIScale", {}, b)
	b.InputBegan:Connect(function(io: InputObject)
		if io.UserInputType == Enum.UserInputType.Touch or io.UserInputType == Enum.UserInputType.MouseButton1 then
			TweenService:Create(scale, TweenInfo.new(0.06), { Scale = 0.9 }):Play()
			UIKit.sounds:Play("UIClick")
			set(true)
		end
	end)
	b.InputEnded:Connect(function(io: InputObject)
		if io.UserInputType == Enum.UserInputType.Touch or io.UserInputType == Enum.UserInputType.MouseButton1 then
			TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			set(false)
		end
	end)
	return b
end

local function build()
	local gui = UIKit.gui("BikeHUD", 3)
	ui.gui = gui
	-- start card
	local start = UIKit.panel(gui, string.upper(PlaceConfig.NAMES.Bike :: string), 0.56, 0.7, 1.25)
	start.close.Visible = false
	ui.start = start
	UIKit.label(start.frame, { Text = "Hold GAS to ride the sea road. Weave past cars, pass close, pull wheelies!", Position = UDim2.fromScale(0.06, 0.17),
		Size = UDim2.fromScale(0.88, 0.1) })
	local safety = UIKit.box(start.frame, 0.06, 0.31, 0.88, 0.3, C.NAVY2)
	UIKit.round(safety, 0.15)
	UIKit.stroke(safety, C.GREEN, 3)
	UIKit.label(safety, { Text = "⛑", Position = UDim2.fromScale(0.03, 0.12), Size = UDim2.fromScale(0.2, 0.76) })
	UIKit.label(safety, { Text = "SAFETY FIRST", Position = UDim2.fromScale(0.25, 0.08), Size = UDim2.fromScale(0.7, 0.3),
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.GREEN })
	UIKit.label(safety, { Text = "On a real bike: wear a helmet, ride slowly near people and stop at crossings.",
		Position = UDim2.fromScale(0.25, 0.42), Size = UDim2.fromScale(0.71, 0.48), TextXAlignment = Enum.TextXAlignment.Left })
	ui.startBest = UIKit.label(start.frame, { Text = "BEST 0", Position = UDim2.fromScale(0.06, 0.65), Size = UDim2.fromScale(0.88, 0.08), TextColor3 = C.YEL })
	local go = UIKit.button(start.frame, "GO!", 0.25, 0.77, 0.5, 0.17, C.GREEN, function()
		if state ~= "menu" then return end
		UIKit.show(start, false)
		remote:FireServer({ action = "start" })
	end)
	ui.go = go
	-- run HUD
	local top = UIKit.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.025), Size = UDim2.fromScale(0.3, 0.13),
		BackgroundColor3 = C.NAVY, BackgroundTransparency = 0.1, Visible = false }, gui)
	UIKit.round(top, 0.3)
	UIKit.stroke(top, C.YEL, 3)
	ui.top = top
	ui.points = UIKit.label(top, { Text = "0", Position = UDim2.fromScale(0.05, 0.05), Size = UDim2.fromScale(0.9, 0.58) })
	ui.pointsScale = UIKit.new("UIScale", {}, ui.points)
	ui.sub = UIKit.label(top, { Text = "0.0 km   BEST 0", Position = UDim2.fromScale(0.05, 0.62), Size = UDim2.fromScale(0.9, 0.32), TextColor3 = C.YEL })
	ui.speed = UIKit.label(gui, { Text = "0", Position = UDim2.fromScale(0.02, 0.72), Size = UDim2.fromScale(0.12, 0.12), Visible = false })
	ui.speedUnit = UIKit.label(gui, { Text = "km/h", Position = UDim2.fromScale(0.13, 0.78), Size = UDim2.fromScale(0.06, 0.05), Visible = false })
	ui.wheelie = UIKit.label(gui, { Text = "", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.17), Size = UDim2.fromScale(0.3, 0.06),
		TextColor3 = C.ORANGE, Visible = false })
	local pad = UIKit.new("Frame", { Position = UDim2.fromScale(0.62, 0.45), Size = UDim2.fromScale(0.38, 0.55), BackgroundTransparency = 1, Visible = false }, gui)
	ui.pad = pad
	holdButton(pad, "GAS", 0.74, 0.74, 0.44, C.GREEN, function(on) DriveInput.gas = on end)
	holdButton(pad, "WHEELIE", 0.74, 0.3, 0.3, C.ORANGE, function(on) DriveInput.wheelie = on end)
	holdButton(pad, "BRAKE", 0.34, 0.8, 0.3, C.RED, function(on) DriveInput.brake = on end)
	-- result card
	local result = UIKit.panel(gui, "SOFT LANDING!", 0.5, 0.72, 1.15)
	result.close.Visible = false
	ui.result = result
	ui.rows = {}
	for i, name in { "POINTS", "DISTANCE", "CLOSE PASSES", "WHEELIE", "COINS" } do
		local y = 0.17 + (i - 1) * 0.1
		UIKit.label(result.frame, { Text = name, Position = UDim2.fromScale(0.08, y), Size = UDim2.fromScale(0.5, 0.08), TextXAlignment = Enum.TextXAlignment.Left })
		ui.rows[name] = UIKit.label(result.frame, { Text = "0", Position = UDim2.fromScale(0.5, y), Size = UDim2.fromScale(0.42, 0.08),
			TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C.YEL })
	end
	ui.newBest = UIKit.label(result.frame, { Text = "NEW BEST!", Position = UDim2.fromScale(0.1, 0.67), Size = UDim2.fromScale(0.8, 0.09), TextColor3 = C.GREEN, Visible = false })
	ui.newBestScale = UIKit.new("UIScale", {}, ui.newBest)
	UIKit.button(result.frame, "GO AGAIN", 0.2, 0.79, 0.6, 0.15, C.GREEN, function()
		if state ~= "crashed" then return end
		UIKit.show(result, false)
		state = "menu"
		remote:FireServer({ action = "start" })
	end)
end

local function setRunUi(on: boolean)
	ui.top.Visible = on
	ui.speed.Visible = on
	ui.speedUnit.Visible = on
	ui.pad.Visible = on
	if not on then ui.wheelie.Visible = false end
end

local function best(): number
	local b = player:GetAttribute("BikeBest")
	return if typeof(b) == "number" then b else 0
end

local function showMenu()
	state = "menu"
	setRunUi(false)
	ui.startBest.Text = "BEST " .. best()
	UIKit.show(ui.start, true)
end

-- stars circling the head for a moment
local function stars(character: Model)
	local head = character:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then return end
	local bb = UIKit.new("BillboardGui", { Size = UDim2.fromOffset(120, 60), StudsOffset = Vector3.new(0, 2.2, 0), AlwaysOnTop = true, Adornee = head }, player.PlayerGui)
	local labels = {}
	for i = 1, 3 do
		table.insert(labels, UIKit.label(bb, { Text = "★", Size = UDim2.fromOffset(28, 28), AnchorPoint = Vector2.new(0.5, 0.5), TextColor3 = C.YEL }))
	end
	local t0 = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		for i, l in labels do
			local a = t * 5 + i * (2 * math.pi / 3)
			l.Position = UDim2.new(0.5, math.cos(a) * 40, 0.5, math.sin(a) * 12)
		end
		if t > 2.4 then conn:Disconnect(); bb:Destroy() end
	end)
end

local function shake()
	if player:GetAttribute("Shake") == false then return end
	local character = player.Character
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local t0 = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local k = math.max(0, 1 - t / 0.4)
		hum.CameraOffset = Vector3.new(math.random() - 0.5, math.random() - 0.5, 0) * k * 1.2
		if t > 0.4 then hum.CameraOffset = Vector3.zero; conn:Disconnect() end
	end)
end

local function crash()
	if state ~= "riding" or os.clock() - run.started < 1.5 then return end
	state = "crashed"
	DriveInput.gas = false
	DriveInput.wheelie = false
	DriveInput.brake = false
	local hull = DriveInput.hull
	if hull then
		UIKit.sounds:Play("Bonk", { at = hull })
		pcall(VFXKit.Burst, "Puff", hull.Position + Vector3.yAxis * 2, nil, 1)
	end
	remote:FireServer({ action = "crash", wheelie = run.wheelie })
	setRunUi(false)
	local character = player.Character
	if character then
		stars(character)
		task.delay(0.15, function()
			local hum = character:FindFirstChildOfClass("Humanoid")
			if hum then hum:ChangeState(Enum.HumanoidStateType.FallingDown) end
		end)
	end
	shake()
end

local function showResult(msg: any)
	task.wait(1.4) -- let the tumble play first
	local r = ui.rows
	r.POINTS.Text = tostring(msg.points)
	r.DISTANCE.Text = string.format("%.2f km", (msg.metres :: number) / 1000)
	r["CLOSE PASSES"].Text = tostring(msg.passes)
	r.WHEELIE.Text = tostring(msg.wheelie) .. " s"
	r.COINS.Text = "+" .. tostring(msg.coins)
	ui.newBest.Visible = msg.newBest == true
	UIKit.show(ui.result, true)
	if msg.newBest then
		UIKit.pop(ui.newBestScale, 0.3)
		UIKit.sounds:Play("Fanfare")
		UIKit.confetti(ui.result.frame)
	elseif (msg.coins :: number) > 0 then
		UIKit.sounds:Play("Coin")
	end
end

-- far tunnel -> start tunnel, same speed and the same place across the road
local function loopRoad(hull: BasePart)
	local a, b = pieces[last], pieces[1]
	if not a or not b then return end
	local rel = a:PointToObjectSpace(hull.Position)
	if rel.Z > -(32 + LOOP_AT) then return end
	local from = a * CFrame.new(0, 0, -(32 + LOOP_AT))
	local to = b * CFrame.new(0, 0, 32 + 4)
	local map = to * from:Inverse()
	local model = hull:FindFirstAncestorOfClass("Model")
	if not model then return end
	local v = hull.AssemblyLinearVelocity
	model:PivotTo(map * model:GetPivot())
	hull.AssemblyLinearVelocity = map:VectorToWorldSpace(v)
end

-- gentle lane keeping for small riders: with the stick idle and no wheelie, a soft push back to the lane centre
local function assistTarget(hull: BasePart): number
	local seat = DriveInput.seat
	if DriveInput.wheelie or DriveInput.pitch > 0.05 or not seat or math.abs(seat.SteerFloat) > 0.1 then return 0 end
	local near, ni, bd = nil :: CFrame?, 0, math.huge
	for i, cf in pieces do
		local d = (cf.Position - hull.Position).Magnitude
		if d < bd then near, ni, bd = cf, i, d end
	end
	if not near then return 0 end
	if math.abs(near:PointToObjectSpace(hull.Position).X - LANE_X) > 9 then return 0 end -- out in another lane on purpose: leave it
	-- aim at the lane centre one piece ahead (this follows the road's bends), steer by how far off the nose points
	local ahead = (pieces[ni + 1] or near * CFrame.new(0, 0, -64)) * CFrame.new(LANE_X, 0, 0)
	local d = ahead.Position - hull.Position
	local look = hull.CFrame.LookVector
	local err = math.atan2(d:Dot(look:Cross(Vector3.yAxis)), d:Dot(look))
	return math.clamp(1.5 * err, -0.35, 0.35)
end

local function update(dt: number)
	if state ~= "riding" then
		DriveInput.steerAssist = 0
		return
	end
	local hull = DriveInput.hull
	if not DriveInput.driving or not hull or not hull.Parent then
		crash()
		return
	end
	if hull.Position.Y < -30 then crash() return end
	loopRoad(hull)
	DriveInput.steerAssist += (assistTarget(hull) - DriveInput.steerAssist) * math.min(1, 6 * dt)
	-- same rules as the server: distance along the road at the bike's speed
	run.dist += math.max(0, DriveInput.speed) * dt
	if DriveInput.pitch > 0.12 then
		run.wheelie += dt
		ui.wheelie.Visible = true
		ui.wheelie.Text = string.format("WHEELIE! +%d", math.floor(run.wheelie * WHEELIE_POINTS))
	else
		ui.wheelie.Visible = false
	end
	ui.points.Text = tostring(points())
	ui.sub.Text = km(run.dist) .. "   BEST " .. best()
	ui.speed.Text = tostring(math.floor(DriveInput.speed / STUDS_PER_METRE * 3.6 + 0.5))
end

function BikeController.Start()
	remote = Remotes.Get("Bike")
	scan()
	build()
	TrafficController.onTouch = function(_: Model) crash() end
	remote.OnClientEvent:Connect(function(msg: any)
		if type(msg) ~= "table" then return end
		if msg.type == "Started" then
			run = { dist = 0, passPts = 0, wheelie = 0, started = os.clock() }
			state = "riding"
			setRunUi(true)
			UIKit.sounds:Play("Notify")
		elseif msg.type == "Pass" then
			run.passPts += msg.points
			popUp((if msg.chain > 1 then "CLOSE PASS x" .. msg.chain else "CLOSE PASS") .. "  +" .. msg.points, C.TEAL)
			UIKit.sounds:Play("Pop")
			UIKit.pop(ui.pointsScale, 1.3)
		elseif msg.type == "Result" then
			if state == "riding" then -- the server ended it (got off, fell): same tumble on screen
				crash()
				state = "crashed"
			end
			state = "crashed"
			DriveInput.gas = false
			setRunUi(false)
			showResult(msg)
		end
	end)
	RunService.RenderStepped:Connect(update)
	if not player:GetAttribute("DataLoaded") then player:GetAttributeChangedSignal("DataLoaded"):Wait() end
	showMenu()
end

return BikeController
