--!strict
-- CityMapController (client, Free Roam): the full-screen city map. MAP button (right column, under LEADERBOARD), the
-- G key or the gamepad's Select button opens and closes it. It draws Shared.CityMapData (baked by BakeCityMap: phones stream
-- the city in, so far roads are not on the client): sea, land, every road, the big sights with names, district names,
-- taxi stops (names from the second zoom step up), and a YOU arrow that follows the player. + and - zoom (3 steps),
-- drag (mouse or finger) moves the map; it opens centred on the player.
-- TRAVEL (2026-11-14): a list of Shared.TravelSpots on the map; picking one asks TravelService to move the player (and
-- their car) there. The server says no while a passenger is boarding or riding, and for 8 s after a trip.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local UIKit = require(Shared:WaitForChild("UIKit"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local TravelSpots = require(Shared:WaitForChild("TravelSpots"))
local C = UIKit.C

local CityMapController = {}
local player = Players.LocalPlayer

local SEA = Color3.fromRGB(40, 110, 170)
local LAND = Color3.fromRGB(226, 208, 168)
local ROAD = Color3.fromRGB(70, 72, 80)
local ZOOMS = { 1, 2, 4 } -- times the "whole city" scale

type Data = { bounds: { number }, roads: { { number } }, land: { { number } }, places: { { any } } }
type Label = { l: TextLabel, dot: Frame?, kind: string, size: number }

function CityMapController.Start()
	local data = require(Shared:WaitForChild("CityMapData")) :: Data
	local b = data.bounds
	local worldW, worldH = b[3] - b[1], b[4] - b[2]

	local gui = UIKit.gui("CityMap", 8)
	local panel = UIKit.panel(gui, "CITY MAP", 0.94, 0.9, 1.9)
	-- the view: a clipped window; the canvas inside it holds the whole city at canvas scale (pixels per stud set on zoom)
	local view = UIKit.new("Frame", { Name = "View", Position = UDim2.fromScale(0.03, 0.18), Size = UDim2.fromScale(0.94, 0.78),
		BackgroundColor3 = SEA, ClipsDescendants = true, Active = true }, panel.frame)
	UIKit.round(view, 0.04)
	local canvas = UIKit.new("Frame", { Name = "Canvas", BackgroundTransparency = 1, Size = UDim2.fromOffset(worldW, worldH) }, view)
	local scaleObj = UIKit.new("UIScale", { Scale = 1 }, canvas)

	-- world (x, z) -> canvas offset (1 stud = 1 canvas pixel before UIScale)
	local function at(x: number, z: number): UDim2 return UDim2.fromOffset(x - b[1], z - b[2]) end
	local function rect(r: { number }, color: Color3, z: number)
		UIKit.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = at(r[1], r[2]), Size = UDim2.fromOffset(r[4], r[3]),
			Rotation = r[5], BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z }, canvas)
	end
	for _, r in data.land do rect(r, LAND, 1) end
	for _, r in data.roads do rect(r, ROAD, 2) end

	-- labels keep their screen size whatever the zoom: they are sized in canvas pixels / zoom on every change
	local labels: { Label } = {}
	for _, p in data.places do
		local name, x, z, kind = p[1] :: string, p[2] :: number, p[3] :: number, p[4] :: string
		if kind == "sight" or kind == "stop" then
			local dot = UIKit.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = at(x, z), BackgroundColor3 = if kind == "sight" then C.YEL else C.WHITE,
				ZIndex = 4 }, canvas)
			UIKit.round(dot, 1)
			UIKit.stroke(dot, C.BLK, 1.5)
			local l = UIKit.label(canvas, { Text = name, AnchorPoint = Vector2.new(0, 0.5), Position = at(x, z), ZIndex = 5, TextWrapped = false,
				TextColor3 = if kind == "sight" then C.YEL else C.WHITE, TextXAlignment = Enum.TextXAlignment.Left })
			table.insert(labels, { l = l, dot = dot, kind = kind, size = if kind == "sight" then 1 else 0.75 })
		else
			local l = UIKit.label(canvas, { Text = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = at(x, z), ZIndex = 3, TextWrapped = false,
				TextColor3 = if kind == "sea" then Color3.fromRGB(200, 230, 255) else Color3.fromRGB(120, 96, 60), TextTransparency = 0.15 })
			local s = l:FindFirstChildOfClass("UIStroke")
			if s then s.Transparency = 0.6 end
			table.insert(labels, { l = l, kind = kind, size = 1.6 })
		end
	end
	-- the player's arrow
	local you = UIKit.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 8 }, canvas)
	local arrow = UIKit.label(you, { Text = "▲", Size = UDim2.fromScale(1, 1), TextColor3 = C.PINK, ZIndex = 8 })
	local youText = UIKit.label(you, { Text = "YOU", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromScale(2.2, 0.8), TextColor3 = C.PINK, ZIndex = 8 })

	local zoom = 1
	local base = 1 -- canvas pixels per stud that fit the whole city in the view
	local offset = Vector2.zero -- canvas top-left in view pixels
	local function clampOffset()
		local s = base * ZOOMS[zoom]
		local vw, vh = view.AbsoluteSize.X, view.AbsoluteSize.Y
		local cw, ch = worldW * s, worldH * s
		local function clampAxis(o: number, c: number, v: number): number
			if c <= v then return (v - c) / 2 end
			return math.clamp(o, v - c, 0)
		end
		offset = Vector2.new(clampAxis(offset.X, cw, vw), clampAxis(offset.Y, ch, vh))
		canvas.Position = UDim2.fromOffset(offset.X, offset.Y)
	end
	local function relabel()
		local s = base * ZOOMS[zoom]
		scaleObj.Scale = s
		local px = math.max(view.AbsoluteSize.Y * 0.032, 11) / s -- a label's height in canvas pixels
		for _, lb in labels do
			local h = px * lb.size
			if lb.kind == "area" or lb.kind == "sea" then
				lb.l.Size = UDim2.fromOffset(h * 9, h * 1.4)
				lb.l.Visible = zoom < 3 or lb.kind == "sea"
			else
				lb.l.Size = UDim2.fromOffset(h * 11, h)
				lb.l.AnchorPoint = Vector2.new(-0.05, 0.5)
				lb.l.Visible = lb.kind == "sight" or zoom >= 2
				if lb.dot then lb.dot.Size = UDim2.fromOffset(h * 0.6, h * 0.6) end
			end
		end
		you.Size = UDim2.fromOffset(px * 1.6, px * 1.6)
		_ = youText
	end
	local function centreOn(x: number, z: number)
		local s = base * ZOOMS[zoom]
		offset = view.AbsoluteSize / 2 - Vector2.new((x - b[1]) * s, (z - b[2]) * s)
		clampOffset()
	end
	local function fit()
		base = math.min(view.AbsoluteSize.X / worldW, view.AbsoluteSize.Y / worldH)
		relabel()
		clampOffset()
	end
	local function playerPos(): Vector3?
		local ch = player.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		return if root and root:IsA("BasePart") then root.Position else nil
	end
	local function setZoom(z: number)
		local mid = (view.AbsoluteSize / 2 - offset) / (base * ZOOMS[zoom]) -- canvas point at the middle of the view
		zoom = math.clamp(z, 1, #ZOOMS)
		relabel()
		local s = base * ZOOMS[zoom]
		offset = view.AbsoluteSize / 2 - mid * s
		clampOffset()
	end
	UIKit.button(panel.frame, "+", 0.62, 0.05, 0.08, 0.1, C.GREEN, function() setZoom(zoom + 1) end)
	UIKit.button(panel.frame, "-", 0.72, 0.05, 0.08, 0.1, C.TEAL, function() setZoom(zoom - 1) end)

	-- TRAVEL: a column of places over the left of the map (the MAP button sits over the right edge)
	local list = UIKit.box(panel.frame, 0.04, 0.2, 0.26, 0.74, C.NAVY, { BackgroundTransparency = 0.08, Visible = false, ZIndex = 5 })
	UIKit.round(list, 0.06)
	UIKit.stroke(list, C.YEL, 3)
	local note = UIKit.label(list, { Text = "Where to?", Position = UDim2.fromScale(0.06, 0.02), Size = UDim2.fromScale(0.88, 0.1),
		TextColor3 = C.YEL, ZIndex = 6 })
	local busy = false
	for i, s in TravelSpots do
		local btn = UIKit.button(list, s.name, 0.06, 0.13 + (i - 1) * 0.143, 0.88, 0.12, C.TEAL, function()
			if busy then return end
			busy = true
			note.Text = "Going..."
			Remotes.Get("Travel"):FireServer({ spot = i })
		end)
		btn.ZIndex = 6
	end
	UIKit.button(panel.frame, "TRAVEL", 0.42, 0.05, 0.18, 0.1, C.ORANGE, function()
		list.Visible = not list.Visible
		note.Text = "Where to?"
	end)
	Remotes.Get("Travel").OnClientEvent:Connect(function(msg: any)
		busy = false
		if type(msg) ~= "table" then return end
		if msg.ok then
			list.Visible = false
			UIKit.show(panel, false)
			UIKit.sounds:Play("Pop")
		elseif msg.why == "busy" then
			note.Text = "Finish the ride first!"
		elseif msg.why == "wait" then
			note.Text = "Wait " .. tostring(msg.wait) .. " s"
		else
			note.Text = "Can't go now"
		end
	end)

	-- drag to move
	local dragging: InputObject? = nil
	local last = Vector2.zero
	view.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = input
			last = Vector2.new(input.Position.X, input.Position.Y)
		end
	end)
	UserInputService.InputChanged:Connect(function(input: InputObject)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input == dragging then
			local p = Vector2.new(input.Position.X, input.Position.Y)
			offset += p - last
			last = p
			clampOffset()
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input == dragging or input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = nil end
	end)

	-- the arrow follows the player while the map is open
	local follow: RBXScriptConnection? = nil
	local function setOpen(on: boolean)
		UIKit.show(panel, on)
		if follow then follow:Disconnect(); follow = nil end
		if on then
			task.delay(0.35, function() -- after the panel's pop-in, so the view has its full size
				fit()
				local p = playerPos()
				if p then setZoom(2); centreOn(p.X, p.Z) end
			end)
			follow = RunService.RenderStepped:Connect(function()
				local ch = player.Character
				local root = ch and ch:FindFirstChild("HumanoidRootPart")
				if root and root:IsA("BasePart") then
					you.Position = at(root.Position.X, root.Position.Z)
					local look = (workspace.CurrentCamera :: Camera).CFrame.LookVector
					arrow.Rotation = math.deg(math.atan2(look.X, -look.Z))
				end
			end)
		end
	end
	panel.close.MouseButton1Click:Connect(function() if follow then follow:Disconnect(); follow = nil end end)
	local UITheme = require(game:GetService("ReplicatedStorage").Shared.UITheme)
	UITheme.rail("🗺", "MAP", UITheme.c.teal, 8, function() setOpen(not panel.frame.Visible) end)
	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if processed then return end
		if input.KeyCode == Enum.KeyCode.G or input.KeyCode == Enum.KeyCode.ButtonSelect then setOpen(not panel.frame.Visible) end
	end)
	view:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() if panel.frame.Visible then fit() end end)
end

return CityMapController
