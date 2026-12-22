--!strict
-- UIBuild: builds Studio UI from a pixel spec (1920x1080 reference) using Scale only.
-- Verified in Studio: UIStroke ScaledSize and UICorner scale are relative to the element's smaller side,
-- so stroke = px / min(w,h) and radius = px / min(w,h) of THAT element.
local UIBuild = {}
UIBuild.W = 1920
UIBuild.H = 1080

export type Spec = {
	name: string,
	class: string?,            -- Frame, TextLabel, TextButton, ImageLabel, ImageButton, ScrollingFrame, CanvasGroup
	x: number, y: number, w: number, h: number,   -- pixels in the parent's box
	center: boolean?,          -- true: AnchorPoint 0.5,0.5 (buttons and animated elements)
	fill: Color3?, fill2: Color3?,                -- fill2 makes a vertical gradient fill -> fill2
	alpha: number?,            -- background transparency
	stroke: {px: number, color: Color3}?,
	radius: number?,           -- px
	text: string?, textColor: Color3?, textStroke: number?, font: Enum.Font?, maxText: number?, wrap: boolean?,
	image: string?,
	aspect: number?,           -- add UIAspectRatioConstraint
	grid: {cols: number, gapX: number, gapY: number, cellH: number}?,  -- ScrollingFrame grid (px in the 1920x1080 box)
	list: {gap: number}?,      -- ScrollingFrame vertical list (children keep their own heights)
	children: {Spec}?,
}

-- ScreenGui with a 16:9 Canvas so the layout never stretches on odd screens.
function UIBuild.Root(name: string): (ScreenGui, Frame)
	local sg = Instance.new("ScreenGui")
	sg.Name = name
	sg.ResetOnSpawn = false
	sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	sg.IgnoreGuiInset = true
	local canvas = Instance.new("Frame")
	canvas.Name = "Canvas"
	canvas.BackgroundTransparency = 1
	canvas.AnchorPoint = Vector2.new(0.5, 0.5)
	canvas.Position = UDim2.fromScale(0.5, 0.5)
	canvas.Size = UDim2.fromScale(1, 1)
	local ar = Instance.new("UIAspectRatioConstraint")
	ar.AspectRatio = UIBuild.W / UIBuild.H
	ar.AspectType = Enum.AspectType.FitWithinMaxSize
	ar.Parent = canvas
	canvas.Parent = sg
	return sg, canvas
end

local function styleText(obj: any, spec: Spec, short: number)
	obj.Text = spec.text
	obj.TextColor3 = spec.textColor or Color3.new(1, 1, 1)
	obj.TextScaled = true
	obj.TextWrapped = spec.wrap == true -- single line by default; TextScaled + wrap makes text huge and wrapped
	obj.Font = spec.font or Enum.Font.GothamBlack
	local tc = Instance.new("UITextSizeConstraint")
	tc.MinTextSize = 8
	tc.MaxTextSize = spec.maxText or 200
	tc.Parent = obj
	if spec.textStroke and spec.textStroke > 0 then
		local ts = Instance.new("UIStroke")
		ts.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		ts.StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize
		ts.Thickness = spec.textStroke / short
		ts.Color = Color3.new(0, 0, 0)
		ts.Parent = obj
	end
end

local function build(spec: Spec, parent: GuiObject, pw: number, ph: number): GuiObject
	local class = spec.class or "Frame"
	local obj = Instance.new(class) :: any
	obj.Name = spec.name
	obj.BorderSizePixel = 0
	obj.Size = UDim2.fromScale(spec.w / pw, spec.h / ph)
	if spec.center then
		obj.AnchorPoint = Vector2.new(0.5, 0.5)
		obj.Position = UDim2.fromScale((spec.x + spec.w / 2) / pw, (spec.y + spec.h / 2) / ph)
	else
		obj.Position = UDim2.fromScale(spec.x / pw, spec.y / ph)
	end
	local short = math.min(spec.w, spec.h)
	local isText = (class == "TextLabel" or class == "TextButton")
	-- UIGradient tints text too, so a gradient fill on a text object goes on a child Fill frame
	-- and the text moves to a child Label above it.
	local splitText = isText and spec.fill ~= nil and spec.fill2 ~= nil
	if spec.fill and not splitText then
		obj.BackgroundColor3 = spec.fill
		obj.BackgroundTransparency = spec.alpha or 0
		if spec.fill2 then
			local g = Instance.new("UIGradient")
			g.Rotation = 90
			g.Color = ColorSequence.new(spec.fill, spec.fill2)
			g.Parent = obj
		end
	else
		obj.BackgroundTransparency = 1
	end
	if splitText then
		local fillF = Instance.new("Frame")
		fillF.Name = "Fill"
		fillF.BorderSizePixel = 0
		fillF.Size = UDim2.fromScale(1, 1)
		fillF.BackgroundColor3 = spec.fill :: Color3
		fillF.BackgroundTransparency = spec.alpha or 0
		fillF.ZIndex = 1
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Color = ColorSequence.new(spec.fill :: Color3, spec.fill2 :: Color3)
		g.Parent = fillF
		if spec.radius and spec.radius > 0 then
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(spec.radius / short, 0)
			c.Parent = fillF
		end
		fillF.Parent = obj
	end
	if spec.radius and spec.radius > 0 then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(spec.radius / short, 0)
		c.Parent = obj
	end
	if spec.stroke then
		local s = Instance.new("UIStroke")
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		s.StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize
		s.Thickness = spec.stroke.px / short
		s.Color = spec.stroke.color
		s.Parent = obj
	end
	if spec.text and isText then
		if splitText then
			obj.Text = ""
			local lbl = Instance.new("TextLabel")
			lbl.Name = "Label"
			lbl.BackgroundTransparency = 1
			lbl.BorderSizePixel = 0
			lbl.Size = UDim2.fromScale(1, 1)
			lbl.ZIndex = 2
			styleText(lbl, spec, short)
			lbl.Parent = obj
		else
			styleText(obj, spec, short)
		end
	end
	if spec.image and (class == "ImageLabel" or class == "ImageButton") then
		obj.Image = spec.image
		obj.ScaleType = Enum.ScaleType.Fit
	end
	if class == "ScrollingFrame" then
		obj.ScrollBarThickness = 6 -- the only fixed-pixel value; ScrollBar has no scale option
		obj.ScrollingDirection = Enum.ScrollingDirection.Y
		obj.AutomaticCanvasSize = Enum.AutomaticSize.Y
		obj.CanvasSize = UDim2.new()
		obj.ClipsDescendants = true
		if spec.grid then
			local g = spec.grid
			local gl = Instance.new("UIGridLayout")
			gl.FillDirection = Enum.FillDirection.Horizontal
			gl.SortOrder = Enum.SortOrder.LayoutOrder
			gl.CellPadding = UDim2.fromScale(g.gapX / spec.w, g.gapY / spec.h)
			local cellW = (spec.w - g.gapX * (g.cols - 1)) / g.cols
			gl.CellSize = UDim2.fromScale(cellW / spec.w, g.cellH / spec.h)
			gl.Parent = obj
		elseif spec.list then
			local ll = Instance.new("UIListLayout")
			ll.SortOrder = Enum.SortOrder.LayoutOrder
			ll.Padding = UDim.new(spec.list.gap / spec.h, 0)
			ll.Parent = obj
		end
	end
	if spec.aspect then
		local a = Instance.new("UIAspectRatioConstraint")
		a.AspectRatio = spec.aspect
		a.Parent = obj
	end
	obj.Parent = parent
	if spec.children then
		for _, ch in spec.children do
			if spec.grid then
				-- grid children take the cell size so their stroke and corner math is correct
				local g = spec.grid
				local c2 = table.clone(ch)
				c2.w = (spec.w - g.gapX * (g.cols - 1)) / g.cols
				c2.h = g.cellH
				c2.x = 0
				c2.y = 0
				build(c2, obj, spec.w, spec.h)
			else
				build(ch, obj, spec.w, spec.h)
			end
		end
	end
	return obj
end

-- Build specs (pixel boxes in the 1920x1080 canvas) into the canvas.
function UIBuild.Build(specs: {Spec}, canvas: GuiObject): {GuiObject}
	local made = {}
	for _, s in specs do
		table.insert(made, build(s, canvas, UIBuild.W, UIBuild.H))
	end
	return made
end

return UIBuild
