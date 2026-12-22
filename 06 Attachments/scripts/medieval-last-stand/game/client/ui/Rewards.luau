--!strict
-- Rewards (StarterPlayerScripts.UI, 2026-11-20): the "you got it!" moment for coins and gems. A big "+150" pops in
-- the middle of the screen, a shower of coin (or gem) icons bursts out and flies into the coin (gem) counter at the
-- top, the counter bumps as each one lands, with a coin sound. Used by the daily reward and the Lucky Spin.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local UIAnim = require(script.Parent.UIAnim)
local Screens = require(script.Parent.Screens)
local Style = require(script.Parent.Style)

local Rewards = {}

local player = Players.LocalPlayer
local DARK = Color3.fromRGB(28, 22, 18)
local sound: ((name: string, pitch: number?) -> ())? = nil

function Rewards.SetSound(play: (name: string, pitch: number?) -> ())
	sound = play
end

local function find(root: Instance, name: string): any
	return root:FindFirstChild(name, true)
end

local gui: ScreenGui? = nil
local function layer(): ScreenGui
	if gui and gui.Parent then return gui end
	local g = Instance.new("ScreenGui")
	g.Name = "RewardFx"
	g.IgnoreGuiInset = true
	g.ResetOnSpawn = false
	g.DisplayOrder = 60
	g.Parent = player:WaitForChild("PlayerGui")
	gui = g
	return g
end

-- kind = "Coins" | "Gems"
function Rewards.Burst(kind: string, amount: number)
	local g = layer()
	local lobby = Screens.Get("LobbyHUD").canvas
	local icon = find(lobby, if kind == "Gems" then "GemsIcon" else "CoinsIcon") :: ImageLabel?
	local counter = find(lobby, if kind == "Gems" then "GemsValue" else "CoinsValue") :: GuiObject?
	local size = g.AbsoluteSize
	local mid = Vector2.new(size.X / 2, size.Y * 0.45)
	local target = if icon and icon.Visible then icon.AbsolutePosition + icon.AbsoluteSize / 2 + Vector2.new(0, 36) else Vector2.new(size.X * 0.8, 40)
	-- the big number
	local big = Instance.new("TextLabel")
	big.BackgroundTransparency = 1
	big.AnchorPoint = Vector2.new(0.5, 0.5)
	big.Position = UDim2.fromOffset(mid.X, mid.Y - size.Y * 0.12)
	big.Size = UDim2.fromScale(0.4, 0.1)
	big.TextScaled = true
	big.Text = "+" .. tostring(amount) .. (if kind == "Gems" then " GEMS" else " COINS")
	big.TextColor3 = if kind == "Gems" then Style.GEM else Style.NUMBER
	Style.Text(big, true, 4)
	local s = big:FindFirstChildOfClass("UIStroke") :: UIStroke
	big.Parent = g
	UIAnim.Pop(big, 0, 0.3)
	task.delay(1.4, function()
		TweenService:Create(big, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
		TweenService:Create(s, TweenInfo.new(0.4), { Transparency = 1 }):Play()
		task.delay(0.45, function() big:Destroy() end)
	end)
	if sound then (sound :: any)(if kind == "Gems" then "RewardSmall" else "Coins") end
	-- the shower
	local count = math.clamp(math.floor(4 + amount / 40), 5, 14)
	for i = 1, count do
		local c = Instance.new("ImageLabel")
		c.BackgroundTransparency = 1
		c.Image = if icon then icon.Image else ""
		c.AnchorPoint = Vector2.new(0.5, 0.5)
		c.Size = UDim2.fromOffset(42, 42)
		c.Position = UDim2.fromOffset(mid.X, mid.Y)
		c.ZIndex = 5
		c.Parent = g
		local angle = math.random() * math.pi * 2
		local out = mid + Vector2.new(math.cos(angle), math.sin(angle)) * (60 + math.random() * 110)
		TweenService:Create(c, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(out.X, out.Y) }):Play()
		task.delay(0.4 + i * 0.05, function()
			local fly = TweenService:Create(c, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ Position = UDim2.fromOffset(target.X, target.Y), Size = UDim2.fromOffset(26, 26) })
			fly:Play()
			fly.Completed:Once(function()
				c:Destroy()
				if counter then UIAnim.Bump(counter, 1.15) end
				if sound and i % 3 == 0 then (sound :: any)("ReelTick", 1.2 + i * 0.03) end
			end)
		end)
	end
end

return Rewards
