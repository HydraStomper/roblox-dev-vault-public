--!strict
-- AdminController (CLIENT): the owner's admin panel and chat commands. Built only on accounts the server marked
-- IsAdmin (Config.Admins); the server checks every action again (AdminService), so this gives nobody anything.
--   Panel: the ADMIN button (top left, phone sized) or F8. Made from the game's own Settings window. Tabs PLAYER /
--   ME / MATCH / SERVER, a player picker (< name >), an AMOUNT box and a TEXT box, a button per command, a result line.
--   Chat: "/a" opens the panel; "/a help" lists commands; "/a <command> [player] [amount or text]", e.g.
--   "/a coins 5000", "/a level bob 20", "/a sword frost thorn", "/a announce Hello!", "/a fly".
--   Fly (WASD + Space / Ctrl, follows the camera), noclip and spectate run here; the server allows the movement.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TextChatService = game:GetService("TextChatService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local UI = script.Parent.Parent:WaitForChild("UI")
local UIAnim = require(UI:WaitForChild("UIAnim"))

local AdminController = {}

local player = Players.LocalPlayer
local GOLD = Color3.fromRGB(201, 164, 92)
local CREAM = Color3.fromRGB(239, 227, 200)
local DARK = Color3.fromRGB(34, 28, 24)
local FLY_SPEED = 70

-- arg kinds: "" none, "n" amount, "t" text, "wn" text (weapon) + amount, "nt" amount + text
type Cmd = { id: string, label: string, args: string, hint: string? }
local TABS: { { name: string, cmds: { Cmd } } } = {
	{ name = "PLAYER", cmds = {
		{ id = "info", label = "INFO", args = "" },
		{ id = "coins", label = "+ COINS", args = "n", hint = "amount (minus takes)" },
		{ id = "gems", label = "+ GEMS", args = "n", hint = "amount" },
		{ id = "spins", label = "+ LUCKY SPINS", args = "n", hint = "amount" },
		{ id = "pass", label = "PASS ON/OFF", args = "t", hint = "vip or coins" },
		{ id = "xp", label = "+ XP", args = "n", hint = "amount" },
		{ id = "level", label = "SET LEVEL", args = "n", hint = "level" },
		{ id = "wins", label = "+ WINS", args = "n", hint = "amount" },
		{ id = "allswords", label = "ALL SWORDS", args = "" },
		{ id = "sword", label = "GIVE SWORD", args = "t", hint = "sword name" },
		{ id = "takesword", label = "TAKE SWORD", args = "t", hint = "sword name or all" },
		{ id = "allarmor", label = "ALL ARMOR", args = "" },
		{ id = "mastery", label = "+ MASTERY", args = "wn", hint = "weapon (or all) + amount" },
		{ id = "maxmastery", label = "MAX MASTERY", args = "" },
		{ id = "freespin", label = "FREE SPIN", args = "" },
		{ id = "daily", label = "DAILY NOW", args = "n", hint = "day 1-7 (empty = next)" },
		{ id = "crate", label = "FREE CRATE", args = "n", hint = "1 wood, 2 knight, 3 royal" },
		{ id = "weapon", label = "GIVE WEAPON", args = "t", hint = "weapon (slot 3)" },
		{ id = "items", label = "FULL BAG", args = "" },
		{ id = "heal", label = "HEAL", args = "" },
		{ id = "kill", label = "KNOCK OUT", args = "" },
		{ id = "god", label = "GOD MODE", args = "" },
		{ id = "tpto", label = "GO TO", args = "" },
		{ id = "bring", label = "BRING", args = "" },
		{ id = "spectate", label = "WATCH", args = "" },
		{ id = "kick", label = "KICK", args = "t", hint = "reason" },
		{ id = "ban", label = "BAN", args = "nt", hint = "days (0 = forever) + reason" },
		{ id = "unban", label = "UNBAN", args = "t", hint = "user id" },
		{ id = "reset", label = "RESET DATA", args = "t", hint = "type RESET" },
	} },
	{ name = "ME", cmds = {
		{ id = "fly", label = "FLY", args = "" },
		{ id = "noclip", label = "NOCLIP", args = "" },
		{ id = "speed", label = "WALK SPEED", args = "n", hint = "speed (0 = normal)" },
		{ id = "jump", label = "JUMP HEIGHT", args = "n", hint = "height (0 = normal)" },
		{ id = "god", label = "GOD MODE", args = "" },
		{ id = "heal", label = "HEAL", args = "" },
		{ id = "unstuck", label = "TO LOBBY", args = "" },
		{ id = "spectate", label = "STOP WATCHING", args = "" },
	} },
	{ name = "MATCH", cmds = {
		{ id = "start", label = "START NOW", args = "" },
		{ id = "end", label = "END NOW", args = "" },
		{ id = "scale", label = "CLOCK SPEED", args = "n", hint = "x speed (1 = normal)" },
		{ id = "skip", label = "SKIP TIME", args = "n", hint = "seconds" },
		{ id = "zone", label = "NEXT ZONE", args = "" },
		{ id = "drop", label = "SUPPLY DROP", args = "" },
		{ id = "bots", label = "ADD BOTS", args = "n", hint = "how many" },
		{ id = "clearbots", label = "REMOVE BOTS", args = "" },
		{ id = "freezebots", label = "FREEZE BOTS", args = "" },
		{ id = "botskill", label = "BOT SKILL", args = "t", hint = "easy / decent / good / mix" },
		{ id = "botlooks", label = "BOT LOOKS", args = "" },
		{ id = "botlist", label = "BOT LIST", args = "" },
	} },
	{ name = "SERVER", cmds = {
		{ id = "announce", label = "ANNOUNCE", args = "t", hint = "message" },
		{ id = "global", label = "ALL SERVERS", args = "t", hint = "message" },
		{ id = "servers", label = "SERVER LIST", args = "" },
		{ id = "logs", label = "LOGS", args = "" },
		{ id = "shutdown", label = "CLOSE SERVER", args = "t", hint = "type SHUTDOWN" },
	} },
}
local SELF_ONLY = { fly = true, noclip = true, speed = true, jump = true, unstuck = true, start = true, ["end"] = true, scale = true, skip = true,
	zone = true, drop = true, bots = true, clearbots = true, freezebots = true, botskill = true, botlooks = true, botlist = true, announce = true, global = true, servers = true, logs = true, shutdown = true }

local adminRemote: RemoteEvent
local gui: ScreenGui? = nil
local window: GuiObject? = nil
local status: TextLabel? = nil
local resultBox: ScrollingFrame? = nil
local amountBox: TextBox? = nil
local textBox: TextBox? = nil
local targetLabel: TextLabel? = nil
local target: Player = player
local currentTab = 1
local connections: { RBXScriptConnection } = {}

local function corner(p: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(r, 0)
	c.Parent = p
end
local function stroke(p: Instance, color: Color3, t: number)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = t
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = p
end
local function label(parent: Instance, text: string, pos: UDim2, size: UDim2, color: Color3?, font: Enum.Font?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = pos
	l.Size = size
	l.Font = font or Enum.Font.GothamBold
	l.TextScaled = true
	l.TextColor3 = color or CREAM
	l.Text = text
	l.Parent = parent
	return l
end

local function send(id: string, a: any, b: any)
	local t = if SELF_ONLY[id] then player else target
	adminRemote:FireServer(id, t.UserId, a, b)
end

-- the AMOUNT / TEXT boxes into arguments, by the command's kind
local function argsFor(cmd: Cmd): (any, any)
	local amount = if amountBox then amountBox.Text else ""
	local text = if textBox then textBox.Text else ""
	if cmd.args == "n" then return (if amount ~= "" then amount else nil), nil end
	if cmd.args == "t" then return text, nil end
	if cmd.args == "wn" then return (if text ~= "" then text else "all"), (if amount ~= "" then amount else nil) end
	if cmd.args == "nt" then return amount, text end
	return nil, nil
end

local function showResult(lines: { string })
	local box = resultBox
	if not box then return end
	box:ClearAllChildren()
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 2)
	layout.Parent = box
	for i, line in lines do
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.new(1, -8, 0, 20)
		l.AutomaticSize = Enum.AutomaticSize.Y
		l.TextWrapped = true
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.Font = Enum.Font.Gotham
		l.TextSize = 15
		l.TextColor3 = CREAM
		l.Text = line
		l.LayoutOrder = i
		l.Parent = box
	end
	box.Visible = true
end

local function drawTarget()
	if targetLabel then targetLabel.Text = (if target == player then "ME: " else "") .. target.DisplayName .. "  (@" .. target.Name .. ")" end
end

local function cycleTarget(step: number)
	local list = Players:GetPlayers()
	table.sort(list, function(a, b) return a.Name:lower() < b.Name:lower() end)
	local i = table.find(list, target) or 1
	target = list[(i - 1 + step) % #list + 1] or player
	drawTarget()
end

local buildTab: (number) -> ()

local function build()
	local pg = player:WaitForChild("PlayerGui")
	local settings = pg:WaitForChild("Settings", 20)
	local source = settings and settings:FindFirstChild("SettingsWindow", true)
	local g = Instance.new("ScreenGui")
	g.Name = "AdminPanel"
	g.ResetOnSpawn = false
	g.IgnoreGuiInset = true
	g.DisplayOrder = 60
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Enabled = false
	local w: GuiObject
	if source and source:IsA("GuiObject") then
		-- the game's own window chrome (back, gold frame, crest, title, close)
		w = source:Clone()
		for _, c in w:GetChildren() do
			if c.Name == "SettingsList" or c.Name:match("^DoneButton") or c:GetAttribute("ShadowFor") == "DoneButton" then c:Destroy() end
		end
		local title = w:FindFirstChild("SettingsWindowTitle", true)
		if title and title:IsA("TextLabel") then title.Text = "ADMIN" end
		w.AnchorPoint = Vector2.new(0.5, 0.5)
		w.Position = UDim2.fromScale(0.5, 0.5)
		w.Size = UDim2.fromScale(0.62, 0.86)
		w.Visible = true
		for _, d in w:GetDescendants() do
			if d:IsA("UIScale") then d.Scale = d:GetAttribute("Base") or 1 end
		end
	else
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(0.5, 0.5)
		f.Size = UDim2.fromScale(0.62, 0.86)
		f.BackgroundColor3 = DARK
		corner(f, 0.02)
		stroke(f, GOLD, 2)
		label(f, "ADMIN", UDim2.fromScale(0.04, 0.03), UDim2.fromScale(0.3, 0.06), GOLD, Enum.Font.Merriweather)
		w = f
	end
	w.Parent = g
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.AspectRatio = 1.35
	ratio.Parent = w
	local close = w:FindFirstChild("CloseButton", true)
	if close and close:IsA("GuiButton") then
		UIAnim.Button(close, function() AdminController.Toggle(false) end)
	end

	-- content area under the title
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.Position = UDim2.fromScale(0.04, 0.13)
	body.Size = UDim2.fromScale(0.92, 0.83)
	body.Parent = w

	-- tabs
	for i, tab in TABS do
		local b = Instance.new("TextButton")
		b.Name = "Tab" .. tab.name
		b.Text = ""
		b.AutoButtonColor = false
		b.BackgroundColor3 = DARK
		b.Position = UDim2.fromScale((i - 1) * 0.25, 0)
		b.Size = UDim2.fromScale(0.24, 0.07)
		corner(b, 0.15)
		stroke(b, GOLD, 1.5)
		label(b, tab.name, UDim2.fromScale(0.05, 0.2), UDim2.fromScale(0.9, 0.6), GOLD, Enum.Font.Merriweather)
		b.Parent = body
		UIAnim.Button(b, function() buildTab(i) end)
	end

	-- target row: < player >  and ME
	local row = Instance.new("Frame")
	row.Name = "TargetRow"
	row.BackgroundColor3 = Color3.fromRGB(24, 20, 17)
	row.Position = UDim2.fromScale(0, 0.09)
	row.Size = UDim2.fromScale(1, 0.07)
	corner(row, 0.2)
	stroke(row, GOLD, 1)
	row.Parent = body
	local function arrow(text: string, x: number, fn: () -> ())
		local b = Instance.new("TextButton")
		b.Text = text
		b.Font = Enum.Font.GothamBlack
		b.TextScaled = true
		b.TextColor3 = GOLD
		b.BackgroundTransparency = 1
		b.Position = UDim2.fromScale(x, 0.1)
		b.Size = UDim2.fromScale(0.08, 0.8)
		b.Parent = row
		UIAnim.Button(b, fn)
	end
	arrow("<", 0.01, function() cycleTarget(-1) end)
	arrow(">", 0.73, function() cycleTarget(1) end)
	targetLabel = label(row, "", UDim2.fromScale(0.1, 0.18), UDim2.fromScale(0.62, 0.64))
	local me = Instance.new("TextButton")
	me.Text = "ME"
	me.Font = Enum.Font.GothamBlack
	me.TextScaled = true
	me.TextColor3 = DARK
	me.BackgroundColor3 = GOLD
	me.Position = UDim2.fromScale(0.83, 0.15)
	me.Size = UDim2.fromScale(0.15, 0.7)
	corner(me, 0.25)
	me.Parent = row
	UIAnim.Button(me, function()
		target = player
		drawTarget()
	end)
	drawTarget()

	-- the two input boxes
	local function inputBox(name: string, placeholder: string, x: number, width: number): TextBox
		local b = Instance.new("TextBox")
		b.Name = name
		b.PlaceholderText = placeholder
		b.PlaceholderColor3 = Color3.fromRGB(150, 135, 110)
		b.Text = ""
		b.ClearTextOnFocus = false
		b.Font = Enum.Font.GothamBold
		b.TextScaled = true
		b.TextColor3 = CREAM
		b.BackgroundColor3 = Color3.fromRGB(24, 20, 17)
		b.Position = UDim2.fromScale(x, 0.18)
		b.Size = UDim2.fromScale(width, 0.065)
		corner(b, 0.2)
		stroke(b, GOLD, 1)
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0.03, 0)
		pad.PaddingTop = UDim.new(0.15, 0)
		pad.PaddingBottom = UDim.new(0.15, 0)
		pad.Parent = b
		b.Parent = body
		return b
	end
	amountBox = inputBox("Amount", "AMOUNT", 0, 0.28)
	textBox = inputBox("Text", "TEXT (name, reason, message...)", 0.3, 0.7)

	-- the command buttons
	local grid = Instance.new("ScrollingFrame")
	grid.Name = "Commands"
	grid.BackgroundTransparency = 1
	grid.BorderSizePixel = 0
	grid.Position = UDim2.fromScale(0, 0.27)
	grid.Size = UDim2.fromScale(1, 0.5)
	grid.CanvasSize = UDim2.new()
	grid.AutomaticCanvasSize = Enum.AutomaticSize.Y
	grid.ScrollBarThickness = 6
	grid.ScrollBarImageColor3 = GOLD
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.new(0.235, 0, 0, 44)
	layout.CellPadding = UDim2.new(0.012, 0, 0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid
	grid.Parent = body

	-- result line and result list (info, logs, servers)
	status = label(body, "Pick a player, then a command.", UDim2.fromScale(0, 0.79), UDim2.fromScale(1, 0.05), GOLD)
	local res = Instance.new("ScrollingFrame")
	res.Name = "Result"
	res.BackgroundColor3 = Color3.fromRGB(24, 20, 17)
	res.BackgroundTransparency = 0.1
	res.BorderSizePixel = 0
	res.Position = UDim2.fromScale(0, 0.85)
	res.Size = UDim2.fromScale(1, 0.15)
	res.CanvasSize = UDim2.new()
	res.AutomaticCanvasSize = Enum.AutomaticSize.Y
	res.ScrollBarThickness = 6
	res.ScrollBarImageColor3 = GOLD
	corner(res, 0.05)
	res.Parent = body
	resultBox = res

	-- the ADMIN button (phone sized), always on screen for admins
	local toggle = Instance.new("TextButton")
	toggle.Name = "AdminButton"
	toggle.Text = "ADMIN"
	toggle.Font = Enum.Font.Merriweather
	toggle.TextScaled = true
	toggle.TextColor3 = DARK
	toggle.BackgroundColor3 = GOLD
	toggle.AnchorPoint = Vector2.new(0, 0)
	toggle.Position = UDim2.new(0.215, 0, 0.025, 0)
	toggle.Size = UDim2.new(0.07, 0, 0.055, 0)
	corner(toggle, 0.25)
	stroke(toggle, Color3.fromRGB(90, 60, 25), 2)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.18, 0)
	pad.PaddingBottom = UDim.new(0.18, 0)
	pad.Parent = toggle
	local buttonGui = Instance.new("ScreenGui")
	buttonGui.Name = "AdminButton"
	buttonGui.ResetOnSpawn = false
	buttonGui.IgnoreGuiInset = true
	buttonGui.DisplayOrder = 59
	toggle.Parent = buttonGui
	buttonGui.Parent = pg
	UIAnim.Button(toggle, function() AdminController.Toggle() end)

	g.Parent = pg
	gui = g
	window = w
	buildTab(1)
end

buildTab = function(index: number)
	currentTab = index
	local w = window
	if not w then return end
	local body = w:FindFirstChild("Body")
	local grid = body and body:FindFirstChild("Commands")
	if not (body and grid) then return end
	for i, tab in TABS do
		local b = body:FindFirstChild("Tab" .. tab.name)
		if b and b:IsA("TextButton") then
			b.BackgroundColor3 = if i == index then GOLD else DARK
			local l = b:FindFirstChildWhichIsA("TextLabel")
			if l then l.TextColor3 = if i == index then DARK else GOLD end
		end
	end
	for _, c in grid:GetChildren() do
		if c:IsA("GuiButton") then c:Destroy() end
	end
	local row = body:FindFirstChild("TargetRow")
	if row and row:IsA("GuiObject") then row.Visible = TABS[index].name == "PLAYER" end
	for i, cmd in TABS[index].cmds do
		local b = Instance.new("TextButton")
		b.Name = cmd.id
		b.Text = ""
		b.AutoButtonColor = false
		b.BackgroundColor3 = Color3.fromRGB(122, 32, 30)
		b.LayoutOrder = i
		corner(b, 0.18)
		stroke(b, GOLD, 1)
		local l = label(b, cmd.label, UDim2.fromScale(0.06, 0.22), UDim2.fromScale(0.88, 0.56), CREAM, Enum.Font.Merriweather)
		l.Name = "Label"
		b.Parent = grid
		UIAnim.Button(b, function()
			local a, bb = argsFor(cmd)
			if status then status.Text = "..." end
			send(cmd.id, a, bb)
		end)
		b.MouseEnter:Connect(function()
			if status and cmd.hint then status.Text = cmd.label .. ": " .. cmd.hint end
		end)
	end
	UIAnim.Pop(grid :: GuiObject, 0, 0.96)
end

function AdminController.Toggle(on: boolean?)
	local g = gui
	local w = window
	if not (g and w) then return end
	local show = if on == nil then not g.Enabled else on
	if show then
		g.Enabled = true
		UIAnim.WindowIn(w)
	else
		UIAnim.WindowOut(w, function() g.Enabled = false end)
		task.delay(0.6, function() if g.Enabled and show == false then g.Enabled = false end end)
	end
end

------------------------------------------------------------------------------------------------
-- fly, noclip, spectate (the server switched the anti-cheat off for this player first)
------------------------------------------------------------------------------------------------
local flyConn: RBXScriptConnection? = nil
local flyParts: { Instance } = {}
local function setFly(on: boolean)
	if flyConn then flyConn:Disconnect() flyConn = nil end
	for _, p in flyParts do p:Destroy() end
	table.clear(flyParts)
	local ch = player.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not (root and root:IsA("BasePart") and hum) then return end
	hum.PlatformStand = on
	if not on then return end
	local att = Instance.new("Attachment")
	att.Parent = root
	local lv = Instance.new("LinearVelocity")
	lv.Attachment0 = att
	lv.MaxForce = math.huge
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	lv.VectorVelocity = Vector3.zero
	lv.Parent = root
	local ao = Instance.new("AlignOrientation")
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = att
	ao.MaxTorque = math.huge
	ao.Responsiveness = 40
	ao.Parent = root
	table.insert(flyParts, att)
	table.insert(flyParts, lv)
	table.insert(flyParts, ao)
	flyConn = RunService.RenderStepped:Connect(function()
		local cam = workspace.CurrentCamera
		local move = hum.MoveDirection
		local look = cam.CFrame.LookVector
		local v = move
		-- forward follows where the camera looks, so you can fly up and down by looking
		if move.Magnitude > 0.05 then
			local flatLook = (look * Vector3.new(1, 0, 1)).Unit
			local along = move:Dot(flatLook)
			v = move - flatLook * along + look * along
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.Space) then v += Vector3.yAxis end
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then v -= Vector3.yAxis end
		lv.VectorVelocity = if v.Magnitude > 0.01 then v.Unit * FLY_SPEED else Vector3.zero
		ao.CFrame = CFrame.lookAt(Vector3.zero, look * Vector3.new(1, 0, 1) + Vector3.new(0, 0.001, 0))
	end)
end

local clipConn: RBXScriptConnection? = nil
local function setNoclip(on: boolean)
	if clipConn then clipConn:Disconnect() clipConn = nil end
	if not on then
		local ch = player.Character
		if ch then
			for _, p in ch:GetChildren() do
				if p:IsA("BasePart") and (p.Name == "UpperTorso" or p.Name == "LowerTorso" or p.Name == "HumanoidRootPart" or p.Name == "Head") then p.CanCollide = true end
			end
		end
		return
	end
	clipConn = RunService.Stepped:Connect(function()
		local ch = player.Character
		if not ch then return end
		for _, p in ch:GetDescendants() do
			if p:IsA("BasePart") then p.CanCollide = false end
		end
	end)
end

local function spectate(userId: number)
	local cam = workspace.CurrentCamera
	local who = if userId ~= 0 then Players:GetPlayerByUserId(userId) else player
	local ch = who and who.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if hum then cam.CameraSubject = hum end
end

------------------------------------------------------------------------------------------------
-- chat: /a <command> [player] [amount or text]
------------------------------------------------------------------------------------------------
local function findCmd(id: string): Cmd?
	for _, tab in TABS do
		for _, c in tab.cmds do
			if c.id == id or c.label:lower():gsub("%s", "") == id then return c end
		end
	end
	return nil
end

local function playerNamed(text: string): Player?
	local t = text:lower()
	if t == "me" then return player end
	for _, p in Players:GetPlayers() do
		if p.Name:lower():sub(1, #t) == t or p.DisplayName:lower():sub(1, #t) == t then return p end
	end
	return nil
end

local function onChat(text: string)
	local words = string.split(text, " ")
	table.remove(words, 1) -- "/a"
	local id = (words[1] or ""):lower()
	if id == "" then
		AdminController.Toggle(true)
		return
	end
	if id == "help" then
		local lines = {}
		for _, tab in TABS do
			local ids = {}
			for _, c in tab.cmds do table.insert(ids, c.id) end
			table.insert(lines, tab.name .. ": " .. table.concat(ids, ", "))
		end
		table.insert(lines, "Use: /a <command> [player] [amount or text]")
		AdminController.Toggle(true)
		showResult(lines)
		return
	end
	local cmd = findCmd(id)
	if not cmd then
		AdminController.Toggle(true)
		if status then status.Text = "No command " .. id .. " (try /a help)" end
		return
	end
	table.remove(words, 1)
	local who = player
	if not SELF_ONLY[cmd.id] and words[1] then
		local p = playerNamed(words[1])
		if p and (cmd.args == "" or #words > 1 or tonumber(words[1]) == nil) then
			who = p
			table.remove(words, 1)
		end
	end
	local a, b: any = nil, nil
	if cmd.args == "n" then
		a = words[1]
	elseif cmd.args == "t" then
		a = table.concat(words, " ")
	elseif cmd.args == "wn" then
		local last = words[#words]
		if last and tonumber(last) then
			b = table.remove(words)
		end
		a = if #words > 0 then table.concat(words, " ") else "all"
	elseif cmd.args == "nt" then
		a = table.remove(words, 1)
		b = table.concat(words, " ")
	end
	local t = if SELF_ONLY[cmd.id] then player else who
	adminRemote:FireServer(cmd.id, t.UserId, a, b)
end

local function setupChat()
	local ok = pcall(function()
		local c = Instance.new("TextChatCommand")
		c.Name = "AdminCommand"
		c.PrimaryAlias = "/a"
		c.SecondaryAlias = "/admin"
		c.Parent = TextChatService
		c.Triggered:Connect(function(_source: TextSource, text: string)
			onChat(text)
		end)
	end)
	if not ok then warn("[Admin] chat commands are off (TextChatService)") end
end

local function enable()
	if gui then return end
	adminRemote = Remotes.Get("Admin")
	build()
	setupChat()
	Remotes.Get("AdminData").OnClientEvent:Connect(function(kind: string, data: any)
		if kind == "Done" or kind == "Info" then
			if status then status.Text = tostring(data) end
			if kind == "Info" then showResult({ tostring(data) }) end
			if not (gui and gui.Enabled) then
				-- a chat command with the panel shut: say it at the top
				local Popups = require(UI:WaitForChild("Popups"))
				Popups.Note("ADMIN", tostring(data))
			end
		elseif kind == "Logs" and type(data) == "table" then
			local lines = {}
			for _, row in data do
				if type(row) == "table" then
					table.insert(lines, os.date("%d %b %H:%M", row.at or 0) .. "  " .. tostring(row.text))
				end
			end
			showResult(if #lines > 0 then lines else { "No log yet" })
		elseif kind == "Servers" and type(data) == "table" then
			local box = resultBox
			if not box then return end
			showResult({})
			for i, row in data do
				local b = Instance.new("TextButton")
				b.Size = UDim2.new(1, -8, 0, 26)
				b.LayoutOrder = i
				b.Font = Enum.Font.GothamBold
				b.TextSize = 15
				b.TextXAlignment = Enum.TextXAlignment.Left
				b.TextColor3 = if row.here then Color3.fromRGB(150, 150, 150) else CREAM
				b.BackgroundTransparency = 1
				b.Text = string.format("%s  %d players  %s  %s", tostring(row.id):sub(1, 8), row.players or 0, tostring(row.state), if row.here then "(you are here)" else "JOIN >")
				b.Parent = box
				if not row.here then
					b.Activated:Connect(function() adminRemote:FireServer("join", player.UserId, row.id) end)
				end
			end
		elseif kind == "Fly" then
			setFly(data == true)
		elseif kind == "Noclip" then
			setNoclip(data == true)
		elseif kind == "Spectate" then
			spectate(tonumber(data) or 0)
		end
	end)
	table.insert(connections, UserInputService.InputBegan:Connect(function(input: InputObject, typing: boolean)
		if typing then return end
		if input.KeyCode == Enum.KeyCode.F8 then AdminController.Toggle() end
	end))
	-- fly and noclip come back after a respawn
	player.CharacterAdded:Connect(function()
		task.wait(0.5)
		if player:GetAttribute("AdminFly") == true then setFly(true) end
		if player:GetAttribute("AdminNoclip") == true then setNoclip(true) end
	end)
	Players.PlayerRemoving:Connect(function(p)
		if p == target then
			target = player
			drawTarget()
		end
	end)
end

function AdminController.Start()
	if player:GetAttribute("IsAdmin") == true then
		enable()
	else
		player:GetAttributeChangedSignal("IsAdmin"):Connect(function()
			if player:GetAttribute("IsAdmin") == true then enable() end
		end)
	end
end

return AdminController
