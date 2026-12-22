--!strict
-- QuestController (client; Free Roam, Sea Road Dash, Racing, Checkpoint): the small QUESTS tracker on the left (under the
-- coins, right of the TAXIS/BIKES buttons): one main quest and
-- three small ones, each with a progress bar. A finished quest turns into a green CLAIM button; claiming pays coins
-- with confetti and a fanfare. Progress itself comes from the server ("Quest" remote); this only draws it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local UIKit = require(Shared:WaitForChild("UIKit"))
local C = UIKit.C
local UITheme = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("UITheme"))

local QuestController = {}
local player = Players.LocalPlayer
type Row = { label: TextLabel, fill: Frame, count: TextLabel, claim: TextButton, bar: Frame, scale: UIScale, n: number, done: boolean }

function QuestController.Start()
	local remote = Remotes.Get("Quest")
	local gui = UIKit.gui("Quests", 3)
	-- in Checkpoint the case card fills the left, so the tracker sits on the right under the menu buttons
	local checkpoint = workspace:GetAttribute("Mode") == "Checkpoint"
	local frame = UIKit.box(gui, if checkpoint then 0.765 else 0.25, if checkpoint then 0.4 else 0.42, 0.22, 0.34, C.NAVY)
	UIKit.round(frame, 0.08)
	UIKit.stroke(frame, C.YEL, 3)
	UIKit.stripe(frame, 0.06, 0.88, 0.025)
	UIKit.label(frame, { Text = "QUESTS", Position = UDim2.fromScale(0.05, 0.04), Size = UDim2.fromScale(0.4, 0.09), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.YEL })
	local reset = UIKit.label(frame, { Text = "", Position = UDim2.fromScale(0.5, 0.05), Size = UDim2.fromScale(0.45, 0.07), TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = Color3.fromRGB(190, 200, 230) })
	local rows: { [number]: Row } = {}
	local ids: { number } = { 0, 1, 2, 3 }
	local secs = 0
	local asked = os.clock()
	for k, id in ids do
		local y = 0.15 + (k - 1) * 0.21
		local row = UIKit.new("Frame", { Position = UDim2.fromScale(0.04, y), Size = UDim2.fromScale(0.92, 0.19), BackgroundTransparency = 1 }, frame)
		local label = UIKit.label(row, { Text = "", Position = UDim2.fromScale(0, 0), Size = UDim2.fromScale(1, 0.46), TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = if id == 0 then C.YEL else C.WHITE })
		local bar = UIKit.box(row, 0, 0.52, 1, 0.44, C.BLK, { BorderSizePixel = 0 })
		UIKit.round(bar, 0.5)
		local fill = UIKit.box(bar, 0, 0, 0.001, 1, C.TEAL, { BorderSizePixel = 0 })
		UIKit.round(fill, 0.5)
		local count = UIKit.label(bar, { Text = "", Size = UDim2.fromScale(0.5, 0.8), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5) })
		count.ZIndex = 3
		local claim = UIKit.button(row, "CLAIM", 0, 0.5, 1, 0.5, C.GREEN, function() remote:FireServer({ action = "claim", id = id }) end)
		claim.Visible = false
		rows[id] = { label = label, fill = fill, count = count, claim = claim, bar = bar, scale = UIKit.new("UIScale", {}, row), n = 0, done = false }
	end

	-- weekly goal chip under the tracker: "THIS WEEK ★ 3 / 7"
	local week = UIKit.box(gui, if checkpoint then 0.765 else 0.27, if checkpoint then 0.745 else 0.77, if checkpoint then 0.22 else 0.2, 0.04, C.NAVY2, { Visible = false })
	UIKit.round(week, 0.5)
	UIKit.stroke(week, C.YEL, 2)
	local weekText = UIKit.label(week, { Text = "", Size = UDim2.fromScale(0.9, 0.8), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5) })
	-- driving screen: the quest list is a popup (its own top layer, an outside tap closes it), opened from the goal pill or the
	-- QUESTS tile in MORE; both show a gold "!" when a quest can be claimed. Checkpoint keeps the list open on the right.
	local hasWeek, expanded = false, checkpoint
	local backdrop: TextButton? = nil
	if not checkpoint then
		local pop = UIKit.new("ScreenGui", { Name = "QuestPopup", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 50,
			ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
		backdrop = UIKit.new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Visible = false }, pop) :: TextButton
		frame.Parent = pop
		week.Parent = pop
		frame.Size = UDim2.fromOffset(230, 170)
		week.Size = UDim2.fromOffset(230, 26)
		UIKit.new("UIScale", { Scale = UITheme.hudScale() }, frame)
		UIKit.new("UIScale", { Scale = UITheme.hudScale() }, week)
	end
	local function applyOpen()
		if not checkpoint then
			if expanded then
				local o = UITheme.popupOrigin()
				frame.Position = UDim2.fromOffset(o.X, o.Y)
				week.Position = UDim2.fromOffset(o.X, o.Y + 176 * UITheme.hudScale())
			end
			if backdrop then backdrop.Visible = expanded end
		end
		frame.Visible = expanded
		week.Visible = expanded and hasWeek
	end
	if backdrop then backdrop.Activated:Connect(function() expanded = false; applyOpen() end) end
	UITheme.openQuests.Event:Connect(function()
		if not checkpoint then expanded = not expanded; applyOpen() end
	end)
	if not checkpoint then
		UITheme.addQuestBadge(UITheme.rail("\u{1F4CB}", "QUESTS", UITheme.c.navy3, 8, function() UITheme.openQuests:Fire() end))
	end
	applyOpen()
	local banner = UIKit.label(gui, { Text = "", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromScale(0.7, 0.1),
		TextColor3 = C.YEL, Visible = false, ZIndex = 30 })
	local bannerScale = UIKit.new("UIScale", {}, banner)

	remote.OnClientEvent:Connect(function(msg: any)
		if type(msg) ~= "table" then return end
		if msg.type == "State" then
			if type(msg.week) == "table" then
				hasWeek = true
				weekText.Text = if msg.week.got then "THIS WEEK ★ DONE!" else "THIS WEEK ★ " .. msg.week.n .. " / " .. msg.week.goal
			end
			local claimable = false
			for _, q in msg.list do if q.n >= q.goal and not q.claimed then claimable = true end end
			UITheme.setQuestClaimable(claimable)
			applyOpen()
			secs = msg.secs
			asked = os.clock()
			for _, q in msg.list do
				local r = rows[q.id]
				if not r then continue end
				local done = q.n >= q.goal and not q.claimed
				r.label.Text = (if q.claimed then "✓ " else "") .. q.text .. "  +" .. q.reward
				r.label.TextTransparency = if q.claimed then 0.5 else 0
				r.count.Text = q.n .. " / " .. q.goal
				TweenService:Create(r.fill, TweenInfo.new(0.25), { Size = UDim2.fromScale(math.max(q.n / q.goal, 0.001), 1) }):Play()
				r.fill.BackgroundColor3 = if q.claimed then C.GREY else C.TEAL
				r.bar.Visible = not done
				r.claim.Visible = done
				if done then UIKit.setButton(r.claim, "CLAIM +" .. q.reward, C.GREEN) end
				if done and not r.done then
					UIKit.sounds:Play("Notify")
					UIKit.pop(r.scale, 1.15)
				elseif q.n > r.n then
					UIKit.sounds:Play("Pop")
					UIKit.pop(r.scale, 1.06)
				end
				r.n = q.n
				r.done = done
			end
		elseif msg.type == "Claimed" then
			UIKit.sounds:Play("Fanfare")
			UIKit.sounds:Play("Coin")
			UIKit.confetti(gui)
			banner.Text = "QUEST DONE! +" .. msg.coins .. " COINS"
			banner.Visible = true
			UIKit.pop(bannerScale, 0.5)
			task.delay(2, function() banner.Visible = false end)
		elseif msg.type == "Week" then
			task.wait(2.2) -- after the quest banner
			UIKit.sounds:Play("Milestone")
			UIKit.confetti(gui)
			banner.Text = "7 STARS THIS WEEK! +" .. msg.coins
			banner.Visible = true
			UIKit.pop(bannerScale, 0.5)
			task.delay(2.5, function() banner.Visible = false end)
		end
	end)

	task.spawn(function()
		while not player:GetAttribute("DataLoaded") do player:GetAttributeChangedSignal("DataLoaded"):Wait() end
		remote:FireServer({ action = "get" })
		while true do
			task.wait(1)
			local left = secs - (os.clock() - asked)
			if secs > 0 and left <= 0 then
				secs = 0
				remote:FireServer({ action = "get" }) -- a new day: the small quests renew
			elseif secs > 0 then
				reset.Text = "NEW IN " .. (if left >= 3600 then string.format("%dH", left // 3600) else string.format("%dM", math.max(1, math.ceil(left / 60))))
			end
		end
	end)
end

return QuestController
