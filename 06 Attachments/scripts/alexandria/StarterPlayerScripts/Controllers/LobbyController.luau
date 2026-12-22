--!strict
-- LobbyController (client, every mode): the four big MODE cards, one per mode, each with an icon, one line about it,
-- the player's own record there, and PLAY (the card of the mode you are in says YOU ARE HERE). PLAY asks the server
-- to send the player there (LobbyService), together with any friends who say yes.
-- Free Roam and the other modes: a MODES button on the HUD opens the cards (so does the glowing portal on the Raml
-- Station square); X closes them. The old Lobby mode (a fallback only) shows them all the time over a slow sea camera.
-- A friend picking a mode shows a small card "Go with <name>?" YES / NO for 8 s.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local UIKit = require(Shared:WaitForChild("UIKit"))
local PlaceConfig = require(Shared:WaitForChild("PlaceConfig"))
local C = UIKit.C

local LobbyController = {}
local player = Players.LocalPlayer
local CARDS = {
	{ mode = "FreeRoam", icon = "🚕", text = "Drive the taxi, pick up people, earn coins.", color = C.YEL },
	{ mode = "Bike", icon = "🏍", text = "Endless ride on the sea road. Wheelies!", color = C.TEAL },
	{ mode = "Checkpoint", icon = "👮", text = "Be the officer. Check every licence.", color = C.GREEN },
	{ mode = "Racing", icon = "🏁", text = "Pick a supercar and beat the clock.", color = C.ORANGE },
}
local LOBBY = PlaceConfig.mode() == "Lobby"

local ui: { [string]: any } = {}

local function record(mode: string): string
	if mode == "FreeRoam" then
		local coins = player:FindFirstChild("leaderstats") and (player :: any).leaderstats:FindFirstChild("Coins")
		return "COINS " .. (if coins then tostring(coins.Value) else "0")
	elseif mode == "Bike" then
		return "BEST " .. tostring(player:GetAttribute("BikeBest") or 0)
	elseif mode == "Checkpoint" then
		local ranks = { "CADET", "OFFICER", "SERGEANT", "INSPECTOR", "CAPTAIN", "CHIEF" }
		local r = player:GetAttribute("Rank")
		return "RANK " .. ranks[math.clamp(if typeof(r) == "number" then r else 1, 1, 6)]
	else
		local b = player:GetAttribute("RaceBest")
		return if typeof(b) == "number" and b > 0 then string.format("BEST LAP %d:%05.2f", b // 60, b % 60) else "BEST LAP --"
	end
end

local function refresh()
	for _, c in CARDS do
		local l = ui.records[c.mode]
		if l then l.Text = record(c.mode) end
	end
end

local function open(on: boolean)
	if on then refresh() end
	ui.root.Visible = on
	if on then UIKit.pop(ui.rootScale, 0.7); UIKit.sounds:Play("UIOpen") end
end

local function build()
	local gui = UIKit.gui("Lobby", if LOBBY then 2 else 6)
	ui.gui = gui
	local root = UIKit.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.BLK, BackgroundTransparency = if LOBBY then 1 else 0.35,
		Visible = LOBBY }, gui)
	ui.root = root
	ui.rootScale = UIKit.new("UIScale", {}, root)
	local title = UIKit.label(root, { Text = if LOBBY then "SEA ROAD RUSH" else "PICK A GAME", AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.05), Size = UDim2.fromScale(0.6, 0.12), TextColor3 = C.YEL })
	UIKit.pop(UIKit.new("UIScale", {}, title), 0.5)
	UIKit.label(root, { Text = "ALEXANDRIA", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.165), Size = UDim2.fromScale(0.3, 0.05) })
	if not LOBBY then UIKit.button(root, "X", 0.88, 0.06, 0.08, 0.1, C.RED, function() open(false); UIKit.sounds:Play("UIClose") end) end
	local row = UIKit.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.45, 0.26), Size = UDim2.fromScale(0.8, 0.62),
		BackgroundTransparency = 1 }, root)
	UIKit.new("UIAspectRatioConstraint", { AspectRatio = 2.9 }, row)
	ui.records = {}
	for i, c in CARDS do
		local card = UIKit.box(row, (i - 1) * 0.25 + 0.01, 0, 0.23, 1, C.NAVY)
		UIKit.round(card, 0.08)
		UIKit.stroke(card, c.color, 4)
		local scale = UIKit.new("UIScale", {}, card)
		task.delay(0.1 * i, function() UIKit.pop(scale, 0.5) end)
		UIKit.label(card, { Text = c.icon, Position = UDim2.fromScale(0.25, 0.04), Size = UDim2.fromScale(0.5, 0.27) })
		UIKit.label(card, { Text = string.upper(PlaceConfig.NAMES[c.mode] or c.mode), Position = UDim2.fromScale(0.06, 0.32), Size = UDim2.fromScale(0.88, 0.12),
			TextColor3 = c.color })
		UIKit.label(card, { Text = c.text, Position = UDim2.fromScale(0.08, 0.46), Size = UDim2.fromScale(0.84, 0.18) })
		ui.records[c.mode] = UIKit.label(card, { Text = "", Position = UDim2.fromScale(0.08, 0.65), Size = UDim2.fromScale(0.84, 0.08),
			TextColor3 = Color3.fromRGB(190, 200, 230) })
		local here = c.mode == PlaceConfig.mode()
		local play = UIKit.button(card, if here then "YOU ARE HERE" else "PLAY", 0.12, 0.77, 0.76, 0.17, if here then C.GREY else c.color, function()
			if here then open(false) return end
			Remotes.Get("Lobby"):FireServer({ mode = c.mode })
		end)
		if not here then UIKit.darkText(play) end
	end
	ui.note = UIKit.label(gui, { Text = "", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.9), Size = UDim2.fromScale(0.7, 0.05), Visible = false })
	if not LOBBY then
		local UITheme = require(game:GetService("ReplicatedStorage").Shared.UITheme)
		UITheme.rail("🎮", "MODES", UITheme.c.teal, 7, function() open(not ui.root.Visible) end)
	end
	-- a friend's "Go with <name>?" card
	local invite = UIKit.box(gui, 0.33, 0.24, 0.34, 0.14, C.NAVY)
	invite.Visible = false
	UIKit.round(invite, 0.2)
	UIKit.stroke(invite, C.YEL, 3)
	ui.invite = invite
	ui.inviteScale = UIKit.new("UIScale", {}, invite)
	ui.inviteText = UIKit.label(invite, { Text = "", Position = UDim2.fromScale(0.05, 0.08), Size = UDim2.fromScale(0.9, 0.42) })
	local function reply(yes: boolean)
		if not ui.inviteFrom then return end
		Remotes.Get("Lobby"):FireServer({ answer = ui.inviteFrom, yes = yes })
		ui.inviteFrom = nil
		invite.Visible = false
		UIKit.sounds:Play(if yes then "LevelUp" else "UIClose")
	end
	UIKit.darkText(UIKit.button(invite, "YES", 0.1, 0.55, 0.36, 0.36, C.GREEN, function() reply(true) end))
	UIKit.button(invite, "NO", 0.54, 0.55, 0.36, 0.36, C.GREY, function() reply(false) end)
end

local function note(text: string, color: Color3)
	ui.note.Text = text
	ui.note.TextColor3 = color
	ui.note.Visible = true
	UIKit.pop(UIKit.new("UIScale", {}, ui.note), 0.6)
	local shown = text
	task.delay(6, function() if ui.note.Text == shown and not LOBBY then ui.note.Visible = false end end)
end

-- the old lobby's camera: it hangs over the sea and drifts along the front by the Raml Station square
local function camera()
	local road = Workspace:WaitForChild("SeaFrontSlice", 30)
	road = road and road:WaitForChild("Road", 30)
	local centre = CFrame.new()
	if road then
		for _, m in road:GetChildren() do
			if m:IsA("Model") and m:GetAttribute("Index") == 21 then centre = m:GetPivot() end -- the middle of the road by the square
		end
	end
	local t0 = os.clock()
	RunService:BindToRenderStep("LobbyCamera", Enum.RenderPriority.Camera.Value + 1, function()
		local cam = Workspace.CurrentCamera
		cam.CameraType = Enum.CameraType.Scriptable
		local along = math.sin((os.clock() - t0) * 0.05) * 110 -- back and forth along the road
		local eye = (centre * CFrame.new(-95, 38, along)).Position -- over the sea side (piece -X)
		cam.CFrame = CFrame.lookAt(eye, (centre * CFrame.new(25, 8, along * 0.8)).Position)
	end)
end

function LobbyController.Start()
	build()
	if LOBBY then task.spawn(camera) end
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
		if prompt.Name == "ModesPortal" then open(true) end
	end)
	Remotes.Get("Lobby").OnClientEvent:Connect(function(msg: any)
		if type(msg) ~= "table" then return end
		local name = string.upper(PlaceConfig.NAMES[msg.mode] or "")
		if msg.type == "Invite" then
			ui.inviteFrom = msg.id
			ui.inviteText.Text = "Go with " .. tostring(msg.from) .. " to " .. name .. "?"
			ui.invite.Visible = true
			UIKit.pop(ui.inviteScale, 0.6)
			UIKit.sounds:Play("Notify")
			local id = msg.id
			task.delay(8, function()
				if ui.inviteFrom == id then ui.inviteFrom = nil; ui.invite.Visible = false end
			end)
		elseif msg.type == "Waiting" then
			note("Asking your friends to come to " .. name .. "...", C.YEL)
		elseif msg.type == "Going" then
			note("Off to " .. name .. "...", C.GREEN)
			UIKit.sounds:Play("LevelUp")
		elseif msg.why == "studio" then
			note(name .. ": in Studio, start the test from the MODES buttons (Plugins tab).", C.ORANGE)
			UIKit.sounds:Play("Error")
		else
			note("Could not get there. Try again!", C.RED)
			UIKit.sounds:Play("Error")
		end
	end)
	if not player:GetAttribute("DataLoaded") then player:GetAttributeChangedSignal("DataLoaded"):Wait() end
	refresh()
	for _, a in { "BikeBest", "Rank", "RaceBest" } do player:GetAttributeChangedSignal(a):Connect(refresh) end
end

return LobbyController
