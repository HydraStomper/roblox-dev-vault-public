--!strict
-- LiftClient: key 3, or the third hotbar slot, sets the lift down under you and folds it away again. While it is out, hold Space to rise and Left Shift to
-- sink; let go and it stops. An Up and a Down button show on every device while it is out. The deck is this player's physics, so the target is set here at
-- once, and the server is told.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Store = require(Shared:WaitForChild("Store"))
local UI = Shared:WaitForChild("UI")
local Kit = require(UI:WaitForChild("Kit"))
local Notify = require(UI:WaitForChild("Notify"))
local Fx = require(script.Parent.Fx)

local Lift = {}

local player = Players.LocalPlayer
local dir = 0
local bound = false
local hum: Sound? = nil
local buttons: Frame? = nil
local told = false
local scales: { [number]: UIScale } = {} -- the Up (1) and Down (-1) buttons' press scale
local PRIORITY = Enum.ContextActionPriority.High.Value + 10 -- above jumping and shift lock

local function mine(): (Model?, BasePart?, AlignPosition?)
	local f = workspace:FindFirstChild("Lifts")
	local m = f and f:FindFirstChild("Lift_" .. player.UserId) :: Model?
	local deck = m and m:FindFirstChild("Deck") :: BasePart?
	local align = deck and deck:FindFirstChild("Rise") :: AlignPosition?
	return m, deck, align
end

local function motor(on: boolean)
	if on and not hum then
		hum = Fx.Sound("Buzz", { pitch = 0.45, volume = 0.18 })
		if hum then hum.Looped = true end
	elseif not on and hum then
		hum:Stop()
		hum:Destroy()
		hum = nil
	end
end

local function setDir(d: number)
	if d == dir then return end
	dir = d
	local m, deck, align = mine()
	if not m or not deck or not align then
		dir = 0
		motor(false)
		return
	end
	local ground = (m:GetAttribute("Ground") or deck.Position.Y) :: number
	local top = (m:GetAttribute("Top") or ground + Config.Lifts[1].height) :: number
	local y = if d > 0 then top elseif d < 0 then ground else deck.Position.Y
	align.Position = Vector3.new(deck.Position.X, y, deck.Position.Z)
	Remotes.Get("LiftMove"):FireServer(d, if d == 0 then deck.Position.Y else nil)
	motor(d ~= 0)
	Fx.Sound("UIClick", { pitch = if d > 0 then 1.15 elseif d < 0 then 0.85 else 1 })
	-- the matching button presses in, whether a key, a click or a finger moved the lift
	for k, s in scales do s.Scale = if k == d then 0.92 else 1 end
end

local function action(_name: string, state: Enum.UserInputState, input: InputObject): Enum.ContextActionResult
	local d = if input.KeyCode == Enum.KeyCode.Space then 1 else -1
	if state == Enum.UserInputState.Begin then
		setDir(d)
	elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
		if dir == d then setDir(0) end
	end
	return Enum.ContextActionResult.Sink
end

-- a button: hold to move, let go to stop. Built from the prompt card, so it matches the game's buttons. Owner, Update 5: on every device, so it is clear
-- what the lift does. A computer shows the key on it (the cursor is locked in first person, so the key is how you use it there); a phone shows an arrow.
local function holdButton(gui: GuiObject, name: string, text: string, x: number, y: number, d: number, key: string?)
	local card = (Kit.Canvas("PromptCard") :: any).Card:Clone()
	card.Name = name
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(x, y)
	card.Size = UDim2.fromScale(0.15, 0.075)
	card.Visible = true
	local cap = card:FindFirstChild("KeyCap")
	if cap then
		cap.Visible = key ~= nil
		local kl = cap:FindFirstChild("KeyLabel")
		if kl and key then Kit.Set(kl, key) end
	end
	Kit.Restyle(card, if d > 0 then "cyan" else "gray", text, if key then nil else "ArrowUp")
	local icon = card:FindFirstChild("Icon") :: ImageLabel?
	if icon and d < 0 then icon.Rotation = 180 end
	card.Parent = gui
	local hit = Instance.new("TextButton")
	hit.Name = "Hit"
	hit.Text = ""
	hit.BackgroundTransparency = 1
	hit.AnchorPoint = card.AnchorPoint
	hit.Position = card.Position
	hit.Size = card.Size
	hit.ZIndex = 20
	hit.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = card
	scales[d] = scale
	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			scale.Scale = 0.92
			setDir(d)
			-- the finger can slide off the button: its own end still stops the lift
			local c: RBXScriptConnection
			c = input:GetPropertyChangedSignal("UserInputState"):Connect(function()
				if input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel then
					c:Disconnect()
					scale.Scale = 1
					if dir == d then setDir(0) end
				end
			end)
		end
	end)
end

local function phoneButtons(on: boolean)
	local touch = Kit.IsPhone()
	if on and not buttons then
		-- inside the run HUD's own frame, so the buttons follow the same layout as everything else on every screen shape
		local gui = Instance.new("Frame")
		gui.Name = "LiftButtons"
		gui.BackgroundTransparency = 1
		gui.Size = UDim2.fromScale(1, 1)
		gui.ZIndex = 5
		if touch then
			-- phone (owner, Update 5: nothing may cover other UI): stacked on the right above the gems, left of the Index button, away from the
			-- thumbstick on the left and the jump button in the corner
			holdButton(gui, "UpButton", "UP", 0.77, 0.62, 1, nil)
			holdButton(gui, "DownButton", "DOWN", 0.77, 0.72, -1, nil)
		else
			-- computer: side by side above the hotbar, below the "Cursor free" hint
			holdButton(gui, "UpButton", "UP", 0.41, 0.79, 1, "Space")
			holdButton(gui, "DownButton", "DOWN", 0.59, 0.79, -1, "Shift")
		end
		gui.Parent = Kit.Canvas("RunHUD")
		buttons = gui
	elseif not on and buttons then
		buttons:Destroy()
		buttons = nil
		table.clear(scales)
	end
end

local function onLift()
	local out = player:GetAttribute("LiftUp") == true
	if out and not bound then
		bound = true
		ContextActionService:BindActionAtPriority("LiftUp", action, false, PRIORITY, Enum.KeyCode.Space)
		ContextActionService:BindActionAtPriority("LiftDown", action, false, PRIORITY, Enum.KeyCode.LeftShift)
		if not told and UserInputService.KeyboardEnabled then
			told = true
			Notify.Show("Hold SPACE to go up, SHIFT to go down")
		end
	elseif not out and bound then
		bound = false
		ContextActionService:UnbindAction("LiftUp")
		ContextActionService:UnbindAction("LiftDown")
		dir = 0
		motor(false)
	end
	phoneButtons(out)
end

function Lift.Use()
	if not Config.LiftIndex[Store.Run.lift or ""] then return end
	Remotes.Get("UseLift"):FireServer()
end

function Lift.Init() end

function Lift.Start()
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.Three then Lift.Use() end
	end)
	player:GetAttributeChangedSignal("LiftUp"):Connect(onLift)
	-- the motor sound stops when the deck reaches its stop, not only when the key is let go
	RunService.Heartbeat:Connect(function()
		if dir == 0 or not hum then return end
		local _, deck, align = mine()
		if not deck or not align or math.abs(deck.Position.Y - align.Position.Y) < 0.15 then motor(false) end
	end)
end

return Lift
