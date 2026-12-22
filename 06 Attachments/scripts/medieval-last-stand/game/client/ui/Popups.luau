--!strict
-- Popups (StarterPlayerScripts.UI): toasts and the level-up window, all on the Popups screen.
--   Popups.Coins(amount)            top toast with a coin, slides down, waits, slides back up
--   Popups.Note(title, text)        top-middle toast with a banner (under the match status bar), drops down
--   Popups.LevelUp(level)           window that pops in over a dark shade
-- Every piece is hidden until used, so the screen can stay switched on.
local UIAnim = require(script.Parent.UIAnim)
local Screens = require(script.Parent.Screens)

local Popups = {}

local gui: ScreenGui
local shade: GuiObject?
local shadeT = 0.65
local coinsToast: GuiObject
local coinsText: TextLabel
local noteToast: GuiObject
local noteTitle: TextLabel
local noteText: TextLabel
local levelWindow: GuiObject
local levelNumber: TextLabel
local levelText: TextLabel
local afkWindow: GuiObject
local busy: { [GuiObject]: number } = {}

local function anyVisible(): boolean
	for _, o in { coinsToast, noteToast, levelWindow, afkWindow } do
		if o.Visible then return true end
	end
	return false
end

local function refresh()
	gui.Enabled = anyVisible()
end

local function toast(frame: GuiObject, from: UDim2, hold: number)
	local id = (busy[frame] or 0) + 1
	busy[frame] = id
	frame.Visible = true
	refresh()
	UIAnim.SlideIn(frame, from, 0, 0.5)
	UIAnim.Pop(frame, 0, 0.9)
	task.delay(hold, function()
		if busy[frame] ~= id then return end
		local t = UIAnim.SlideOut(frame, from, 0.3)
		t.Completed:Once(function()
			if busy[frame] == id then
				frame.Visible = false
				refresh()
			end
		end)
	end)
end

local function comma(n: number): string
	local s = tostring(math.floor(n + 0.5))
	while true do
		local r, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
		s = r
		if k == 0 then break end
	end
	return s
end
Popups.Comma = comma

function Popups.Coins(amount: number)
	coinsText.Text = "+" .. comma(amount) .. " COINS"
	toast(coinsToast, UDim2.fromScale(0, -0.12), 2.2)
end

function Popups.Note(title: string, text: string)
	noteTitle.Text = title
	noteText.Text = text
	toast(noteToast, UDim2.fromScale(0, -0.22), 2.6)
end

function Popups.LevelUp(level: number)
	levelNumber.Text = "LEVEL " .. level
	levelText.Text = "Great fighting! Keep going!"
	levelWindow.Visible = true
	refresh()
	if shade then
		shade.Visible = true
		shade.BackgroundTransparency = 1
		UIAnim.Shade(shade, shadeT)
	end
	UIAnim.SetScale(levelWindow, 0.5)
	UIAnim.ScaleTo(levelWindow, 1, 0.5, Enum.EasingStyle.Back)
	UIAnim.Pop(levelNumber, 0.25, 0.3)
end

local function closeLevel()
	if shade then UIAnim.Shade(shade, 1, 0.18) end
	local t = UIAnim.ScaleTo(levelWindow, 0.9, 0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	t.Completed:Once(function()
		levelWindow.Visible = false
		if shade and not afkWindow.Visible then shade.Visible = false end
		refresh()
	end)
end

function Popups.Init()
	local screen = Screens.Get("Popups")
	gui = screen.gui
	local c = screen.canvas
	for s, t in screen.shades do
		shade = s
		shadeT = t
	end
	coinsToast = c:WaitForChild("ToastCoins") :: GuiObject
	coinsText = coinsToast:FindFirstChild("ToastCoinsText", true) :: TextLabel
	noteToast = c:WaitForChild("ToastUnlock") :: GuiObject
	noteTitle = noteToast:FindFirstChild("ToastUnlockTitle", true) :: TextLabel
	noteText = noteToast:FindFirstChild("ToastUnlockText", true) :: TextLabel
	levelWindow = c:WaitForChild("LevelUpWindow") :: GuiObject
	levelNumber = levelWindow:FindFirstChild("LevelUpNumber", true) :: TextLabel
	levelText = levelWindow:FindFirstChild("LevelUpText", true) :: TextLabel
	afkWindow = c:WaitForChild("AfkWindow") :: GuiObject
	-- notifications sit at the top middle (owner, 2026-11-19), just under the match status bar and event banner:
	-- placed there in the design (DevTools.MLSUIAspect, 2026-11-21) and by UI.Layout
	-- no unlock list yet: the level-up window shows the level only
	local unlock = levelWindow:FindFirstChild("LevelUpUnlock")
	if unlock and unlock:IsA("GuiObject") then unlock.Visible = false end
	-- the two windows sat side by side in the design; one shows at a time, so it is centred in the design now
	UIAnim.Home(levelWindow)
	for _, o in { coinsToast, noteToast, levelWindow, afkWindow } do o.Visible = false end
	if shade then shade.Visible = false end
	local ok = levelWindow:FindFirstChild("LevelUpButton", true)
	if ok and ok:IsA("GuiButton") then UIAnim.Button(ok, closeLevel) end
	gui.Enabled = false
	screen.open = true -- managed here, not by Screens
end

return Popups
