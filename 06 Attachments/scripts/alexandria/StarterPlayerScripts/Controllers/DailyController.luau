--!strict
-- DailyController (client, Free Roam + Lobby): the DAILY GIFT button. It pulses while a gift waits. The panel shows
-- the week as seven dots, one big CLAIM button, and the streak. Missing a day only lowers the streak by one, and the
-- panel says so kindly. The server ("Daily" remote) decides everything; this only draws it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local UIKit = require(Shared:WaitForChild("UIKit"))
local PlaceConfig = require(Shared:WaitForChild("PlaceConfig"))
local C = UIKit.C

local DailyController = {}
local player = Players.LocalPlayer

function DailyController.Start()
	local remote = Remotes.Get("Daily")
	local gui = UIKit.gui("Daily", 5)
	local panel = UIKit.panel(gui, "DAILY GIFT", 0.5, 0.64, 1.25)
	local lobby = PlaceConfig.mode() == "Lobby"
	local UITheme = require(game:GetService("ReplicatedStorage").Shared.UITheme)
	local open = UITheme.rail("🎁", "GIFT", UITheme.c.yellow, 4, function() UIKit.show(panel, not panel.frame.Visible) end)
	local pulse = UIKit.new("UIScale", {}, open)
	local pulsing: Tween? = nil

	local f = panel.frame
	local line = UIKit.label(f, { Text = "Come back every day for a bigger gift!", Position = UDim2.fromScale(0.07, 0.19), Size = UDim2.fromScale(0.86, 0.08),
		TextColor3 = Color3.fromRGB(190, 200, 230) })
	local dots: { Frame } = {}
	local prices: { TextLabel } = {}
	for i = 1, 7 do
		local d = UIKit.box(f, 0.055 + (i - 1) * 0.128, 0.31, 0.11, 0.14, C.NAVY2)
		UIKit.round(d, 0.5)
		UIKit.stroke(d, C.BLK, 2)
		UIKit.label(d, { Text = tostring(i), Size = UDim2.fromScale(0.6, 0.6), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5) })
		dots[i] = d
		prices[i] = UIKit.label(f, { Text = "", Position = UDim2.fromScale(0.055 + (i - 1) * 0.128, 0.46), Size = UDim2.fromScale(0.11, 0.06), TextColor3 = C.YEL })
	end
	local streakText = UIKit.label(f, { Text = "", Position = UDim2.fromScale(0.15, 0.56), Size = UDim2.fromScale(0.7, 0.09) })
	local claim = UIKit.button(f, "CLAIM", 0.2, 0.7, 0.6, 0.2, C.GREEN, function() remote:FireServer({ action = "claim" }) end)
	local can = false
	local banner = UIKit.label(f, { Text = "", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.64), Size = UDim2.fromScale(0.8, 0.12),
		TextColor3 = C.YEL, Visible = false, ZIndex = 30 })

	local function setPulse(on: boolean)
		if on and not pulsing then
			local t = TweenService:Create(pulse, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.1 })
			pulsing = t
			t:Play()
		elseif not on and pulsing then
			pulsing:Cancel()
			pulsing = nil
			pulse.Scale = 1
		end
	end

	remote.OnClientEvent:Connect(function(msg: any)
		if type(msg) ~= "table" then return end
		if msg.type == "State" then
			can = msg.can
			for i = 1, 7 do
				local lit = i <= math.min(msg.streak, 7)
				local nextDot = can and i == math.min(msg.nextStreak, 7)
				dots[i].BackgroundColor3 = if lit then C.YEL elseif nextDot then C.TEAL else C.NAVY2
				prices[i].Text = tostring(msg.rewards[i])
			end
			streakText.Text = "STREAK: " .. msg.streak .. (if msg.streak == 1 then " DAY" else " DAYS")
			if can then
				UIKit.setButton(claim, "CLAIM +" .. msg.reward, C.GREEN)
			else
				UIKit.setButton(claim, "SEE YOU TOMORROW!", C.GREY)
			end
			setPulse(can)
		elseif msg.type == "Claimed" then
			UIKit.sounds:Play("Fanfare")
			UIKit.sounds:Play("Coin")
			UIKit.confetti(f)
			banner.Text = "+" .. msg.coins .. " COINS!"
			banner.Visible = true
			UIKit.pop(UIKit.new("UIScale", {}, banner), 0.5)
			task.delay(2, function() banner.Visible = false end)
			line.Text = if msg.softened then "Welcome back! Your streak went down one. No worries!" else "Great! Come back tomorrow for more!"
		end
	end)

	while not player:GetAttribute("DataLoaded") do player:GetAttributeChangedSignal("DataLoaded"):Wait() end
	remote:FireServer({ action = "get" })
	task.spawn(function()
		while true do
			task.wait(60)
			remote:FireServer({ action = "get" }) -- picks up a new day while the game stays open
		end
	end)
end

return DailyController
