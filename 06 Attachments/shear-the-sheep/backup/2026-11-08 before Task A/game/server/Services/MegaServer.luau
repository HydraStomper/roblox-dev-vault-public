--!strict
-- MegaServer: the Mega Ram's lap and climbing body, and the end of the run. Owner, Update 2: there is no Farmer. Shearing the ram bald ends the run.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local RunManager = require(script.Parent.RunManager)
local Flock = require(script.Parent.FlockServer)

local Mega = {}

local LAP_STOP = 120 -- the ram waits while the party is this close, so they can climb
local VAULT_AFTER = 3 -- seconds of the ram's celebration before the Vault cutscene
local FINISH_AFTER = 13 -- the Vault cutscene has played by then, and the Game Complete screen comes up
local body: Model

-- The ram is solid, so nobody walks through it. Owner, Update 3: no invisible ramps. A lift is how you get up.
local function buildBody(pos: Vector3, yaw: number)
	body = Instance.new("Model")
	body.Name = "MegaBody"
	local tmpl = ReplicatedStorage.Assets.Sheep.Sheep_MegaRam :: Model
	local e = tmpl:GetExtentsSize()
	local w, h, l = e.X * 0.72, e.Y * 0.72, e.Z * 0.62
	local function part(class: string, name: string, size: Vector3, cf: CFrame)
		local p = Instance.new(class) :: BasePart
		p.Name = name
		p.Size = size
		p.CFrame = cf
		p.Anchored = true
		p.Transparency = 1
		p.CanCollide = true
		p.CanTouch = false
		p.CanQuery = false
		p.Parent = body
		return p
	end
	part("Part", "Base", Vector3.new(w, h - 2, l), CFrame.new(0, (h - 2) / 2, 0))
	part("Part", "Back", Vector3.new(w, 2, l), CFrame.new(0, h - 1, 0))

	body.WorldPivot = CFrame.identity
	body.Parent = workspace
	body:PivotTo(CFrame.new(pos) * CFrame.Angles(0, yaw, 0))
end

local function lap()
	local mega = Flock.Sheep[Config.MegaId]
	local marks = (workspace.Farm.Pasture8_GoldenSummit:FindFirstChild("MegaLap") :: BasePart):GetChildren()
	table.sort(marks, function(a, b) return a.Name < b.Name end)
	local i = 1
	local pos = Vector3.new(mega.tx, mega.ty, mega.tz)
	local speed = Config.Sheep[mega.t].speed
	local yaw = 0
	mega.cfg:SetAttribute("H", yaw)
	buildBody(pos, yaw)
	local step = 0.25
	while mega.left > 0 do
		task.wait(step)
		local near = false
		for _, plr in Players:GetPlayers() do
			local r = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if r and (r.Position - pos).Magnitude < LAP_STOP then near = true end
		end
		if RunManager.IsOpen(8) and not near then
			local target = (marks[i] :: Attachment).WorldPosition
			local to = target - pos
			if to.Magnitude < speed * step + 0.1 then
				i = i % #marks + 1
			else
				pos += to.Unit * speed * step
				yaw = math.atan2(-to.X, -to.Z)
				mega.x, mega.y, mega.z, mega.tx, mega.ty, mega.tz = pos.X, pos.Y, pos.Z, pos.X, pos.Y, pos.Z
				mega.cfg:SetAttribute("X", pos.X)
				mega.cfg:SetAttribute("Y", pos.Y)
				mega.cfg:SetAttribute("Z", pos.Z)
				mega.cfg:SetAttribute("H", yaw)
				body:PivotTo(CFrame.new(pos) * CFrame.Angles(0, yaw, 0))
			end
		end
	end
end

-- The last tuft is off: celebrate, open the Wool Vault, then the Farm Complete screen.
function Mega.MegaDown(player: Player)
	RunManager.Run.megaDown = true
	local state = ReplicatedStorage:FindFirstChild("RunState") :: Configuration
	state:SetAttribute("MegaDown", true)
	Remotes.Get("MegaEvent"):FireAllClients("down")
	for _, plr in Players:GetPlayers() do
		require(script.Parent.ProgressionServer).Award(plr, "MegaRamDown")
	end
	if body then body:Destroy() end
	task.delay(VAULT_AFTER, function() Remotes.Get("MegaEvent"):FireAllClients("vault") end)
	task.delay(FINISH_AFTER, function() RunManager.Finish(player) end)
end

function Mega.Init() end

function Mega.Start()
	local function go()
		task.defer(function()
			while not Flock.Sheep[Config.MegaId] do task.wait(0.2) end
			local mega = Flock.Sheep[Config.MegaId]
			if mega.left > 0 then lap() end
			-- a continued run that stopped between the last tuft and the end screen still gets its ending
			if mega.left == 0 and not RunManager.Run.finished and not RunManager.Run.megaDown then Mega.MegaDown(Players:GetPlayers()[1]) end
		end)
	end
	if RunManager.Run.begun then go() else RunManager.Started:Connect(go) end
end

return Mega
