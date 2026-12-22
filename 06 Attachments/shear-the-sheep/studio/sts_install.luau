-- sts_install.luau: writes the game source into the open place. Only changed sources are written. Run S.install("run") or S.install("lobby").
local S = _G.STS
local HS = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local SPS = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")

local RUN_ONLY = { RunManager = 1, FlockServer = 1, ShearServer = 1, WoolServer = 1, EconomyServer = 1, WagonServer = 1, MegaServer = 1, WorldServer = 1,
	FlockClient = 1, ShearClient = 1, WoolClient = 1, HudUI = 1, PopupsUI = 1, BarnClient = 1, ScreensRun = 1, GuideClient = 1, WagonClient = 1, WorldClient = 1, CutsceneClient = 1, ViewmodelClient = 1, ObjectiveServer = 1, LiftServer = 1, LiftClient = 1 }
local LOBBY_ONLY = { LobbyServer = 1, BoardsServer = 1, LobbyUI = 1 }

local function folderAt(parent, parts)
	local f = parent
	for _, n in parts do
		local c = f:FindFirstChild(n)
		if not c then
			c = Instance.new("Folder")
			c.Name = n
			c.Parent = f
		end
		f = c
	end
	return f
end

function S.install(place)
	local list = HS:JSONDecode(S.get("game/manifest.json"))
	local changed = 0
	local seen = {}
	for _, it in list do
		local segs = string.split(it.path, "/")
		local file = segs[#segs]
		local name, kind = string.match(file, "^(.-)%.(%a+)%.luau$")
		if not name then name, kind = string.match(file, "^(.-)%.luau$"), "module" end
		local skip = (place == "lobby" and RUN_ONLY[name]) or (place == "run" and LOBBY_ONLY[name])
		local parent, class
		if not skip then
			if segs[1] == "shared" then
				local sub = {}
				for i = 2, #segs - 1 do table.insert(sub, segs[i]) end
				parent = folderAt(RS, { "Shared", table.unpack(sub) })
				class = "ModuleScript"
			elseif segs[1] == "server" then
				if kind == "server" then
					parent, class = SSS, "Script"
				else
					parent, class = folderAt(SSS, { segs[2] }), "ModuleScript"
				end
			elseif segs[1] == "client" then
				if kind == "client" then
					local box = folderAt(SPS, { "Sts" })
					parent, class = box, "LocalScript"
				else
					parent, class = folderAt(SPS, { "Sts", "Controllers" }), "ModuleScript"
				end
			end
			local src = S.get(it.file)
			local s = parent:FindFirstChild(name)
			if s and s.ClassName ~= class then
				s:Destroy()
				s = nil
			end
			if not s then
				s = Instance.new(class)
				s.Name = name
				s.Parent = parent
			end
			if s.Source ~= src then
				s.Source = src
				changed += 1
			end
			seen[s] = true
		end
	end
	for _, root in { SSS:FindFirstChild("Services"), SPS:FindFirstChild("Sts") } do
		if root then
			for _, d in root:GetDescendants() do
				if d:IsA("LuaSourceContainer") and not seen[d] then d:Destroy() end
			end
		end
	end
	return "installed " .. #list .. " files, changed " .. changed
end

return "STS install ready"
