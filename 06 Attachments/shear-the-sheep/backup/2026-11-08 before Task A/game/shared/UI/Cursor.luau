--!strict
-- Cursor: first person locks the mouse. A hidden Modal button frees it whenever a window or a Barn card is up, or while the player pressed Alt.
-- Alt again locks it. The lobby is third person, so nothing here runs there.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Kit = require(script.Parent.Kit)
local Signal = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Signal"))

local Cursor = {}
Cursor.Changed = Signal.new()
Cursor.AltFree = false

local player = Players.LocalPlayer
local modal: TextButton
local holds: { [string]: boolean } = {}

local function apply()
	local free = Cursor.AltFree or Kit.AnyOpen()
	for _ in holds do free = true end
	modal.Visible = free
	modal.Modal = free
	UserInputService.MouseIconEnabled = free
	Cursor.Changed:Fire(free)
end

function Cursor.IsFree(): boolean
	return modal ~= nil and modal.Visible
end

-- something on screen wants the mouse: the Barn card, a cutscene's Skip
function Cursor.Hold(reason: string, on: boolean)
	holds[reason] = if on then true else nil
	apply()
end

function Cursor.Start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "CursorFree"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = -10
	gui.Parent = player:WaitForChild("PlayerGui")
	modal = Instance.new("TextButton")
	modal.Name = "Modal"
	modal.Text = ""
	modal.BackgroundTransparency = 1
	modal.Size = UDim2.fromOffset(0, 0)
	modal.Visible = false
	modal.Parent = gui
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then return end
		if input.KeyCode == Enum.KeyCode.LeftAlt or input.KeyCode == Enum.KeyCode.RightAlt then
			Cursor.AltFree = not Cursor.AltFree
			apply()
		end
	end)
	Kit.Changed:Connect(apply)
	apply()
end

return Cursor
