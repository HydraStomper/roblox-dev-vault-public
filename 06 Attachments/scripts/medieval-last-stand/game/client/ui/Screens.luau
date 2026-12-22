--!strict
-- Screens (StarterPlayerScripts.UI): shows and hides the imported screens in PlayerGui."Medieval Last Stand UI".
--   Layers  (LobbyHUD, Countdown, MatchHUD, MatchHUDPhone, Spectate, Popups) can be on together.
--   Windows (shop, loadout, locker, mastery, settings, results, crate reveal) open one at a time over a dark shade.
-- Opening a window (motion from the owner's reference video): the shade fades in, the window rises from below the
-- screen and settles from a little bigger, then its cards slide in from the left one by one; the lobby's side
-- buttons tuck away to the left. Closing: a tiny lift, then the window drops away; the side buttons come back.
-- Switching tabs keeps the window still and slides only the content in again.
-- Closing never blocks input: a new window can open while the old one is still leaving.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Signal"))
local UIAnim = require(script.Parent.UIAnim)

local Screens = {}

export type Screen = {
	name: string,
	gui: ScreenGui,
	canvas: Frame,
	window: GuiObject?,
	shades: { [GuiObject]: number },
	open: boolean,
	token: number,
}

local ORDER: { [string]: number } = {
	LobbyHUD = 5, MatchHUD = 5, MatchHUDPhone = 5, Spectate = 6, Countdown = 7,
	CrateReveal = 12, Popups = 20,
}
local WINDOW_ORDER = 10
local LAYERS = { LobbyHUD = true, Countdown = true, MatchHUD = true, MatchHUDPhone = true, Spectate = true, Popups = true }

local all: { [string]: Screen } = {}
local current: Screen? = nil

Screens.Opened = Signal.new() -- (name)
Screens.Closed = Signal.new() -- (name)

local function stagger(window: GuiObject)
	-- cards inside scroll lists and the big buttons pop in one after another
	local list: { GuiObject } = {}
	for _, d in window:GetDescendants() do
		if d:IsA("GuiButton") and d.Parent and (d.Parent:IsA("ScrollingFrame") or d.Parent == window) and d.Name ~= "CloseButton" then
			table.insert(list, d)
		end
	end
	table.sort(list, function(a, b)
		local pa, pb = a.AbsolutePosition, b.AbsolutePosition
		if math.abs(pa.Y - pb.Y) > 4 then return pa.Y < pb.Y end
		return pa.X < pb.X
	end)
	for i, b in list do
		if i > 14 then break end
		UIAnim.SlideFromLeft(b, 0.1 + i * UIAnim.Config.StaggerStep)
	end
end

-- The lobby's side menu buttons slide out of the way while a window is open (like the reference's hotbar).
local function sideButtons(): { GuiObject }
	local s = all.LobbyHUD
	if not s then return {} end
	local list: { GuiObject } = {}
	for _, c in s.canvas:GetChildren() do
		if c:IsA("GuiButton") and c.Name:match("Button$") then
			local home = UIAnim.Home(c)
			if home.X.Scale < 0.12 then table.insert(list, c) end
		end
	end
	table.sort(list, function(a, b) return UIAnim.Home(a).Y.Scale < UIAnim.Home(b).Y.Scale end)
	return list
end

local tucked = false
local function tuck(away: boolean)
	if tucked == away then return end
	tucked = away
	for i, b in sideButtons() do
		local home = UIAnim.Home(b)
		if away then
			UIAnim.Tween(b, 0.24, { Position = home - UDim2.fromScale(0.14, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		else
			task.delay(0.05 + (i - 1) * 0.04, function()
				if not tucked then UIAnim.Tween(b, 0.42, { Position = home }, Enum.EasingStyle.Back, Enum.EasingDirection.Out) end
			end)
		end
	end
end

local FOLDER = "Medieval Last Stand UI"

function Screens.Init()
	-- A Folder in StarterGui is copied again on every respawn (the match teleport respawns you), and Roblox
	-- removes everything that came from the old copy, even screens moved out of it. So each screen is cloned
	-- once by this script (script-made copies survive respawns) and every copy of the folder is removed.
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local folder = playerGui:WaitForChild(FOLDER)
	playerGui.ChildAdded:Connect(function(child: Instance)
		if child.Name == FOLDER then task.defer(child.Destroy, child) end
	end)
	for _, source in folder:GetChildren() do
		if not source:IsA("ScreenGui") then continue end
		local gui = source:Clone()
		gui:SetAttribute("Fitted", nil)
		gui.ResetOnSpawn = false
		gui.Parent = playerGui
		local canvas = gui:WaitForChild("Canvas") :: Frame
		local window: GuiObject? = nil
		for _, c in canvas:GetChildren() do
			if c:IsA("GuiObject") and c.Name:match("Window$") then window = c end
		end
		local shades: { [GuiObject]: number } = {}
		for _, n in { "Scrim", "DarkScrim" } do
			local s = gui:FindFirstChild(n)
			if s and s:IsA("GuiObject") then shades[s] = s.BackgroundTransparency end
		end
		gui.Enabled = false
		gui.ResetOnSpawn = false
		gui.DisplayOrder = ORDER[gui.Name] or WINDOW_ORDER
		all[gui.Name] = { name = gui.Name, gui = gui, canvas = canvas, window = window, shades = shades, open = false, token = 0 }
	end
	folder:Destroy()
	for _, s in all do
		Screens.LinkShadows(s.gui)
	end
end

-- Soft shadows (DevTools MLSUIShadows) sit next to their element as "<name>Shadow" with attribute ShadowFor.
-- Keep each one where its element is, as big as it is, and hidden when it is hidden.
function Screens.LinkShadows(root: Instance)
	for _, sh in root:GetDescendants() do
		local name = sh:GetAttribute("ShadowFor")
		if not (name and sh:IsA("GuiObject") and sh.Parent) then continue end
		local el = sh.Parent:FindFirstChild(name :: string)
		if not (el and el:IsA("GuiObject")) then continue end
		local shadow = sh :: GuiObject
		local function follow()
			local delta = (sh:GetAttribute("ShadowDelta") :: UDim2?) or UDim2.new()
			shadow.Position = el.Position + delta
			shadow.Visible = el.Visible
		end
		el:GetPropertyChangedSignal("Position"):Connect(follow)
		el:GetPropertyChangedSignal("Visible"):Connect(follow)
		sh:GetAttributeChangedSignal("ShadowDelta"):Connect(follow)
		follow()
		if shadow:IsA("ImageLabel") then
			-- grow and shrink with the element's animation scale
			local mine = Instance.new("UIScale")
			mine.Name = "FollowScale"
			mine.Parent = shadow
			local function watch(scale: Instance)
				if not scale:IsA("UIScale") then return end
				local base = (scale:GetAttribute("Base") :: number?) or scale.Scale
				local function copy()
					mine.Scale = scale.Scale / ((scale:GetAttribute("Base") :: number?) or base)
				end
				scale:GetPropertyChangedSignal("Scale"):Connect(copy)
				copy()
			end
			for _, c in el:GetChildren() do watch(c) end
			el.ChildAdded:Connect(watch)
		end
	end
end

function Screens.Get(name: string): Screen
	local s = all[name]
	assert(s, "Screens: no screen named " .. name)
	return s
end

function Screens.IsOpen(name: string): boolean
	return all[name] ~= nil and all[name].open
end

function Screens.Current(): string?
	return if current then current.name else nil
end

-- Layers: plain on/off; the caller animates the pieces it wants.
function Screens.Layer(name: string, on: boolean)
	local s = Screens.Get(name)
	s.open = on
	s.token += 1
	s.gui.Enabled = on
end

local function showShades(s: Screen, on: boolean, time: number?)
	for shade, t in s.shades do
		if on then
			shade.BackgroundTransparency = 1
			UIAnim.Shade(shade, t, time)
		else
			UIAnim.Shade(shade, 1, time or UIAnim.Config.CloseTime)
		end
	end
end

-- Open a window screen (closes the one that is open). `quiet` skips the shade (switching shop tabs).
function Screens.Open(name: string, quiet: boolean?)
	local s = Screens.Get(name)
	if current == s and s.open then return end
	local previous = current
	if previous and previous ~= s then Screens.Close(previous.name, quiet) end
	current = s
	s.open = true
	s.token += 1
	s.gui.Enabled = true
	if not quiet or not previous then showShades(s, true) else
		for shade, t in s.shades do shade.BackgroundTransparency = t end
	end
	local window = s.window
	if window then
		local home = UIAnim.Home(window)
		if quiet and previous then
			UIAnim.SetScale(window, 1)
			window.Position = home
		else
			UIAnim.WindowIn(window)
		end
		stagger(window)
	end
	tuck(true)
	Screens.Opened:Fire(name)
end

function Screens.Close(name: string?, quiet: boolean?)
	local s = if name then all[name] else current
	if not s or not s.open then return end
	s.open = false
	s.token += 1
	local token = s.token
	if current == s then current = nil end
	if quiet then
		s.gui.Enabled = false
	else
		showShades(s, false, UIAnim.Config.LiftTime + UIAnim.Config.DropTime)
		local window = s.window
		if window then
			UIAnim.WindowOut(window, function()
				if s.token == token then s.gui.Enabled = false end
			end)
			-- safety: never leave a closed screen switched on if a tween was cut short
			task.delay(UIAnim.Config.LiftTime + UIAnim.Config.DropTime + 0.3, function()
				if s.token == token and not s.open then s.gui.Enabled = false end
			end)
		else
			task.delay(UIAnim.Config.CloseTime, function()
				if s.token == token then s.gui.Enabled = false end
			end)
		end
	end
	if not current then tuck(false) end
	Screens.Closed:Fire(s.name)
end

function Screens.IsLayer(name: string): boolean
	return LAYERS[name] == true
end

return Screens
