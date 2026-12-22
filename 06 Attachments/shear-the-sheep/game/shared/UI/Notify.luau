--!strict
-- Notify: the one place messages appear, in both places. Up to two stack under the goal pill, each slides in, waits, and slides out, and the rest close
-- up smoothly. While a window is open there is only the strip above it, so one shows there and the others wait their turn. Nothing is rebuilt: the rows are pooled.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local IconMap = require(Shared:WaitForChild("IconMap"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Signal = require(Shared:WaitForChild("Signal"))
local Kit = require(script.Parent.Kit)

local Notify = {}
Notify.Shown = Signal.new() -- (kind), for the sound

-- Owner, 2026-11-09: many messages at once filled the screen. Rows now show at 70% size, two at a time, and only a few wait their turn.
local SIZE = 0.7
local FREE_TOP, WINDOW_TOP = 256 / 1080, 8 / 1080 -- where the stack starts on the 1920x1080 canvas
local ROW_H = 80 / 1080 * SIZE
local MAX_ROWS = 2
local MAX_WAITING = 3
local HOLD = 2.4
local KINDS: { [string]: { string } } = {
	info = { "cyan", "Exclamation" }, gem = { "purple", "Gem" }, badge = { "orange", "GoldBadge" }, win = { "green", "Checkmark" }, warn = { "red", "Exclamation" },
}

type Row = { frame: any, scale: UIScale, text: string, kind: string, ends: number, leaving: boolean }
local canvas: any
local template: any
local live: { Row } = {}
local spare: { any } = {}
local waiting: { { any } } = {}
local pausedUntil = 0

local function topOf(i: number): number
	return (if Kit.AnyOpen() then WINDOW_TOP else FREE_TOP) + (i - 1) * ROW_H + ROW_H / 2
end

local function limit(): number
	return if Kit.AnyOpen() then 1 else MAX_ROWS
end

local function layout()
	for i, r in live do
		local goal = UDim2.fromScale(0.5, topOf(i))
		TweenService:Create(r.frame, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = goal }):Play()
	end
end

local function remove(r: Row)
	if r.leaving then return end
	r.leaving = true
	local tw = TweenService:Create(r.scale, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0 })
	tw:Play()
	tw.Completed:Once(function()
		local i = table.find(live, r)
		if i then table.remove(live, i) end
		r.frame.Visible = false
		table.insert(spare, r.frame)
		layout()
	end)
end

local function place(text: string, kind: string)
	local look = KINDS[kind] or KINDS.info
	local f = table.remove(spare) or template:Clone()
	f.Name = "Row"
	f.Parent = canvas
	Kit.Restyle(f, look[1], text)
	local icon = f:FindFirstChild("Icon")
	if icon then
		icon.Image = IconMap[look[2]] or ""
		icon.Visible = true
	end
	local scale = f:FindFirstChild("Slide") or Instance.new("UIScale")
	scale.Name = "Slide"
	scale.Scale = 0.6
	scale.Parent = f
	f.Position = UDim2.fromScale(0.5, topOf(#live + 1) - ROW_H * 0.4)
	f.Visible = true
	local r: Row = { frame = f, scale = scale, text = text, kind = kind, ends = os.clock() + HOLD, leaving = false }
	table.insert(live, r)
	layout()
	TweenService:Create(scale, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = SIZE }):Play()
	Notify.Shown:Fire(kind)
end

function Notify.Show(text: string, kind: string?)
	-- the same message again only keeps the one already showing
	for _, r in live do
		if r.text == text and not r.leaving then
			r.ends = os.clock() + HOLD
			Kit.Pop(r.frame, 1.06)
			return
		end
	end
	for _, w in waiting do
		if w[1] == text then return end
	end
	table.insert(waiting, { text, kind or "info" })
	if #waiting > MAX_WAITING then table.remove(waiting, 1) end -- old news is dropped, not queued up
end

-- A big moment (the gate banner) owns the screen for a while.
function Notify.Pause(seconds: number)
	pausedUntil = os.clock() + seconds
	for _, r in live do remove(r) end
end

local function step()
	local now = os.clock()
	local n = 0
	for _, r in table.clone(live) do
		if now >= r.ends then remove(r) end
		if not r.leaving then n += 1 end
	end
	-- more waiting than room: the oldest row goes a little sooner
	if #waiting > 0 and n >= limit() and live[1] and now > pausedUntil then
		live[1].ends = math.min(live[1].ends, now + 0.5)
	end
	-- nothing new pops up over a cutscene: it waits until the cutscene ends
	if #waiting > 0 and n < limit() and now >= pausedUntil and Players.LocalPlayer:GetAttribute("InCutscene") ~= true then
		local w = table.remove(waiting, 1) :: { any }
		place(w[1], w[2])
	end
end

function Notify.Start()
	local gui = Kit.Gui("Notifications")
	gui.Enabled = true
	gui.DisplayOrder = 20
	canvas = gui:WaitForChild("Canvas")
	template = canvas:WaitForChild("Template")
	template.Visible = false
	RunService.Heartbeat:Connect(step)
	-- a window opening leaves room for one row: the others wait their turn, so none of them lands on the window
	Kit.Changed:Connect(function()
		local room = limit()
		local kept = 0
		for _, r in table.clone(live) do
			if not r.leaving then
				kept += 1
				if kept > room then
					table.insert(waiting, 1, { r.text, r.kind })
					remove(r)
				end
			end
		end
		layout()
	end)
	Remotes.Get("Toast").OnClientEvent:Connect(function(text: string, kind: string?) Notify.Show(text, kind) end)
	local _ = Players
end

return Notify
