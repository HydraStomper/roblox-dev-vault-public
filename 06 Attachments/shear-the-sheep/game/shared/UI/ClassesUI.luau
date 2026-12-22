--!strict
-- ClassesUI: lobby only. Lobby redesign (owner, 2026-11-09, reference 08 for layout): the classes and their chances on the left, the spin bar at the
-- bottom, your two class slots and the class you tapped on the right, BACK at the bottom right. It opens on its own stage (Scene) with your
-- farmer on a podium. SPIN costs gems; Lucky Spins (Robux) are used first and are free with 5x luck; 2X Luck is a pass; AUTO is free and stops
-- by itself on Epic or better.
-- Slots (owner, 2026-11-09): slot 1 is free; slot 2 needs the Extra Class Slot pass. A spin changes only the slot in use and never lands on the
-- class in your other slot, so one class is never in both. USE switches slots. The server checks all of this again.
-- The spin show: a big card in the middle flicks through the classes in their rarity colours while your farmer spins on the podium; it slows,
-- lands with a flash and turning rays, a burst of sparkles on the podium (and a shake for Epic and Legendary), then flies into the slot.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Store = require(Shared:WaitForChild("Store"))
local IconMap = require(Shared:WaitForChild("IconMap"))
local Kit = require(script.Parent.Kit)
local Scene = require(script.Parent.Scene)

local ClassesUI = {}

local player = Players.LocalPlayer
local FLICK = 0.055
local SLOW_STEPS = 14
local spinning = false
local answer: string? = nil
local answered = false
local auto = false
local picked = "" -- the class shown in the detail card
local play: (string, any) -> () = function() end
local raysConn: RBXScriptConnection? = nil

local function sound(name: string, pitch: number?)
	play(name, { pitch = pitch or 1 })
end

local function def(id: string): any
	return Config.Classes[Config.ClassIndex[id] or 1]
end

local function canvas(): any
	return Kit.Canvas("Classes")
end

local function rowOf(id: string): any
	return canvas().ListPanel:FindFirstChild("Row_" .. id)
end

local function pct(x: number): string
	return string.format("%g%%", math.floor(x * 1000 + 0.5) / 10)
end

local function rarityColours(r: number): (Color3, Color3)
	local p = Kit.Pal[Config.Rarities[r].pal]
	return Color3.fromHex(p[1]), Color3.fromHex(p[2])
end

local function passOf(id: string): any
	for _, p in Config.Passes do
		if p.id == id then return p end
	end
	return nil
end

-- ---- the two slots
local function slots(): { string }
	local p = Store.Profile
	local s = p.slots or {}
	return { s[1] or p.class or "", s[2] or "" }
end

local function activeSlot(): number
	return (Store.Profile.activeSlot or 1) :: number
end

local function hasSlot(n: number): boolean
	if n == 1 then return true end
	local p = Store.Profile
	return p.passes ~= nil and p.passes.ExtraSlot == true
end

local function slotCard(n: number): any
	return if n == 1 then canvas().YourSlot else canvas().SafeSlot
end

local function slotButton(n: number): any
	return if n == 1 then canvas():FindFirstChild("Slot1Button") else canvas().SwapButton
end

-- the right side: the class you tapped, its chance and what it does in plain words
local function detail(id: string)
	picked = id
	local c = def(id)
	local d = canvas().DetailCard
	d.HatIcon.Image = IconMap["Hat" .. c.id] or ""
	Kit.Set(d.NameLabel, c.name)
	Kit.Set(d.ChanceLabel, pct(Config.ClassOdds(c.id)) .. " chance")
	local parts = string.split(c.text, ", ")
	local first = { parts[1] }
	local rest = {}
	for i = 2, #parts do
		if #parts > 2 and i <= math.ceil(#parts / 2) then table.insert(first, parts[i]) else table.insert(rest, parts[i]) end
	end
	Kit.Set(d.Perk1.Label, table.concat(first, ", "))
	d.Perk2.Visible = #rest > 0
	if #rest > 0 then
		local t = table.concat(rest, ", ")
		Kit.Set(d.Perk2.Label, string.upper(string.sub(t, 1, 1)) .. string.sub(t, 2))
	end
	local sel = canvas().ListPanel:FindFirstChild("SelectedFrame", true)
	local row = rowOf(id)
	if sel and row then sel.Parent = row end
end

local function draw()
	local cv = canvas()
	local p = Store.Profile
	Kit.Set(cv.GemBar.GemBox.ValueLabel, Kit.Num(p.gems or 0))
	local s = slots()
	local on = activeSlot()
	for _, c in Config.Classes do
		local row = rowOf(c.id)
		if row then row.YouIcon.Visible = c.id == s[on] end
	end
	for n = 1, 2 do
		local card = slotCard(n)
		local id = s[n]
		local open = hasSlot(n)
		Kit.Set(card.TitleLabel, if n == on then "SLOT " .. n .. ": IN USE" else "SLOT " .. n)
		card.Icon.Image = if not open then IconMap.Lock or "" elseif id ~= "" then IconMap["Hat" .. id] or "" else ""
		Kit.Set(card.NameLabel, if not open then "Locked" elseif id ~= "" then def(id).name else "Empty")
		local stroke = card.Background:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Color = if n == on then Color3.fromRGB(255, 233, 77) else Color3.new(0, 0, 0)
			stroke.Thickness = if n == on then 0.03 else 0.012
		end
		local btn = slotButton(n)
		if btn then
			if not open then
				local pass = passOf("ExtraSlot")
				Kit.Restyle(btn, "magenta", "UNLOCK R$" .. (if pass then pass.price else 0))
			elseif id == "" then
				Kit.Restyle(btn, "green", "SPIN FOR IT")
			elseif n == on then
				Kit.Restyle(btn, "gray", "IN USE")
			else
				Kit.Restyle(btn, "green", "USE")
			end
		end
	end
	local bar = cv.SpinBar
	local left = math.max(Config.PityAfter - (p.pity or 0), 1)
	local luck = p.passes ~= nil and p.passes.TwoXLuck == true
	Kit.Set(bar.PityLabel, "RARE or better in " .. left .. (if left == 1 then " spin!" else " spins!") .. (if luck then "  2X LUCK ON" else ""))
	local lucky = p.luckySpins or 0
	local sb = bar.SpinButton
	if lucky > 0 then
		Kit.Set(sb.Label, "LUCKY!")
		sb.GemIcon.Visible = false
		Kit.Set(sb.PriceLabel, lucky .. " left")
		sb.PriceLabel.Position = UDim2.fromScale(0.5, sb.PriceLabel.Position.Y.Scale)
		sb.PriceLabel.AnchorPoint = Vector2.new(0.5, 0)
		sb.PriceLabel.TextXAlignment = Enum.TextXAlignment.Center
	else
		Kit.Set(sb.Label, "SPIN")
		sb.GemIcon.Visible = true
		Kit.Set(sb.PriceLabel, Config.SpinCost)
		sb.PriceLabel.AnchorPoint = Vector2.zero
		sb.PriceLabel.Position = UDim2.fromScale(104 / 220, sb.PriceLabel.Position.Y.Scale)
		sb.PriceLabel.TextXAlignment = Enum.TextXAlignment.Left
	end
	local shadow = sb:FindFirstChild("PriceLabelShadow")
	if shadow then
		shadow.AnchorPoint = sb.PriceLabel.AnchorPoint
		shadow.Position = UDim2.new(sb.PriceLabel.Position.X, shadow.Position.Y)
		shadow.TextXAlignment = sb.PriceLabel.TextXAlignment
	end
	local two = passOf("TwoXLuck")
	Kit.Set(bar.LuckButton.PriceLabel, if luck then "OWNED" else "R$" .. (if two then two.price else 0))
	Kit.Restyle(bar.AutoButton.StateLabel, if auto then "green" else "red", if auto then "ON" else "OFF")
	if picked == "" then detail(if s[on] ~= "" then s[on] else Config.Classes[1].id) end
end

-- ---- the spin show
local function label(parent: Instance, name: string, pos: UDim2, size: UDim2, z: number): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = name
	t.BackgroundTransparency = 1
	t.Position = pos
	t.Size = size
	t.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	t.ZIndex = z
	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.Color = Color3.new(0, 0, 0)
	s.Parent = t
	t.Parent = parent
	return t
end

local function buildReveal(cv: any): any
	local r = Instance.new("Frame")
	r.Name = "Reveal"
	r.AnchorPoint = Vector2.new(0.5, 0.5)
	r.Position = UDim2.fromScale(0.497, 0.235)
	r.Size = UDim2.fromScale(0.105, 0.2)
	r.BackgroundTransparency = 1
	r.Visible = false
	r.ZIndex = 30
	r.Parent = cv
	local sc = Instance.new("UIScale")
	sc.Name = "Pop"
	sc.Parent = r
	-- turning rays behind the card
	local rays = Instance.new("Frame")
	rays.Name = "Rays"
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.Position = UDim2.fromScale(0.5, 0.5)
	rays.Size = UDim2.fromScale(2.6, 2.6)
	rays.BackgroundTransparency = 1
	rays.ZIndex = 30
	rays.Visible = false
	local ar = Instance.new("UIAspectRatioConstraint")
	ar.AspectRatio = 1
	ar.Parent = rays
	for i = 0, 11 do
		local b = Instance.new("Frame")
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Position = UDim2.fromScale(0.5, 0.5)
		b.Size = UDim2.fromScale(0.07, 1)
		b.Rotation = i * 15
		b.BorderSizePixel = 0
		b.BackgroundColor3 = Color3.new(1, 1, 1)
		b.ZIndex = 30
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.25), NumberSequenceKeypoint.new(1, 1) })
		g.Parent = b
		b.Parent = rays
	end
	rays.Parent = r
	local card = Instance.new("Frame")
	card.Name = "Card"
	card.Size = UDim2.fromScale(1, 1)
	card.BorderSizePixel = 0
	card.BackgroundColor3 = Color3.new(1, 1, 1)
	card.ZIndex = 31
	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Parent = card
	local st = Instance.new("UIStroke")
	st.Thickness = 5
	st.Color = Color3.new(0, 0, 0)
	st.Parent = card
	card.Parent = r
	local hat = Instance.new("ImageLabel")
	hat.Name = "Hat"
	hat.BackgroundTransparency = 1
	hat.ScaleType = Enum.ScaleType.Fit
	hat.Position = UDim2.fromScale(0.1, 0.05)
	hat.Size = UDim2.fromScale(0.8, 0.58)
	hat.ZIndex = 32
	hat.Parent = card
	label(card, "NameLabel", UDim2.fromScale(0.04, 0.63), UDim2.fromScale(0.92, 0.17), 32)
	label(card, "RarityLabel", UDim2.fromScale(0.1, 0.81), UDim2.fromScale(0.8, 0.13), 32)
	local flash = Instance.new("Frame")
	flash.Name = "Flash"
	flash.Size = UDim2.fromScale(1, 1)
	flash.BorderSizePixel = 0
	flash.BackgroundColor3 = Color3.new(1, 1, 1)
	flash.BackgroundTransparency = 1
	flash.ZIndex = 33
	flash.Parent = card
	return r
end

local function showOnCard(id: string)
	local r = canvas().Reveal
	local c = def(id)
	local a, b = rarityColours(c.rarity)
	r.Card.UIGradient.Color = ColorSequence.new(a, b)
	r.Card.Hat.Image = IconMap["Hat" .. c.id] or ""
	r.Card.NameLabel.Text = c.name
	r.Card.RarityLabel.Text = Config.Rarities[c.rarity].name
end

local function tick(r: any, big: number)
	r.Pop.Scale = big
	TweenService:Create(r.Pop, TweenInfo.new(0.09, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

local function stopRays()
	if raysConn then
		raysConn:Disconnect()
		raysConn = nil
	end
end

-- a bright frame also runs down the list while the card flicks
local function flickFrame(): any
	local list = canvas().ListPanel
	local f = list:FindFirstChild("SpinFrame", true)
	if not f then
		local sel = list:FindFirstChild("SelectedFrame", true)
		f = sel:Clone()
		f.Name = "SpinFrame"
		local s = f:FindFirstChildOfClass("UIStroke")
		if s then s.Color = Color3.fromRGB(255, 233, 77) end
		f.ZIndex = 5
	end
	return f
end

local function shake(g: any)
	local base = g.Rotation
	for i = 1, 10 do
		g.Rotation = base + (if i % 2 == 0 then 4 else -4) * (1 - i / 10)
		task.wait(0.035)
	end
	g.Rotation = base
end

local function reel(slot: number): string?
	spinning = true
	answered = false
	local cv = canvas()
	local r = cv.Reveal
	local f = flickFrame()
	f.Visible = true
	stopRays()
	r.Rays.Visible = false
	r.Position = UDim2.fromScale(0.497, 0.235)
	r.Size = UDim2.fromScale(0.105, 0.2)
	r.Visible = true
	r.Card.RarityLabel.TextTransparency = 0
	tick(r, 0.6)
	Scene.SpinAvatar(true)
	local i = math.random(1, #Config.Classes)
	local started = os.clock()
	while not answered and os.clock() - started < 8 do
		i = i % #Config.Classes + 1
		local id = Config.Classes[i].id
		showOnCard(id)
		f.Parent = rowOf(id)
		tick(r, 1.06)
		sound("UIHover", 1.2)
		task.wait(FLICK)
	end
	local id = answer
	if not id then
		f.Visible = false
		r.Visible = false
		Scene.SpinAvatar(false)
		spinning = false
		draw()
		return nil
	end
	-- slow down, each step a little longer and a little higher in pitch
	for step = 1, SLOW_STEPS do
		i = i % #Config.Classes + 1
		local show = if step == SLOW_STEPS then id else Config.Classes[i].id
		showOnCard(show)
		f.Parent = rowOf(show)
		tick(r, 1.1)
		sound("UIHover", 0.9 + 0.5 * step / SLOW_STEPS)
		task.wait(FLICK + 0.42 * (step / SLOW_STEPS) ^ 2.2)
	end
	-- land: flash, pop, rays, sparkles on the podium
	local c = def(id)
	local a = rarityColours(c.rarity)
	Scene.SpinAvatar(false)
	r.Card.Flash.BackgroundTransparency = 0
	TweenService:Create(r.Card.Flash, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
	r.Pop.Scale = 1.55
	TweenService:Create(r.Pop, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.12 }):Play()
	r.Rays.Visible = true
	for _, b in r.Rays:GetChildren() do
		if b:IsA("Frame") then b.BackgroundColor3 = if c.rarity >= 3 then a else Color3.new(1, 1, 1) end
	end
	raysConn = RunService.RenderStepped:Connect(function(dt)
		r.Rays.Rotation += dt * (if c.rarity >= 4 then 70 else 40)
	end)
	r.Card.RarityLabel.Text = Config.Rarities[c.rarity].name .. "!"
	sound(if c.rarity >= 3 then "Milestone" else "Upgrade")
	Scene.Burst(a, c.rarity >= 4)
	if c.rarity >= 4 then
		Scene.Shake(1.2, 0.7)
		task.spawn(shake, r)
	end
	f.Visible = false
	detail(id)
	task.wait(if c.rarity >= 4 then 1.7 else 1.2)
	-- the card flies into its slot
	local target = slotCard(slot)
	stopRays()
	r.Rays.Visible = false
	local tw = TweenService:Create(r, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = target.Position, Size = UDim2.fromScale(target.Size.X.Scale * 0.6, target.Size.Y.Scale * 0.6) })
	tw:Play()
	tw.Completed:Wait()
	r.Visible = false
	Kit.Pop(target, 1.15)
	spinning = false
	draw()
	-- the server dresses your farmer in the new hat; the podium copy follows with a little puff
	task.delay(0.6, function()
		if Scene.Current() == "Classes" then
			Scene.ShowAvatar()
			Scene.Burst(a, false)
		end
	end)
	return id
end

local function canSpin(): boolean
	return (Store.Profile.luckySpins or 0) > 0 or (player:GetAttribute("Gems") or 0) >= Config.SpinCost
end

local function spin(slot: number?): string?
	if spinning then return nil end
	local target = slot or activeSlot()
	if not hasSlot(target) then
		Remotes.Get("PromptBuy"):FireServer("pass", "ExtraSlot")
		return nil
	end
	if not canSpin() then
		Remotes.Get("SpinClass"):FireServer(target) -- the server says how many gems are missing
		sound("Error")
		Kit.Pop(canvas().SpinBar.SpinButton, 1.12)
		return nil
	end
	answer = nil
	answered = false
	Remotes.Get("SpinClass"):FireServer(target)
	return reel(target)
end

local function setAuto(on: boolean)
	auto = on
	draw()
	if not on then return end
	task.spawn(function()
		while auto and Kit.IsOpen("Classes") do
			if not canSpin() then break end
			local id = spin()
			if not id or def(id).rarity >= Config.AutoStopRarity then break end
			task.wait(0.5)
		end
		auto = false
		if Kit.IsOpen("Classes") then draw() end
	end)
end

-- the button under a slot: unlock it, fill it, or play with it
local function slotPressed(n: number)
	if spinning then return end
	local id = slots()[n]
	if not hasSlot(n) then
		Remotes.Get("PromptBuy"):FireServer("pass", "ExtraSlot")
	elseif id == "" then
		task.spawn(spin, n)
	elseif n ~= activeSlot() then
		Remotes.Get("EquipClass"):FireServer(n)
		sound("Upgrade")
		task.delay(0.9, function()
			if Scene.Current() == "Classes" then
				Scene.ShowAvatar()
				Scene.Burst(rarityColours(def(id).rarity), false)
			end
		end)
	end
end

function ClassesUI.Open()
	Scene.Open("Classes", function()
		auto = false
		stopRays()
	end)
end

function ClassesUI.Start(playSound: (string, any) -> ())
	play = playSound
	local cv = canvas()
	for _, c in Config.Classes do
		local row = rowOf(c.id)
		if row then
			row.HatIcon.Image = IconMap["Hat" .. c.id] or ""
			Kit.Set(row.ChancePill.ChanceLabel, pct(Config.ClassOdds(c.id)))
			-- the whole row is a button: tap it to read what the class does
			local hit = Instance.new("TextButton")
			hit.Name = "TapButton"
			hit.Text = ""
			hit.BackgroundTransparency = 1
			hit.Size = UDim2.fromScale(1, 1)
			hit.ZIndex = 10
			hit.Parent = row
			Kit.Press(hit, function()
				if not spinning then
					detail(c.id)
					sound("UIHover", 1)
				end
			end)
		end
	end
	-- a button under slot 1 like the one under slot 2
	local b1 = cv:FindFirstChild("Slot1Button")
	if not b1 then
		b1 = cv.SwapButton:Clone()
		b1.Name = "Slot1Button"
		b1.Position = UDim2.new(cv.YourSlot.Position.X, cv.SwapButton.Position.Y)
		b1.Parent = cv
	end
	Kit.Press(b1, function() slotPressed(1) end)
	Kit.Press(cv.SwapButton, function() slotPressed(2) end)
	buildReveal(cv)
	local bar = cv.SpinBar
	Kit.Press(bar.SpinButton, function()
		if not spinning then task.spawn(spin) end
	end)
	Kit.Press(bar.AutoButton, function() setAuto(not auto) end)
	for _, n in { 1, 5, 10 } do
		local btn = bar:FindFirstChild("LuckySpin" .. n .. "Button")
		Kit.Press(btn, function() Remotes.Get("PromptBuy"):FireServer("product", "LuckySpin" .. n) end)
		-- the price comes from Config, so it always matches Creator Hub
		for _, p in Config.Products do
			if p.id == "LuckySpin" .. n then Kit.Set(btn.PriceLabel, "R$" .. p.price) end
		end
	end
	Kit.Press(bar.LuckButton, function()
		local p = Store.Profile
		if not (p.passes and p.passes.TwoXLuck) then Remotes.Get("PromptBuy"):FireServer("pass", "TwoXLuck") end
	end)
	Kit.Press(cv.BackButton, function()
		if spinning then return end
		auto = false
		Scene.Close()
	end)
	Kit.Press(cv.GemBar.AddButton, function()
		if spinning then return end
		auto = false
		Scene.Close()
		Kit.Open("RobuxStore")
	end)
	local spinFrame = flickFrame()
	spinFrame.Visible = false
	spinFrame.Parent = rowOf(Config.Classes[1].id)
	Remotes.Get("SpinResult").OnClientEvent:Connect(function(id)
		answer = id
		answered = true
	end)
	Kit.Opened:Connect(function(n)
		if n == "Classes" then
			picked = ""
			draw()
		end
	end)
	Store.Changed:Connect(function()
		if Kit.IsOpen("Classes") and not spinning then draw() end
	end)
end

return ClassesUI
