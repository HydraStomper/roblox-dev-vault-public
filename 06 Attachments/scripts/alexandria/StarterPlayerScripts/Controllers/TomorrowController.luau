--!strict
-- TomorrowController (client; every mode but the Lobby): a kind "see you tomorrow" card at the top of the screen:
-- "TOMORROW: 300 COIN GIFT + NEW QUESTS". It slides in when the player opens SETTINGS, opens MODES (about to leave
-- Free Roam), or once after 30 min of play today (player attribute PlayMins from GiftService); at most once every 3 min,
-- gone after 7 s or a tap. The gift amount comes from DailyService's state ("Daily" remote, field tomorrow); in modes
-- without the daily gift it says "NEW QUESTS" only. Read-only: it never changes anything on the server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local UIKit = require(Shared:WaitForChild("UIKit"))
local PlaceConfig = require(Shared:WaitForChild("PlaceConfig"))
local C = UIKit.C

local TomorrowController = {}
local player = Players.LocalPlayer
local GAP = 180

function TomorrowController.Start()
	if PlaceConfig.mode() == "Lobby" then return end
	local gui = UIKit.gui("Tomorrow", 7)
	local card = UIKit.new("TextButton", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, -0.2), Size = UDim2.fromScale(0.46, 0.12),
		BackgroundColor3 = C.NAVY, Text = "", AutoButtonColor = false, Visible = false }, gui)
	UIKit.round(card, 0.25)
	UIKit.stroke(card, C.YEL, 3)
	UIKit.label(card, { Text = "SEE YOU TOMORROW! 👋", Position = UDim2.fromScale(0.05, 0.08), Size = UDim2.fromScale(0.9, 0.38), TextColor3 = C.YEL })
	local line = UIKit.label(card, { Text = "", Position = UDim2.fromScale(0.05, 0.52), Size = UDim2.fromScale(0.9, 0.36) })
	local gift: number? = nil
	local last = -math.huge
	local token = 0

	local function hide()
		if not card.Visible then return end
		TweenService:Create(card, TweenInfo.new(0.2), { Position = UDim2.fromScale(0.5, -0.2) }):Play()
		task.delay(0.2, function() card.Visible = false end)
	end

	local function show()
		if os.clock() - last < GAP then return end
		last = os.clock()
		token += 1
		local mine = token
		line.Text = if gift then "TOMORROW: " .. gift .. " COIN GIFT + NEW QUESTS" else "TOMORROW: NEW QUESTS"
		local rate, cap = player:GetAttribute("FleetRate"), player:GetAttribute("FleetCap")
		if type(rate) == "number" and rate > 0 and type(cap) == "number" then line.Text ..= " · FLEET FULL IN " .. cap .. " H" end
		card.Position = UDim2.fromScale(0.5, -0.2)
		card.Visible = true
		TweenService:Create(card, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0.5, 0.02) }):Play()
		UIKit.sounds:Play("Notify")
		task.delay(7, function() if token == mine then hide() end end)
	end
	TomorrowController.show = show -- tests

	card.Activated:Connect(function() UIKit.sounds:Play("UIClick"); hide() end)

	-- daily gift amount for tomorrow (Free Roam has DailyService)
	if PlaceConfig.runs("DailyService") then
		local daily = Remotes.Get("Daily")
		daily.OnClientEvent:Connect(function(msg: any)
			if type(msg) == "table" and msg.type == "State" and type(msg.tomorrow) == "number" then gift = msg.tomorrow end
		end)
	end

	-- triggers: a full-screen panel of SETTINGS or MODES becomes visible
	local pg = player:WaitForChild("PlayerGui")
	local function watch(name: string)
		task.spawn(function()
			local g = pg:WaitForChild(name, 30)
			if not g then return end
			for _, f in g:GetChildren() do
				if f:IsA("Frame") then
					f:GetPropertyChangedSignal("Visible"):Connect(function() if (f :: Frame).Visible then show() end end)
				end
			end
		end)
	end
	watch("Settings")
	watch("Lobby")
	-- after 30 min of play today, once
	local prev: number? = nil
	player:GetAttributeChangedSignal("PlayMins"):Connect(function()
		local m = player:GetAttribute("PlayMins")
		if type(m) ~= "number" then return end
		if prev and prev < 30 and m >= 30 then -- crossed 30 min now (not a rejoin that already had 30)
			last = -math.huge
			show()
		end
		prev = m
	end)
end

return TomorrowController
