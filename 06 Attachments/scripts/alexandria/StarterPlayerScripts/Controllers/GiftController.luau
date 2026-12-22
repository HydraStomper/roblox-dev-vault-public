--!strict
-- GiftController (client; every mode but the Lobby): the playtime gift bar at the top, right of the goal pill. A gift icon
-- and a bar that fills toward the next gift ("2:41"); when it is full the bar turns green and pulses "OPEN!". One tap
-- opens it: confetti, fanfare, "+60 COINS". After the 6th gift: "ALL GIFTS! SEE YOU TOMORROW". The server ("Gift"
-- remote) decides everything; between messages the bar ticks on locally.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local UIKit = require(Shared:WaitForChild("UIKit"))
local PlaceConfig = require(Shared:WaitForChild("PlaceConfig"))
local C = UIKit.C
local UITheme = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("UITheme"))

local GiftController = {}
local player = Players.LocalPlayer

function GiftController.Start()
	if PlaceConfig.mode() == "Lobby" then return end
	local remote = Remotes.Get("Gift")
	local gui = UIKit.gui("Gifts", 4)
	local state: { secs: number, got: number, at: { number }, coins: { number } }? = nil
	local stamp = os.clock()

	local st = UITheme.statusChip(1, C.YEL, "\u{1F381}") -- gift timer: top-right stack, always wanted
	local btn, top, icon = st.frame, st.label, st.icon
	st.want(true)
	local scale = UIKit.new("UIScale", {}, btn)
	local bar = UIKit.box(btn, 0.06, 0.86, 0.88, 0.1, C.BLK, { BorderSizePixel = 0 })
	UIKit.round(bar, 0.5)
	local fill = UIKit.box(bar, 0, 0, 0.001, 1, C.TEAL, { BorderSizePixel = 0 })
	UIKit.round(fill, 0.5)
	local banner = UIKit.label(gui, { Text = "", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromScale(0.6, 0.1),
		TextColor3 = C.YEL, Visible = false, ZIndex = 30 })
	local bannerScale = UIKit.new("UIScale", {}, banner)
	local pulsing: Tween? = nil
	local wasReady = false

	local function draw()
		local s = state
		if not s then return end
		local secs = s.secs + (os.clock() - stamp)
		local i = s.got + 1
		if not s.at[i] then
			top.Text = "ALL GIFTS DONE"
			fill.Size = UDim2.fromScale(1, 1)
			fill.BackgroundColor3 = C.GREY
			if pulsing then pulsing:Cancel(); pulsing = nil; scale.Scale = 1 end
			return
		end
		local from = if i > 1 then s.at[i - 1] else 0
		local k = math.clamp((secs - from) / (s.at[i] - from), 0, 1)
		local ready = secs >= s.at[i]
		fill.Size = UDim2.fromScale(math.max(k, 0.001), 1)
		fill.BackgroundColor3 = if ready then C.GREEN else C.TEAL
		local left = math.max(0, math.ceil(s.at[i] - secs))
		top.Text = if ready then "OPEN!  " .. i .. "/" .. #s.at else string.format("%d/%d  %d:%02d", i, #s.at, left // 60, left % 60)
		if ready and not pulsing then
			pulsing = TweenService:Create(scale, TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.08 })
			pulsing:Play()
		elseif not ready and pulsing then
			pulsing:Cancel(); pulsing = nil; scale.Scale = 1
		end
		if ready and not wasReady then UIKit.sounds:Play("Notify") end
		wasReady = ready
	end

	btn.Activated:Connect(function()
		UIKit.sounds:Play("UIClick")
		local s = state
		if s and s.at[s.got + 1] and s.secs + (os.clock() - stamp) >= s.at[s.got + 1] then
			remote:FireServer({ action = "claim" })
		else
			UIKit.pop(scale, 0.9)
		end
	end)

	remote.OnClientEvent:Connect(function(msg: any)
		if type(msg) ~= "table" then return end
		if msg.type == "State" then
			state = { secs = msg.secs, got = msg.got, at = msg.at, coins = msg.coins }
			stamp = os.clock()
			draw()
		elseif msg.type == "Opened" then
			UIKit.sounds:Play("ChestOpen")
			UIKit.sounds:Play("Coin")
			UIKit.confetti(gui)
			banner.Text = "GIFT! +" .. msg.coins .. " COINS"
			banner.Visible = true
			UIKit.pop(bannerScale, 0.5)
			UIKit.pop(UIKit.new("UIScale", {}, icon), 1.6)
			task.delay(2, function() banner.Visible = false end)
		end
	end)

	while not player:GetAttribute("DataLoaded") do player:GetAttributeChangedSignal("DataLoaded"):Wait() end
	remote:FireServer({ action = "get" })
	while true do
		task.wait(1)
		draw()
	end
end

return GiftController
