--!nonstrict
-- Small UI kit: theme colours, constructors and motion, so every menu looks
-- and behaves the same. Sizes are designed at 1280x720 and scaled by the
-- UIScale the HUD puts on the ScreenGui (phones get bigger touch targets via
-- MIN_TOUCH).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Kit = {}

Kit.Font = Enum.Font.FredokaOne
Kit.BodyFont = Enum.Font.GothamBold

Kit.Colors = {
	Background = Color3.fromRGB(28, 24, 44),
	Panel = Color3.fromRGB(44, 38, 68),
	PanelLight = Color3.fromRGB(62, 54, 94),
	Stroke = Color3.fromRGB(18, 14, 30),
	Text = Color3.fromRGB(255, 255, 255),
	Muted = Color3.fromRGB(190, 182, 220),
	Aura = Color3.fromRGB(170, 110, 255),
	Wins = Color3.fromRGB(255, 205, 60),
	Rebirth = Color3.fromRGB(80, 220, 255),
	Good = Color3.fromRGB(80, 220, 110),
	Bad = Color3.fromRGB(255, 80, 90),
	Blue = Color3.fromRGB(70, 150, 255),
	Orange = Color3.fromRGB(255, 150, 50),
	Pink = Color3.fromRGB(255, 110, 180),
	Locked = Color3.fromRGB(90, 86, 110),
}

Kit.MIN_TOUCH = 44

function Kit.new(className: string, props: { [string]: any }?, children: { Instance }?): any
	local inst = Instance.new(className)
	local parent = nil
	if props then
		for key, value in props do
			if key == "Parent" then
				parent = value
			else
				inst[key] = value
			end
		end
	end
	if children then
		for _, child in children do
			child.Parent = inst
		end
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

function Kit.Corner(radius: number?): UICorner
	return Kit.new("UICorner", { CornerRadius = UDim.new(0, radius or 12) })
end

function Kit.Stroke(thickness: number?, color: Color3?): UIStroke
	return Kit.new("UIStroke", {
		Thickness = thickness or 3,
		Color = color or Kit.Colors.Stroke,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

function Kit.TextStroke(thickness: number?): UIStroke
	return Kit.new("UIStroke", { Thickness = thickness or 2, Color = Kit.Colors.Stroke, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual })
end

function Kit.Padding(px: number): UIPadding
	local u = UDim.new(0, px)
	return Kit.new("UIPadding", { PaddingTop = u, PaddingBottom = u, PaddingLeft = u, PaddingRight = u })
end

function Kit.Gradient(top: Color3, bottom: Color3): UIGradient
	return Kit.new("UIGradient", { Color = ColorSequence.new(top, bottom), Rotation = 90 })
end

function Kit.Lighten(c: Color3, amount: number): Color3
	return c:Lerp(Color3.new(1, 1, 1), amount)
end

function Kit.Darken(c: Color3, amount: number): Color3
	return c:Lerp(Color3.new(0, 0, 0), amount)
end

function Kit.Tween(inst: Instance, props: { [string]: any }, time: number?, style: Enum.EasingStyle?, direction: Enum.EasingDirection?): Tween
	local tween = TweenService:Create(inst, TweenInfo.new(time or 0.2, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), props)
	tween:Play()
	return tween
end

-- Plays ReplicatedStorage/Assets/Sounds/<name> if you have added it.
-- (No sound ids are hard-coded: upload your own licensed sounds.)
function Kit.Sound(name: string, volume: number?)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local sounds = assets and assets:FindFirstChild("Sounds")
	local template = sounds and sounds:FindFirstChild(name)
	if template and template:IsA("Sound") then
		local sound = template:Clone()
		if volume then
			sound.Volume = volume
		end
		sound.Parent = SoundService
		sound:Play()
		sound.Ended:Once(function()
			sound:Destroy()
		end)
	end
end

function Kit.Label(props: { [string]: any }): TextLabel
	local label = Kit.new("TextLabel", {
		BackgroundTransparency = 1,
		Font = Kit.Font,
		TextColor3 = Kit.Colors.Text,
		TextScaled = true,
		Size = UDim2.new(1, 0, 0, 24),
	})
	for key, value in props do
		if key ~= "Parent" then
			label[key] = value
		end
	end
	Kit.TextStroke(props.StrokeThickness or 1.5).Parent = label
	local limit = Kit.new("UITextSizeConstraint", { MaxTextSize = props.MaxTextSize or 40 })
	limit.Parent = label
	label.Parent = props.Parent
	return label
end

-- Chunky button with press bounce. onClick runs in a new thread.
function Kit.Button(props: { [string]: any }, onClick: (() -> ())?): TextButton
	local color = props.Color or Kit.Colors.Blue
	local button = Kit.new("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = color,
		Font = Kit.Font,
		TextColor3 = Kit.Colors.Text,
		TextScaled = true,
		Text = props.Text or "",
		Size = props.Size or UDim2.fromOffset(140, 46),
		Position = props.Position or UDim2.new(),
		AnchorPoint = props.AnchorPoint or Vector2.zero,
		LayoutOrder = props.LayoutOrder or 0,
		Name = props.Name or "Button",
	}, {
		Kit.Corner(props.Radius or 12),
		Kit.Stroke(3),
		Kit.Gradient(Kit.Lighten(color, 0.15), Kit.Darken(color, 0.12)),
		Kit.Padding(6),
		Kit.new("UITextSizeConstraint", { MaxTextSize = props.MaxTextSize or 28 }),
	})
	Kit.TextStroke(2).Parent = button
	local scale = Kit.new("UIScale", { Parent = button })
	button.MouseEnter:Connect(function()
		Kit.Tween(scale, { Scale = 1.05 }, 0.1)
	end)
	button.MouseLeave:Connect(function()
		Kit.Tween(scale, { Scale = 1 }, 0.1)
	end)
	button.MouseButton1Down:Connect(function()
		Kit.Tween(scale, { Scale = 0.92 }, 0.06)
	end)
	button.MouseButton1Up:Connect(function()
		Kit.Tween(scale, { Scale = 1 }, 0.12, Enum.EasingStyle.Back)
	end)
	if onClick then
		button.Activated:Connect(function()
			Kit.Sound("Click", 0.5)
			task.spawn(onClick)
		end)
	end
	button.Parent = props.Parent
	return button
end

function Kit.SetButtonColor(button: TextButton, color: Color3)
	button.BackgroundColor3 = color
	local gradient = button:FindFirstChildOfClass("UIGradient")
	if gradient then
		gradient.Color = ColorSequence.new(Kit.Lighten(color, 0.15), Kit.Darken(color, 0.12))
	end
end

-- Rounded card used inside lists.
function Kit.Card(props: { [string]: any }): Frame
	local frame = Kit.new("Frame", {
		BackgroundColor3 = props.Color or Kit.Colors.PanelLight,
		Size = props.Size or UDim2.fromOffset(150, 170),
		LayoutOrder = props.LayoutOrder or 0,
		Name = props.Name or "Card",
	}, {
		Kit.Corner(12),
		Kit.Stroke(props.StrokeThickness or 2.5, props.StrokeColor),
	})
	frame.Parent = props.Parent
	return frame
end

-- Scrolling grid of cards.
function Kit.Grid(parent: Instance, cellSize: UDim2, props: { [string]: any }?): ScrollingFrame
	local scroll = Kit.new("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = Kit.Colors.Muted,
		ScrollingDirection = Enum.ScrollingDirection.Y,
	}, {
		Kit.new("UIGridLayout", {
			CellSize = cellSize,
			CellPadding = UDim2.fromOffset(10, 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
		}),
		Kit.Padding(8),
	})
	if props then
		for key, value in props do
			scroll[key] = value
		end
	end
	scroll.Parent = parent
	return scroll
end

-- Vertical list.
function Kit.List(parent: Instance, spacing: number?, props: { [string]: any }?): ScrollingFrame
	local scroll = Kit.new("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = Kit.Colors.Muted,
		ScrollingDirection = Enum.ScrollingDirection.Y,
	}, {
		Kit.new("UIListLayout", { Padding = UDim.new(0, spacing or 8), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }),
		Kit.Padding(8),
	})
	if props then
		for key, value in props do
			scroll[key] = value
		end
	end
	scroll.Parent = parent
	return scroll
end

function Kit.Clear(container: Instance)
	for _, child in container:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

-- Round coloured badge with short text: stand-in icon until real images exist.
function Kit.Icon(props: { [string]: any }): Frame
	local color = props.Color or Kit.Colors.Blue
	local frame = Kit.new("Frame", {
		BackgroundColor3 = color,
		Size = props.Size or UDim2.fromOffset(64, 64),
		Position = props.Position or UDim2.new(),
		AnchorPoint = props.AnchorPoint or Vector2.zero,
		Name = "Icon",
	}, {
		Kit.new("UICorner", { CornerRadius = UDim.new(1, 0) }),
		Kit.Stroke(3, props.StrokeColor),
		Kit.Gradient(Kit.Lighten(color, 0.25), Kit.Darken(color, 0.2)),
	})
	if props.Image then
		Kit.new("ImageLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(0.86, 0.86),
			Position = UDim2.fromScale(0.07, 0.07),
			Image = props.Image,
			Parent = frame,
		})
	else
		Kit.Label({ Parent = frame, Text = props.Text or "?", Size = UDim2.fromScale(0.8, 0.6), Position = UDim2.fromScale(0.1, 0.2), MaxTextSize = 30 })
	end
	frame.Parent = props.Parent
	return frame
end

function Kit.Initials(name: string): string
	local out = ""
	for word in string.gmatch(name, "%a+") do
		out ..= string.sub(word, 1, 1)
		if #out >= 2 then
			break
		end
	end
	return string.upper(out)
end

-- Row of tab buttons; returns setActive(name).
function Kit.Tabs(parent: Instance, names: { string }, onSelect: (string) -> ()): (string) -> ()
	local bar = Kit.new("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 40),
		Parent = parent,
	}, { Kit.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
	local buttons = {}
	local function setActive(name: string)
		for n, b in buttons do
			Kit.SetButtonColor(b, if n == name then Kit.Colors.Blue else Kit.Colors.Locked)
		end
		onSelect(name)
	end
	for i, name in names do
		buttons[name] = Kit.Button({ Parent = bar, Text = name, Size = UDim2.fromOffset(150, 38), LayoutOrder = i, MaxTextSize = 20 }, function()
			setActive(name)
		end)
	end
	return setActive
end

-- Pop-in animation for a freshly opened frame.
function Kit.Pop(frame: GuiObject)
	local scale = frame:FindFirstChildOfClass("UIScale") or Kit.new("UIScale", { Parent = frame })
	scale.Scale = 0.85
	Kit.Tween(scale, { Scale = 1 }, 0.25, Enum.EasingStyle.Back)
end

return Kit
