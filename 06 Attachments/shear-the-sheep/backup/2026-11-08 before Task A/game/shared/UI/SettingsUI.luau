--!strict
-- SettingsUI: music, sounds, shake and low graphics. Sliders work by touch and mouse. Settings save with the profile.
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Store = require(Shared:WaitForChild("Store"))
local Signal = require(Shared:WaitForChild("Signal"))
local Kit = require(script.Parent.Kit)

local SettingsUI = {}
SettingsUI.Changed = Signal.new()

local values = { music = 0.7, sfx = 0.9, shake = true, low = false }

local function apply(key: string, value: any, send: boolean)
	values[key] = value
	if send then Remotes.Get("Setting"):FireServer(key, value) end
	SettingsUI.Changed:Fire(key, value)
end

local function slider(row: any, key: string)
	local bar = row.SliderBar
	local knob = bar.KnobButton
	local function show(v: number)
		knob.Position = UDim2.new(v - knob.Size.X.Scale / 2, 0, knob.Position.Y.Scale, 0)
	end
	local active = false
	local function set(x: number)
		local v = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
		show(v)
		apply(key, v, true)
	end
	local hit = Instance.new("TextButton")
	hit.Name = "DragArea"
	hit.Text = ""
	hit.BackgroundTransparency = 1
	hit.AnchorPoint = Vector2.new(0.5, 0.5)
	hit.Position = UDim2.fromScale(0.5, 0.5)
	hit.Size = UDim2.fromScale(1.1, 2.6)
	hit.ZIndex = 10
	hit.Parent = bar
	hit.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			active = true
			set(i.Position.X)
		end
	end)
	UserInputService.InputChanged:Connect(function(i)
		if active and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then set(i.Position.X) end
	end)
	UserInputService.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then active = false end
	end)
	return show
end

local function toggle(row: any, key: string)
	local bar = row.ToggleBar
	local knob = bar.KnobButton
	local bg = knob:FindFirstChildOfClass("UIGradient")
	local function show(on: boolean)
		knob.Position = UDim2.new(if on then 0.472 else 0, 0, 0, 0)
		if bg then
			bg.Color = if on then ColorSequence.new(Color3.fromHex("#F3FA2E"), Color3.fromHex("#44FF00")) else ColorSequence.new(Color3.fromHex("#FA572E"), Color3.fromHex("#FF0000"))
		end
	end
	local hit = Instance.new("TextButton")
	hit.Name = "TapArea"
	hit.Text = ""
	hit.BackgroundTransparency = 1
	hit.AnchorPoint = Vector2.new(0.5, 0.5)
	hit.Position = UDim2.fromScale(0.5, 0.5)
	hit.Size = UDim2.fromScale(2.2, 2.2)
	hit.ZIndex = 10
	hit.Parent = bar
	hit.Activated:Connect(function()
		Kit.Click:Fire()
		local v = not values[key]
		show(v)
		apply(key, v, true)
	end)
	return show
end

function SettingsUI.Start()
	Kit.Closer("Settings")
	local w = (Kit.Canvas("Settings") :: any).Window
	local showMusic = slider(w.MusicRow, "music")
	local showSfx = slider(w.SoundsRow, "sfx")
	local showShake = toggle(w.ShakeRow, "shake")
	local showLow = toggle(w.LowGraphicsRow, "low")
	local loaded = false
	Store.Changed:Connect(function()
		local s = Store.Profile.settings
		if s and not loaded then
			loaded = true
			showMusic(s.music)
			showSfx(s.sfx)
			showShake(s.shake)
			showLow(s.low)
			for k, v in s do apply(k, v, false) end
		end
	end)
end

return SettingsUI
