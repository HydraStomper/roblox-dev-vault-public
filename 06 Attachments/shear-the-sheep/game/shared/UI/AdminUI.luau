--!strict
-- AdminUI: the owner's panel. It is built here from pieces of the game's own windows, and only on the accounts in Config.Admins, so nobody else even has it.
-- The crown button sits beside Settings, big enough for a phone. The server checks every press (AdminServer). Tabs keep it short.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Kit = require(script.Parent.Kit)

local AdminUI = {}

local player = Players.LocalPlayer
local W, H = 1320, 900 -- the window's size on the 1920x1080 canvas
local COLS = 3
local BTN_W, BTN_H, GAP = 420, 88, 10
local TOP = 318
local FLY_SPEED = 90

local target = player
local boxes: { [string]: TextBox } = {}

local function send(action: string, a: any?, b: any?)
	Remotes.Get("AdminAsk"):FireServer(action, target.UserId, a, b)
end

local function box(key: string): string
	local b = boxes[key]
	return if b then b.Text else ""
end

local function button(parent: Instance, template: Instance, name: string, x: number, y: number, w: number, h: number, text: string, pal: string, fn: (() -> ())?): any
	local b = Instance.new("TextButton")
	b.Name = name
	b.Text = ""
	b.AutoButtonColor = false
	b.BackgroundTransparency = 1
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = UDim2.fromScale((x + w / 2) / W, (y + h / 2) / H)
	b.Size = UDim2.fromScale(w / W, h / H)
	for _, c in template:GetChildren() do c:Clone().Parent = b end
	local s = Instance.new("UIScale")
	s.Name = "Press"
	s.Parent = b
	b.Parent = parent
	Kit.Restyle(b, pal, text)
	if fn then Kit.Press(b, fn) end
	return b
end

local function textBox(parent: Instance, key: string, x: number, y: number, w: number, h: number, hint: string): TextBox
	local t = boxes[key]
	if t then return t end
	local made = Instance.new("TextBox")
	made.Name = key .. "Box"
	made.AnchorPoint = Vector2.new(0.5, 0.5)
	made.Position = UDim2.fromScale((x + w / 2) / W, (y + h / 2) / H)
	made.Size = UDim2.fromScale(w / W, h / H)
	made.BackgroundColor3 = Color3.new(0, 0, 0)
	made.BackgroundTransparency = 0.45
	made.BorderSizePixel = 0
	made.ClearTextOnFocus = false
	made.PlaceholderText = hint
	made.PlaceholderColor3 = Color3.fromRGB(190, 190, 190)
	made.Text = ""
	made.TextColor3 = Color3.new(1, 1, 1)
	made.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Bold)
	made.TextScaled = true
	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize = 30
	c.Parent = made
	made.Parent = parent
	boxes[key] = made
	return made
end

-- ---- fly and noclip run on the admin's own character
local function movement()
	local conn: RBXScriptConnection? = nil
	local stepped: RBXScriptConnection? = nil
	local function setFly(on: boolean)
		if conn then
			conn:Disconnect()
			conn = nil
		end
		local char = player.Character
		local r = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local old = r and r:FindFirstChild("AdminMove")
		if old then old:Destroy() end
		local older = r and r:FindFirstChild("AdminAtt")
		if older then older:Destroy() end
		if not r or not hum then return end
		hum.PlatformStand = on
		if not on then return end
		local a = Instance.new("Attachment")
		a.Name = "AdminAtt"
		a.Parent = r
		local lv = Instance.new("LinearVelocity")
		lv.Name = "AdminMove"
		lv.Attachment0 = a
		lv.RelativeTo = Enum.ActuatorRelativeTo.World
		lv.MaxForce = math.huge
		lv.VectorVelocity = Vector3.zero
		lv.Parent = r
		conn = RunService.RenderStepped:Connect(function()
			local cam = workspace.CurrentCamera
			local move = hum.MoveDirection
			local look, right = cam.CFrame.LookVector, cam.CFrame.RightVector
			local flat = Vector3.new(look.X, 0, look.Z)
			if flat.Magnitude < 0.05 then flat = Vector3.new(0, 0, -1) end
			flat = flat.Unit
			local v = look * move:Dot(flat) + right * move:Dot(right)
			if UserInputService:IsKeyDown(Enum.KeyCode.E) then v += Vector3.yAxis end
			if UserInputService:IsKeyDown(Enum.KeyCode.Q) then v -= Vector3.yAxis end
			lv.VectorVelocity = v * FLY_SPEED
			r.AssemblyAngularVelocity = Vector3.zero
		end)
	end
	local function setClip(on: boolean)
		if stepped then
			stepped:Disconnect()
			stepped = nil
		end
		if on then
			stepped = RunService.Stepped:Connect(function()
				local char = player.Character
				if char then
					for _, p in char:GetDescendants() do
						if p:IsA("BasePart") then p.CanCollide = false end
					end
				end
			end)
		end
	end
	player:GetAttributeChangedSignal("AdminFly"):Connect(function() setFly(player:GetAttribute("AdminFly") == true) end)
	player:GetAttributeChangedSignal("AdminNoclip"):Connect(function() setClip(player:GetAttribute("AdminNoclip") == true) end)
	player.CharacterAdded:Connect(function()
		task.wait(0.5)
		setFly(player:GetAttribute("AdminFly") == true)
	end)
end

-- ---- watching someone: an ordinary third-person camera on them
local function watch(userId: number)
	local cam = workspace.CurrentCamera
	if userId == 0 then
		local inRun = ReplicatedStorage:FindFirstChild("RunState") ~= nil
		player.CameraMinZoomDistance = 0.5
		player.CameraMaxZoomDistance = if inRun then 0.5 else 60
		player.CameraMode = if inRun then Enum.CameraMode.LockFirstPerson else Enum.CameraMode.Classic
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then cam.CameraSubject = hum end
		return
	end
	local other = Players:GetPlayerByUserId(userId)
	local hum = other and other.Character and other.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		player.CameraMode = Enum.CameraMode.Classic
		player.CameraMaxZoomDistance = 40
		player.CameraMinZoomDistance = 14
		cam.CameraSubject = hum
	end
end

-- ---- replay: a see-through copy of the player walks their path, four times as fast
local replayStop: (() -> ())? = nil

local function ghostOf(id: number): Model
	local other = Players:GetPlayerByUserId(id)
	local char = other and other.Character
	local m: Model
	if char then
		local was = char.Archivable
		char.Archivable = true
		m = char:Clone()
		char.Archivable = was
	else
		m = Instance.new("Model")
		local p = Instance.new("Part")
		p.Name = "HumanoidRootPart"
		p.Size = Vector3.new(4, 6, 2)
		p.Parent = m
		m.PrimaryPart = p
	end
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.Transparency = math.max(d.Transparency, 0.45)
		elseif d:IsA("Script") or d:IsA("LocalScript") or d:IsA("Humanoid") then
			d:Destroy()
		end
	end
	local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then m.PrimaryPart = root end
	m.Name = "ReplayGhost"
	m.Parent = workspace
	return m
end

local function playReplay(d: any, status: TextLabel)
	if replayStop then replayStop() end
	local cam = workspace.CurrentCamera
	local s, ev = d.s, d.ev
	local ghost = ghostOf(d.id)
	local t0, t1 = s[1][1], s[#s][1]
	local speed = 4
	local start = os.clock()
	local i, e = 1, 1
	local back = cam.CameraType
	cam.CameraType = Enum.CameraType.Scriptable
	local conn: RBXScriptConnection
	local function stop()
		replayStop = nil
		conn:Disconnect()
		ghost:Destroy()
		cam.CameraType = back
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then cam.CameraSubject = hum end
		status.Text = ""
	end
	replayStop = stop
	local streamAt = 0
	conn = RunService.RenderStepped:Connect(function()
		local t = t0 + (os.clock() - start) * speed
		if t >= t1 then
			stop()
			return
		end
		while s[i + 1] and s[i + 1][1] < t do i += 1 end
		local a, b = s[i], s[i + 1] or s[i]
		local k = math.clamp((t - a[1]) / math.max(b[1] - a[1], 0.01), 0, 1)
		local pos = Vector3.new(a[2], a[3], a[4]):Lerp(Vector3.new(b[2], b[3], b[4]), k)
		local cf = CFrame.new(pos) * CFrame.Angles(0, b[5], 0)
		ghost:PivotTo(cf)
		cam.CFrame = CFrame.lookAt(pos + cf.LookVector * -16 + Vector3.new(0, 9, 0), pos)
		while ev[e] and ev[e][1] < t do
			status.Text = d.name .. ": " .. ev[e][2]
			e += 1
		end
		if os.clock() > streamAt then
			streamAt = os.clock() + 2
			task.spawn(function() pcall(function() player:RequestStreamAroundAsync(pos, 1) end) end)
		end
	end)
end

-- ---- the tabs. One entry: a box { "box", key, hint }, a button { label, colour, function }, or false for an empty cell. run = true entries are run only.
local function tabs(place: string): { any }
	local inRun = place == "run"
	local function amountOf(sign: number, action: string)
		return function() send(action, sign * (tonumber(box("amount")) or 0)) end
	end
	local list: { any } = {
		{ "Player", {
			{ "box", "amount", "Amount, like 1000" }, inRun and { "+ Coins", "green", amountOf(1, "coins") } or false, inRun and { "- Coins", "red", amountOf(-1, "coins") } or false,
			false, { "+ Gems", "purple", amountOf(1, "gems") }, { "- Gems", "red", amountOf(-1, "gems") },
			{ "box", "item", "Item or class id" }, inRun and { "Give Item", "green", function() send("give", box("item")) end } or false, inRun and { "Take Item", "red", function() send("take", box("item")) end } or false,
			{ "Set Class", "magenta", function() send("class", box("item")) end }, { "All Cosmetics", "magenta", function() send("cosmetics") end }, { "All Passes", "magenta", function() send("passes") end },
			{ "Replay Tutorial", "cyan", function() send("tutorial") end }, { "Reset Rewards", "cyan", function() send("rewards") end }, { "Player Info", "gray", function() send("info") end },
		} },
		{ "Moderate", {
			{ "box", "who", "Name or id, blank = chosen" }, { "box", "mins", "Minutes, 0 = for good" }, { "box", "why", "Reason" },
			{ "Ban", "red", function() send("ban", box("who"), box("mins") .. "|" .. box("why")) end }, { "Unban", "green", function() send("unban", box("who")) end }, { "Kick", "red", function() send("kick", box("why")) end },
			{ "box", "confirm", "Type RESET to reset everyone" }, { "Reset This Player", "red", function() send("reset") end }, { "Reset EVERYONE", "red", function() send("resetAll", box("confirm")) end },
		} },
	}
	if inRun then
		table.insert(list, { "Run", {
			{ "box", "field", "Field 1 to 8" }, { "Set Field", "orange", function() send("setField", box("field")) end }, { "Unlock All", "orange", function() send("setField", 8) end },
			{ "Open Next Gate", "orange", function() send("gate") end }, { "Last Field", "cyan", function() send("field", -1) end }, { "Next Field", "cyan", function() send("field", 1) end },
			{ "Shear This Field", "orange", function() send("clear") end }, { "Best Gear", "green", function() send("gear") end }, { "Mega 10 Tufts Left", "orange", function() send("mega") end },
			{ "box", "sheep", "Sheep: 1-9 or id" }, { "box", "mut", "Mutation: name" }, { "Spawn Sheep", "green", function() send("spawnSheep", box("sheep"), box("mut")) end },
			{ "Mutate Nearest", "magenta", function() send("mutate", box("mut")) end }, { "Force End", "red", function() send("forceEnd") end }, { "Restart Run", "red", function() send("restart") end },
		} })
	end
	table.insert(list, { "Move", {
		{ "Go To Player", "cyan", function() send("tpTo") end }, { "Bring Player", "cyan", function() send("bring") end }, inRun and { "Fast Walk", "cyan", function() send("speed") end } or false,
		{ "Fly (E up, Q down)", "green", function() send("fly") end }, { "Noclip", "green", function() send("noclip") end }, false,
		{ "Spectate", "orange", function() send("spectate") end }, { "Stop Spectating", "gray", function() send("unspectate") end }, false,
		{ "box", "minutes", "Replay minutes, like 2" }, { "Replay", "orange", function() send("replay", box("minutes")) end }, { "Stop Replay", "gray", function() if replayStop then replayStop() end end },
	} })
	table.insert(list, { "Server", {
		{ "box", "say", "Message to everyone" }, { "Tell This Server", "orange", function() send("announce", box("say"), "here") end }, { "Tell All Servers", "orange", function() send("announce", box("say"), "all") end },
		{ "box", "clock", "Time 0-24, blank = normal" }, { "Set Time", "cyan", function() send("time", box("clock")) end }, { "Refresh Servers", "green", function() send("servers") end },
	} })
	table.insert(list, { "Log", {} })
	return list
end

function AdminUI.Start(place: string, hud: any)
	if Config.Admins[player.UserId] ~= true then return end
	-- the panel is the Shop's window with its contents taken out, so it matches every other window
	local gui = Kit.Gui("RobuxStore"):Clone()
	gui.Name = "AdminPanel"
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")
	local win = (gui :: any).Canvas.Window
	for _, c in win:GetChildren() do
		if c.Name ~= "Body" and c.Name ~= "TitleBar" and not c:IsA("UIScale") then c:Destroy() end
	end
	Kit.Set(win.TitleBar.TitleLabel, "Admin")
	Kit.Closer("AdminPanel")
	local template = Kit.Canvas("Notifications"):WaitForChild("Template")

	-- who the buttons act on: you, unless you step to someone else
	local nameBox: any
	local function showTarget()
		Kit.Set(nameBox.Label, target.Name)
	end
	local function step(by: number)
		local list = Players:GetPlayers()
		local i = table.find(list, target) or 1
		target = list[(i - 1 + by) % #list + 1]
		showTarget()
	end
	button(win, template, "PrevButton", 16, 112, 120, 90, "<", "gray", function() step(-1) end)
	nameBox = button(win, template, "PlayerName", 146, 112, 1028, 90, player.Name, "gray")
	button(win, template, "NextButton", 1184, 112, 120, 90, ">", "gray", function() step(1) end)
	Players.PlayerRemoving:Connect(function(p)
		if p == target then
			target = player
			showTarget()
		end
	end)

	local status = Instance.new("TextLabel")
	status.Name = "StatusLabel"
	status.AnchorPoint = Vector2.new(0.5, 0.5)
	status.Position = UDim2.fromScale(0.5, 868 / H)
	status.Size = UDim2.fromScale(0.96, 40 / H)
	status.BackgroundTransparency = 1
	status.TextColor3 = Color3.new(1, 1, 1)
	status.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Bold)
	status.TextScaled = true
	status.Text = ""
	status.Parent = win

	-- the tabs, each a page of buttons
	local list = tabs(place)
	local pages: { Frame } = {}
	local tabButtons: { any } = {}
	local function show(n: number)
		for i, p in pages do
			p.Visible = i == n
			Kit.Restyle(tabButtons[i], if i == n then "orange" else "gray", list[i][1])
		end
	end
	local tabW = (W - 32 - (#list - 1) * GAP) / #list
	for i, tab in list do
		tabButtons[i] = button(win, template, "Tab" .. tab[1], 16 + (i - 1) * (tabW + GAP), 212, tabW, 90, tab[1], "gray", function() show(i) end)
		local page = Instance.new("Frame")
		page.Name = "Page" .. tab[1]
		page.BackgroundTransparency = 1
		page.Size = UDim2.fromScale(1, 1)
		page.Parent = win
		pages[i] = page
		for n, row in tab[2] do
			local col, line = (n - 1) % COLS, (n - 1) // COLS
			local x, y = 20 + col * (BTN_W + GAP), TOP + line * (BTN_H + GAP)
			if row and row[1] == "box" then
				textBox(page, row[2], x, y, BTN_W, BTN_H, row[3])
			elseif row then
				button(page, template, "Action" .. n, x, y, BTN_W, BTN_H, row[1], row[2], row[3])
			end
		end
	end

	-- the server list and the log both draw into a scrolling list
	local function rowsFrame(page: Frame, y: number, h: number): ScrollingFrame
		local s = Instance.new("ScrollingFrame")
		s.Name = "Rows"
		s.BackgroundColor3 = Color3.new(0, 0, 0)
		s.BackgroundTransparency = 0.6
		s.BorderSizePixel = 0
		s.AnchorPoint = Vector2.new(0.5, 0.5)
		s.Position = UDim2.fromScale(0.5, (y + h / 2) / H)
		s.Size = UDim2.fromScale(0.96, h / H)
		s.AutomaticCanvasSize = Enum.AutomaticSize.Y
		s.CanvasSize = UDim2.new()
		s.ScrollBarThickness = 8
		s.Parent = page
		local l = Instance.new("UIListLayout")
		l.Padding = UDim.new(0, 2)
		l.Parent = s
		return s
	end
	local function logLine(parent: Instance, text: string)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.new(1, -12, 0, 26)
		t.TextColor3 = Color3.new(1, 1, 1)
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Medium)
		t.TextSize = 18
		t.TextTruncate = Enum.TextTruncate.AtEnd
		t.Text = text
		t.Parent = parent
	end
	local function clear(s: Instance)
		for _, c in s:GetChildren() do
			if not c:IsA("UIListLayout") then c:Destroy() end
		end
	end
	local serverPage: Frame?, logPage: Frame? = nil, nil
	for i, tab in list do
		if tab[1] == "Server" then serverPage = pages[i] end
		if tab[1] == "Log" then logPage = pages[i] end
	end
	local serverRows = rowsFrame(serverPage :: Frame, TOP + 2 * (BTN_H + GAP), 330)
	local logRows = rowsFrame(logPage :: Frame, TOP, 530)
	Kit.Press(tabButtons[#list], function()
		show(#list)
		send("logs")
	end)

	local replayLine: TextLabel? = nil
	Remotes.Get("AdminData").OnClientEvent:Connect(function(key, data)
		if key == "info" then
			status.Text = data
		elseif key == "spectate" then
			watch(data)
		elseif key == "replay" then
			Kit.Close("AdminPanel")
			playReplay(data, status)
			-- the panel is shut during a replay, so the words show on a small strip
			if not replayLine then
				local made = status:Clone()
				made.Name = "ReplayLine"
				made.Position = UDim2.fromScale(0.5, 0.92)
				made.Size = UDim2.fromScale(0.8, 0.04)
				made.Parent = Kit.Canvas("Notifications")
				replayLine = made
				status:GetPropertyChangedSignal("Text"):Connect(function() made.Text = status.Text end)
			end
		elseif key == "logs" then
			clear(logRows)
			for _, r in data do logLine(logRows, os.date("%m/%d %H:%M  ", r.at) .. r.text) end
		elseif key == "servers" then
			clear(serverRows)
			for _, r in data do
				local b = Instance.new("TextButton")
				b.Size = UDim2.new(1, -12, 0, 44)
				b.BackgroundColor3 = Color3.fromRGB(40, 120, 60)
				b.BorderSizePixel = 0
				b.TextColor3 = Color3.new(1, 1, 1)
				b.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Bold)
				b.TextSize = 22
				b.Text = "Join: Field " .. r.field .. " (" .. r.pct .. "%), " .. r.players .. " players"
				b.Parent = serverRows
				b.Activated:Connect(function() send("join", r.code) end)
			end
			if #data == 0 then logLine(serverRows, "No run servers are going right now") end
		end
	end)
	movement()
	show(1)

	-- the crown, left of Settings
	local open = hud:WaitForChild("SettingsButton"):Clone()
	open.Name = "AdminButton"
	open.Position = open.Position - UDim2.fromScale(112 / 1920, 0)
	open.Parent = hud
	Kit.Restyle(open, "orange", "", "Crown")
	Kit.Press(open, function() Kit.Toggle("AdminPanel") end)
end

return AdminUI
