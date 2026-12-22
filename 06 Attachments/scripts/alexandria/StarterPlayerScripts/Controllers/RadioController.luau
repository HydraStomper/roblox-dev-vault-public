--!strict
-- RadioController (client, driving modes): a small RADIO button in the vehicle HUD while the player sits in a
-- vehicle. Tap: CHILL -> UPBEAT -> BALADI -> OFF -> CHILL. Music plays only while driving, low (Shared.SoundIds
-- RadioChill / RadioUpbeat / RadioBaladi, Music group), crossfades (SoundKit.PlayMusic) and dips to half under coin
-- and reward sounds. Saved with the other settings ("Settings" remote -> PlayerData): radio = on/off, radioUp =
-- upbeat station, radioBal = Baladi station. Silent while the player attribute MusicLock is set (MusicDirector).
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local UIKit = require(Shared:WaitForChild("UIKit"))
local SoundIds = require(Shared:WaitForChild("SoundIds"))
local C = UIKit.C

local RadioController = {}
local player = Players.LocalPlayer
local DUCK = { [SoundIds.Coin.id] = true, [SoundIds.Purchase.id] = true, [SoundIds.Fanfare.id] = true,
	[SoundIds.LevelUp.id] = true, [SoundIds.Milestone.id] = true }

local function station(): string?
	if player:GetAttribute("Radio") == false then return nil end
	if player:GetAttribute("RadioBal") == true then return "RadioBaladi" end
	return if player:GetAttribute("RadioUp") == true then "RadioUpbeat" else "RadioChill"
end

local LABELS = { RadioChill = "RADIO: CHILL", RadioUpbeat = "RADIO: UPBEAT", RadioBaladi = "RADIO: BALADI" }

function RadioController.Start()
	local remote = Remotes.Get("Settings")
	local gui = UIKit.gui("Radio", 3)
	local seated = false
	local playing: string? = nil
	local button: TextButton
	local function update()
		local now = station()
		button.Visible = seated
		UIKit.setButton(button, if now then LABELS[now] else "RADIO: OFF", if now then C.TEAL else C.GREY)
		-- MusicLock: a race or the checkpoint shift has its own music (MusicDirector); the radio waits
		local want = if seated and not player:GetAttribute("MusicLock") then now else nil
		if want ~= playing then
			playing = want
			UIKit.sounds:PlayMusic(want)
		end
	end
	local function set(key: string, attr: string, on: boolean, delay: number)
		if (player:GetAttribute(attr) ~= false) == on then return end
		player:SetAttribute(attr, on) -- at once here; the server saves it and sends it back
		task.delay(delay, function() remote:FireServer({ key = key, on = on }) end) -- the Settings remote allows one message per 0.2 s
	end
	button = UIKit.button(require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("UITheme")).hudZone("BLR"), "RADIO", 0, 0, 0, 0, C.TEAL, function()
		local now = station()
		if now == "RadioChill" then set("radioUp", "RadioUp", true, 0)
		elseif now == "RadioUpbeat" then set("radioBal", "RadioBal", true, 0)
		elseif now then set("radio", "Radio", false, 0); set("radioBal", "RadioBal", false, 0.3)
		else set("radio", "Radio", true, 0); set("radioUp", "RadioUp", false, 0.3) end
		update()
	end)
	button.Size = UDim2.fromOffset(100, 24)
	button.Visible = false
	for _, attr in { "Radio", "RadioUp", "RadioBal", "MusicLock" } do player:GetAttributeChangedSignal(attr):Connect(update) end
	local function watch(char: Model)
		local hum = char:WaitForChild("Humanoid", 10) :: Humanoid?
		if not hum then return end
		hum:GetPropertyChangedSignal("SeatPart"):Connect(function()
			seated = hum.SeatPart ~= nil and hum.SeatPart:IsA("VehicleSeat")
			update()
		end)
		seated = false
		update()
	end
	player.CharacterAdded:Connect(watch)
	if player.Character then task.spawn(watch, player.Character) end
	-- coin and reward sounds play over the radio: the music dips to half for a moment (the Music slider is untouched)
	SoundService.DescendantAdded:Connect(function(d: Instance)
		if not playing or not d:IsA("Sound") or not DUCK[d.SoundId] then return end
		UIKit.sounds:Duck(0.5, 1.2)
	end)
end

return RadioController
