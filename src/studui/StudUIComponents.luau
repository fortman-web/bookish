--!nonstrict
--[[
	StudUIComponents
	Builders for the Stud UI look. Every pressable thing is a Slab:

	    outline (black, 2)
	    rim     (near-white, 2)          <- top edge catches the light
	    face    (vertical gradient, studs, gloss, optional sweep)
	    shine   (light line, 2)          <- bottom edge of the face
	    lip     (dark band, 3-6)         <- the slab's thickness; sinks on press
	    outline (black, 2)
	    glow    (optional coloured halo outside the outline)

	All sizes are design px at 1292 x 727. The controller scales them.
	Components return a small object: { root = GuiObject, ...setters }.
]]

local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.StudUITheme)
local Icons = require(script.Parent.StudUIIcons)

local C = {}
local Size = Theme.Size
local Palette = Theme.Palette

----------------------------------------------------------------------
-- small helpers
----------------------------------------------------------------------

local function new(className: string, props: { [string]: any }?, children: { Instance }?): any
	local inst = Instance.new(className)
	if props then
		for k, v in props do
			if k ~= "Parent" then
				inst[k] = v
			end
		end
	end
	if children then
		for _, child in children do
			child.Parent = inst
		end
	end
	if props and props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end
C.new = new

local function corner(parent: Instance, radius: number | UDim)
	return new("UICorner", {
		CornerRadius = if typeof(radius) == "UDim" then radius else UDim.new(0, radius),
		Parent = parent,
	})
end
C.corner = corner

local function stroke(parent: Instance, thickness: number, color: Color3?, transparency: number?)
	return new("UIStroke", {
		Thickness = thickness,
		Color = color or Palette.outline,
		Transparency = transparency or 0,
		LineJoinMode = Enum.LineJoinMode.Round,
		ApplyStrokeMode = if parent:IsA("TextLabel") or parent:IsA("TextButton") or parent:IsA("TextBox")
			then Enum.ApplyStrokeMode.Contextual
			else Enum.ApplyStrokeMode.Border,
		Parent = parent,
	})
end
C.stroke = stroke

local function pad(parent: Instance, all: number, horizontal: number?)
	local h = horizontal or all
	return new("UIPadding", {
		PaddingTop = UDim.new(0, all),
		PaddingBottom = UDim.new(0, all),
		PaddingLeft = UDim.new(0, h),
		PaddingRight = UDim.new(0, h),
		Parent = parent,
	})
end
C.pad = pad

local function list(parent: Instance, direction: Enum.FillDirection, gap: number, hAlign: Enum.HorizontalAlignment?, vAlign: Enum.VerticalAlignment?)
	return new("UIListLayout", {
		FillDirection = direction,
		Padding = UDim.new(0, gap),
		HorizontalAlignment = hAlign or Enum.HorizontalAlignment.Center,
		VerticalAlignment = vAlign or Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = parent,
	})
end
C.list = list

local function tween(inst: Instance, time: number, props: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	if Theme.isReducedMotion() then
		time = 0
	end
	local t = TweenService:Create(inst, TweenInfo.new(time, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end
C.tween = tween

-- Product of every UIScale between `gui` and its ScreenGui: turns AbsoluteSize
-- back into design px.
local function effectiveScale(gui: Instance): number
	local s = 1
	local p: Instance? = gui
	while p and not p:IsA("LayerCollector") do
		local sc = p:FindFirstChildOfClass("UIScale")
		if sc then
			s *= sc.Scale
		end
		p = p.Parent
	end
	return if s > 0 then s else 1
end
C.effectiveScale = effectiveScale

local function darken(c: Color3, k: number): Color3
	return c:Lerp(Color3.new(0, 0, 0), k)
end
local function lighten(c: Color3, k: number): Color3
	return c:Lerp(Color3.new(1, 1, 1), k)
end
C.darken = darken
C.lighten = lighten

-- Sounds: fill Theme.Sounds with your own ids; empty slots stay silent.
local soundCache = {}
function C.play(name: string)
	if Theme.muted then
		return
	end
	local id = Theme.Sounds[name]
	if not id or id == "" then
		return
	end
	local s = soundCache[name]
	if not s then
		s = new("Sound", { SoundId = id, Volume = 0.5, Parent = game:GetService("SoundService") })
		soundCache[name] = s
	end
	game:GetService("SoundService"):PlayLocalSound(s)
end

----------------------------------------------------------------------
-- text
----------------------------------------------------------------------

--[[
	C.Text(style, text, props?)
	props: color, align ("left"|"center"|"right"), valign, wrap, size, position,
	anchor, parent, name, auto ("x"|"y"|"xy": AutomaticSize, fixed TextSize),
	shadow (bool: chunky 2 px drop under titles; only where no layout is used),
	strokeColor, z
	Default: TextScaled down to the style size, never below Theme.MinTextSize.
]]
function C.Text(styleName: string, text: string, props: { [string]: any }?)
	props = props or {}
	local style = Theme.Text[styleName] or Theme.Text.body
	local align = props.align or "center"
	local label = new("TextLabel", {
		Name = props.name or "Text",
		BackgroundTransparency = 1,
		FontFace = style.font,
		Text = text,
		TextColor3 = props.color or Palette.white,
		TextXAlignment = if align == "left" then Enum.TextXAlignment.Left elseif align == "right" then Enum.TextXAlignment.Right else Enum.TextXAlignment.Center,
		TextYAlignment = if props.valign == "top" then Enum.TextYAlignment.Top elseif props.valign == "bottom" then Enum.TextYAlignment.Bottom else Enum.TextYAlignment.Center,
		TextWrapped = props.wrap == true,
		Size = props.size or UDim2.fromScale(1, 1),
		Position = props.position or UDim2.new(),
		AnchorPoint = props.anchor or Vector2.zero,
		ZIndex = props.z or 1,
		LayoutOrder = props.order or 0,
	})
	if props.auto then
		label.TextScaled = false
		label.TextSize = style.size
		label.AutomaticSize = if props.auto == "x" then Enum.AutomaticSize.X elseif props.auto == "y" then Enum.AutomaticSize.Y else Enum.AutomaticSize.XY
	else
		label.TextScaled = true
		new("UITextSizeConstraint", { MaxTextSize = style.size, MinTextSize = Theme.MinTextSize, Parent = label })
	end
	if style.stroke > 0 then
		stroke(label, style.stroke, props.strokeColor)
	end
	if props.shadow and props.parent then
		local shadow = label:Clone()
		shadow.Name = label.Name .. "Shadow"
		shadow.TextColor3 = props.strokeColor or Palette.outline
		shadow.Position = label.Position + UDim2.fromOffset(0, math.max(2, style.stroke))
		shadow.ZIndex = math.max(0, label.ZIndex - 1)
		shadow.Parent = props.parent
		label:GetPropertyChangedSignal("Text"):Connect(function()
			shadow.Text = label.Text
		end)
		label:GetPropertyChangedSignal("Visible"):Connect(function()
			shadow.Visible = label.Visible
		end)
	end
	if props.parent then
		label.Parent = props.parent
	end
	return label
end

----------------------------------------------------------------------
-- studs
----------------------------------------------------------------------

-- Fills `layer` with a stud grid that follows its size. Uses the "stud"
-- texture when registered (one ImageLabel), otherwise one small group of
-- frames per stud.
local function studGrid(layer: Frame, pitch: number, studSize: number, getSwatch: () -> Theme.Swatch)
	local texture = Icons.get("stud")
	if texture then
		new("ImageLabel", {
			Name = "StudTexture",
			BackgroundTransparency = 1,
			Image = texture,
			ScaleType = Enum.ScaleType.Tile,
			TileSize = UDim2.fromOffset(pitch, pitch),
			Size = UDim2.new(1, pitch, 1, pitch),
			Position = UDim2.fromOffset(-math.floor((pitch - studSize) / 2) + 2, -2),
			ImageTransparency = 0.05,
			Parent = layer,
		})
		return function() end
	end

	local cols, rows = -1, -1
	local studs: { Frame } = {}
	local function paint()
		local sw = getSwatch()
		for _, s in studs do
			s.Shadow.BackgroundColor3 = sw.lip
			s.Cap.BackgroundColor3 = sw.stud or sw.top:Lerp(Color3.new(1, 1, 1), 0.12)
		end
	end
	local function build()
		local scale = effectiveScale(layer)
		local w = layer.AbsoluteSize.X / scale
		local h = layer.AbsoluteSize.Y / scale
		if w < 2 or h < 2 then
			return
		end
		local nc = math.max(1, math.floor((w - 4) / pitch + 0.35))
		local nr = math.max(1, math.floor((h + 2) / pitch))
		if nc == cols and nr == rows then
			return
		end
		cols, rows = nc, nr
		for _, s in studs do
			s:Destroy()
		end
		table.clear(studs)
		local x0 = (w - (nc - 1) * pitch - studSize) / 2
		local y0 = (h - (nr - 1) * pitch - studSize) / 2
		for r = 0, nr - 1 do
			for c = 0, nc - 1 do
				local holder = new("Frame", {
					Name = "Stud",
					BackgroundTransparency = 1,
					Size = UDim2.fromOffset(studSize, studSize),
					Position = UDim2.fromOffset(math.floor(x0 + c * pitch), math.floor(y0 + r * pitch)),
				})
				-- dark L on the bottom-right, the stud's cast edge
				local shadow = new("Frame", {
					Name = "Shadow",
					BackgroundTransparency = 0.55,
					BorderSizePixel = 0,
					Size = UDim2.fromScale(1, 1),
					Position = UDim2.fromOffset(1, 1),
					Parent = holder,
				})
				corner(shadow, 2)
				-- the raised cap: slightly lighter than the face, lit top-left edge
				local cap = new("Frame", {
					Name = "Cap",
					BackgroundTransparency = 0.5,
					BorderSizePixel = 0,
					Size = UDim2.fromScale(1, 1),
					Parent = holder,
				})
				corner(cap, 2)
				-- faint dark edge all round, then a lit top-left inner line
				stroke(cap, 1, Color3.new(0, 0, 0), 0.72).Name = "Edge"
				local lit = new("Frame", { Name = "Lit", BackgroundTransparency = 1, Size = UDim2.new(1, -2, 1, -2), Position = UDim2.fromOffset(1, 1), Parent = cap })
				corner(lit, 1)
				local litStroke = stroke(lit, 1, Color3.new(1, 1, 1), 0.35)
				new("UIGradient", {
					Rotation = 45,
					Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 0),
						NumberSequenceKeypoint.new(0.45, 0.5),
						NumberSequenceKeypoint.new(0.55, 1),
						NumberSequenceKeypoint.new(1, 1),
					}),
					Parent = litStroke,
				})
				holder.Parent = layer
				table.insert(studs, holder)
			end
		end
		paint()
	end
	layer:GetPropertyChangedSignal("AbsoluteSize"):Connect(build)
	layer.AncestryChanged:Connect(function()
		if layer:IsDescendantOf(game) then
			task.defer(build)
		end
	end)
	task.defer(build)
	return paint
end

----------------------------------------------------------------------
-- slab (the core of everything)
----------------------------------------------------------------------

--[[
	C.Slab(props) -> slab
	props:
	  size, position, anchor, name, parent, order, z
	  color      swatch name, Color3 or Swatch ("green", "red", "rainbow", ...)
	  lip        lip px (default Size.lip)
	  radius     corner radius (Size.radiusSharp / Size.radiusRound)
	  studs      true | false | "large" (default true)
	  pitch, stud   override stud spacing / size
	  glow       true: coloured halo outside the outline (the "shine")
	  sweep      true: a gloss band slides across the face every few seconds
	  interactive  true: root is a TextButton with hover / press motion
	  onActivated  callback (implies interactive)
	slab fields: root, slab, face, content, swatch, setColor(c), setEnabled(b), setPressed(b)
]]
-- Soft glow: a 9-sliced blurred halo (the "glow" texture) behind a slab, in its
-- colour. Returns nil when no glow texture is registered.
function C.softGlow(parent: GuiObject, color: Color3, spread: number?, transparency: number?): ImageLabel?
	local texture = Icons.get("glow")
	if not texture then
		return nil
	end
	local e = spread or 14
	return new("ImageLabel", {
		Name = "SoftGlow",
		BackgroundTransparency = 1,
		Image = texture,
		ImageColor3 = color,
		ImageTransparency = transparency or 0.15,
		ScaleType = Enum.ScaleType.Slice,
		SliceCenter = Rect.new(96, 96, 160, 160),
		SliceScale = e / (0.7 * 96), -- the slab hides the inner 30% of the fade; the visible 70% falls off smoothly
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, e * 2, 1, e * 2),
		ZIndex = 0,
		Parent = parent,
	})
end

-- A light strip along the top (rim) or bottom (shine) edge of a face. On a
-- rounded face it follows the corner curves, so it reaches the very ends of
-- the button instead of stopping where the corners start. Returns setColor.
local function edgeStrip(face: GuiObject, radius: number, thickness: number, color: Color3, bottom: boolean, z: number): (Color3) -> ()
	local name = if bottom then "Shine" else "Rim"
	if radius <= thickness then
		local flat = new("Frame", {
			Name = name,
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0, if bottom then 1 else 0),
			Position = UDim2.fromScale(0, if bottom then 1 else 0),
			Size = UDim2.new(1, 0, 0, thickness),
			ZIndex = z,
			Parent = face,
		})
		return function(c: Color3)
			flat.BackgroundColor3 = c
		end
	end
	-- An inset rounded frame whose outside stroke lands exactly on the face's
	-- outer `thickness` pixels; a gradient keeps only the top (or bottom) run.
	local band = new("Frame", {
		Name = name,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(thickness, thickness),
		Size = UDim2.new(1, -thickness * 2, 1, -thickness * 2),
		ZIndex = z,
		Parent = face,
	})
	corner(band, radius - thickness)
	local line = new("UIStroke", { Color = color, Thickness = thickness, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round, Parent = band })
	local fade = new("UIGradient", { Rotation = 90, Parent = line })
	-- 100 x 100 design px: its on-screen size gives the UIScale in effect.
	local ruler = new("Frame", { Name = "Ruler", BackgroundTransparency = 1, Size = UDim2.fromOffset(100, 100), Parent = band })
	local function fit()
		local scale = ruler.AbsoluteSize.Y / 100
		local h = band.AbsoluteSize.Y
		if scale <= 0 or h <= 0 then
			return
		end
		-- the straight edge plus both corner arcs
		local k = math.clamp(radius * scale / h, 0.02, 0.48)
		local kp = NumberSequenceKeypoint.new
		fade.Transparency = if bottom
			then NumberSequence.new({ kp(0, 1), kp(1 - k - 0.01, 1), kp(1 - k, 0), kp(1, 0) })
			else NumberSequence.new({ kp(0, 0), kp(k, 0), kp(k + 0.01, 1), kp(1, 1) })
	end
	fit()
	band:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	ruler:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	return function(c: Color3)
		line.Color = c
	end
end

C.edgeStrip = edgeStrip

-- Shine: a diagonal double glint across a face. moving = it sweeps across on a
-- loop (paused off screen and under Reduced Motion); otherwise it stays put.
function C.shine(face: GuiObject, radius: number, moving: boolean?, z: number?): Frame
	local band = new("Frame", { Name = if moving then "Sweep" else "Shine", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = z or 5, Parent = face })
	corner(band, radius)
	local gradient = new("UIGradient", {
		Rotation = 20,
		Offset = Vector2.new(if moving then -1 else -0.24, 0),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.38, 1),
			NumberSequenceKeypoint.new(0.42, 0.5),
			NumberSequenceKeypoint.new(0.48, 0.5),
			NumberSequenceKeypoint.new(0.5, 1),
			NumberSequenceKeypoint.new(0.53, 1),
			NumberSequenceKeypoint.new(0.545, 0.6),
			NumberSequenceKeypoint.new(0.56, 0.6),
			NumberSequenceKeypoint.new(0.575, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Parent = band,
	})
	if moving then
		local alive = true
		band.Destroying:Connect(function()
			alive = false
		end)
		task.spawn(function()
			while alive do
				if band:IsDescendantOf(game) and band.AbsoluteSize.X > 0 and not Theme.isReducedMotion() then
					gradient.Offset = Vector2.new(-1, 0)
					local t = TweenService:Create(gradient, TweenInfo.new(Theme.Motion.sweepPeriod * 0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Offset = Vector2.new(1, 0) })
					t:Play()
					t.Completed:Wait()
				else
					gradient.Offset = Vector2.new(-0.24, 0)
				end
				task.wait(Theme.Motion.sweepPause)
			end
		end)
	end
	return band
end

function C.Slab(props: { [string]: any })
	local self = {}
	local swatch = Theme.swatch(props.color or "green")
	local lip = props.lip or Size.lip
	local radius = props.radius or Size.radiusSharp
	local interactive = props.interactive or props.onActivated ~= nil
	local isRainbow = props.color == "rainbow"

	local root = new(if interactive then "TextButton" else "Frame", {
		Name = props.name or "Slab",
		BackgroundTransparency = 1,
		Size = props.size or UDim2.fromOffset(Size.button.X, Size.button.Y),
		Position = props.position or UDim2.new(),
		AnchorPoint = props.anchor or Vector2.zero,
		LayoutOrder = props.order or 0,
		ZIndex = props.z or 1,
	})
	if interactive then
		root.Text = ""
		root.AutoButtonColor = false
		root.Selectable = true
	end
	local motion = new("UIScale", { Name = "Motion", Parent = root })

	-- glow: a soft halo in the slab's colour (texture), or three strokes without it.
	-- Interactive slabs glow by default when Theme.GlowButtons is on.
	local glowOn = props.glow
	if glowOn == nil then
		glowOn = interactive and Theme.GlowButtons == true
	end
	local glowStrokes = {}
	local softGlow = nil
	if glowOn then
		softGlow = C.softGlow(root, lighten(swatch.glow, 0.15), props.glowSpread)
		if not softGlow then
			local glow = new("Frame", { Name = "Glow", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = root })
			corner(glow, radius + 2)
			for i, spec in { { 4, 0.35 }, { 9, 0.7 }, { 16, 0.88 } } do
				local holder = if i == 1 then glow else new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = glow })
				if i > 1 then
					corner(holder, radius + 2)
				end
				table.insert(glowStrokes, stroke(holder, spec[1], lighten(swatch.glow, 0.25), spec[2]))
			end
		end
	end

	local slab = new("Frame", {
		Name = "Body",
		BackgroundColor3 = swatch.lip,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Parent = root,
	})
	corner(slab, radius)
	-- Theme.SlabEdge (optional) swaps the black slab outline for a light, subtle one.
	local edge = Theme.SlabEdge
	if edge then
		stroke(slab, edge.thickness, edge.color, edge.transparency)
	else
		stroke(slab, Size.outline)
	end

	local face = new("Frame", {
		Name = "Face",
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 1, -lip),
		ClipsDescendants = false,
		Parent = slab,
	})
	corner(face, radius)
	local faceGradient = new("UIGradient", { Rotation = if isRainbow then 0 else 90, Color = if isRainbow then Theme.Rainbow else Theme.faceSequence(swatch), Parent = face })

	local inset = math.max(0, radius - 2)
	if isRainbow then
		-- vertical shading over the hue sweep so it still reads as a lit slab
		local shade = new("Frame", { Name = "Shade", BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 1, Parent = face })
		corner(shade, radius)
		new("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.92), NumberSequenceKeypoint.new(1, 0.72) }),
			Parent = shade,
		})
	end

	local studsOn = props.studs ~= false
	local paintStuds = function() end
	if studsOn then
		local large = props.studs == "large"
		local layer = new("Frame", {
			Name = "Studs",
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			Position = UDim2.fromOffset(inset, Size.rim + 1),
			Size = UDim2.new(1, -inset * 2, 1, -(Size.rim * 2 + 2)),
			ZIndex = 3,
			Parent = face,
		})
		paintStuds = studGrid(layer, props.pitch or (if large then Size.pitchLarge else Size.pitch), props.stud or (if large then Size.studLarge else Size.stud), function()
			return swatch
		end)
	end

	-- static gloss: the upper face is lit (under the studs)
	local gloss = new("Frame", { Name = "Gloss", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.fromScale(1, 0.55), ZIndex = 2, Parent = face })
	corner(gloss, radius)
	new("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 1) }),
		Parent = gloss,
	})

	-- rim (top) and shine (bottom) strips run the full width, round corners included
	local setRim = edgeStrip(face, radius, Size.rim, swatch.rim, false, 4)
	local setShine = edgeStrip(face, radius, Size.rim, swatch.shine, true, 4)

	-- shine: a diagonal glint. sweep = it slides across (purchase / featured);
	-- shine = it stays put. Interactive slabs shine by default when
	-- Theme.ShineButtons is on.
	local shineOn = props.shine
	if shineOn == nil then
		shineOn = interactive and Theme.ShineButtons == true
	end
	if props.sweep then
		C.shine(face, radius, true, 5)
	elseif shineOn then
		C.shine(face, radius, false, 5)
	end

	local content = new("Frame", { Name = "Content", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 6, Parent = face })

	local veil = new("Frame", {
		Name = "Veil",
		BackgroundColor3 = Color3.fromHex("#1A1A22"),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 20,
		Parent = slab,
	})
	corner(veil, radius)

	self.root = root
	self.slab = slab
	self.face = face
	self.content = content
	self.motion = motion
	self.swatch = swatch
	self.lip = lip
	self.enabled = true

	function self.setColor(value)
		if value == "rainbow" then
			faceGradient.Color = Theme.Rainbow
			faceGradient.Rotation = 0
		else
			faceGradient.Rotation = 90
		end
		swatch = Theme.swatch(value)
		self.swatch = swatch
		if value ~= "rainbow" then
			faceGradient.Color = Theme.faceSequence(swatch)
		end
		slab.BackgroundColor3 = swatch.lip
		setRim(swatch.rim)
		setShine(swatch.shine)
		for _, s in glowStrokes do
			s.Color = lighten(swatch.glow, 0.25)
		end
		if softGlow then
			softGlow.ImageColor3 = lighten(swatch.glow, 0.15)
		end
		paintStuds()
	end

	local pressDepth = math.max(1, lip - 1)
	function self.setPressed(down: boolean)
		local d = if down then pressDepth else 0
		local time = if down then Theme.Motion.press else Theme.Motion.release
		tween(slab, time, { Position = UDim2.fromOffset(0, d), Size = UDim2.new(1, 0, 1, -d) })
		tween(face, time, { Size = UDim2.new(1, 0, 1, -(lip - d)) })
	end

	function self.setEnabled(on: boolean)
		self.enabled = on
		veil.BackgroundTransparency = if on then 1 else 0.45
		if interactive then
			root.Active = on
		end
	end

	if interactive then
		local hovering = false
		local function scaleTo(v: number, time: number)
			tween(motion, time, { Scale = v }, Enum.EasingStyle.Back)
		end
		root.MouseEnter:Connect(function()
			hovering = true
			if self.enabled then
				scaleTo(Theme.Motion.hoverScale, 0.1)
				C.play("hover")
			end
		end)
		root.MouseLeave:Connect(function()
			hovering = false
			scaleTo(1, 0.12)
			self.setPressed(false)
		end)
		root.SelectionGained:Connect(function()
			scaleTo(Theme.Motion.hoverScale, 0.1)
		end)
		root.SelectionLost:Connect(function()
			scaleTo(1, 0.12)
		end)
		root.InputBegan:Connect(function(input)
			local t = input.UserInputType
			if self.enabled and (t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch or input.KeyCode == Enum.KeyCode.ButtonA) then
				self.setPressed(true)
				scaleTo(Theme.Motion.pressScale, Theme.Motion.press)
			end
		end)
		root.InputEnded:Connect(function(input)
			local t = input.UserInputType
			if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch or input.KeyCode == Enum.KeyCode.ButtonA then
				self.setPressed(false)
				scaleTo(if hovering then Theme.Motion.hoverScale else 1, Theme.Motion.release)
			end
		end)
		local callback = props.onActivated
		function self.setCallback(fn)
			callback = fn
		end
		root.Activated:Connect(function()
			if self.enabled and callback then
				C.play("click")
				callback()
			end
		end)
	end

	if props.parent then
		root.Parent = props.parent
	end
	return self
end

----------------------------------------------------------------------
-- badges and tags
----------------------------------------------------------------------

--[[ C.Badge(parent, text?, props?) red outlined tag: "!" (square) or "NEW!" (wide).
     props: position, anchor, color, rotation ]]
function C.Badge(parent: GuiObject, text: string?, props: { [string]: any }?)
	props = props or {}
	text = text or "!"
	local wide = #text > 1
	local sw = Theme.swatch(props.color or "red")
	local badge = new("Frame", {
		Name = "Badge",
		BackgroundColor3 = sw.top,
		BorderSizePixel = 0,
		Size = if wide then UDim2.fromOffset(math.max(44, 12 + #text * 11), 26) else UDim2.fromOffset(24, 28),
		AnchorPoint = props.anchor or (if wide then Vector2.new(0.5, 0.5) else Vector2.new(0.5, 0.5)),
		Position = props.position or (if wide then UDim2.new(0.5, 0, 0, 0) else UDim2.new(1, -2, 0, 2)),
		Rotation = props.rotation or 0,
		ZIndex = 30,
		Parent = parent,
	})
	corner(badge, 2)
	stroke(badge, 2)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(lighten(sw.top, 0.05), sw.bottom), Parent = badge })
	new("Frame", { Name = "Rim", BackgroundColor3 = sw.rim, BackgroundTransparency = 0.35, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 2), ZIndex = 31, Parent = badge })
	C.Text("tiny", text, { parent = badge, size = UDim2.new(1, -4, 1, -2), position = UDim2.fromOffset(2, 1), z = 32, name = "Label" })
	badge.Label.UITextSizeConstraint.MaxTextSize = if wide then 17 else 20
	if not Theme.isReducedMotion() and props.bob ~= false then
		local base = badge.Position
		task.spawn(function()
			local info = TweenInfo.new(Theme.Motion.badgeBob, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
			TweenService:Create(badge, info, { Position = base - UDim2.fromOffset(0, 3) }):Play()
		end)
	end
	return badge
end

----------------------------------------------------------------------
-- buttons
----------------------------------------------------------------------

local function fitRow(row: Frame, layout: UIListLayout, label: TextLabel, baseSize: number)
	local function fit()
		local scale = effectiveScale(row)
		local avail = row.AbsoluteSize.X / scale
		local used = layout.AbsoluteContentSize.X / scale
		if avail <= 0 then
			return
		end
		if used > avail and label.TextSize > Theme.MinTextSize then
			label.TextSize = math.max(Theme.MinTextSize, math.floor(label.TextSize * avail / used))
		elseif used < avail * 0.8 and label.TextSize < baseSize then
			label.TextSize = math.min(baseSize, label.TextSize + 2)
		end
	end
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit)
	row:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	label:GetPropertyChangedSignal("Text"):Connect(function()
		label.TextSize = baseSize
		task.defer(fit)
	end)
	task.defer(fit)
end

--[[
	C.Button(props) -> button
	props: everything C.Slab takes, plus
	  text, textStyle (default "button"), icon, iconSize, iconSide ("left"|"right")
	  price (string: small green tag on the top-right, e.g. "\u{E002} 49")
	  badge ("!" | "NEW!" | nil)
	returns slab fields plus setText, setIcon, setBadge, label
]]
function C.Button(props: { [string]: any })
	props.interactive = true
	local self = C.Slab(props)
	local styleName = props.textStyle or "button"
	local style = Theme.Text[styleName]

	local row = new("Frame", { Name = "Row", BackgroundTransparency = 1, Size = UDim2.new(1, -12, 1, 0), Position = UDim2.fromOffset(6, 0), Parent = self.content })
	local layout = list(row, Enum.FillDirection.Horizontal, 6)

	local iconHolder
	local function setIcon(name: string?)
		if iconHolder then
			iconHolder:Destroy()
			iconHolder = nil
		end
		if name then
			local s = props.iconSize or math.floor(style.size * 1.55)
			iconHolder = Icons.make(name, UDim2.fromOffset(s, s))
			iconHolder.LayoutOrder = if props.iconSide == "right" then 2 else 0
			iconHolder.Parent = row
		end
	end
	setIcon(props.icon)

	local label = C.Text(styleName, props.text or "", { parent = row, auto = "x", size = UDim2.fromScale(0, 1), order = 1, name = "Label" })
	label.Visible = (props.text or "") ~= ""
	fitRow(row, layout, label, style.size)

	self.label = label
	function self.setText(t: string)
		label.Text = t
		label.Visible = t ~= ""
	end
	self.setIcon = setIcon

	local badge
	function self.setBadge(text: string?)
		if badge then
			badge:Destroy()
			badge = nil
		end
		if text then
			badge = C.Badge(self.root, text)
		end
	end
	if props.badge then
		self.setBadge(props.badge)
	end

	if props.price then
		-- the references show the price as bare green stroked text on the corner
		local priceLabel = C.Text("label", props.price, { parent = self.root, auto = "x", size = UDim2.fromOffset(0, 26), anchor = Vector2.new(1, 0.5), position = UDim2.new(1, 4, 0, 0), color = Palette.robux, z = 25, name = "Price" })
		self.priceTag = priceLabel
		function self.setPrice(t: string)
			priceLabel.Text = t
		end
	end
	return self
end

-- Top-bar HUD button: rounded, deeper lip, icon on the left.
function C.HudButton(props: { [string]: any })
	props.radius = props.radius or Size.radiusRound
	props.lip = props.lip or (if props.large then Size.lipLarge else 5)
	props.size = props.size or (if props.large then UDim2.fromOffset(Size.hudButtonLarge.X, Size.hudButtonLarge.Y) else UDim2.fromOffset(Size.hudButton.X, Size.hudButton.Y))
	props.textStyle = props.textStyle or (if props.large then "hudLarge" else "label")
	props.iconSize = props.iconSize or (if props.large then 50 else 40)
	props.studs = if props.studs == nil then "large" else props.studs
	if props.glow == nil and props.large then
		props.glow = true
	end
	return C.Button(props)
end

-- Red square close button with a big white X.
function C.CloseButton(onActivated: () -> (), props: { [string]: any }?)
	props = props or {}
	local s = props.sizePx or Size.close
	local btn = C.Button({
		name = "Close",
		color = props.color or "red",
		size = UDim2.fromOffset(s, s),
		lip = 4,
		studs = false,
		text = "X",
		textStyle = "buttonLarge",
		anchor = props.anchor,
		position = props.position,
		parent = props.parent,
		onActivated = onActivated,
	})
	btn.label.TextSize = math.floor(s * 0.68)
	return btn
end

----------------------------------------------------------------------
-- launcher tiles
----------------------------------------------------------------------

--[[
	C.Tile(props) square launcher tile: studded rounded slab, big icon that
	pops out of the top, label across the bottom.
	props: label, icon, color, size (px, default 84), badge, onActivated, small (bool)
]]
function C.Tile(props: { [string]: any })
	local s = props.sizePx or (if props.small then Size.tileSmall else Size.tile)
	local self = C.Slab({
		name = props.name or ("Tile_" .. (props.label or props.icon or "tile")),
		color = props.color or "yellow",
		size = UDim2.fromOffset(s, s),
		radius = Size.radiusRound,
		lip = 5,
		pitch = math.floor(s / 3.2),
		stud = math.floor(s / 7),
		glow = props.glow,
		sweep = props.sweep,
		order = props.order,
		parent = props.parent,
		onActivated = props.onActivated or function() end,
	})
	local iconSize = math.floor(s * (if props.label then 0.86 else 0.92))
	local icon = Icons.make(props.icon or "star", UDim2.fromOffset(iconSize, iconSize))
	icon.AnchorPoint = Vector2.new(0.5, 0)
	icon.Position = UDim2.new(0.5, 0, 0, if props.label then -math.floor(s * 0.12) else math.floor(s * 0.02))
	icon.ZIndex = 7
	icon.Parent = self.content
	if props.label then
		local label = C.Text(if props.small then "tiny" else "label", props.label, {
			parent = self.content,
			anchor = Vector2.new(0.5, 1),
			position = UDim2.new(0.5, 0, 1, 2),
			size = UDim2.new(1, 10, 0, math.floor(s * 0.36)),
			z = 8,
			name = "Label",
		})
		self.label = label
	end
	local badge
	function self.setBadge(text: string?)
		if badge then
			badge:Destroy()
			badge = nil
		end
		if text then
			badge = C.Badge(self.root, text)
		end
	end
	if props.badge then
		self.setBadge(props.badge)
	end
	self.icon = icon
	return self
end

----------------------------------------------------------------------
-- window
----------------------------------------------------------------------

--[[
	C.Window(props) -> window
	props: name, title, color (header swatch), size (Vector2 design px),
	  headerHeight, titleStyle, actions ({ C.Button props } placed left of close),
	  onClose (extra callback), scroll (bool: body scrolls)
	returns { name, slot, panel, header, body, closeButton, setTitle, defaultSelection }
	Register it with Controller.register(window).
]]
function C.Window(props: { [string]: any })
	local w = {}
	local size: Vector2 = props.size or Vector2.new(400, 350)
	local headerH = props.headerHeight or (if size.X >= 560 then Size.headerLarge else Size.header)
	w.name = props.name or props.title or "Window"
	w.size = size

	local slot = new("Frame", {
		Name = w.name,
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size.X, size.Y),
		Visible = false,
	})
	new("UIScale", { Name = "Fit", Parent = slot })
	local panel = new("Frame", {
		Name = "Panel",
		BackgroundColor3 = Palette.panelBorder,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Parent = slot,
	})
	corner(panel, 4)
	stroke(panel, Size.outline + 1)
	new("UIScale", { Name = "Motion", Parent = panel })
	local inner = new("Frame", {
		Name = "Inner",
		BackgroundColor3 = Palette.panel,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(Size.panelBorder, 0),
		Size = UDim2.new(1, -Size.panelBorder * 2, 1, -Size.panelBorder),
		Parent = panel,
	})
	corner(inner, 3)

	local header = C.Slab({
		name = "Header",
		color = props.color or "red",
		size = UDim2.new(1, 0, 0, headerH),
		lip = 6,
		studs = "large",
		sweep = props.sweep,
		z = 2,
		parent = panel,
	})
	local title = C.Text(props.titleStyle or (if size.X >= 560 then "titleLarge" else "title"), props.title or w.name, {
		parent = header.content,
		align = "left",
		position = UDim2.fromOffset(18, -2),
		size = UDim2.new(1, -(Size.close + 40), 1, 0),
		shadow = true,
		z = 8,
		name = "Title",
	})

	local close = C.CloseButton(function()
		if w.requestClose then
			w.requestClose()
		end
		if props.onClose then
			props.onClose()
		end
	end, {
		parent = header.content,
		anchor = Vector2.new(1, 0.5),
		position = UDim2.new(1, -10, 0.5, -1),
		sizePx = math.min(Size.close, headerH - 18),
	})
	close.root.ZIndex = 9

	-- extra header actions, right to left, before the close button
	w.actions = {}
	local x = -(Size.close + 20)
	for _, a in props.actions or {} do
		a.parent = header.content
		a.anchor = Vector2.new(1, 0.5)
		a.size = a.size or UDim2.fromOffset(140, headerH - 22)
		a.position = UDim2.new(1, x, 0.5, -1)
		a.lip = a.lip or 4
		local b = C.Button(a)
		b.root.ZIndex = 9
		table.insert(w.actions, b)
		x -= b.root.Size.X.Offset + 10
	end
	if #w.actions > 0 then
		title.Size = UDim2.new(1, x - 18, 1, 0)
	end

	local bodyProps = {
		Name = "Body",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, headerH),
		Size = UDim2.new(1, 0, 1, -headerH),
		Parent = inner,
	}
	local body
	if props.scroll then
		body = new("ScrollingFrame", bodyProps)
		body.ScrollBarThickness = 6
		body.ScrollBarImageColor3 = Palette.panelBorder
		body.CanvasSize = UDim2.new()
		body.AutomaticCanvasSize = Enum.AutomaticSize.Y
		body.ScrollingDirection = Enum.ScrollingDirection.Y
	else
		body = new("Frame", bodyProps)
	end
	pad(body, 16, 18)

	w.slot = slot
	w.panel = panel
	w.header = header
	w.title = title
	w.body = body
	w.closeButton = close
	w.defaultSelection = close.root
	function w.setTitle(t: string)
		title.Text = t
	end
	function w.setColor(c)
		header.setColor(c)
	end
	return w
end

-- Two-button confirm dialog body (Yes / No). Returns { yes, no, message }.
function C.ConfirmBody(window, props: { [string]: any })
	local body = window.body
	local message = C.Text("body", props.message or "Are you sure?", {
		parent = body,
		wrap = true,
		size = UDim2.new(1, 0, 1, -(Size.button.Y + 14)),
		name = "Message",
	})
	local yes = C.Button({ text = props.yesText or "Yes", color = props.yesColor or "green", lip = 3, size = UDim2.fromOffset(Size.button.X, Size.button.Y), anchor = Vector2.new(1, 1), position = UDim2.new(0.5, -14, 1, 0), parent = body, onActivated = props.onYes })
	local no = C.Button({ text = props.noText or "No", color = props.noColor or "red", lip = 3, size = UDim2.fromOffset(Size.button.X, Size.button.Y), anchor = Vector2.new(0, 1), position = UDim2.new(0.5, 14, 1, 0), parent = body, onActivated = props.onNo })
	window.defaultSelection = yes.root
	return { yes = yes, no = no, message = message }
end

----------------------------------------------------------------------
-- progress bar (green diagonal stripes)
----------------------------------------------------------------------

--[[ C.ProgressBar(props) props: size, color ("green"), value 0..1, text, parent, position, anchor
     returns { root, setValue(v, text?) } ]]
function C.ProgressBar(props: { [string]: any })
	local self = {}
	local sw = Theme.swatch(props.color or "green")
	local root = new("Frame", {
		Name = props.name or "Progress",
		BackgroundColor3 = Palette.panelDeep,
		BorderSizePixel = 0,
		Size = props.size or UDim2.fromOffset(330, Size.progress),
		Position = props.position or UDim2.new(),
		AnchorPoint = props.anchor or Vector2.zero,
		LayoutOrder = props.order or 0,
	})
	corner(root, 3)
	stroke(root, Size.outline)

	local fill = new("Frame", { Name = "Fill", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), ClipsDescendants = true, Parent = root })
	corner(fill, 3)
	new("UIGradient", { Rotation = 90, Color = Theme.faceSequence(sw), Parent = fill })

	local stripeTexture = Icons.get("stripes")
	if stripeTexture then
		new("ImageLabel", {
			Name = "Stripes",
			BackgroundTransparency = 1,
			Image = stripeTexture,
			ScaleType = Enum.ScaleType.Tile,
			TileSize = UDim2.fromOffset(28, 28),
			ImageTransparency = 0.2,
			Size = UDim2.fromScale(1, 1),
			Parent = fill,
		})
	else
		-- CanvasGroup clips rotated children; ClipsDescendants does not.
		local group = new("CanvasGroup", { Name = "Stripes", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), GroupTransparency = 0, Parent = fill })
		local bar = props.size and props.size.X.Offset or 330
		for i = 0, math.ceil((bar + 60) / 26) do
			new("Frame", {
				BackgroundColor3 = lighten(sw.top, 0.45),
				BackgroundTransparency = 0.35,
				BorderSizePixel = 0,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0, i * 26 - 20, 0.5, 0),
				Size = UDim2.new(0, 11, 2.4, 0),
				Rotation = 35,
				Parent = group,
			})
		end
	end
	new("Frame", { Name = "Rim", BackgroundColor3 = sw.rim, BackgroundTransparency = 0.2, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 2), ZIndex = 3, Parent = fill })
	new("Frame", { Name = "Shine", BackgroundColor3 = sw.lip, BackgroundTransparency = 0.2, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 3), ZIndex = 3, Parent = fill })

	local label = C.Text("small", props.text or "", { parent = root, size = UDim2.new(1, -10, 1, 0), position = UDim2.fromOffset(5, 0), z = 5, name = "Label" })

	function self.setValue(v: number, text: string?)
		v = math.clamp(v, 0, 1)
		local shown = if v > 0 then math.max(v, 0.03) else 0
		tween(fill, 0.35, { Size = UDim2.fromScale(shown, 1) })
		if text then
			label.Text = text
		end
	end
	self.root = root
	self.label = label
	self.setValue(props.value or 0, props.text)
	if props.parent then
		root.Parent = props.parent
	end
	return self
end

----------------------------------------------------------------------
-- compare cards (Now -> Next)
----------------------------------------------------------------------

--[[ C.CompareCard(props) studded value card. props: title, value, color, size, parent, order ]]
function C.CompareCard(props: { [string]: any })
	local self = C.Slab({
		name = props.name or "Compare",
		color = props.color or "grey",
		size = props.size or UDim2.fromOffset(140, 92),
		lip = 4,
		studs = true,
		glow = props.glow,
		order = props.order,
		parent = props.parent,
		position = props.position,
		anchor = props.anchor,
	})
	C.Text("small", props.title or "Now", { parent = self.content, size = UDim2.new(1, -10, 0, 26), position = UDim2.fromOffset(5, 6), name = "Title" })
	self.value = C.Text("buttonLarge", props.value or "", { parent = self.content, size = UDim2.new(1, -10, 0, 40), position = UDim2.fromOffset(5, 34), name = "Value" })
	function self.setValue(t: string)
		self.value.Text = t
	end
	return self
end

-- White outlined "play" arrow between compare cards; nudges unless reduced motion.
function C.Arrow(props: { [string]: any }?)
	props = props or {}
	local holder = new("Frame", { Name = "Arrow", BackgroundTransparency = 1, Size = UDim2.fromOffset(props.sizePx or 36, props.sizePx or 36), LayoutOrder = props.order or 0, Position = props.position or UDim2.new(), AnchorPoint = props.anchor or Vector2.zero })
	local label = C.Text("buttonLarge", "\u{25B6}", { parent = holder, name = "Glyph" })
	label.FontFace = Theme.Fonts.body
	if not Theme.isReducedMotion() then
		TweenService:Create(label, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.fromOffset(4, 0) }):Play()
	end
	if props.parent then
		holder.Parent = props.parent
	end
	return holder
end

----------------------------------------------------------------------
-- reward tiles
----------------------------------------------------------------------

--[[
	C.RewardTile(props) square reward slab with three states.
	props: icon, amount (text under the icon), color, size, featured (bool: glow + sweep),
	  state ("claim" | "claimed" | "locked"), timer (text for locked), onClaim
	returns slab fields plus setState(state, timerText?)
]]
function C.RewardTile(props: { [string]: any })
	local s = props.sizePx or Size.rewardTile
	local w = props.width or s
	local baseColor = props.color or "cyan"
	local self = C.Slab({
		name = props.name or "Reward",
		color = baseColor,
		size = UDim2.fromOffset(w, s),
		lip = 4,
		pitch = 26,
		stud = 12,
		glow = props.featured,
		sweep = props.featured,
		order = props.order,
		parent = props.parent,
		onActivated = function() end,
	})
	local icon = Icons.make(props.icon or "gift", UDim2.fromOffset(math.floor(s * 0.62), math.floor(s * 0.62)))
	icon.AnchorPoint = Vector2.new(0.5, 0)
	icon.Position = UDim2.new(0.5, 0, 0, 6)
	icon.ZIndex = 7
	icon.Parent = self.content
	local amount = C.Text("small", props.amount or "", { parent = self.content, anchor = Vector2.new(0.5, 1), position = UDim2.new(0.5, 0, 1, -2), size = UDim2.new(1, -6, 0, 24), z = 8, name = "Amount" })
	local stateLabel = C.Text("small", "", { parent = self.root, anchor = Vector2.new(0.5, 0.5), position = UDim2.new(0.5, 0, 0, 0), size = UDim2.new(1, 16, 0, 24), z = 40, name = "State", color = Palette.greenText })
	stateLabel.TextSize = 20
	local lockIcon
	local bob

	function self.setState(state: string, timer: string?)
		self.state = state
		if bob then
			bob:Cancel()
			bob = nil
		end
		stateLabel.Position = UDim2.new(0.5, 0, 0, 0)
		if lockIcon then
			lockIcon:Destroy()
			lockIcon = nil
		end
		if state == "claim" then
			self.setColor(baseColor)
			self.setEnabled(true)
			icon.Visible = true
			amount.Visible = true
			stateLabel.Text = "CLAIM!"
			stateLabel.TextColor3 = Palette.greenText
			if not Theme.isReducedMotion() then
				bob = TweenService:Create(stateLabel, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.new(0.5, 0, 0, -4) })
				bob:Play()
			end
		elseif state == "claimed" then
			local sw = Theme.swatch(baseColor)
			self.setColor(darken(sw.bottom, 0.62))
			self.setEnabled(true)
			icon.Visible = true
			amount.Visible = false
			stateLabel.Text = "CLAIMED"
			stateLabel.TextColor3 = Palette.greenText
			stateLabel.Position = UDim2.new(0.5, 0, 1, -16)
		else
			self.setColor("locked")
			self.setEnabled(true)
			icon.Visible = false
			amount.Visible = true
			amount.Text = timer or "LOCKED"
			stateLabel.Text = ""
			lockIcon = Icons.make("lock", UDim2.fromOffset(math.floor(s * 0.42), math.floor(s * 0.42)))
			lockIcon.AnchorPoint = Vector2.new(0.5, 0)
			lockIcon.Position = UDim2.new(0.5, 0, 0, 10)
			lockIcon.ZIndex = 7
			lockIcon.Parent = self.content
		end
		self.root.Active = state == "claim"
	end
	self.setCallback(function()
		if self.state == "claim" and props.onClaim then
			C.play("claim")
			props.onClaim()
		end
	end)
	function self.setAmount(t: string)
		amount.Text = t
	end
	self.setState(props.state or "locked", props.timer)
	return self
end

----------------------------------------------------------------------
-- toggle ("Slow Mode" style pill)
----------------------------------------------------------------------

--[[ C.Toggle(props) dark pill track with a sliding slab knob (red OFF / green ON)
     props: label, value, onChanged(value), size, parent, order
     returns { root, set(value), get() } ]]
function C.Toggle(props: { [string]: any })
	local self = {}
	local size = props.size or UDim2.fromOffset(Size.toggle.X, Size.toggle.Y)
	local root = new("TextButton", {
		Name = props.name or "Toggle",
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Palette.toggleTrack,
		BorderSizePixel = 0,
		Size = size,
		LayoutOrder = props.order or 0,
		Position = props.position or UDim2.new(),
		AnchorPoint = props.anchor or Vector2.zero,
		Selectable = true,
	})
	corner(root, UDim.new(0.5, 0))
	stroke(root, Size.outline)
	local rimFrame = new("Frame", { Name = "Rim", BackgroundTransparency = 1, Size = UDim2.new(1, -4, 1, -4), Position = UDim2.fromOffset(2, 2), Parent = root })
	corner(rimFrame, UDim.new(0.5, 0))
	stroke(rimFrame, 2, Palette.toggleRim, 0.2)
	local h = size.Y.Offset
	local knobW = math.floor(h * 1.2)
	local knob = C.Slab({ name = "Knob", color = "red", size = UDim2.fromOffset(knobW, h - 6), lip = 3, studs = false, radius = math.floor((h - 6) / 2), position = UDim2.fromOffset(3, 3), z = 3, parent = root })
	local text = C.Text("small", props.label or "", { parent = root, size = UDim2.new(1, -(knobW + 16), 1, 0), position = UDim2.fromOffset(knobW + 10, 0), z = 4, name = "Label" })
	local knobText = C.Text("tiny", "OFF", { parent = knob.content, name = "State" })
	local state = props.value == true
	local function render(animate: boolean)
		local x = if state then size.X.Offset - knobW - 3 else 3
		local time = if animate then 0.16 else 0
		tween(knob.root, time, { Position = UDim2.fromOffset(x, 3) })
		knob.setColor(if state then "green" else "red")
		text.Position = if state then UDim2.fromOffset(8, 0) else UDim2.fromOffset(knobW + 10, 0)
		text.Text = props.label or ""
		knobText.Text = if state then "ON" else "OFF"
	end
	function self.set(v: boolean)
		state = v
		render(true)
	end
	function self.get()
		return state
	end
	root.Activated:Connect(function()
		state = not state
		render(true)
		C.play("click")
		if props.onChanged then
			props.onChanged(state)
		end
	end)
	render(false)
	self.root = root
	if props.parent then
		root.Parent = props.parent
	end
	return self
end

----------------------------------------------------------------------
-- notice bar (dark / red / green)
----------------------------------------------------------------------

--[[ C.Notice(text, kind, props?) one bar. kind: "dark" | "red" | "green" | swatch.
     Width follows the text. ]]
function C.Notice(text: string, kind: string?, props: { [string]: any }?)
	props = props or {}
	local sw = if kind == "dark" or kind == nil then Theme.Swatches.dark else Theme.swatch(kind)
	local bar = new("Frame", {
		Name = "Notice",
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, Size.notice),
		LayoutOrder = props.order or 0,
	})
	new("UIGradient", { Rotation = 90, Color = Theme.faceSequence(sw), Parent = bar })
	stroke(bar, Size.outline)
	corner(bar, 2)
	-- The strips sit on the bar itself (no padding), so they run edge to edge;
	-- only the text row is padded.
	new("Frame", { Name = "Rim", BackgroundColor3 = sw.rim, BackgroundTransparency = 0.3, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 2), ZIndex = 2, Parent = bar })
	new("Frame", { Name = "Lip", BackgroundColor3 = sw.lip, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 3), ZIndex = 2, Parent = bar })
	local inner = new("Frame", { Name = "Inner", BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), ZIndex = 3, Parent = bar })
	pad(inner, 0, 18)
	C.Text("small", text, { parent = inner, auto = "x", size = UDim2.fromScale(0, 1), name = "Label" })
	if props.parent then
		bar.Parent = props.parent
	end
	return bar
end

----------------------------------------------------------------------
-- HUD stat line (italic coloured number + icon)
----------------------------------------------------------------------

--[[ C.Stat(props) props: icon, text, color, small, parent, order. Returns { root, setText } ]]
function C.Stat(props: { [string]: any })
	local self = {}
	local style = if props.small then "statSmall" else "stat"
	local h = Theme.Text[style].size + 8
	local root = new("Frame", { Name = props.name or "Stat", BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, h), LayoutOrder = props.order or 0 })
	list(root, Enum.FillDirection.Horizontal, 6, Enum.HorizontalAlignment.Left)
	if props.icon then
		local icon = Icons.make(props.icon, UDim2.fromOffset(h, h))
		icon.LayoutOrder = 0
		icon.Parent = root
	end
	local label = C.Text(style, props.text or "", { parent = root, auto = "x", size = UDim2.fromScale(0, 1), order = 1, color = props.color or Palette.gold, align = "left", name = "Value" })
	self.root = root
	self.label = label
	function self.setText(t: string)
		label.Text = t
	end
	if props.parent then
		root.Parent = props.parent
	end
	return self
end

----------------------------------------------------------------------
-- sunburst (behind featured items)
----------------------------------------------------------------------

function C.Sunburst(props: { [string]: any }?)
	props = props or {}
	local size = props.sizePx or 160
	local root = new("Frame", {
		Name = "Sunburst",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = props.position or UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		ZIndex = props.z or 1,
	})
	local art = Icons.get("sunburst")
	if art then
		new("ImageLabel", { BackgroundTransparency = 1, Image = art, Size = UDim2.fromScale(1, 1), ImageColor3 = props.color or Color3.new(1, 1, 1), ImageTransparency = props.transparency or 0.3, ZIndex = props.z or 1, Parent = root })
	else
		local rays = props.rays or 12
		for i = 1, rays do
			local ray = new("Frame", {
				BackgroundColor3 = props.color or Color3.new(1, 1, 1),
				BackgroundTransparency = props.transparency or 0.55,
				BorderSizePixel = 0,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.new(0, math.floor(size * 0.09), 1, 0),
				Rotation = (i - 1) * (180 / rays),
				ZIndex = props.z or 1,
				Parent = root,
			})
			new("UIGradient", {
				Rotation = 90,
				Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }),
				Parent = ray,
			})
		end
	end
	if not Theme.isReducedMotion() and props.spin ~= false then
		TweenService:Create(root, TweenInfo.new(16, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), { Rotation = 360 }):Play()
	end
	if props.parent then
		root.Parent = props.parent
	end
	return root
end

----------------------------------------------------------------------
-- offer card (shop)
----------------------------------------------------------------------

--[[
	C.OfferCard(props) big studded card with a darker title strip, sunburst
	and a price button at the bottom.
	props: title, color, size (UDim2), icon, price, onBuy, featured, parent, order, bodyText
	returns slab fields plus buyButton, stage (Frame for custom content)
]]
function C.OfferCard(props: { [string]: any })
	local self = C.Slab({
		name = props.name or "Offer",
		color = props.color or "green",
		size = props.size or UDim2.fromOffset(250, 200),
		lip = 5,
		studs = "large",
		glow = props.featured,
		sweep = props.featured,
		order = props.order,
		parent = props.parent,
		position = props.position,
		anchor = props.anchor,
	})
	local sw = self.swatch
	local strip = new("Frame", { Name = "Strip", BackgroundColor3 = sw.lip, BackgroundTransparency = 0.25, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 38), ZIndex = 6, Parent = self.content })
	corner(strip, 2)
	C.Text("button", props.title or "", { parent = strip, size = UDim2.new(1, -16, 1, -2), position = UDim2.fromOffset(8, 0), z = 7, name = "Title" })
	local stage = new("Frame", { Name = "Stage", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 1, -(40 + 58)), ZIndex = 6, Parent = self.content })
	if props.sunburst ~= false then
		C.Sunburst({ parent = stage, sizePx = 150, z = 6, transparency = 0.6 })
	end
	if props.icon then
		local icon = Icons.make(props.icon, UDim2.fromOffset(86, 86))
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		icon.ZIndex = 8
		icon.Parent = stage
	end
	if props.bodyText then
		C.Text("small", props.bodyText, { parent = stage, anchor = Vector2.new(0.5, 1), position = UDim2.new(0.5, 0, 1, 0), size = UDim2.new(1, -12, 0, 22), z = 9, name = "Body" })
	end
	self.stage = stage
	self.buyButton = C.Button({
		name = "Buy",
		text = props.price or "Buy",
		-- the buy button must contrast with the card: a green card gets a yellow button
		color = props.buyColor or (if props.color == "green" or props.color == nil then "yellow" else "green"),
		size = UDim2.new(1, -24, 0, 46),
		anchor = Vector2.new(0.5, 1),
		position = UDim2.new(0.5, 0, 1, -8),
		lip = 4,
		parent = self.content,
		onActivated = props.onBuy,
	})
	self.buyButton.root.ZIndex = 10
	self.buyButton.label.FontFace = Theme.Fonts.heavy
	return self
end

----------------------------------------------------------------------
-- grid helper
----------------------------------------------------------------------

function C.Grid(parent: Instance, cell: Vector2, gap: number, columns: number?)
	return new("UIGridLayout", {
		CellSize = UDim2.fromOffset(cell.X, cell.Y),
		CellPadding = UDim2.fromOffset(gap, gap),
		FillDirectionMaxCells = columns or 0,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Top,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = parent,
	})
end

return C
