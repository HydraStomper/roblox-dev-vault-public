--!strict
-- LeaderboardController (client; Lobby, Free Roam, Sea Road Dash, Racing): the LEADERBOARD button (right side, under
-- SETTINGS and ADMIN) and its panel: six tabs in two rows (Free Roam coins, Sea Road Dash, Racing best lap; Race wins on
-- EASY, MEDIUM and HARD against the bots), the top 10 in two
-- columns, the player's OWN rank ("You: #47") even outside the top 10, and "resets in N days". Nothing is ever shown
-- about anyone below the player. The server ("Board" remote) decides everything; this only draws it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local UIKit = require(Shared:WaitForChild("UIKit"))
local C = UIKit.C

local LeaderboardController = {}
local player = Players.LocalPlayer

local function commas(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

local function format(kind: string, v: number): string
	if kind == "time" then
		local t = v / 100
		local m = math.floor(t / 60)
		return if m > 0 then string.format("%d:%05.2f", m, t - m * 60) else string.format("%.2fs", t)
	elseif kind == "points" then
		return commas(v) .. " pts"
	elseif kind == "wins" then
		return commas(v) .. (if v == 1 then " win" else " wins")
	end
	return commas(v)
end

local function resetText(secs: number): string
	if secs >= 86400 then
		local d = math.ceil(secs / 86400)
		return "Resets in " .. d .. (if d == 1 then " day" else " days")
	end
	local h = math.max(1, math.ceil(secs / 3600))
	return "Resets in " .. h .. (if h == 1 then " hour" else " hours")
end

function LeaderboardController.Start()
	local remote = Remotes.Get("Board")
	local gui = UIKit.gui("Leaderboard", 7)
	local panel = UIKit.panel(gui, "LEADERBOARD", 0.7, 0.9, 1.3, nil)
	local f = panel.frame
	local data: { [string]: any }? = nil
	local selected = 1
	local tabs: { TextButton } = {}
	local TAB_NAMES = { "FREE ROAM", "SEA ROAD DASH", "RACING", "WINS EASY", "WINS MEDIUM", "WINS HARD" }

	local sub = UIKit.label(f, { Text = "", Position = UDim2.fromScale(0.05, 0.33), Size = UDim2.fromScale(0.9, 0.05), TextColor3 = Color3.fromRGB(190, 200, 230) })
	local rowFrames: { { frame: Frame, rank: TextLabel, name: TextLabel, value: TextLabel } } = {}
	for i = 1, 10 do
		local col = (i - 1) // 5
		local row = (i - 1) % 5
		local fr = UIKit.box(f, 0.04 + col * 0.48, 0.39 + row * 0.09, 0.44, 0.078, C.NAVY2)
		UIKit.round(fr, 0.25)
		UIKit.stroke(fr, C.BLK, 2)
		local rank = UIKit.label(fr, { Text = "", Position = UDim2.fromScale(0.02, 0.1), Size = UDim2.fromScale(0.14, 0.8), TextColor3 = C.YEL })
		local name = UIKit.label(fr, { Text = "", Position = UDim2.fromScale(0.18, 0.12), Size = UDim2.fromScale(0.46, 0.76), TextXAlignment = Enum.TextXAlignment.Left })
		local value = UIKit.label(fr, { Text = "", Position = UDim2.fromScale(0.64, 0.12), Size = UDim2.fromScale(0.34, 0.76), TextXAlignment = Enum.TextXAlignment.Right })
		fr.Visible = false
		rowFrames[i] = { frame = fr, rank = rank, name = name, value = value }
	end
	local empty = UIKit.label(f, { Text = "Be the first this week!", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.6),
		Size = UDim2.fromScale(0.7, 0.12), TextColor3 = C.YEL, Visible = false })
	local youBar = UIKit.box(f, 0.04, 0.86, 0.92, 0.1, C.TEAL)
	UIKit.round(youBar, 0.3)
	UIKit.stroke(youBar, C.BLK, 3)
	local you = UIKit.label(youBar, { Text = "", Position = UDim2.fromScale(0.04, 0.12), Size = UDim2.fromScale(0.92, 0.76) })

	local function draw()
		local d = data
		if not d then return end
		for i, t in tabs do UIKit.setButton(t, TAB_NAMES[i], if i == selected then C.TEAL else C.NAVY2) end
		local b = d.boards[selected]
		sub.Text = b.sub .. " this week  -  " .. resetText(d.secs)
		for i, r in rowFrames do
			local row = b.rows[i]
			r.frame.Visible = row ~= nil
			if row then
				r.rank.Text = tostring(row.rank)
				r.name.Text = row.name
				r.value.Text = format(b.kind, row.value)
				r.frame.BackgroundColor3 = if row.me then C.TEAL else C.NAVY2
			end
		end
		empty.Visible = #b.rows == 0
		if b.you then
			you.Text = (if b.you.beyond then "You: 200+" else "You: #" .. b.you.rank) .. "  -  " .. format(b.kind, b.you.value)
		else
			you.Text = "Play to join the board!"
		end
	end

	for i = 1, 6 do
		tabs[i] = UIKit.button(f, TAB_NAMES[i], 0.04 + ((i - 1) % 3) * 0.32, 0.165 + ((i - 1) // 3) * 0.08, 0.3, 0.07, C.NAVY2, function()
			selected = i
			draw()
		end)
	end

	local function ask() remote:FireServer({ action = "get" }) end
	remote.OnClientEvent:Connect(function(msg: any)
		if type(msg) ~= "table" or msg.type ~= "Boards" then return end
		data = msg
		draw()
	end)
	local UITheme = require(game:GetService("ReplicatedStorage").Shared.UITheme)
	UITheme.rail("🏆", "TOP", UITheme.c.navy3, 9, function()
		UIKit.show(panel, not f.Visible)
		if f.Visible then ask() end
	end)

	while not player:GetAttribute("DataLoaded") do player:GetAttributeChangedSignal("DataLoaded"):Wait() end
	task.spawn(function()
		while true do
			task.wait(45)
			if f.Visible then ask() end -- keeps an open board fresh
		end
	end)
end

return LeaderboardController
