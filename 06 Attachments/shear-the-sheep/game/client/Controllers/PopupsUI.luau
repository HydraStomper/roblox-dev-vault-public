--!strict
-- PopupsUI: combo counter, SHEARED!, +coins, the coin fountain, the big sale pop-up, mutation tag, FULL hint. Each template is reused, nothing is rebuilt.
-- Messages live in UI/Notify. The coin fountain flies real coin icons from the press to the HUD's coin box.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local IconMap = require(Shared:WaitForChild("IconMap"))
local UI = Shared:WaitForChild("UI")
local Kit = require(UI:WaitForChild("Kit"))
local Notify = require(UI:WaitForChild("Notify"))
local Fx = require(script.Parent.Fx)

local Popups = {}

local player = Players.LocalPlayer
local c: any
local comboEnd = 0
local fountain: ScreenGui
local spareCoins: { ImageLabel } = {}
local jackpot = false -- the coin fountain in progress is the first sale's

local function flash(g: any, seconds: number)
	g.Visible = true
	Kit.Pop(g, 1.3)
	local stamp = os.clock()
	g:SetAttribute("Stamp", stamp)
	task.delay(seconds, function()
		if g:GetAttribute("Stamp") == stamp then g.Visible = false end
	end)
end

local function coinsPop(amount: number, seconds: number)
	Kit.Set(c.CoinsPop.AmountLabel, "+" .. Kit.Num(amount))
	flash(c.CoinsPop, seconds)
end

local function bigSale(amount: number)
	Kit.Show(c.ShearedLabel, false) -- both use the same spot
	Kit.Set(c.BigSale.BigSaleLabel, "BIG SALE!")
	Kit.Set(c.BigSale.AmountLabel, "+" .. Kit.Num(amount))
	c.BigSale.Visible = true
	Kit.Pop(c.BigSale, 1.6)
	Fx.Sound("Fanfare")
	local stamp = os.clock()
	c.BigSale:SetAttribute("Stamp", stamp)
	task.delay(1.9, function()
		if c.BigSale:GetAttribute("Stamp") == stamp then c.BigSale.Visible = false end
	end)
end

-- One coin: up and out of the press, then a quick curve into the coin box.
local function launch(start: Vector2, goal: Vector2, size: number, index: number, count: number)
	local coin = table.remove(spareCoins)
	if not coin then
		local made = Instance.new("ImageLabel")
		made.BackgroundTransparency = 1
		made.AnchorPoint = Vector2.new(0.5, 0.5)
		made.Image = IconMap.Coin or ""
		made.Parent = fountain
		coin = made
	end
	local img = coin :: ImageLabel
	local cam = workspace.CurrentCamera
	local vs = cam.ViewportSize
	img.Size = UDim2.fromOffset(size, size)
	img.Position = UDim2.fromOffset(start.X, start.Y)
	img.Rotation = math.random(-30, 30)
	img.Visible = true
	local top = start + Vector2.new((math.random() * 2 - 1) * vs.X * 0.13, -vs.Y * (0.12 + math.random() * 0.14))
	local up = TweenService:Create(img, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(top.X, top.Y) })
	up:Play()
	up.Completed:Once(function()
		local fly = TweenService:Create(img, TweenInfo.new(0.36, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.fromOffset(goal.X, goal.Y), Rotation = img.Rotation + 180, Size = UDim2.fromOffset(size * 0.6, size * 0.6),
		})
		fly:Play()
		fly.Completed:Once(function()
			img.Visible = false
			table.insert(spareCoins, img)
			Fx.Sound("Coin", { pitch = 1 + index / count * 0.5 })
			Kit.Pop(Kit.Canvas("RunHUD"):FindFirstChild("CoinBox") :: any, 1.1)
		end)
	end)
end

local function coinFountain(p: number, amount: number)
	local cam = workspace.CurrentCamera
	local box = Kit.Canvas("RunHUD"):FindFirstChild("CoinBox") :: GuiObject
	local vs = cam.ViewportSize
	local start = Vector2.new(vs.X * 0.5, vs.Y * 0.55)
	local at = ReplicatedStorage.RunState:GetAttribute("Press" .. p) :: Vector3?
	if at then
		local v, on = cam:WorldToViewportPoint(at + Vector3.new(0, 8, 0))
		if on then start = Vector2.new(v.X, v.Y) end
	end
	local goal = box.AbsolutePosition + box.AbsoluteSize * Vector2.new(0.14, 0.5)
	local n = math.clamp(math.floor(math.sqrt(amount)) + 5, 6, 16)
	local size = math.floor(vs.Y * 0.065)
	if jackpot then n, size = 30, math.floor(vs.Y * 0.08) end
	for i = 1, n do
		task.delay((i - 1) * (if jackpot then 0.06 else 0.045), launch, start, goal, size, i, n)
	end
end

-- Owner, Update 4: a new player's very first sale is a jackpot. A FIRST SALE! banner, a burst of confetti and stars out of the press, and a long
-- stream of coins into the coin box, each landing a little higher in pitch. Only once, and only in the tutorial.
local firstSaleDone = false
local function firstSale(p: number, amount: number): boolean
	if firstSaleDone then return false end
	firstSaleDone = true
	if Kit.Canvas("RunHUD"):GetAttribute("Learning") ~= true then return false end
	Kit.Show(c.ShearedLabel, false)
	Kit.Set(c.BigSale.BigSaleLabel, "FIRST SALE!")
	Kit.Set(c.BigSale.AmountLabel, "+" .. Kit.Num(amount))
	c.BigSale.Visible = true
	Kit.Pop(c.BigSale, 1.7)
	Fx.Sound("Milestone")
	local stamp = os.clock()
	c.BigSale:SetAttribute("Stamp", stamp)
	task.delay(2.6, function()
		if c.BigSale:GetAttribute("Stamp") == stamp then c.BigSale.Visible = false end
	end)
	local at = ReplicatedStorage.RunState:GetAttribute("Press" .. p) :: Vector3?
	if at then
		for i = 0, 2 do
			task.delay(i * 0.25, function()
				Fx.Emit("Confetti", at + Vector3.new(0, 10, 0), 60)
				Fx.Emit("Star", at + Vector3.new(0, 8, 0), 18)
				Fx.Emit("Ring", at + Vector3.new(0, 3, 0), 1)
			end)
		end
	end
	if Fx.Shake then Fx.CameraShake:Fire(0.3, 0.3) end
	jackpot = true
	coinFountain(p, amount)
	jackpot = false
	return true
end

function Popups.Init() end

function Popups.Start()
	c = Kit.Canvas("RunPopups")
	Kit.Gui("RunPopups").Enabled = true
	Kit.Gui("RunPopups").DisplayOrder = 5
	for _, name in { "ShearedLabel", "ComboCounter", "CoinsPop", "MutationTag", "FullHint", "HighHint", "PlusOne", "CarryBoxFull", "BigSale" } do
		local g = c:FindFirstChild(name)
		if g then Kit.Show(g, false) end
	end
	fountain = Instance.new("ScreenGui")
	fountain.Name = "CoinFountain"
	fountain.IgnoreGuiInset = true
	fountain.DisplayOrder = 9
	fountain.ResetOnSpawn = false
	fountain.Parent = player:WaitForChild("PlayerGui")
	Fx.ComboSignal:Connect(function(n)
		if n < 3 then return end
		Kit.Set(c.ComboCounter.ComboValueLabel, "x" .. n)
		c.ComboCounter.Visible = true
		Kit.Pop(c.ComboCounter, 1.18)
		comboEnd = os.clock() + Config.Shear.comboWindow
		task.delay(Config.Shear.comboWindow + 0.05, function()
			if os.clock() >= comboEnd then c.ComboCounter.Visible = false end
		end)
	end)
	Fx.ShearedSignal:Connect(function(v, mine)
		if not mine then return end
		local label = c.ShearedLabel
		Kit.Show(label, true)
		Kit.Pop(label, 1.4)
		local stamp = os.clock()
		label:SetAttribute("Stamp", stamp)
		task.delay(1, function()
			if label:GetAttribute("Stamp") == stamp then Kit.Show(label, false) end
		end)
		if v.m > 1 then
			local m = Config.Mutations[v.m]
			Kit.Set(c.MutationTag.Label, string.upper(m.name) .. " x" .. m.mult)
			c.MutationTag.Icon.Image = IconMap["Sheep" .. m.id] or ""
			flash(c.MutationTag, 2)
		end
	end)
	Remotes.Get("SellFx").OnClientEvent:Connect(function(p, _, amount)
		if ReplicatedStorage.RunState:GetAttribute("NoRewards") == true then return end -- the Studio-only No Rewards test shows no coins (Task A)
		if firstSale(p, amount) then return end
		if amount >= Config.BigSale * Config.Pastures[p].coins then bigSale(amount) else coinsPop(amount, 1.4) end
		coinFountain(p, amount)
	end)
	-- a full basket: the strip stays until it is sold, and pops again when a kid keeps trying
	local function full()
		c.FullHint.Visible = ((player:GetAttribute("Carry") or 0) :: number) >= ((player:GetAttribute("CarryMax") or 1) :: number)
	end
	player:GetAttributeChangedSignal("Carry"):Connect(full)
	player:GetAttributeChangedSignal("CarryMax"):Connect(full)
	Fx.FullSignal:Connect(function() Kit.Pop(c.FullHint, 1.15) end)
	-- Task C: the words match what a kid sees (the SELL sign), and the lift line says what to do with the lift you have, or where to get one
	Kit.Set(c.FullHint.Label, "Basket full! Walk onto the SELL pad")
	Fx.TooHigh:Connect(function()
		local Store = require(Shared:WaitForChild("Store"))
		local has = (Store.Run.lift or "") ~= ""
		Kit.Set(c.HighHint.Label, if not has then "Too high! Get a Lift at the Gear Shed"
			elseif Kit.IsPhone() then "Too high! Tap the lift button to go up"
			else "Too high! Press 3 for your lift")
		flash(c.HighHint, 1.8)
	end)
	-- the +1 in the video: it floats up from the wool that just came off
	Fx.PlusOne:Connect(function(pos)
		local cam = workspace.CurrentCamera
		local v, on = cam:WorldToViewportPoint(pos)
		if not on then return end
		local g = c.PlusOne:Clone()
		g.Visible = true
		g.AnchorPoint = Vector2.new(0.5, 0.5)
		local parent = c.PlusOne.Parent :: GuiObject
		local x = (v.X - parent.AbsolutePosition.X) / parent.AbsoluteSize.X + (math.random() - 0.5) * 0.02
		local y = (v.Y - parent.AbsolutePosition.Y) / parent.AbsoluteSize.Y
		g.Position = UDim2.fromScale(x, y)
		g.Parent = parent
		TweenService:Create(g, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromScale(x, y - 0.09) }):Play()
		local fadeOut = TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		TweenService:Create(g, fadeOut, { TextTransparency = 1 }):Play()
		for _, d in g:GetDescendants() do
			if d:IsA("UIStroke") then TweenService:Create(d, fadeOut, { Transparency = 1 }):Play() end
		end
		task.delay(0.6, function() g:Destroy() end)
	end)
	Notify.Shown:Connect(function(kind) Fx.Sound(if kind == "gem" then "Coin" elseif kind == "warn" then "Error" else "Notify") end)
	Notify.Start()
end

return Popups
