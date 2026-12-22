--!strict
-- CheckpointController (client, mode Checkpoint): GREY BOX screen for the licence check.
-- Top: SHIFT n / 8, rank, today's year. When a car stops, the check card pops up on the left (the right side has
-- the SETTINGS and ADMIN buttons):
--   LICENCE: a big photo (the person on the licence), name, class icon, and the date stamp (green VALID TO year
--   or red EXPIRED year, stamped on with a thump); DRIVER: the person in the car, beside it, so kids can compare.
--   Vehicle class and what is in the boot (just for fun).
--   Four big verdict buttons, and a one-line rule under each, so nobody has to remember the rules.
-- The server judges (CheckpointService). Right: green flash, coins; wrong: "It was TICKET" in orange, nothing lost.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local UIKit = require(Shared:WaitForChild("UIKit"))
local C = UIKit.C

local CheckpointController = {}
local player = Players.LocalPlayer
local CLASS_ICON = { CAR = "🚗 CAR", BUS = "🚌 BUS", BIKE = "🏍 BIKE" }
local VERDICTS = {
	{ id = "wave", text = "WAVE ON", rule = "All good", color = C.GREEN },
	{ id = "ticket", text = "TICKET", rule = "Red date", color = C.YEL },
	{ id = "take", text = "TAKE LICENCE", rule = "Wrong class", color = C.ORANGE },
	{ id = "pull", text = "PULL OVER", rule = "Not the same face", color = C.RED },
}
local NAMES = { wave = "WAVE ON", ticket = "TICKET", take = "TAKE LICENCE", pull = "PULL OVER" }

local ui: { [string]: any } = {}

-- a head-and-shoulders picture of driver n in a ViewportFrame
local function portrait(vp: ViewportFrame, n: number)
	for _, c in vp:GetChildren() do c:Destroy() end
	local drivers = ReplicatedStorage:FindFirstChild("TrafficDrivers")
	local list = if drivers then drivers:GetChildren() else {}
	table.sort(list, function(a, b) return a.Name < b.Name end) -- name order, the same as CheckpointService
	local src = list[n]
	if not src or not src:IsA("Model") then return end
	local m = src:Clone()
	m:PivotTo(CFrame.new())
	m.Parent = vp
	local head = m:FindFirstChild("Head", true)
	if not head or not head:IsA("BasePart") then return end
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	local look = head.CFrame.LookVector
	cam.CFrame = CFrame.lookAt(head.Position + look * 7 + Vector3.new(0, 0.4, 0), head.Position - Vector3.new(0, 0.5, 0))
	cam.Parent = vp
	vp.CurrentCamera = cam
end

local function build()
	local gui = UIKit.gui("CheckpointHUD", 3)
	ui.gui = gui
	local top = UIKit.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.025), Size = UDim2.fromScale(0.42, 0.1),
		BackgroundColor3 = C.NAVY, BackgroundTransparency = 0.1 }, gui)
	UIKit.round(top, 0.3)
	UIKit.stroke(top, C.YEL, 3)
	ui.shift = UIKit.label(top, { Text = "SHIFT 0 / 8", Position = UDim2.fromScale(0.04, 0.1), Size = UDim2.fromScale(0.5, 0.5), TextXAlignment = Enum.TextXAlignment.Left })
	ui.rank = UIKit.label(top, { Text = "CADET", Position = UDim2.fromScale(0.5, 0.1), Size = UDim2.fromScale(0.46, 0.5), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C.YEL })
	ui.today = UIKit.label(top, { Text = "TODAY: 2026", Position = UDim2.fromScale(0.04, 0.6), Size = UDim2.fromScale(0.92, 0.32), TextColor3 = Color3.fromRGB(190, 200, 230) })
	ui.wait = UIKit.label(gui, { Text = "Wait for the next car...", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.14),
		Size = UDim2.fromScale(0.4, 0.05) })

	-- the check card (left side)
	local card = UIKit.new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.02, 0.56), Size = UDim2.fromScale(0.46, 0.8),
		BackgroundColor3 = C.NAVY, Visible = false }, gui)
	UIKit.round(card, 0.05)
	UIKit.stroke(card, C.YEL, 4)
	ui.card = card
	ui.cardScale = UIKit.new("UIScale", {}, card)
	UIKit.stripe(card, 0.06, 0.88)
	-- licence
	local lic = UIKit.box(card, 0.04, 0.05, 0.6, 0.47, Color3.fromRGB(235, 240, 250))
	UIKit.round(lic, 0.08)
	UIKit.stroke(lic, C.BLK, 3)
	local lt = UIKit.label(lic, { Text = "DRIVING LICENCE", Position = UDim2.fromScale(0.05, 0.03), Size = UDim2.fromScale(0.9, 0.13), TextColor3 = C.NAVY })
	lt:FindFirstChildOfClass("UIStroke"):Destroy()
	ui.photo = UIKit.new("ViewportFrame", { Position = UDim2.fromScale(0.05, 0.2), Size = UDim2.fromScale(0.45, 0.62), BackgroundColor3 = Color3.fromRGB(170, 200, 230),
		Ambient = Color3.fromRGB(135, 135, 135), LightColor = Color3.fromRGB(130, 130, 130), LightDirection = Vector3.new(-1, -1, -1) }, lic)
	UIKit.round(ui.photo, 0.08)
	ui.name = UIKit.label(lic, { Text = "", Position = UDim2.fromScale(0.53, 0.2), Size = UDim2.fromScale(0.44, 0.15), TextColor3 = C.NAVY, TextXAlignment = Enum.TextXAlignment.Left })
	ui.name:FindFirstChildOfClass("UIStroke"):Destroy()
	ui.class = UIKit.label(lic, { Text = "", Position = UDim2.fromScale(0.53, 0.38), Size = UDim2.fromScale(0.44, 0.15), TextColor3 = C.NAVY, TextXAlignment = Enum.TextXAlignment.Left })
	ui.class:FindFirstChildOfClass("UIStroke"):Destroy()
	local stamp = UIKit.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.74, 0.72), Size = UDim2.fromScale(0.46, 0.24),
		BackgroundTransparency = 1, Rotation = -10 }, lic)
	ui.stampStroke = UIKit.new("UIStroke", { Thickness = 4, Color = C.GREEN, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, stamp)
	UIKit.round(stamp, 0.2)
	ui.stampText = UIKit.label(stamp, { Text = "", Position = UDim2.fromScale(0.05, 0.1), Size = UDim2.fromScale(0.9, 0.8), TextColor3 = C.GREEN })
	ui.stampText:FindFirstChildOfClass("UIStroke"):Destroy()
	ui.stampScale = UIKit.new("UIScale", {}, stamp)
	-- driver
	local drv = UIKit.box(card, 0.67, 0.05, 0.29, 0.47, C.NAVY2)
	UIKit.round(drv, 0.08)
	UIKit.label(drv, { Text = "DRIVER", Position = UDim2.fromScale(0.05, 0.03), Size = UDim2.fromScale(0.9, 0.13), TextColor3 = C.YEL })
	ui.driver = UIKit.new("ViewportFrame", { Position = UDim2.fromScale(0.07, 0.2), Size = UDim2.fromScale(0.86, 0.62), BackgroundColor3 = Color3.fromRGB(170, 200, 230),
		Ambient = Color3.fromRGB(135, 135, 135), LightColor = Color3.fromRGB(130, 130, 130), LightDirection = Vector3.new(-1, -1, -1) }, drv)
	UIKit.round(ui.driver, 0.08)
	-- vehicle and boot
	ui.vehicle = UIKit.label(card, { Text = "", Position = UDim2.fromScale(0.05, 0.54), Size = UDim2.fromScale(0.9, 0.06), TextXAlignment = Enum.TextXAlignment.Left })
	ui.boot = UIKit.label(card, { Text = "", Position = UDim2.fromScale(0.05, 0.6), Size = UDim2.fromScale(0.9, 0.05), TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(190, 200, 230) })
	-- verdicts, 2 x 2
	ui.buttons = {}
	for i, v in VERDICTS do
		local col = (i - 1) % 2
		local row = (i - 1) // 2
		local x, y = 0.04 + col * 0.47, 0.67 + row * 0.165
		local b = UIKit.button(card, v.text, x, y, 0.45, 0.11, v.color, function()
			if not ui.open then return end
			ui.open = false
			Remotes.Get("Checkpoint"):FireServer({ verdict = v.id })
		end)
		if v.color == C.YEL then UIKit.darkText(b) end
		UIKit.label(card, { Text = v.rule, Position = UDim2.fromScale(x, y + 0.112), Size = UDim2.fromScale(0.45, 0.04), TextColor3 = Color3.fromRGB(190, 200, 230) })
		table.insert(ui.buttons, b)
	end
	ui.flash = UIKit.label(gui, { Text = "", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(0.5, 0.09), Visible = false, ZIndex = 9 })
	ui.flashScale = UIKit.new("UIScale", {}, ui.flash)
end

local function flash(text: string, color: Color3, seconds: number)
	local f = ui.flash :: TextLabel
	f.Text = text
	f.TextColor3 = color
	f.Visible = true
	UIKit.pop(ui.flashScale, 0.4)
	task.delay(seconds, function() if f.Text == text then f.Visible = false end end)
end

local function showCard(c: any)
	portrait(ui.photo, c.photo)
	portrait(ui.driver, c.driver)
	ui.name.Text = c.name
	ui.class.Text = CLASS_ICON[c.licence] or c.licence
	local col = if c.valid then C.GREEN else C.RED
	ui.stampText.Text = if c.valid then "VALID TO " .. c.year else "EXPIRED " .. c.year
	ui.stampText.TextColor3 = col
	ui.stampStroke.Color = col
	ui.vehicle.Text = "VEHICLE: " .. (CLASS_ICON[c.vehicle] or c.vehicle)
	ui.boot.Text = "In the boot: " .. c.boot
	ui.card.Visible = true
	ui.wait.Visible = false
	UIKit.pop(ui.cardScale, 0.6)
	UIKit.sounds:Play("UIOpen")
	-- the stamp lands a moment later with a thump
	ui.stampScale.Scale = 2.2
	task.delay(0.35, function()
		TweenService:Create(ui.stampScale, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 1 }):Play()
		task.delay(0.15, function() UIKit.sounds:Play("Bonk") end)
	end)
	ui.open = true
end

function CheckpointController.Start()
	build()
	local remote = Remotes.Get("Checkpoint")
	remote.OnClientEvent:Connect(function(msg: any)
		if type(msg) ~= "table" then return end
		if msg.type == "State" then
			ui.shift.Text = "SHIFT " .. msg.done .. " / " .. msg.quota
			ui.rank.Text = msg.rank
			ui.today.Text = "TODAY: " .. msg.year .. "   SHIFTS DONE: " .. msg.shifts
		elseif msg.type == "Car" then
			showCard(msg.case)
		elseif msg.type == "Verdict" then
			ui.card.Visible = false
			ui.wait.Visible = true
			ui.shift.Text = "SHIFT " .. msg.done .. " / " .. msg.quota
			if msg.right then
				flash("RIGHT!  +" .. msg.coins, C.GREEN, 1.4)
				UIKit.sounds:Play("Coin")
			else
				flash("It was " .. NAMES[msg.answer], C.ORANGE, 2)
				UIKit.sounds:Play("Error")
			end
			if msg.runner then
				task.delay(0.8, function() flash("A RUNNER! ...bonk. Pulled over!", C.PINK, 2.2) end)
			end
		elseif msg.type == "Shift" then
			flash(if msg.rankUp then "SHIFT DONE!  NEW RANK: " .. msg.rank else "SHIFT DONE!  +" .. msg.coins, C.YEL, 3)
			UIKit.sounds:Play("Fanfare")
			UIKit.confetti(ui.gui)
			ui.rank.Text = msg.rank
			ui.shift.Text = "SHIFT 0 / 8"
			ui.today.Text = "TODAY: 2026   SHIFTS DONE: " .. msg.shifts
		end
	end)
end

return CheckpointController
