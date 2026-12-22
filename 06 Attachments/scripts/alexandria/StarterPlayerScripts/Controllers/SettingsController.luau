--!strict
-- SettingsController (client): the SETTINGS button (top right, under the radar) and its panel, in every mode.
-- Two switches the brief asks for: CAMERA EFFECTS (speed and turbo view changes, attribute CamFX) and SCREEN SHAKE
-- (attribute Shake). A switch changes at once on this screen and is saved on the server ("Settings" remote ->
-- PlayerData), so it is the same next time. Other scripts just read the player attributes.
-- Two sliders too: MUSIC (attribute MusicVol, Music group) and SOUND (SfxVol, SFX + UI + Ambient groups), 0..1 in
-- tenths. They change the volume while dragging and are saved when you let go ({ key, vol } on the same remote).
-- Outside the lobby the panel also has BACK TO LOBBY ("Lobby" remote -> LobbyService).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local UIKit = require(Shared:WaitForChild("UIKit"))
local PlaceConfig = require(Shared:WaitForChild("PlaceConfig"))
local C = UIKit.C

local SettingsController = {}
local player = Players.LocalPlayer
local SWITCHES = { { key = "camFx", attr = "CamFX", text = "CAMERA EFFECTS" }, { key = "shake", attr = "Shake", text = "SCREEN SHAKE" } }
local SLIDERS = {
	{ key = "musicVol", attr = "MusicVol", text = "MUSIC", groups = { "Music" } },
	{ key = "sfxVol", attr = "SfxVol", text = "SOUND", groups = { "SFX", "UI", "Ambient" } },
}

local function isPointer(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

function SettingsController.Start()
	local remote = Remotes.Get("Settings")
	local gui = UIKit.gui("Settings", 6)
	local panel = UIKit.panel(gui, "SETTINGS", 0.5, 0.78, 1.15)
	local UITheme = require(game:GetService("ReplicatedStorage").Shared.UITheme)
	local open = UITheme.rail("⚙", "SET", UITheme.c.navy3, 10, function() UIKit.show(panel, not panel.frame.Visible) end)
	local buttons: { [string]: TextButton } = {}
	local fills: { [string]: Frame } = {}
	local tracks: { [string]: TextButton } = {}
	local function volume(s: { attr: string }): number
		local v = player:GetAttribute(s.attr)
		return if type(v) == "number" then v else 1
	end
	local function refresh()
		for _, s in SWITCHES do
			local on = player:GetAttribute(s.attr) ~= false
			UIKit.setButton(buttons[s.key], if on then "ON" else "OFF", if on then C.GREEN else C.GREY)
		end
		for _, s in SLIDERS do
			fills[s.key].Size = UDim2.fromScale(volume(s), 1)
			for _, g in s.groups do UIKit.sounds:SetGroupVolume(g, volume(s)) end
		end
	end
	for i, s in SWITCHES do
		local y = 0.19 + (i - 1) * 0.13
		UIKit.label(panel.frame, { Text = s.text, Position = UDim2.fromScale(0.07, y), Size = UDim2.fromScale(0.5, 0.1), TextXAlignment = Enum.TextXAlignment.Left })
		buttons[s.key] = UIKit.button(panel.frame, "ON", 0.66, y - 0.01, 0.27, 0.12, C.GREEN, function()
			local on = not (player:GetAttribute(s.attr) ~= false)
			player:SetAttribute(s.attr, on) -- at once on this screen; the server saves it and sends it back
			remote:FireServer({ key = s.key, on = on })
			refresh()
		end)
		player:GetAttributeChangedSignal(s.attr):Connect(refresh)
	end
	-- sliders: press or touch the bar, drag, let go (one save per drag; the server allows one message per 0.2 s)
	local dragging: any = nil
	local function setFrom(s: any, x: number)
		local track = tracks[s.key]
		local t = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		player:SetAttribute(s.attr, math.round(t * 10) / 10)
	end
	for i, s in SLIDERS do
		local y = 0.46 + (i - 1) * 0.12
		UIKit.label(panel.frame, { Text = s.text, Position = UDim2.fromScale(0.07, y), Size = UDim2.fromScale(0.3, 0.1), TextXAlignment = Enum.TextXAlignment.Left })
		local track = Instance.new("TextButton")
		track.Text = ""
		track.AutoButtonColor = false
		track.BackgroundColor3 = C.GREY
		track.Position = UDim2.fromScale(0.4, y + 0.015)
		track.Size = UDim2.fromScale(0.53, 0.07)
		track.Parent = panel.frame
		UIKit.round(track, 0.5)
		local fill = Instance.new("Frame")
		fill.BackgroundColor3 = C.GREEN
		fill.BorderSizePixel = 0
		fill.Size = UDim2.fromScale(1, 1)
		fill.Parent = track
		UIKit.round(fill, 0.5)
		tracks[s.key] = track
		fills[s.key] = fill
		track.InputBegan:Connect(function(input: InputObject)
			if isPointer(input) then dragging = s; setFrom(s, input.Position.X) end
		end)
		player:GetAttributeChangedSignal(s.attr):Connect(refresh)
	end
	UserInputService.InputChanged:Connect(function(input: InputObject)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			setFrom(dragging, input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if not dragging or not isPointer(input) then return end
		local s = dragging
		dragging = nil
		remote:FireServer({ key = s.key, vol = volume(s) })
		UIKit.sounds:Play("UIClick") -- hear the new level
	end)
	local hint = UIKit.label(panel.frame, { Text = "Turn these off if moving pictures make you feel funny.", Position = UDim2.fromScale(0.07, 0.70),
		Size = UDim2.fromScale(0.86, 0.1), TextColor3 = Color3.fromRGB(190, 200, 230) })
	if PlaceConfig.mode() ~= "Lobby" and PlaceConfig.mode() ~= "FreeRoam" then -- Free Roam is the hub now (MODES button)
		local lobby = Remotes.Get("Lobby")
		local back = UIKit.button(panel.frame, "BACK TO TAXI", 0.2, 0.82, 0.6, 0.14, C.YEL, function()
			lobby:FireServer({ mode = "Lobby" })
		end)
		UIKit.darkText(back)
		lobby.OnClientEvent:Connect(function(msg: any)
			if type(msg) ~= "table" then return end
			hint.TextColor3 = if msg.type == "Going" then C.GREEN else C.ORANGE
			hint.Text = if msg.type == "Going" then "Off to the taxi..."
				elseif msg.why == "studio" then "In Studio, start the test from the MODES buttons (Plugins tab)."
				else "Could not get there. Try again!"
		end)
	end
	refresh()
	_ = open
end

return SettingsController
