--!strict
-- PlaceConfig: which game mode this server runs, and how players get to the other modes.
-- ONE place holds every mode. The server's Main decides the mode when the server starts and stores it in the Workspace
-- attribute "Mode"; Main (server and client) then only starts the modules listed for that mode in MODULES (a module
-- not listed runs in every mode). How the mode is decided (Main.server, PlaceConfig.pick):
--   a public server of the root place          -> "FreeRoam" (a new player drives at once; Roblox's Join works here)
--   a reserved server made by LobbyService      -> the mode in the first player's teleport data
-- "Lobby" is kept only as a fallback (a Studio test with Mode = "Lobby", or a Lobby place set in PLACES); players never
-- land there: the other modes are reached from Free Roam (MODES button, portal on the Raml Station square).
--   a place listed in PLACES for one mode       -> that mode (if the owner ever splits modes into their own places)
--   Studio                                      -> the Mode attribute set in Edit for a test, otherwise "FreeRoam"
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

export type Mode = "Lobby" | "FreeRoam" | "Bike" | "Checkpoint" | "Racing"

local PlaceConfig = {
	-- the root place (set Lobby to your own place id). The other modes have 0: they run in reserved servers of the root place.
	-- Put a place id here to give a mode its own place (a copy of this place) instead.
	PLACES = { Lobby = 0, FreeRoam = 0, Bike = 0, Checkpoint = 0, Racing = 0 } :: { [string]: number },
	NAMES = { Lobby = "Lobby", FreeRoam = "Free Roam", Bike = "Sea Road Dash", Checkpoint = "Checkpoint", Racing = "Racing" } :: { [string]: string },
	-- module name -> the modes it runs in (comma list)
	MODULES = {
		TaxiService = "FreeRoam", ShopService = "FreeRoam", TrickService = "FreeRoam",
		DailyService = "FreeRoam,Lobby", QuestService = "FreeRoam,Bike,Checkpoint,Racing", LeaderboardService = "FreeRoam,Lobby,Bike,Racing",
		TrafficService = "FreeRoam,Lobby,Bike",
		BikeService = "Bike", CheckpointService = "Checkpoint", RaceService = "Racing", TravelService = "FreeRoam",
		TaxiController = "FreeRoam", ShopController = "FreeRoam", TrickController = "FreeRoam", TutorialController = "FreeRoam",
		DailyController = "FreeRoam,Lobby", QuestController = "FreeRoam,Bike,Checkpoint,Racing", LeaderboardController = "FreeRoam,Lobby,Bike,Racing",
		TrafficController = "FreeRoam,Lobby,Bike", PhoneLightingController = "Lobby,FreeRoam,Bike,Checkpoint,Racing",
		BikeController = "Bike", CheckpointController = "Checkpoint", RaceController = "Racing",
		CityMapController = "FreeRoam",
		MonetizationService = "Lobby,FreeRoam,Bike,Checkpoint,Racing", StoreController = "Lobby,FreeRoam,Bike,Checkpoint,Racing",
		PaintService = "FreeRoam,Bike,Checkpoint,Racing", PaintController = "FreeRoam", RadioController = "FreeRoam,Bike,Checkpoint,Racing",
		ConvoyService = "FreeRoam",
		AmbientController = "FreeRoam,Bike",
		MusicDirector = "Lobby,Checkpoint,Racing",
	} :: { [string]: string },
}

function PlaceConfig.mode(): string
	local m = Workspace:GetAttribute("Mode")
	return if typeof(m) == "string" and m ~= "" then m else "FreeRoam"
end

-- SERVER, once at start (Main): decide this server's mode. May wait for the first player in a reserved server.
function PlaceConfig.pick(): string
	local preset = Workspace:GetAttribute("Mode")
	if RunService:IsStudio() then
		return if typeof(preset) == "string" and PlaceConfig.NAMES[preset] then preset else "FreeRoam"
	end
	for mode, id in PlaceConfig.PLACES do
		if id ~= 0 and id == game.PlaceId and mode ~= "Lobby" then return mode end
	end
	if game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0 then
		local Players = game:GetService("Players")
		local first = Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
		local data = first:GetJoinData().TeleportData
		local mode = if type(data) == "table" then (data :: any).mode else nil
		if type(mode) == "string" and PlaceConfig.NAMES[mode] and mode ~= "Lobby" then return mode end
		return "FreeRoam"
	end
	return "FreeRoam"
end

-- does the module with this name run in this server's mode?
function PlaceConfig.runs(name: string): boolean
	local list = PlaceConfig.MODULES[name]
	if not list then return true end
	local here = PlaceConfig.mode()
	for _, m in string.split(list, ",") do
		if m == here then return true end
	end
	return false
end

return PlaceConfig
