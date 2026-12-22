--!strict
-- RushHourController (client, Free Roam): shows the server's rush hour (Workspace attributes RushHour, RushAt, RushEnd
-- from RushHourService). One minute before: a small "RUSH HOUR IN 0:59" chip under the goal pill. While on: a big
-- orange "RUSH HOUR! FARES x2  1:42" banner that pops in with a fanfare, and pulses. Times use the server clock.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local UIKit = require(Shared:WaitForChild("UIKit"))
local PlaceConfig = require(Shared:WaitForChild("PlaceConfig"))
local C = UIKit.C
local UITheme = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("UITheme"))

local RushHourController = {}

function RushHourController.Start()
	if PlaceConfig.mode() ~= "FreeRoam" then return end
	local gui = UIKit.gui("RushHour", 4)
	local st = UITheme.statusChip(2, C.ORANGE, "\u{26A1}") -- rush hour: top-right stack
	local chipText = st.label
	local banner = UIKit.box(UITheme.hudZone("TC"), 0, 0, 0, 0, C.ORANGE, { Visible = false, LayoutOrder = 3 }) -- a 3 second toast
	banner.Size = UDim2.fromOffset(280, 32)
	UIKit.round(banner, 0.4)
	UIKit.stroke(banner, C.BLK, 3)
	local bannerText = UIKit.label(banner, { Text = "", Size = UDim2.fromScale(0.92, 0.75), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5) })
	local scale = UIKit.new("UIScale", {}, banner)
	local pulse: Tween? = nil
	local wasOn = false
	local wasSoon = false

	local function mmss(s: number): string
		s = math.max(0, math.ceil(s))
		return string.format("%d:%02d", s // 60, s % 60)
	end

	while true do
		local now = Workspace:GetServerTimeNow()
		local on = Workspace:GetAttribute("RushHour") == 2
		local at = Workspace:GetAttribute("RushAt")
		local endAt = Workspace:GetAttribute("RushEnd")
		if on then
			bannerText.Text = "RUSH HOUR! FARES x2  " .. (if type(endAt) == "number" then mmss(endAt - now) else "")
			if not wasOn then
				banner.Visible = true
				task.delay(3, function() banner.Visible = false end)
				UIKit.pop(scale, 0.4)
				UIKit.sounds:Play("Fanfare")
				UIKit.confetti(gui)
				pulse = TweenService:Create(banner, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundColor3 = C.YEL })
				pulse:Play()
			end
			chipText.Text = "x2 RUSH " .. (if type(endAt) == "number" then mmss(endAt - now) else "")
			st.want(true)
		else
			if wasOn then
				banner.Visible = false
				if pulse then pulse:Cancel(); pulse = nil end
				banner.BackgroundColor3 = C.ORANGE
				UIKit.sounds:Play("UIClose")
			end
			local left = if type(at) == "number" then at - now else math.huge
			local soon = left <= 60 and left > 0
			if soon and not wasSoon then UIKit.sounds:Play("Notify") end
			wasSoon = soon
			st.want(soon)
			if soon then chipText.Text = "RUSH IN " .. mmss(left) end
		end
		wasOn = on
		task.wait(0.5)
	end
end

return RushHourController
