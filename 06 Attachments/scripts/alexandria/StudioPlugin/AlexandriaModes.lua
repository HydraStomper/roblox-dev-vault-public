--!strict
-- Alexandria Modes (Studio plugin, local): play-test any game mode from the Plugins tab, and switch modes from inside
-- the test the way players do (lobby cards, BACK TO LOBBY). A button sets Workspace's "Mode" attribute (PlaceConfig
-- reads it in Studio) and starts a play test. When LobbyService ends that test with { mode }, a new test starts in it.
-- Install: copy this file to ~/Documents/Roblox/Plugins (Mac) or %LOCALAPPDATA%\Roblox\Plugins (Windows).
local RunService = game:GetService("RunService")
if not RunService:IsEdit() then return end -- only the editing window gets the buttons
local StudioTestService = game:GetService("StudioTestService")

local MODES = {
	{ mode = "Lobby", label = "LOBBY", tip = "The lobby with the four mode cards" },
	{ mode = "FreeRoam", label = "TAXI", tip = "Free roam: drive the taxi" },
	{ mode = "Bike", label = "BIKE", tip = "Sea Road Dash on the bike" },
	{ mode = "Checkpoint", label = "OFFICER", tip = "Checkpoint: be the officer" },
	{ mode = "Racing", label = "RACING", tip = "Racing: the five circuits" },
}

local toolbar = plugin:CreateToolbar("Alexandria Modes")
local running = false

local function play(mode: string)
	workspace:SetAttribute("Mode", mode)
	if running then return end
	running = true
	while true do
		local ok, result = pcall(function()
			return StudioTestService:ExecutePlayModeAsync({ alexandriaModes = true })
		end)
		-- the game ended the test asking for another mode: go straight into it
		if ok and type(result) == "table" and type(result.mode) == "string" then
			workspace:SetAttribute("Mode", result.mode)
		else
			break
		end
	end
	running = false
end

for _, m in MODES do
	local b = toolbar:CreateButton(m.label, m.tip, "", m.label)
	b.ClickableWhenViewportHidden = true
	b.Click:Connect(function()
		b:SetActive(false)
		task.spawn(play, m.mode)
	end)
end
