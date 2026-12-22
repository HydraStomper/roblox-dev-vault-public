--!strict
-- TutorialController (client, Free Roam): a short playable tutorial the first time. Four steps, each one short line on
-- a card under the goal bar, and each step ends by doing it (not by reading):
--   1 get in the taxi  2 hold GAS  3 pick up the passenger  4 drop them off (the first ride is short).
-- The button to press gets a pulsing yellow ring. A step done gives a tick, a sound and a pop; the end gives
-- confetti. SKIP is always there. Finished or skipped -> "Tutorial" remote -> PlayerData saves tutorial = true
-- (attribute TutorialDone), so it never shows again.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local UIKit = require(Shared:WaitForChild("UIKit"))
local DriveInput = require(script.Parent:WaitForChild("DriveInput"))
local C = UIKit.C

local TutorialController = {}
local player = Players.LocalPlayer

type Step = { text: string, button: string? }
local STEPS: { Step } = {
	{ text = "This is your taxi! (Out of it? Walk up and press GET IN.)" },
	{ text = "Hold GAS to drive. Steer with the stick.", button = "GAS" },
	{ text = "Follow the arrow to the passenger.", },
	{ text = "Drive them to the stop to get paid!" },
}

-- the HUD's round button with this word on it
if not game:GetService("UserInputService").TouchEnabled then STEPS[2] = { text = "Hold W to drive, steer with A and D." } end

local function findButton(word: string): GuiObject?
	local hud = player.PlayerGui:FindFirstChild("TaxiHUD")
	if not hud then return nil end
	for _, d in hud:GetDescendants() do
		if d:IsA("TextLabel") and d.Text == word and d.Parent and d.Parent:IsA("TextButton") then return d.Parent :: GuiObject end
	end
	return nil
end

function TutorialController.Start()
	local remote = Remotes.Get("Tutorial")
	if not player:GetAttribute("DataLoaded") then player:GetAttributeChangedSignal("DataLoaded"):Wait() end
	if player:GetAttribute("TutorialDone") == true then return end

	local gui = UIKit.gui("Tutorial", 5)
	local card = UIKit.new("Frame", { LayoutOrder = 2, Size = UDim2.fromOffset(280, 52),
		BackgroundColor3 = C.NAVY, BackgroundTransparency = 0.05 }, require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("UITheme")).hudZone("TC")) :: Frame
	UIKit.round(card, 0.3)
	UIKit.stroke(card, C.YEL, 3)
	local cardScale = UIKit.new("UIScale", {}, card) :: UIScale
	local stepLabel = UIKit.label(card, { Text = "STEP 1 OF 4", Position = UDim2.fromScale(0.04, 0.08), Size = UDim2.fromScale(0.3, 0.3),
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.YEL })
	local text = UIKit.label(card, { Text = "", Position = UDim2.fromScale(0.04, 0.4), Size = UDim2.fromScale(0.74, 0.5),
		TextXAlignment = Enum.TextXAlignment.Left })
	local tick = UIKit.label(card, { Text = "✓", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.3, 1.4),
		TextColor3 = C.GREEN, Visible = false, ZIndex = 5 })
	local tickScale = UIKit.new("UIScale", {}, tick) :: UIScale

	-- pulsing ring on the button to press
	local ring = UIKit.new("Frame", { Name = "TutorialRing", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1.3, 1.3), BackgroundTransparency = 1, ZIndex = 10 }, nil) :: Frame
	UIKit.round(ring, 0.5)
	UIKit.new("UIStroke", { Color = C.YEL, Thickness = 5 }, ring)

	local step = 0
	local finished = false
	local conns: { RBXScriptConnection } = {}
	local function finish(skipped: boolean)
		if finished then return end
		finished = true
		for _, c in conns do c:Disconnect() end
		ring:Destroy()
		remote:FireServer()
		player:SetAttribute("TutorialDone", true)
		if skipped then
			UIKit.sounds:Play("UIClose")
			TweenService:Create(cardScale, TweenInfo.new(0.15), { Scale = 0 }):Play()
			task.delay(0.2, function() gui:Destroy() end)
			return
		end
		stepLabel.Text = "YOU DID IT!"
		text.Text = "Try DRIFT and TURBO for bonus coins."
		UIKit.sounds:Play("Fanfare")
		UIKit.pop(cardScale, 1.25)
		UIKit.confetti(gui :: any)
		task.delay(5, function()
			TweenService:Create(cardScale, TweenInfo.new(0.2), { Scale = 0 }):Play()
			task.delay(0.25, function() gui:Destroy() end)
		end)
	end
	local function show(n: number)
		step = n
		if n > #STEPS then finish(false) return end
		local s = STEPS[n]
		stepLabel.Text = "STEP " .. n .. " OF " .. #STEPS
		text.Text = s.text
		UIKit.pop(cardScale, 0.8)
		UIKit.sounds:Play("Notify")
		local target = if s.button then findButton(s.button) else nil
		ring.Parent = target
	end
	local function done(n: number)
		if finished or step ~= n then return end
		tick.Visible = true
		UIKit.pop(tickScale, 0.3)
		UIKit.sounds:Play("Milestone")
		task.delay(0.7, function()
			tick.Visible = false
			if not finished and step == n then show(n + 1) end
		end)
	end

	local skip = UIKit.button(card, "SKIP", 0.8, 0.22, 0.17, 0.56, C.GREY, function() finish(true) end)
	_ = skip

	-- step checks
	local held = 0
	table.insert(conns, RunService.Heartbeat:Connect(function(dt: number)
		if finished then return end
		if step == 1 and DriveInput.driving then done(1) end
		if step == 2 then
			held = if DriveInput.driving and DriveInput.speed > 15 then held + dt else 0
			if held > 0.8 then done(2) end
		end
		-- the ring pulses
		local t = (os.clock() * 2) % 1
		ring.Size = UDim2.fromScale(1.15 + t * 0.4, 1.15 + t * 0.4);
		(ring:FindFirstChildOfClass("UIStroke") :: UIStroke).Transparency = t
	end))
	table.insert(conns, Remotes.Get("Taxi").OnClientEvent:Connect(function(msg: any)
		if type(msg) ~= "table" then return end
		if msg.type == "Boarding" then
			if step == 2 or step == 3 then step = 3; done(3) end -- found the passenger, even before step 3 showed
		elseif msg.type == "Paid" then
			if step < 4 then step = 4 end
			done(4)
		end
	end))
	show(1)
end

return TutorialController
