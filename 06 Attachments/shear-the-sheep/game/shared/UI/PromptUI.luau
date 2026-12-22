--!strict
-- PromptUI: every proximity prompt in the game's own style, in place of Roblox's default. On a computer it is a card in the world, measured in studs, so it does
-- not grow as you walk away, and it goes when the prompt's own distance ends. On a phone it is a big button on the screen, where a thumb always reaches it.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local Kit = require(script.Parent.Kit)
local Signal = require(script.Parent.Parent.Signal)

local PromptUI = {}
PromptUI.Changed = Signal.new() -- a phone prompt button came or went

local player = Players.LocalPlayer
local HEIGHT = 1.5 -- studs
local GENERIC = { View = true, Open = true, Claim = true } -- verbs that say less than the name after them
local cards: { [ProximityPrompt]: Instance } = {}
local template: any

local function custom(p: Instance)
	if p:IsA("ProximityPrompt") then p.Style = Enum.ProximityPromptStyle.Custom end
end

local function isTouch(): boolean
	return Kit.IsPhone()
end

local function press(prompt: ProximityPrompt)
	prompt:InputHoldBegin()
	task.wait(0.05)
	prompt:InputHoldEnd()
end

local function show(prompt: ProximityPrompt)
	if cards[prompt] then return end
	local touch = isTouch()
	-- Owner, Update 4: prompts were too long. One short word or two: "Upgrades", not "View: Upgrades"; "Unlock 250", not "Unlock 250: Clover Field".
	local text = if GENERIC[prompt.ActionText] and prompt.ObjectText ~= "" then prompt.ObjectText else prompt.ActionText
	local gui: any
	if touch then
		gui = Instance.new("ScreenGui")
		gui.DisplayOrder = 12
		gui.ResetOnSpawn = false
	else
		gui = Instance.new("BillboardGui")
		gui.Adornee = prompt.Parent :: any
		gui.AlwaysOnTop = true
		gui.LightInfluence = 0
		gui.ResetOnSpawn = false
		gui.MaxDistance = prompt.MaxActivationDistance + 8
		gui.Size = UDim2.fromScale(HEIGHT * math.max(3, #text * 0.36 + 1.2), HEIGHT)
	end
	gui.Name = "Prompt"
	local card = template:Clone()
	card.Name = "Card"
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	if touch then
		card.Position = UDim2.fromScale(0.5, 0.66)
		card.Size = UDim2.fromScale(math.clamp(#text * 0.02 + 0.1, 0.22, 0.45), 0.12)
	else
		card.Position = UDim2.fromScale(0.5, 0.5)
		card.Size = UDim2.fromScale(1, 1)
	end
	card.Visible = true
	card.Parent = gui
	Kit.Restyle(card, "orange", text)
	local cap = card:FindFirstChild("KeyCap")
	if cap then
		cap.Visible = not touch
		local key = cap:FindFirstChild("KeyLabel")
		if key then Kit.Set(key, prompt.KeyboardKeyCode.Name) end
	end
	local s = Instance.new("UIScale")
	s.Scale = 0.6
	s.Parent = card
	gui.Parent = player:WaitForChild("PlayerGui")
	TweenService:Create(s, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	if touch then
		local hit = Instance.new("TextButton")
		hit.Text = ""
		hit.BackgroundTransparency = 1
		hit.AnchorPoint = card.AnchorPoint
		hit.Position = card.Position
		hit.Size = card.Size
		hit.ZIndex = 20
		hit.Parent = gui
		hit.Activated:Connect(function() press(prompt) end)
		-- an open window has the screen: the button waits behind it
		gui.Enabled = not Kit.AnyOpen()
	end
	cards[prompt] = gui
	PromptUI.Changed:Fire()
end

local function hide(prompt: ProximityPrompt)
	local g = cards[prompt]
	if g then
		cards[prompt] = nil
		g:Destroy()
		PromptUI.Changed:Fire()
	end
end

-- true while a phone prompt button is on the screen
function PromptUI.TouchShown(): boolean
	for _, g in cards do
		if g:IsA("ScreenGui") and (g :: ScreenGui).Enabled then return true end
	end
	return false
end

function PromptUI.Start()
	template = Kit.Canvas("PromptCard"):WaitForChild("Card")
	Kit.Gui("PromptCard").Enabled = false
	for _, d in workspace:GetDescendants() do custom(d) end
	workspace.DescendantAdded:Connect(custom)
	ProximityPromptService.PromptShown:Connect(function(prompt) show(prompt) end)
	ProximityPromptService.PromptHidden:Connect(hide)
	Kit.Changed:Connect(function()
		local open = Kit.AnyOpen()
		for _, g in cards do
			if g:IsA("ScreenGui") then (g :: ScreenGui).Enabled = not open end
		end
		PromptUI.Changed:Fire()
	end)
end

return PromptUI
