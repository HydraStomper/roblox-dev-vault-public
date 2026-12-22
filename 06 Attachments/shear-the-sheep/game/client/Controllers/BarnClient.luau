--!strict
-- BarnClient: the Barn's boards. Each board (shears, baskets, upgrades, passes, gear) has one prompt. Pressing it eases the camera onto the first item and shows
-- a card. Left and right glide along the board. Shears, baskets and lifts come in order: locked ones are dark with a lock. Each player sees their own state.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local CollectionService = game:GetService("CollectionService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Store = require(Shared:WaitForChild("Store"))
local IconMap = require(Shared:WaitForChild("IconMap"))
local UI = Shared:WaitForChild("UI")
local Kit = require(UI:WaitForChild("Kit"))
local Cursor = require(UI:WaitForChild("Cursor"))
local Fx = require(script.Parent.Fx)
local ViewmodelClient = require(script.Parent.ViewmodelClient)

local Barn = {}
Barn.Changed = require(Shared:WaitForChild("Signal")).new() -- the view opened or closed
Barn.Only = nil :: string? -- the tutorial's item: while set, a board shows just that one (owner, Update 5)

local player = Players.LocalPlayer
local ZOOM_IN, GLIDE, ZOOM_OUT = 0.62, 0.42, 0.42
local VIEW_FOV = 42
local DIM = Color3.fromRGB(84, 84, 94)

local view: any = nil         -- { barn, list = { item models }, index, base }
local camBack: CFrame? = nil
local fovBack = 70
local spinT = 0
local glow: Highlight? = nil
local camTween: Tween? = nil

function Barn.Viewing(): any
	if not view then return nil end
	local m = view.list[view.index]
	return { kind = m:GetAttribute("Kind"), id = m:GetAttribute("Id"), model = m }
end

local function upgradeDef(id: string): any
	for _, u in Config.Upgrades do
		if u.id == id then return u end
	end
	return nil
end

local function passDef(id: string): any
	for _, p in Config.Passes do
		if p.id == id then return p end
	end
	return nil
end

-- what an item is to this player: "owned", "equipped", "next" or "locked", then its price and what stands in its way
local function chain(i: number, cur: number, list: { any }, priceKey: string): (string, number?, string?)
	if i < cur then return "owned" end
	if i == cur then return "equipped" end
	if i == cur + 1 then return "next", list[i][priceKey] end
	return "locked", nil, list[i - 1].name
end

local function stateOf(kind: string, id: string): (string, number?, string?)
	local run = Store.Run
	if kind == "tool" then return chain(Config.ToolIndex[id], Config.ToolIndex[run.tool or "RustyScissors"] or 1, Config.Tools, "cost") end
	if kind == "carrier" then return chain(Config.CarrierIndex[id], Config.CarrierIndex[run.carrier or "Hands"] or 1, Config.Carriers, "cost") end
	if kind == "lift" then return chain(Config.LiftIndex[id], Config.LiftIndex[run.lift or ""] or 0, Config.Lifts, "cost") end
	if kind == "helper" then
		if run.helpers and run.helpers[id] then return "owned" end
		return "next", Config.Helpers[id].cost
	end
	if kind == "pass" then
		if Store.Profile.passes and Store.Profile.passes[id] then return "owned" end
		return "next", passDef(id).price
	end
	if kind == "wagon" then
		local w = Config.Wagons[Config.WagonIndex[id]]
		local have = if w.cur == "coin" then run.wagons ~= nil and run.wagons[id] == true else Store.Profile.passes ~= nil and Store.Profile.passes.CloudBlimp == true
		if have then return "spawn" end
		return "next", w.price
	end
	local u = upgradeDef(id)
	local level = (run.upgrades and run.upgrades[id]) or 0
	if level >= u.levels then return "owned" end
	return "next", Config.UpgradeCost(u, level + 1)
end

local function defOf(kind: string, id: string): any
	if kind == "tool" then return Config.Tools[Config.ToolIndex[id]] end
	if kind == "carrier" then return Config.Carriers[Config.CarrierIndex[id]] end
	if kind == "helper" then return Config.Helpers[id] end
	if kind == "lift" then return Config.Lifts[Config.LiftIndex[id]] end
	if kind == "pass" then return passDef(id) end
	if kind == "wagon" then return Config.Wagons[Config.WagonIndex[id]] end
	return upgradeDef(id)
end

-- ---- the wall: locked items go dark with a lock, owned ones show a check
local function paintItem(model: Model)
	local kind, id = model:GetAttribute("Kind") :: string, model:GetAttribute("Id") :: string
	if not kind or not id then return end
	local state = stateOf(kind, id)
	local dim = state == "locked"
	for _, p in model:GetDescendants() do
		if p:IsA("MeshPart") then
			local tex = p:GetAttribute("Tex")
			if tex == nil and p.TextureID ~= "" then
				p:SetAttribute("Tex", p.TextureID)
				tex = p.TextureID
			end
			p.TextureID = if dim then "" else (tex or p.TextureID)
			p.Color = if dim then DIM else Color3.new(1, 1, 1)
		end
	end
	local spot = model:FindFirstChild("ViewSpot") :: BasePart?
	local badge = spot and spot:FindFirstChild("StateBadge") :: BillboardGui?
	if spot and not badge then
		local g = Instance.new("BillboardGui")
		g.Name = "StateBadge"
		-- the Gear Shed's lift and tractors are full size, so their badge is too
		local big = kind == "lift" or kind == "wagon"
		g.Size = UDim2.fromScale(if big then 3.2 else 1.8, if big then 3.2 else 1.8)
		g.StudsOffset = if big then Vector3.new(0, 4.5, 0) else Vector3.new(1.5, 1.4, 0)
		g.MaxDistance = 40
		g.LightInfluence = 0
		g.Parent = spot
		local i = Instance.new("ImageLabel")
		i.Name = "Icon"
		i.BackgroundTransparency = 1
		i.Size = UDim2.fromScale(1, 1)
		i.Parent = g
		badge = g
	end
	if badge then
		local icon = badge:FindFirstChild("Icon") :: ImageLabel
		badge.Enabled = state == "locked" or state == "owned" or state == "equipped"
		icon.Image = IconMap[if state == "locked" then "Lock" else "Checkmark"] or ""
	end
end

local function paintAll()
	for _, m in CollectionService:GetTagged("BarnItem") do paintItem(m :: Model) end
end

-- ---- the card
local function row(card: any, i: number, icon: string?, text: string?)
	local r = card:FindFirstChild("Stat" .. i)
	r.Visible = text ~= nil
	if text and icon then
		r.Icon.Image = IconMap[icon] or ""
		Kit.Set(r.Label, text)
	end
end

local function drawCard()
	if not view then return end
	local w = (Kit.Canvas("BarnCard") :: any).Window
	local m = view.list[view.index]
	local kind, id = m:GetAttribute("Kind") :: string, m:GetAttribute("Id") :: string
	local def = defOf(kind, id)
	Kit.Set(w.TitleBar.TitleLabel, def.name)
	Kit.Set(w.CoinBox.ValueLabel, Kit.Num(player:GetAttribute("Coins") or 0))
	Kit.Set(w.CountLabel, view.index .. "/" .. #view.list)
	local pips = w.LevelPips
	pips.Visible = kind == "upgrade"
	if kind == "tool" then
		row(w, 1, "Strength", "Power " .. def.power)
		row(w, 2, "Bolt", def.snips .. " snips a second")
		row(w, 3, if def.radius > 0 then "Move" else nil, if def.radius > 0 then "Cuts a wider patch" else nil)
	elseif kind == "carrier" then
		row(w, 1, "Backpack", "Holds " .. def.capacity .. " wool")
		row(w, 2)
		row(w, 3)
	elseif kind == "helper" then
		row(w, 1, "Bomb", "Pops " .. math.floor(def.pop * 100) .. "% of the wool")
		row(w, 2, "Clock", "Ready every " .. def.cooldown .. " seconds")
		row(w, 3)
	elseif kind == "lift" then
		local touch = Kit.IsPhone()
		row(w, 1, "ArrowUp", "Reaches the tallest sheep")
		row(w, 2, "Exclamation", if touch then "Slot 3, then hold UP or DOWN" else "Key 3, then hold SPACE or SHIFT")
		row(w, 3)
	elseif kind == "pass" then
		row(w, 1, "Star", def.text)
		row(w, 2)
		row(w, 3)
	elseif kind == "wagon" then
		row(w, 1, "Wind", "Speed " .. def.speed)
		row(w, 2, "WoolBall", "Carries " .. Kit.Num(def.capacity) .. " wool")
		row(w, 3, "Coin", "Sells at the Wool Press")
	else
		local level = (Store.Run.upgrades and Store.Run.upgrades[id]) or 0
		row(w, 1, def.icon, def.text)
		row(w, 2, "Star", "Level " .. level .. " of " .. def.levels)
		row(w, 3)
		for i = 1, 8 do
			local pip = pips:FindFirstChild("Pip" .. i)
			pip.Visible = i <= def.levels
			pip.BackgroundColor3 = if i <= level then Color3.fromRGB(255, 180, 0) else Color3.fromRGB(10, 10, 12)
		end
	end
	local state, price, needs = stateOf(kind, id)
	local coins = (player:GetAttribute("Coins") or 0) :: number
	if state == "locked" then
		Kit.Restyle(w.BuyButton, "gray", "BUY " .. string.upper(needs or "") .. " FIRST")
	elseif state == "owned" then
		Kit.Restyle(w.BuyButton, "gray", if kind == "upgrade" then "MAX" else "OWNED")
	elseif state == "equipped" then
		Kit.Restyle(w.BuyButton, "gray", "EQUIPPED")
	elseif state == "spawn" then
		Kit.Restyle(w.BuyButton, "green", "SPAWN")
	elseif kind == "pass" or (kind == "wagon" and defOf(kind, id).cur == "robux") then
		Kit.Restyle(w.BuyButton, "magenta", Kit.Num(price or 0), "Robux")
	else
		Kit.Restyle(w.BuyButton, if coins >= (price or 0) then "green" else "red", Kit.Num(price or 0), "Coin")
	end
	w.PrevButton.Visible = #view.list > 1
	w.NextButton.Visible = #view.list > 1
end

-- ---- the camera
local function shotFor(model: Model): CFrame
	local spot = model:FindFirstChild("ViewSpot") :: BasePart
	local face = model:GetAttribute("Face") :: Vector3
	local dist = (model:GetAttribute("ViewDist") or 7) :: number
	-- the item sits left of the middle, because the card is on the right
	local right = (-face):Cross(Vector3.yAxis).Unit
	return CFrame.lookAt(spot.Position + face * dist + right * dist * 0.2 + Vector3.new(0, 0.6, 0), spot.Position + right * dist * 0.2)
end

-- Another board's display can stand between the camera and the item (the basket shelf sits in front of the gear board's bottom row).
-- It is hidden on this screen only while you look, and comes back when you move on or close the board.
local hidden: { BasePart } = {}
local function unhide()
	for _, p in hidden do p.LocalTransparencyModifier = 0 end
	table.clear(hidden)
end

local function clearView(model: Model, from: Vector3)
	unhide()
	local spot = model:FindFirstChild("ViewSpot") :: BasePart?
	local items = model.Parent
	if not spot or not items then return end
	local ab = spot.Position - from
	for _, m in items:GetChildren() do
		if m ~= model and m:GetAttribute("Board") ~= model:GetAttribute("Board") then
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") then
					local t = math.clamp((p.Position - from):Dot(ab) / ab:Dot(ab), 0, 1)
					if (from + ab * t - p.Position).Magnitude < p.Size.Magnitude / 2 + 0.6 then
						p.LocalTransparencyModifier = 1
						table.insert(hidden, p)
					end
				end
			end
		end
	end
end

local function glideTo(model: Model, first: boolean)
	local cam = workspace.CurrentCamera
	if camTween then camTween:Cancel() end
	local info = if first then TweenInfo.new(ZOOM_IN, Enum.EasingStyle.Back, Enum.EasingDirection.Out) else TweenInfo.new(GLIDE, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local shot = shotFor(model)
	clearView(model, shot.Position)
	camTween = TweenService:Create(cam, info, { CFrame = shot })
	camTween:Play()
	if glow then glow:Destroy() end
	local h = Instance.new("Highlight")
	h.FillColor = Color3.fromRGB(255, 240, 180)
	h.FillTransparency = 0.82
	h.OutlineColor = Color3.fromRGB(255, 214, 80)
	h.OutlineTransparency = 0.1
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = model
	h.Parent = model
	glow = h
	spinT = 0
end

local function setStill(on: boolean)
	local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if r then r.Anchored = not on end
	GuiService.TouchControlsEnabled = on
	ViewmodelClient.Show(on)
	Cursor.Hold("barn", not on)
	ProximityPromptService.Enabled = on -- no prompts over the card
	player:SetAttribute("Busy", not on)
end

local function goTo(i: number)
	if not view then return end
	local old = view.list[view.index]
	old:PivotTo(view.base)
	view.index = (i - 1) % #view.list + 1
	local m = view.list[view.index]
	view.base = m:GetPivot()
	glideTo(m, false)
	drawCard()
	local w = (Kit.Canvas("BarnCard") :: any).Window
	Kit.Pop(w, 1.05)
	Fx.Sound("UIHover", { pitch = 1.1 })
end

local function firstToBuy(list: { Model }): number
	for i, m in list do
		local s = stateOf(m:GetAttribute("Kind") :: string, m:GetAttribute("Id") :: string)
		if s == "next" or s == "spawn" then return i end
	end
	return 1
end

local function itemsOf(barn: Instance, board: string): { Model }
	local list = {}
	for _, m in (barn:FindFirstChild("Items") :: Instance):GetChildren() do
		if m:GetAttribute("Board") == board then table.insert(list, m) end
	end
	table.sort(list, function(a, b) return (a:GetAttribute("Order") or 0) < (b:GetAttribute("Order") or 0) end)
	-- Owner, Update 4: the upgrades wall reads like a book: top row left to right, then the bottom row, as you stand in front of it
	if board == "upgrades" and #list > 0 then
		local face = (list[1]:GetAttribute("Face") or Vector3.zAxis) :: Vector3
		local right = (-face):Cross(Vector3.yAxis).Unit
		local function key(m: Model): (number, number)
			local p = m:GetPivot().Position
			return math.floor(p.Y / 2 + 0.5), p:Dot(right)
		end
		table.sort(list, function(a, b)
			local ra, xa = key(a)
			local rb, xb = key(b)
			if ra ~= rb then return ra > rb end
			return xa < xb
		end)
	end
	return list
end

local function open(barn: Instance, board: string)
	if view then return end
	local list = itemsOf(barn, board)
	if Barn.Only then
		local only = {}
		for _, m in list do
			if m:GetAttribute("Id") == Barn.Only then table.insert(only, m) end
		end
		list = only
	end
	if #list == 0 then return end
	local index = if board == "upgrades" then 1 else firstToBuy(list)
	view = { list = list, index = index, base = list[index]:GetPivot() }
	local cam = workspace.CurrentCamera
	Barn.Changed:Fire(true)
	setStill(false)
	camBack, fovBack = cam.CFrame, cam.FieldOfView
	cam.CameraType = Enum.CameraType.Scriptable
	glideTo(list[index], true)
	TweenService:Create(cam, TweenInfo.new(ZOOM_IN, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = VIEW_FOV }):Play()
	Fx.Sound("UIOpen")
	task.delay(ZOOM_IN * 0.5, function()
		if view then
			drawCard()
			Kit.Open("BarnCard")
		end
	end)
end

local function close()
	if not view then return end
	local v = view
	view = nil
	unhide()
	if glow then
		glow:Destroy()
		glow = nil
	end
	v.list[v.index]:PivotTo(v.base)
	Kit.Close("BarnCard")
	local cam = workspace.CurrentCamera
	Fx.Sound("UIClose")
	if camTween then camTween:Cancel() end
	if camBack then
		local tw = TweenService:Create(cam, TweenInfo.new(ZOOM_OUT, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { CFrame = camBack, FieldOfView = fovBack })
		tw:Play()
		tw.Completed:Once(function()
			if view == nil then
				cam.CameraType = Enum.CameraType.Custom
				local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
				if hum then cam.CameraSubject = hum end
				setStill(true)
			end
		end)
	end
	Barn.Changed:Fire(false)
	paintAll()
end

local function step(dt: number)
	if not view then return end
	spinT += dt
	local m = view.list[view.index]
	local kind = m:GetAttribute("Kind")
	-- small things turn on their shelf; the full-size lift and tractors in the Gear Shed stay put
	if kind == "tool" or kind == "carrier" or kind == "helper" then
		m:PivotTo(view.base * CFrame.Angles(0, math.sin(spinT * 1.5) * 0.45, 0) * CFrame.new(0, math.sin(spinT * 2.1) * 0.08, 0))
	end
end

local function buy()
	local v = Barn.Viewing()
	if not v then return end
	local state, price, before = stateOf(v.kind, v.id)
	if state == "spawn" then
		Remotes.Get("SpawnWagon"):FireServer(v.id)
		close()
		return
	end
	if state ~= "next" then
		Fx.Sound("Error")
		-- say why nothing happened (Task B)
		local Notify = require(ReplicatedStorage.Shared.UI.Notify) :: any
		if state == "locked" and before then
			Notify.Show("Buy the " .. before .. " first!", "warn")
		elseif state == "owned" or state == "equipped" then
			Notify.Show(if v.kind == "upgrade" then "This one is maxed out!" else "You already have this!", "info")
		end
		return
	end
	if v.kind == "pass" then
		Remotes.Get("PromptBuy"):FireServer("pass", v.id)
		return
	end
	if v.kind == "wagon" and defOf(v.kind, v.id).cur == "robux" then
		Remotes.Get("PromptBuy"):FireServer("pass", "CloudBlimp")
		return
	end
	local coins = (player:GetAttribute("Coins") or 0) :: number
	if coins < (price or 0) then
		Fx.Sound("Error")
		Kit.Pop((Kit.Canvas("BarnCard") :: any).Window.CoinBox, 1.15)
		-- say exactly how far off it is (Task B)
		local Notify = require(ReplicatedStorage.Shared.UI.Notify) :: any
		Notify.Show("You need " .. Kit.Num((price or 0) - coins) .. " more coins!", "warn")
		return
	end
	Remotes.Get("Buy"):FireServer(v.kind, v.id)
end

local function redraw()
	if view then drawCard() end
	paintAll()
end

function Barn.Init() end

function Barn.Start()
	local w = (Kit.Canvas("BarnCard") :: any).Window
	Kit.Press(w.BuyButton, buy)
	Kit.Press(w.BackButton, close)
	Kit.Press(w.PrevButton, function() if view then goTo(view.index - 1) end end)
	Kit.Press(w.NextButton, function() if view then goTo(view.index + 1) end end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not view then return end
		if input.KeyCode == Enum.KeyCode.Left or input.KeyCode == Enum.KeyCode.A then goTo(view.index - 1) end
		if input.KeyCode == Enum.KeyCode.Right or input.KeyCode == Enum.KeyCode.D then goTo(view.index + 1) end
		if input.KeyCode == Enum.KeyCode.Backspace then close() end
	end)
	for _, m in CollectionService:GetTagged("BarnItem") do paintItem(m :: Model) end
	CollectionService:GetInstanceAddedSignal("BarnItem"):Connect(function(m) paintItem(m :: Model) end)
	Store.Changed:Connect(redraw)
	player:GetAttributeChangedSignal("Coins"):Connect(redraw)
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		if prompt.Name == "BoardPrompt" then
			local barn = prompt.Parent and prompt.Parent.Parent
			if barn then open(barn, prompt:GetAttribute("Board") :: string) end
		end
	end)
	Remotes.Get("Spent").OnClientEvent:Connect(function(kind)
		if view and kind ~= "bomb" and kind ~= "spawn" then
			local at = view.list[view.index]:GetPivot().Position
			Fx.Emit("Confetti", at, 30)
			Fx.Emit("Star", at, 14)
			Kit.Pop((Kit.Canvas("BarnCard") :: any).Window.BuyButton, 1.12)
		end
	end)
	RunService.RenderStepped:Connect(step)
end

return Barn
