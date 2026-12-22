--!strict
-- FleetController (client, every mode): the taxi fleet's welcome-back card and the notification opt-in.
--   Paid (FleetService, on join): a big card "YOUR TAXI FLEET EARNED" with coins counting up, "3 cars · 5 h" (or
--   "FULL! 8 h is the most"), and a COLLECT button (the coins are already yours; it closes with a coin shower).
--   Opt-in: once the fleet exists (FleetRate > 0) and the player has not answered (FleetAsked), a kind card "Tell me when
--   my fleet is full?" YES / NOT NOW. It comes after COLLECT, or a few seconds after buying the second vehicle, never at
--   join. YES asks Roblox (ExperienceNotificationService) only if it may prompt. Either answer is saved (never asked again).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local UIKit = require(Shared:WaitForChild("UIKit"))
local C = UIKit.C

local FleetController = {}
local player = Players.LocalPlayer

function FleetController.Start()
	local remote = Remotes.Get("Fleet")
	local gui = UIKit.gui("Fleet", 8)

	-- welcome-back card
	local panel = UIKit.panel(gui, "TAXI FLEET", 0.46, 0.56, 1.3)
	local f = panel.frame
	UIKit.label(f, { Text = "YOUR TAXIS WORKED WHILE YOU WERE AWAY!", Position = UDim2.fromScale(0.06, 0.17), Size = UDim2.fromScale(0.88, 0.15),
		TextColor3 = Color3.fromRGB(190, 200, 230) })
	local amount = UIKit.label(f, { Text = "0", Position = UDim2.fromScale(0.1, 0.31), Size = UDim2.fromScale(0.8, 0.22), TextColor3 = C.YEL })
	local amountScale = UIKit.new("UIScale", {}, amount)
	local info = UIKit.label(f, { Text = "", Position = UDim2.fromScale(0.1, 0.55), Size = UDim2.fromScale(0.8, 0.09) })
	local collect = UIKit.button(f, "COLLECT", 0.22, 0.72, 0.56, 0.18, C.GREEN, function() end)

	-- opt-in card
	local ask = UIKit.panel(gui, "TAXI FLEET", 0.42, 0.44, 1.5)
	UIKit.label(ask.frame, { Text = "Tell me when my fleet is full?", Position = UDim2.fromScale(0.07, 0.24), Size = UDim2.fromScale(0.86, 0.16) })
	UIKit.label(ask.frame, { Text = "You can change this any time in Roblox settings.", Position = UDim2.fromScale(0.07, 0.43), Size = UDim2.fromScale(0.86, 0.09),
		TextColor3 = Color3.fromRGB(190, 200, 230) })
	local asked = false
	local function answer(yes: boolean)
		asked = true
		UIKit.show(ask, false)
		remote:FireServer({ action = "asked" })
		if yes then
			task.spawn(function()
				local ens = game:GetService("ExperienceNotificationService")
				local ok, can = pcall(function() return ens:CanPromptOptInAsync() end)
				if ok and can then pcall(function() ens:PromptOptIn() end) end
			end)
		end
	end
	UIKit.button(ask.frame, "YES", 0.1, 0.62, 0.38, 0.24, C.GREEN, function() answer(true) end)
	UIKit.button(ask.frame, "NOT NOW", 0.52, 0.62, 0.38, 0.24, C.GREY, function() answer(false) end)
	ask.close.Visible = false
	local function maybeAsk()
		local rate = player:GetAttribute("FleetRate")
		if asked or player:GetAttribute("FleetAsked") == true or type(rate) ~= "number" or rate <= 0 then return end
		asked = true
		UIKit.show(ask, true)
	end
	FleetController.maybeAsk = maybeAsk -- tests

	collect.Activated:Connect(function()
		UIKit.sounds:Play("Coin")
		UIKit.confetti(gui)
		UIKit.show(panel, false)
		task.delay(1.5, maybeAsk)
	end)

	remote.OnClientEvent:Connect(function(msg: any)
		if type(msg) ~= "table" or msg.type ~= "Paid" then return end
		local h = math.floor(msg.hours + 0.5)
		info.Text = msg.cars .. (if msg.cars == 1 then " CAR · " else " CARS · ") .. (if msg.capped then "FULL! " .. msg.cap .. " H IS THE MOST" else math.max(1, h) .. " H")
		amount.Text = "+0"
		UIKit.show(panel, true)
		UIKit.sounds:Play("ChestOpen")
		local v = Instance.new("NumberValue")
		v.Changed:Connect(function(n: number) amount.Text = "+" .. math.floor(n) end)
		local t = TweenService:Create(v, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Value = msg.coins })
		t.Completed:Connect(function()
			amount.Text = "+" .. msg.coins
			UIKit.pop(amountScale, 1.3)
			UIKit.sounds:Play("Fanfare")
			v:Destroy()
		end)
		t:Play()
		task.delay(1.6, function() amount.Text = "+" .. msg.coins end) -- the number is right even if the tween is slow
	end)

	-- a second vehicle bought this session starts the fleet: ask a few seconds later
	local was = player:GetAttribute("FleetRate")
	player:GetAttributeChangedSignal("FleetRate"):Connect(function()
		local now = player:GetAttribute("FleetRate")
		if type(was) == "number" and was <= 0 and type(now) == "number" and now > 0 then task.delay(4, maybeAsk) end
		was = now
	end)
end

return FleetController
