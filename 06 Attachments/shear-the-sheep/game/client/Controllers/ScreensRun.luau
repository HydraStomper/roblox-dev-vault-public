--!strict
-- ScreensRun: starts the shared screens in the run, and owns the field unlock celebration and the Game Complete end screen. Classes stay in the lobby.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local UI = Shared:WaitForChild("UI")
local Kit = require(UI:WaitForChild("Kit"))
local IndexUI = require(UI:WaitForChild("IndexUI"))
local RobuxUI = require(UI:WaitForChild("RobuxUI"))
local SettingsUI = require(UI:WaitForChild("SettingsUI"))
local Billboards = require(UI:WaitForChild("Billboards"))
local Cursor = require(UI:WaitForChild("Cursor"))
local PromptUI = require(UI:WaitForChild("PromptUI"))
local Notify = require(UI:WaitForChild("Notify"))
local AdminUI = require(UI:WaitForChild("AdminUI"))
local Celebrate = require(UI:WaitForChild("Celebrate"))
local Fx = require(script.Parent.Fx)
local CutsceneClient = require(script.Parent.CutsceneClient)

local Screens = {}

local BANNER_TIME = 3.4

local function fmtTime(s: number): string
	return string.format("%d:%02d:%02d", s // 3600, (s % 3600) // 60, s % 60)
end

local function gate(_from: number, to: number, gems: number)
	local gui = Kit.Gui("GateUnlocked")
	local c = gui.Canvas :: any
	Notify.Pause(BANNER_TIME)
	Kit.Set(c.Banner.BannerLabel, string.upper(Config.Pastures[to].name) .. " UNLOCKED!")
	Kit.Set(c.GemReward.ValueLabel, "+" .. gems)
	gui.DisplayOrder = 6
	gui.Enabled = true
	Kit.Pop(c.Banner, 1.6)
	task.delay(0.25, function() Kit.Pop(c.GemReward, 1.6) end)
	Fx.Gate(ReplicatedStorage.RunState:GetAttribute("Gate" .. (to - 1)) :: Vector3?)
	task.delay(BANNER_TIME, function() gui.Enabled = false end)
end

local function ending(d: any)
	-- the Vault's cutscene finishes first, whichever arrives first
	CutsceneClient.WaitEnding()
	local gui = Kit.Gui("FarmSheared")
	local w = (gui.Canvas :: any).Window
	Kit.Set(w.SheepshearedRow.ValueLabel, Kit.Num(d.sheep))
	Kit.Set(w.WoolsoldRow.ValueLabel, Kit.Num(d.wool))
	Kit.Set(w.CoinsearnedRow.ValueLabel, Kit.Num(d.coins))
	Kit.Set(w.UpgradesboughtRow.ValueLabel, Kit.Num(d.upgrades))
	Kit.Set(w.GemsearnedRow.ValueLabel, Kit.Num(d.gems))
	Kit.Set(w.TimeRow.ValueLabel, fmtTime(d.time))
	local have: { string } = {}
	for _, key in { "MegaRamDown", "FarmSheared", "SpeedShearer", "QuickClippers", "TeamFluff" } do
		if table.find(d.badges, key) then table.insert(have, key) end
	end
	for i = 1, 3 do
		local r = w.BadgesPanel["Badge" .. i]
		local key = have[i]
		r.Visible = key ~= nil
		if key then Kit.Set(r.BadgeLabel, Config.Badges[key].name) end
	end
	Kit.Gui("RunHUD").Enabled = false
	Kit.Gui("RunPopups").Enabled = false
	Kit.Open("FarmSheared")
	Fx.Sound("Sting")
end

function Screens.Init() end

function Screens.Start()
	IndexUI.Start()
	RobuxUI.Start("run")
	SettingsUI.Start()
	Billboards.Start()
	Cursor.Start()
	PromptUI.Start()
	Celebrate.Start("run", function(name) Fx.Sound(name) end) -- Task B: purchases, upgrades, badges and cleared fields get a big moment
	SettingsUI.Changed:Connect(function(key, value)
		if key == "music" then Fx.Volume("Music", value)
		elseif key == "sfx" then
			Fx.Volume("SFX", value)
			Fx.Volume("UI", value)
		elseif key == "shake" then Fx.Shake = value
		elseif key == "low" then
			Fx.Low = value
			require(script.Parent.FlockClient).Low = value
			require(script.Parent.WorldClient).SetLow(value)
		end
	end)
	Kit.Click:Connect(function() Fx.Sound("UIClick") end)
	Remotes.Get("GateOpened").OnClientEvent:Connect(gate)
	Remotes.Get("Ending").OnClientEvent:Connect(ending)
	Remotes.Get("Spent").OnClientEvent:Connect(function(kind)
		if kind == "bomb" then return end
		Fx.Sound("Purchase")
	end)
	local w = (Kit.Canvas("FarmSheared") :: any).Window
	Kit.Press(w.PlayAgainButton, function() Remotes.Get("PlayAgain"):FireServer() end)
	Kit.Press(w.LeaveButton, function() Remotes.Get("LeaveRun"):FireServer() end)
	AdminUI.Start("run", Kit.Canvas("RunHUD"))
end

return Screens
