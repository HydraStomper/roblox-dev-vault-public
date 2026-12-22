--!strict
-- GuideClient: the one next goal of the run, always on the goal line at the top. A new player first does the tutorial, in the owner's six steps
-- (Update 5): 1 shear 20 wool, 2 sell it, 3 buy Steel Shears, 4 shear 20 wool, 5 sell it, 6 buy the Small Basket. A "TUTORIAL 2/6" badge shows it is on,
-- and nothing but the step in front of you works: other prompts are off on this screen, a Barn board shows only the step's item, and the server only lets
-- a full basket sell and only those two buys through (EconomyServer). The step is worked out fresh from what the player has. After it there are no arrows on
-- the floor, except two: a full basket points to the press, and a player who does nothing useful for Config.IdleHelp seconds gets the arrow to their next goal.
-- Goal positions come from RunState, because a phone streams far models out of memory.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Store = require(Shared:WaitForChild("Store"))
local IconMap = require(Shared:WaitForChild("IconMap"))
local UI = Shared:WaitForChild("UI")
local Kit = require(UI:WaitForChild("Kit"))
local GuideLine = require(UI:WaitForChild("GuideLine"))
local Fx = require(script.Parent.Fx)
local FlockClient = require(script.Parent.FlockClient)
local BarnClient = require(script.Parent.BarnClient)

local Guide = {}

local player = Players.LocalPlayer
local state: Instance
local pinged: number? = nil
local pingUntil = 0
local nudgeText: string? = nil
local nudgeUntil = 0
local hud: any
local hand: ImageLabel
local handTarget: any = nil     -- a GuiObject, or a Vector3 in the world
local learning = false          -- this player is in the tutorial
local shownText = ""
local lastAct = 0               -- the last useful thing this player did
local sheared = 0               -- sheep this player finished since joining
local STEPS = 6
local shownStep = 0             -- the tutorial step on the badge
local chip: any = nil           -- the "TUTORIAL 2/6" badge
local TUTORIAL_HIDES = { "ShopButton", "IndexButton", "GemBox", "FieldButton" }
local prompts: { [ProximityPrompt]: boolean } = {} -- every prompt in the world, to switch off what the tutorial step does not use
local switchedOff: { [ProximityPrompt]: boolean } = {}
local soldWithShears = false    -- a load was sold after the Steel Shears were bought (tutorial step 5 done)

local function mark(name: string): Vector3?
	return state:GetAttribute(name) :: Vector3?
end

local function acted()
	lastAct = os.clock()
end

local function nearestSheep(from: Vector3, p: number): any
	local best, bd = nil, math.huge
	for _, v in FlockClient.Views do
		if v.p == p and v.wool > 0 and v.id ~= Config.MegaId then
			local d = (v.pos - from).Magnitude
			if d < bd then best, bd = v, d end
		end
	end
	return best, bd
end

-- Owner, 2026-11-09: a player who has not sheared for a while sees the nearest sheep left in the field glow, outlined through walls.
local GLOWS = 3
local glows: { Highlight } = {}
local lastWool = 0
local function glowStep()
	local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local p = (state:GetAttribute("Pasture") or 1) :: number
	-- time in a window or a cutscene is not idle time
	if Kit.AnyOpen() or player:GetAttribute("InCutscene") == true or player:GetAttribute("KnockedOut") == true then lastWool = os.clock() end
	local on = r ~= nil and p < 8 and os.clock() - lastWool >= Config.IdleGlow and ((state:GetAttribute("Left" .. p) or 0) :: number) > 0
	local list = {}
	if on and r then
		for _, v in FlockClient.Views do
			if v.p == p and v.wool > 0 and v.id ~= Config.MegaId and (v.rig or v.lod) then
				v.glowD = (v.pos - r.Position).Magnitude
				table.insert(list, v)
			end
		end
		table.sort(list, function(a, b) return a.glowD < b.glowD end)
	end
	for i, h in glows do
		local v = list[i]
		local target = v and (if v.rig then v.rig.model else v.lod[1])
		if h.Adornee ~= target then h.Adornee = target end
		h.Enabled = target ~= nil
	end
end

local function say(text: string, icon: string?)
	if text ~= shownText then
		shownText = text
		Kit.Set(hud.GoalPill.GoalLabel, text)
		Kit.Pop(hud.GoalPill, 1.08)
	end
	hud.GoalPill.Icon.Image = IconMap[icon or "Exclamation"] or ""
end

local function showHud(on: boolean)
	for _, name in TUTORIAL_HIDES do
		local g = hud:FindFirstChild(name)
		if g then
			g.Visible = on
			if on then Kit.Pop(g, 1.2) end
		end
	end
end

-- Only the prompt the step needs works: the Field 1 Barn's shears board in step 3, its baskets board in step 6, nothing else (gates, the Gear Shed,
-- other boards). Switched off on this screen only, and switched back on when the tutorial ends.
local function onlyPrompt(board: string?)
	for pr in prompts do
		local barn = pr.Parent and pr.Parent.Parent
		local ok = board ~= nil and pr.Name == "BoardPrompt" and pr:GetAttribute("Board") == board and barn ~= nil and barn.Name == "Barn1"
		if not ok and pr.Enabled then
			pr.Enabled = false
			switchedOff[pr] = true
		elseif ok and switchedOff[pr] then
			pr.Enabled = true
			switchedOff[pr] = nil
		end
	end
end

local function setChip(text: string, pal: string)
	if not chip then return end
	Kit.Restyle(chip, pal, text)
	Kit.Pop(chip, 1.15)
end

local function finishTutorial(skipped: boolean)
	learning = false
	showHud(true)
	hud.SkipButton.Visible = false
	Remotes.Get("TutorialDone"):FireServer(skipped)
	hud:SetAttribute("Learning", false)
	handTarget = nil
	GuideLine.Set(nil)
	BarnClient.Only = nil
	for pr in switchedOff do
		if pr.Parent then pr.Enabled = true end
	end
	table.clear(switchedOff)
	if chip then
		if skipped then
			chip.Visible = false
		else
			setChip("TUTORIAL DONE!", "green")
			Fx.Sound("Fanfare")
			task.delay(2.5, function() if chip then chip.Visible = false end end)
		end
	end
	acted()
end

-- walk to the nearest sheep and shear it. The line keeps the wool count; the floor arrow shows the way while the sheep is far.
-- Task C (an 8-year-old with no help): the line says what to DO, in the device's own word, with the count after it
local function shearStep(r: BasePart, p: number, count: string)
	local v, d = nearestSheep(r.Position, p)
	if not v then return end
	local reach = (player:GetAttribute("Reach") or Config.Shear.range) :: number
	handTarget = nil
	if d < reach + 3 + Config.Sheep[v.t].scale * 3 then
		say((if Kit.IsPhone() then "Tap" else "Click") .. " the sheep to shear it! " .. count, "SteelShears")
		GuideLine.Set(nil)
	else
		say("Walk to a sheep: " .. count, "Player")
		GuideLine.Set(v.pos, 4 + Config.Sheep[v.t].scale * 4)
	end
end

local function sellStep()
	say("Walk onto the SELL pad", "Coin")
	handTarget = nil
	GuideLine.Set(mark("Press1"), 12)
end

-- the Barn, then the right board inside it
local function barnStep(r: BasePart, board: string, text: string, icon: string)
	handTarget = nil
	local barn = state:GetAttribute("BarnAt1") :: CFrame?
	local l = if barn then barn:PointToObjectSpace(r.Position) else Vector3.new(99, 0, 99)
	if math.abs(l.X) < 21 and math.abs(l.Z) < 16 then
		say(text, icon)
		GuideLine.Set(mark(board .. "1"), 3)
	else
		say("Go to the Barn", "Upgrade")
		GuideLine.Set(mark("Barn1"), 10)
	end
end

-- which of the six steps this player is on, from what they have now
local function stepOf(): number
	local run = Store.Run
	local coins = (player:GetAttribute("Coins") or 0) :: number
	local carry = (player:GetAttribute("Carry") or 0) :: number
	local max = math.min(Config.TutorialWool, (player:GetAttribute("CarryMax") or 1) :: number)
	if (Config.CarrierIndex[run.carrier or "Hands"] or 1) > 1 then return STEPS + 1 end
	if (Config.ToolIndex[run.tool or "RustyScissors"] or 1) > 1 then
		-- steps 4 and 5 are a real second load, sold, even when the first sale already paid for the basket
		if soldWithShears then return 6 end
		if carry >= max then return 5 end
		return 4
	end
	if coins >= Config.Tools[2].cost then return 3 end
	if carry >= max then return 2 end
	return 1
end

local function tutorial(r: BasePart)
	if not Store.Run.tool then return end
	local s = stepOf()
	if s ~= shownStep then
		if shownStep > 0 and s > shownStep then Fx.Sound("Chime") end -- a step done
		shownStep = s
		if s <= STEPS then setChip("TUTORIAL " .. s .. "/" .. STEPS, "orange") end
	end
	if s > STEPS then
		say("Great job! Keep going!", "Star")
		finishTutorial(false)
		return
	end
	local item = if s == 3 then "SteelShears" elseif s == 6 then "SmallBasket" else nil
	BarnClient.Only = item or "-" -- a board that is not the step's shows nothing
	onlyPrompt(if s == 3 then "tools" elseif s == 6 then "baskets" else nil)
	local viewing = BarnClient.Viewing()
	if viewing then
		GuideLine.Set(nil)
		local card = (Kit.Canvas("BarnCard") :: any).Window
		if item and viewing.id == item then
			say("Press BUY", "Coin")
			handTarget = card.BuyButton
		else
			say("Go back", "Exclamation")
			handTarget = card.BackButton
		end
		return
	end
	handTarget = nil
	local carry = (player:GetAttribute("Carry") or 0) :: number
	local max = math.min(Config.TutorialWool, (player:GetAttribute("CarryMax") or 1) :: number)
	if s == 1 or s == 4 then
		shearStep(r, 1, math.min(carry, max) .. "/" .. max .. " wool")
	elseif s == 2 or s == 5 then
		sellStep()
	elseif s == 3 then
		barnStep(r, "BoardTools", "Buy Steel Shears", "SteelShears")
	else
		barnStep(r, "BoardBaskets", "Buy the Small Basket", "Backpack")
	end
end

-- ---- after the tutorial: the one goal. Words always, arrows only when they are needed.
local function nextBuy(): any
	local run = Store.Run
	local coins = (player:GetAttribute("Coins") or 0) :: number
	local t = Config.Tools[(Config.ToolIndex[run.tool or "RustyScissors"] or 1) + 1]
	if t and coins >= t.cost then return t end
	local c = Config.Carriers[(Config.CarrierIndex[run.carrier or "Hands"] or 1) + 1]
	if c and coins >= c.cost then return c end
	return nil
end

local function goal(r: BasePart)
	local p = (state:GetAttribute("Pasture") or 1) :: number
	local carry, max = (player:GetAttribute("Carry") or 0) :: number, (player:GetAttribute("CarryMax") or 1) :: number
	local idle = os.clock() - lastAct >= Config.IdleHelp
	if pinged and os.clock() < pingUntil then
		local v = FlockClient.Views[pinged]
		GuideLine.Set(v and v.pos, v and 4 + Config.Sheep[v.t].scale * 4)
		return
	end
	pinged = nil
	if carry >= max then
		say("Basket full! Walk onto the SELL pad", "Backpack")
		GuideLine.Set(mark("Press" .. p), 12)
		return
	end
	local at: Vector3?, high = nil, 12
	if nudgeText and os.clock() < nudgeUntil then
		say(nudgeText, "Upgrade")
		at, high = mark("Barn" .. p), 10
	else
		local after = Config.Pastures[p + 1]
		local left = (state:GetAttribute("Left" .. p) or 0) :: number
		if p >= 8 or not after then
			say("Shear the Mega Ram!", "Strength")
			local mega = FlockClient.Views[Config.MegaId]
			at, high = mega and mega.pos, 70
		elseif state:GetAttribute("NoRewards") == true then
			-- the Studio-only No Rewards test (Task A): gates open by sheep, not coins
			local count = (Config.Pastures[p] :: any).count
			local done = math.min(count - left, Config.NoRewards.gateSheep)
			say("Shear " .. done .. "/" .. Config.NoRewards.gateSheep .. " sheep for " .. after.name, "SheepNormal")
			local v = nearestSheep(r.Position, p)
			if v then at, high = v.pos, 4 + Config.Sheep[v.t].scale * 4 end
		elseif left > 0 then
			-- owner, 2026-11-09: every sheep must be sheared before the gate opens
			say("Shear every sheep: " .. left .. " left", "SheepNormal")
			local v = nearestSheep(r.Position, p)
			if v then at, high = v.pos, 4 + Config.Sheep[v.t].scale * 4 end
		elseif carry > 0 then
			say("Walk onto the SELL pad", "Backpack")
			at = mark("Press" .. p)
		else
			-- short of coins, the gate takes what they have, so the way on is always open
			say("Unlock " .. after.name .. "!", "Unlock")
			at, high = mark("Gate" .. p), 18
		end
	end
	GuideLine.Set(if idle then at else nil, high)
end

local function think()
	local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not r then return end
	if Kit.AnyOpen() or BarnClient.Viewing() then acted() end
	if player:GetAttribute("InCutscene") == true or state:GetAttribute("MegaDown") == true then
		GuideLine.Set(nil)
		handTarget = nil
		acted()
	elseif learning then
		tutorial(r)
	elseif BarnClient.Viewing() then
		GuideLine.Set(nil)
	else
		handTarget = nil
		goal(r)
	end
end

-- ---- the pointing hand, over a button on the Barn card
local function drawHand()
	local at = handTarget
	if not at then
		hand.Visible = false
		return
	end
	local g = at :: GuiObject
	if not g.Visible or not g.Parent then
		hand.Visible = false
		return
	end
	hand.Visible = true
	hand.Position = UDim2.fromOffset(g.AbsolutePosition.X + g.AbsoluteSize.X * 0.5, g.AbsolutePosition.Y + g.AbsoluteSize.Y * 0.6 + math.abs(math.sin(os.clock() * 5)) * 14)
end

function Guide.Init()
	local gui = Instance.new("ScreenGui")
	gui.Name = "TutorialHand"
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 30
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")
	hand = Instance.new("ImageLabel")
	hand.Name = "Hand"
	hand.BackgroundTransparency = 1
	hand.AnchorPoint = Vector2.new(0.2, 0.05)
	hand.Size = UDim2.fromScale(0.09, 0.09)
	hand.SizeConstraint = Enum.SizeConstraint.RelativeYY
	hand.Image = IconMap.Cursor or ""
	hand.Visible = false
	hand.Parent = gui
end

function Guide.Start()
	state = ReplicatedStorage:WaitForChild("RunState")
	hud = Kit.Canvas("RunHUD")
	GuideLine.Start({ workspace:WaitForChild("Farm"):WaitForChild("Ground") })
	hud.SkipButton.Visible = false
	lastAct = os.clock()
	Kit.Press(hud.SkipButton, function() finishTutorial(true) end)
	Remotes.Get("SheepPing").OnClientEvent:Connect(function(id)
		pinged = id
		pingUntil = os.clock() + 8
	end)
	-- the idle glow (owner, 2026-11-09): it waits for wool coming in
	local folder = Instance.new("Folder")
	folder.Name = "GuideGlow"
	folder.Parent = workspace
	for i = 1, GLOWS do
		local h = Instance.new("Highlight")
		h.FillColor = Color3.fromRGB(255, 245, 160)
		h.FillTransparency = 0.6
		h.OutlineColor = Color3.fromRGB(255, 220, 0)
		h.OutlineTransparency = 0
		h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		h.Enabled = false
		h.Parent = folder
		glows[i] = h
	end
	lastWool = os.clock()
	local carried = (player:GetAttribute("Carry") or 0) :: number
	player:GetAttributeChangedSignal("Carry"):Connect(function()
		local now = (player:GetAttribute("Carry") or 0) :: number
		if now > carried then lastWool = os.clock() end
		carried = now
	end)
	task.spawn(function()
		while true do
			task.wait(0.5)
			glowStep()
		end
	end)
	-- what counts as useful: wool in, wool sold, anything bought, a field opened
	player:GetAttributeChangedSignal("Carry"):Connect(acted)
	player:GetAttributeChangedSignal("Coins"):Connect(acted)
	Remotes.Get("GateOpened").OnClientEvent:Connect(acted)
	Fx.ShearedSignal:Connect(function(_, mine)
		if mine then sheared += 1 end
	end)
	Remotes.Get("SellFx").OnClientEvent:Connect(function()
		if learning then
			-- the tutorial says what to buy itself; it only needs to know a load was sold with the new shears
			if (Config.ToolIndex[Store.Run.tool or "RustyScissors"] or 1) > 1 then soldWithShears = true end
			return
		end
		task.delay(0.3, function()
			local item = nextBuy()
			if item then
				nudgeText = "You can buy " .. item.name .. " in the Barn!"
				nudgeUntil = os.clock() + 5
			end
		end)
	end)
	-- a new player learns as they go: wait for the first profile, it says whether this is them
	task.spawn(function()
		while Store.Profile.tutorial == nil do task.wait(0.1) end
		if Store.Profile.tutorial == false then
			learning = true
			hud:SetAttribute("Learning", true)
			showHud(false)
			hud.SkipButton.Visible = player:GetAttribute("CanSkipTutorial") == true
			-- the badge sits where the field bar is (the tutorial hides that): orange, like every "do this" in the game
			local card = (Kit.Canvas("PromptCard") :: any).Card:Clone()
			card.Name = "TutorialChip"
			card.AnchorPoint = Vector2.new(0.5, 0.5)
			card.Position = UDim2.fromScale(0.5, 0.097)
			card.Size = UDim2.fromScale(0.2, 0.06)
			card.Visible = true
			local cap = card:FindFirstChild("KeyCap")
			if cap then cap.Visible = false end
			card.Parent = hud
			chip = card
			for _, d in workspace:GetDescendants() do
				if d:IsA("ProximityPrompt") then prompts[d] = true end
			end
			workspace.DescendantAdded:Connect(function(d)
				if d:IsA("ProximityPrompt") then prompts[d] = true end
			end)
			workspace.DescendantRemoving:Connect(function(d)
				if d:IsA("ProximityPrompt") then
					prompts[d] = nil
					switchedOff[d] = nil
				end
			end)
		end
		while true do
			think()
			task.wait(0.3)
		end
	end)
	RunService.RenderStepped:Connect(drawHand)
end

return Guide
