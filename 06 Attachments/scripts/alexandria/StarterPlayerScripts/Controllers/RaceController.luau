--!strict
-- RaceController (client, mode Racing): GREY BOX screens for practice against the clock.
--   Start card: the circuit (Shared.RaceCircuits: 4 on the sea road + Rainbow Road in the sky, 2026-11-14), 8 paint swatches (the same supercar and the same speed; only the look differs), best lap, a level
--   (EASY / MEDIUM / HARD), PRACTICE (against the clock) or RACE (3 laps against 3 bots, Phase 11).
--   Race: a position box (1st..4th) and the lap (1/3); the bots are drawn here from the server's progress snapshots
--   (Shared.RaceBots); touching one is a soft bump, never a crash. The podium card shows the order, prize and RACE AGAIN.
--   Countdown 3-2-1-GO. While racing: lap time and best at the top, the gate to go through next (it also glows
--   green in the world, on this screen only), big GAS / BRAKE / DRIFT / TURBO buttons, and QUIT.
--   A finished lap pops the time, coins and NEW BEST (confetti); the next lap starts at once.
--   The start gantry's five lamps light one by one during the countdown and all go out at GO (this screen only).
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local UIKit = require(Shared:WaitForChild("UIKit"))
local DriveInput = require(script.Parent:WaitForChild("DriveInput"))
local RaceBots = require(Shared:WaitForChild("RaceBots"))
local RaceCircuits = require(Shared:WaitForChild("RaceCircuits"))
local C = UIKit.C

local RaceController = {}
local player = Players.LocalPlayer
local LOOKS = {
	{ name = "SUNSET RED", color = Color3.fromRGB(220, 40, 40) }, { name = "OCEAN BLUE", color = Color3.fromRGB(30, 110, 230) },
	{ name = "LIME", color = Color3.fromRGB(120, 210, 40) }, { name = "GOLD", color = Color3.fromRGB(240, 190, 30) },
	{ name = "PEARL", color = Color3.fromRGB(240, 240, 245) }, { name = "MIDNIGHT", color = Color3.fromRGB(30, 34, 50) },
	{ name = "ORANGE", color = Color3.fromRGB(255, 130, 20) }, { name = "PINK", color = Color3.fromRGB(240, 90, 170) },
}
local GLOW, DIM = Color3.fromRGB(60, 230, 90), Color3.fromRGB(255, 205, 40)
-- shown prizes (placeholders; the server decides what is paid)
local LEVELS = {
	{ id = "EASY", color = C.GREEN, hint = "Prizes: 1st 40   2nd 25   3rd 15   4th 10" },
	{ id = "MEDIUM", color = C.ORANGE, hint = "Prizes: 1st 90   2nd 55   3rd 30   4th 10" },
	{ id = "HARD", color = C.RED, hint = "Prizes: 1st 160   2nd 100   3rd 55   4th 10" },
}
local ORD = { "1st", "2nd", "3rd", "4th" }
local MEDAL = { Color3.fromRGB(255, 205, 40), Color3.fromRGB(200, 205, 215), Color3.fromRGB(205, 130, 70), Color3.fromRGB(150, 160, 190) }
local BOT_UP, BOT_W, BOT_L, BOT_BUMP = 2.2, 9.3, 18.5, 0.8 -- car height over the road, car size, seconds between bumps

local ui: { [string]: any } = {}
local look = 1
local racing = false
local lapStart = 0
local nextGate = 0
local level = 1
local inRace = false
local gateTotal = 7 -- gates on the circuit being raced (the server says in Countdown)
local spaceSaved: { [Instance]: { [string]: any } }? = nil -- the city's lighting, kept while the space sky is up
local curLap = 0
local circuit = 1
local trackName = "RaceTrack1" -- the folder of the circuit being raced (the server names it RaceTrack<id>)
type CBot = { model: Model, path: RaceBots.Path, s: number, m: number, phase: number, bumped: number }
local cbots: { CBot } = {}
local botFolder: Folder? = nil

local function fmt(t: number): string
	return string.format("%d:%05.2f", t // 60, t % 60)
end

local function best(): number
	local b = player:GetAttribute(if circuit == 1 then "RaceBest" else "RaceBest" .. circuit)
	return if typeof(b) == "number" then b else 0
end

local function bestText(): string
	return if best() > 0 then "BEST " .. fmt(best()) else "BEST --"
end

-- the next gate glows green on this screen only
local function paintGates()
	local track = Workspace:FindFirstChild(trackName)
	if not track then return end
	for _, g in track:GetChildren() do
		local banner = g:FindFirstChild("Banner")
		if banner and banner:IsA("BasePart") then
			local on = racing and g.Name == "Gate" .. nextGate
			local base = banner:GetAttribute("BaseColor")
			banner.Color = if on then GLOW elseif typeof(base) == "Color3" then base else DIM
			banner.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
		end
	end
end

-- the start lamps on the gantry (Gate7), on this screen only: n lamps lit, the rest dark
local function lamps(n: number)
	local track = Workspace:FindFirstChild(trackName)
	local gantry = track and track:FindFirstChild("Gate7")
	if not gantry then return end
	for i = 1, 5 do
		local l = gantry:FindFirstChild("StartLamp" .. i)
		if l and l:IsA("BasePart") then l.Transparency = if i <= n then 0 else 1 end
	end
end

local function big(text: string, color: Color3, seconds: number)
	local l = ui.big :: TextLabel
	l.Text = text
	l.TextColor3 = color
	l.Visible = true
	UIKit.pop(ui.bigScale, 0.4)
	task.delay(seconds, function() if l.Text == text then l.Visible = false end end)
end

local function clearBots()
	cbots = {}
	if botFolder then botFolder:Destroy() end
	botFolder = nil
end

local function makeBots(msg: any)
	clearBots()
	local tpl = ReplicatedStorage:WaitForChild("RaceBotCar", 10)
	if not tpl then return end
	local folder = Instance.new("Folder")
	folder.Name = "RaceBots"
	folder.Parent = Workspace
	botFolder = folder
	for i, pd in msg.paths do
		local m = tpl:Clone() :: Model
		local paint = m:FindFirstChild("Paint")
		if paint and paint:IsA("BasePart") then paint.Color = msg.colors[i] end
		m.Parent = folder
		table.insert(cbots, { model = m, path = RaceBots.make(pd.pts, pd.turn), s = msg.grid[i], m = 0, phase = i * 2.1, bumped = 0 })
	end
end

local function setPlace(place: number, lap: number)
	ui.place.Text = ORD[place] or "4th"
	ui.place.TextColor3 = if place == 1 then C.GREEN else C.WHITE
	ui.lap.Text = "LAP " .. lap .. " / " .. RaceBots.LAPS
end

-- every frame: bots drive on from the last snapshot; a touch is a soft bump on the player's car
local function updateBots(dt: number)
	local hull = if DriveInput.driving then DriveInput.hull else nil
	for _, b in cbots do
		b.s += b.path.base * b.m * RaceBots.factor(b.path, b.s) * dt
		local cf = RaceBots.pose(b.path, b.s, math.sin(b.s / 60 + b.phase) * 1.2) + Vector3.yAxis * BOT_UP
		b.model:PivotTo(cf)
		if hull and os.clock() - b.bumped > BOT_BUMP then
			local rel = cf:PointToObjectSpace(hull.Position)
			if math.abs(rel.X) < BOT_W and math.abs(rel.Z) < BOT_L then
				b.bumped = os.clock()
				local v = hull.AssemblyLinearVelocity
				hull.AssemblyLinearVelocity = Vector3.new(v.X * 0.7, v.Y, v.Z * 0.7) + cf.RightVector * (if rel.X >= 0 then 14 else -14)
				UIKit.sounds:Play("Bonk", { at = hull })
			end
		end
	end
end

local function setRunUi(on: boolean)
	ui.top.Visible = on
	ui.posBox.Visible = on and inRace
	ui.pad.Visible = on
	ui.quit.Visible = on
end

-- Rainbow Road (a sky circuit): night in space on this player's screen only, put back when the run ends
local SPACE: { [string]: { [string]: any } } = {
	Lighting = { ClockTime = 0, Brightness = 1, Ambient = Color3.fromRGB(120, 110, 160), OutdoorAmbient = Color3.fromRGB(190, 180, 230),
		EnvironmentDiffuseScale = 0, EnvironmentSpecularScale = 0 },
	Atmosphere = { Density = 0, Haze = 0, Glare = 0 },
	Sky = { StarCount = 5000, CelestialBodiesShown = false, SkyboxBk = "", SkyboxDn = "", SkyboxFt = "", SkyboxLf = "", SkyboxRt = "", SkyboxUp = "" },
	CityGrade = { Enabled = false },
}
local function space(on: boolean)
	if on == (spaceSaved ~= nil) then return end
	if on then
		local saved: { [Instance]: { [string]: any } } = {}
		for name, props in SPACE do
			local inst: Instance? = if name == "Lighting" then Lighting else Lighting:FindFirstChild(name)
			if inst then
				local obj: any = inst
				saved[inst] = {}
				for k, v in props do
					saved[inst][k] = obj[k]
					obj[k] = v
				end
			end
		end
		spaceSaved = saved
	else
		for inst, props in spaceSaved :: { [Instance]: { [string]: any } } do
			local obj: any = inst
			for k, v in props do obj[k] = v end
		end
		spaceSaved = nil
	end
end

local function build()
	local gui = UIKit.gui("RaceHUD", 3)
	ui.gui = gui
	-- start card
	local start = UIKit.panel(gui, "RACING", 0.6, 0.9, 1.25)
	start.close.Visible = false
	ui.start = start
	ui.circuits = {}
	for i, c in RaceCircuits do
		local step = 0.9 / #RaceCircuits
		local b = UIKit.button(start.frame, c.short, 0.06 + (i - 1) * step, 0.155, step - 0.02, 0.08, C.NAVY2, function()
			circuit = i
			trackName = "RaceTrack" .. i
			ui.about.Text = c.about
			ui.startBest.Text = bestText()
			for j, o in ui.circuits do (o:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = if j == i then C.WHITE else C.BLK end
		end)
		table.insert(ui.circuits, b)
	end
	(ui.circuits[1]:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = C.WHITE
	ui.about = UIKit.label(start.frame, { Text = RaceCircuits[1].about, Position = UDim2.fromScale(0.06, 0.245), Size = UDim2.fromScale(0.88, 0.06),
		TextColor3 = C.YEL })
	ui.swatches = {}
	for i, l in LOOKS do
		local col = (i - 1) % 4
		local row = (i - 1) // 4
		local b = UIKit.button(start.frame, "", 0.08 + col * 0.22, 0.32 + row * 0.12, 0.18, 0.1, l.color, function()
			look = i
			ui.lookName.Text = l.name
			for j, s in ui.swatches do (s:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = if j == i then C.WHITE else C.BLK end
		end)
		table.insert(ui.swatches, b)
	end
	(ui.swatches[1]:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = C.WHITE
	ui.lookName = UIKit.label(start.frame, { Text = LOOKS[1].name, Position = UDim2.fromScale(0.06, 0.56), Size = UDim2.fromScale(0.5, 0.07), TextXAlignment = Enum.TextXAlignment.Left })
	ui.startBest = UIKit.label(start.frame, { Text = "BEST --", Position = UDim2.fromScale(0.5, 0.56), Size = UDim2.fromScale(0.44, 0.07), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C.YEL })
	ui.levels = {}
	for i, l in LEVELS do
		local b = UIKit.button(start.frame, l.id, 0.06 + (i - 1) * 0.32, 0.65, 0.3, 0.105, l.color, function()
			level = i
			ui.hint.Text = l.hint
			for j, o in ui.levels do (o:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = if j == i then C.WHITE else C.BLK end
		end)
		table.insert(ui.levels, b)
	end
	(ui.levels[1]:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = C.WHITE
	ui.hint = UIKit.label(start.frame, { Text = LEVELS[1].hint, Position = UDim2.fromScale(0.06, 0.775), Size = UDim2.fromScale(0.88, 0.07), TextColor3 = C.YEL })
	UIKit.button(start.frame, "PRACTICE", 0.06, 0.87, 0.4, 0.11, C.TEAL, function()
		UIKit.show(start, false)
		inRace = false
		Remotes.Get("Race"):FireServer({ action = "start", look = look, circuit = circuit })
	end)
	UIKit.button(start.frame, "RACE!", 0.54, 0.87, 0.4, 0.11, C.GREEN, function()
		UIKit.show(start, false)
		inRace = true
		Remotes.Get("Race"):FireServer({ action = "start", look = look, circuit = circuit, mode = "race", diff = LEVELS[level].id })
	end)
	-- podium card
	local pod = UIKit.panel(gui, "RACE OVER", 0.6, 0.88, 1.25)
	pod.close.Visible = false
	ui.pod = pod
	ui.podPlace = UIKit.label(pod.frame, { Text = "1st PLACE!", Position = UDim2.fromScale(0.06, 0.16), Size = UDim2.fromScale(0.88, 0.15), TextColor3 = C.YEL })
	ui.podRows = {}
	for i = 1, 4 do
		local fr = UIKit.box(pod.frame, 0.06, 0.33 + (i - 1) * 0.105, 0.88, 0.09, C.NAVY2)
		UIKit.round(fr, 0.25)
		UIKit.stroke(fr, C.BLK, 2)
		local rank = UIKit.label(fr, { Text = ORD[i], Position = UDim2.fromScale(0.03, 0.1), Size = UDim2.fromScale(0.25, 0.8), TextColor3 = MEDAL[i] })
		local name = UIKit.label(fr, { Text = "", Position = UDim2.fromScale(0.32, 0.1), Size = UDim2.fromScale(0.62, 0.8), TextXAlignment = Enum.TextXAlignment.Left })
		ui.podRows[i] = { frame = fr, name = name }
	end
	ui.podPrize = UIKit.label(pod.frame, { Text = "", Position = UDim2.fromScale(0.06, 0.76), Size = UDim2.fromScale(0.88, 0.09), TextColor3 = C.GREEN })
	UIKit.button(pod.frame, "RACE AGAIN", 0.06, 0.87, 0.5, 0.11, C.GREEN, function()
		UIKit.show(pod, false)
		inRace = true
		Remotes.Get("Race"):FireServer({ action = "start", look = look, circuit = circuit, mode = "race", diff = LEVELS[level].id })
	end)
	UIKit.button(pod.frame, "MENU", 0.6, 0.87, 0.34, 0.11, C.GREY, function()
		UIKit.show(pod, false)
		ui.showMenu()
	end)
	-- race HUD
	local top = UIKit.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.025), Size = UDim2.fromScale(0.34, 0.13),
		BackgroundColor3 = C.NAVY, BackgroundTransparency = 0.1, Visible = false }, gui)
	UIKit.round(top, 0.3)
	UIKit.stroke(top, C.YEL, 3)
	ui.top = top
	ui.time = UIKit.label(top, { Text = "0:00.00", Position = UDim2.fromScale(0.05, 0.05), Size = UDim2.fromScale(0.9, 0.55) })
	ui.sub = UIKit.label(top, { Text = "", Position = UDim2.fromScale(0.05, 0.62), Size = UDim2.fromScale(0.9, 0.32), TextColor3 = C.YEL })
	-- position and lap (race only), left of the timer, clear of QUIT and the right-hand buttons
	local pb = UIKit.new("Frame", { Position = UDim2.fromScale(0.14, 0.025), Size = UDim2.fromScale(0.17, 0.13),
		BackgroundColor3 = C.NAVY, BackgroundTransparency = 0.1, Visible = false }, gui)
	UIKit.round(pb, 0.3)
	UIKit.stroke(pb, C.YEL, 3)
	ui.posBox = pb
	ui.place = UIKit.label(pb, { Text = "1st", Position = UDim2.fromScale(0.05, 0.02), Size = UDim2.fromScale(0.9, 0.62) })
	ui.lap = UIKit.label(pb, { Text = "LAP 1 / 3", Position = UDim2.fromScale(0.05, 0.64), Size = UDim2.fromScale(0.9, 0.3), TextColor3 = C.YEL })
	local pad = UIKit.new("Frame", { Position = UDim2.fromScale(0.6, 0.42), Size = UDim2.fromScale(0.4, 0.58), BackgroundTransparency = 1, Visible = false }, gui)
	ui.pad = pad
	UIKit.holdButton(pad, "GAS", 0.78, 0.68, 0.46, C.GREEN, function(on) DriveInput.gas = on end)
	UIKit.holdButton(pad, "BRAKE", 0.44, 0.84, 0.3, C.RED, function(on) DriveInput.brake = on end)
	UIKit.holdButton(pad, "DRIFT", 0.18, 0.84, 0.26, C.TEAL, function(on) DriveInput.drift = on end)
	UIKit.holdButton(pad, "TURBO", 0.78, 0.28, 0.3, C.ORANGE, function(on) DriveInput.turbo = on end)
	ui.quit = UIKit.button(gui, "QUIT", 0.02, 0.16, 0.09, 0.055, C.GREY, function()
		Remotes.Get("Race"):FireServer({ action = "quit" })
	end)
	ui.quit.Visible = false
	ui.big = UIKit.label(gui, { Text = "", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.35), Size = UDim2.fromScale(0.5, 0.12), Visible = false, ZIndex = 9 })
	ui.bigScale = UIKit.new("UIScale", {}, ui.big)
end

local function showMenu()
	racing = false
	inRace = false
	clearBots()
	nextGate = 0
	DriveInput.gas = false; DriveInput.brake = false; DriveInput.drift = false; DriveInput.turbo = false
	setRunUi(false)
	paintGates()
	ui.startBest.Text = bestText()
	UIKit.show(ui.start, true)
end
ui.showMenu = showMenu

function RaceController.Start()
	build()
	local remote = Remotes.Get("Race")
	remote.OnClientEvent:Connect(function(msg: any)
		if type(msg) ~= "table" then return end
		if msg.type == "BotsInit" then
			inRace = true
			curLap = 0
			makeBots(msg)
			setPlace(1, 1)
		elseif msg.type == "Bots" then
			local now = Workspace:GetServerTimeNow()
			for i, b in cbots do
				local at = msg.s[i]
				b.s += (at + msg.m[i] * b.path.base * RaceBots.factor(b.path, at) * math.max(0, now - msg.t) - b.s) * 0.5
				b.m = msg.m[i]
			end
			setPlace(msg.place, msg.lap)
			if msg.lap ~= curLap then
				curLap = msg.lap
				if curLap > 1 then big(if curLap == RaceBots.LAPS then "FINAL LAP!" else "LAP " .. curLap, C.YEL, 1.5) end
			end
		elseif msg.type == "Finish" then
			space(false)
			racing = false
			nextGate = 0
			DriveInput.gas = false; DriveInput.brake = false; DriveInput.drift = false; DriveInput.turbo = false
			setRunUi(false)
			paintGates()
			clearBots()
			local good = msg.valid and msg.place == 1
			ui.podPlace.Text = if msg.place == 1 then "1st PLACE!" else ORD[msg.place] .. " PLACE"
			ui.podPlace.TextColor3 = MEDAL[msg.place]
			for i, r in ui.podRows do
				r.name.Text = msg.order[i] or ""
				r.frame.BackgroundColor3 = if msg.order[i] == "YOU" then C.TEAL else C.NAVY2
			end
			if msg.valid then
				ui.podPrize.Text = "+" .. msg.coins .. " coins" .. (if msg.bonus > 0 then "   +" .. msg.bonus .. " first win today!" else "")
				ui.podPrize.TextColor3 = C.GREEN
			else
				ui.podPrize.Text = if msg.reason == "admin" then "No prize: admin panel used" else "A lap was not counted: no prize"
				ui.podPrize.TextColor3 = C.YEL
			end
			UIKit.show(ui.pod, true)
			if good then
				UIKit.sounds:Play("Fanfare")
				UIKit.confetti(ui.gui)
			end
		elseif msg.type == "Countdown" then
			if type(msg.track) == "string" then trackName = msg.track end
			if type(msg.total) == "number" then gateTotal = msg.total end
			local c = RaceCircuits[msg.circuit]
			space(c ~= nil and c.sky == true)
			setRunUi(true)
			ui.time.Text = "0:00.00"
			ui.sub.Text = bestText()
			task.spawn(function()
				task.wait(0.5)
				for i = 3, 1, -1 do
					big(tostring(i), C.WHITE, 0.9)
					UIKit.sounds:Play("Notify")
					lamps(math.min(5, (4 - i) * 2 - 1)) -- 1, 3, 5 lamps lit
					task.wait(0.5)
					lamps(math.min(5, (4 - i) * 2))
					task.wait(0.5)
				end
			end)
		elseif msg.type == "Go" then
			racing = true
			lapStart = 0
			nextGate = gateTotal -- the start/finish gate
			big("GO!", C.GREEN, 0.9)
			lamps(0) -- lights out: go
			UIKit.sounds:Play("LevelUp")
			ui.sub.Text = "Drive through the START line   " .. bestText()
			paintGates()
		elseif msg.type == "Gate" then
			nextGate = msg.next
			if msg.lapStart and lapStart == 0 then lapStart = os.clock() end
			UIKit.sounds:Play("Pop")
			ui.sub.Text = "GATE " .. msg.next .. " / " .. msg.total .. "   " .. bestText()
			paintGates()
		elseif msg.type == "Lap" then
			lapStart = os.clock()
			big("LAP " .. fmt(msg.time) .. "  +" .. msg.coins, if msg.newBest then C.GREEN else C.YEL, 2.5)
			if msg.newBest then
				UIKit.sounds:Play("Fanfare")
				UIKit.confetti(ui.gui)
			else
				UIKit.sounds:Play("Coin")
			end
		elseif msg.type == "Rejected" then
			lapStart = os.clock()
			big("Lap not counted, try again!", C.YEL, 2.5)
		elseif msg.type == "Ended" then
			space(false)
			showMenu()
		end
	end)
	RunService.RenderStepped:Connect(function(dt: number)
		updateBots(dt)
		if racing and lapStart > 0 then ui.time.Text = fmt(os.clock() - lapStart) end
	end)
	-- far gates stream in later (StreamingEnabled): colour each one as it arrives
	local function watch(track: Instance)
		if track.Name:sub(1, 9) ~= "RaceTrack" then return end
		track.DescendantAdded:Connect(function(d: Instance)
			if d.Name == "Banner" then task.defer(paintGates) end
		end)
	end
	Workspace.ChildAdded:Connect(watch)
	for _, t in Workspace:GetChildren() do watch(t) end
	if not player:GetAttribute("DataLoaded") then player:GetAttributeChangedSignal("DataLoaded"):Wait() end
	showMenu()
end

return RaceController
