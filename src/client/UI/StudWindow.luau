--!nonstrict
-- A menu window in the Stud UI style that plugs into the LihFolk controller
-- (same Window fields: root, panel, body, fitScale, motionScale, loops, ...).
--
--   [ solid studded header in the menu colour: icon, title, action, X ]
--   [ dark grey, slightly see-through body (window.body scrolls)        ]
--
-- Every window uses this look. props.dark = false brings back the older
-- studded frame with a grey backing and a white content area.
-- window.setColor(swatchName) recolours the header (the egg panel uses it).

local Stud = require(script.Parent.Stud)

local C = Stud.C
local Theme = Stud.Theme
local Icons = Stud.Icons

local StudWindow = {}

local DEFAULT_HEADER = 72 -- header height inside the frame (design units)
local BORDER = 12 -- studded frame visible around the grey backing
local GREY_PAD = 10 -- grey visible around the white content
local GREY = Color3.fromHex("#B9B9C3")
local GREY_EDGE = Color3.fromHex("#9C9CA6")
local WHITE_EDGE = Color3.fromHex("#D9D9E0")
local DARK = Color3.fromHex("#1F2023") -- props.dark body
local DARK_TRANSPARENCY = 0 -- solid: the HUD must not show through menus

function StudWindow.new(props)
	local design = props.size or Vector2.new(760, 520)
	local HEADER = props.headerHeight or DEFAULT_HEADER
	local colorName = Stud.ThemeSwatch[props.theme] or "orange"

	local root = C.new("Frame", {
		Name = props.name,
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(design.X, design.Y),
		Visible = false,
	})
	local fitScale = C.new("UIScale", { Name = "Fit", Parent = root })

	local panel = C.new("Frame", {
		Name = "Panel",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		Active = true, -- sinks taps so they never reach the dimmer
		Parent = root,
	})
	local motionScale = C.new("UIScale", { Name = "Motion", Parent = panel })

	-- Studded frame: one slab in the menu colour.
	local dark = props.dark ~= false
	local frame = C.Slab({
		name = "Frame",
		color = colorName,
		size = if dark then UDim2.new(1, 0, 0, HEADER + Theme.Size.lipLarge) else UDim2.fromScale(1, 1),
		radius = Theme.Size.radiusRound,
		lip = Theme.Size.lipLarge,
		studs = "large",
		parent = panel,
	})
	local face = frame.content

	-- Glossy header: a soft white sheen over the top section plus a bright top line.
	local gloss = C.new("Frame", {
		Name = "HeaderGloss",
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(3, 3),
		Size = UDim2.new(1, -6, 0, HEADER - 10),
		Parent = face,
	})
	C.corner(gloss, Theme.Size.radiusRound - 2)
	C.new("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.55),
			NumberSequenceKeypoint.new(0.5, 0.82),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Parent = gloss,
	})

	-- Header contents
	local header = C.new("Frame", {
		Name = "Header",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, HEADER),
		ZIndex = 2,
		Parent = face,
	})
	local left = 14
	if props.icon then
		local icon = Icons.make(props.icon, UDim2.fromOffset(46, 46))
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.Position = UDim2.new(0, left, 0.5, 0)
		icon.ZIndex = 3
		icon.Parent = header
		left += 54
	end

	local cluster = C.new("Frame", {
		Name = "Actions",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, Theme.Size.close),
		ZIndex = 3,
		Parent = header,
	})
	C.list(cluster, Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Right)

	local window
	local close = nil
	local rightW = 20
	if props.closable ~= false then
		close = C.CloseButton(function()
			window.requestClose()
		end, { parent = cluster })
		close.root.LayoutOrder = 2
		rightW += Theme.Size.close
	end
	-- Optional text on the right of the header (e.g. a price), instead of actions.
	local headerNote = nil
	if props.headerNote then
		headerNote = C.Text("label", props.headerNote, { parent = cluster, auto = "x", size = UDim2.fromScale(0, 1), order = 0, name = "Note" })
		rightW += props.headerNoteWidth or 120
	end

	local actionButton = nil
	if props.headerAction then
		local a = props.headerAction
		local width = a.width or 150
		actionButton = C.Button({
			name = "HeaderAction",
			text = a.text or "",
			icon = a.icon,
			color = a.color or "sky",
			size = UDim2.fromOffset(width, 48),
			lip = 4,
			order = 1,
			parent = cluster,
			onActivated = a.onActivated,
		})
		rightW += width + 8
	end

	-- Optional icon-only square button, the size of the X, left of the action
	-- (headerIcon = { icon, color, onActivated }).
	local iconButton = nil
	if props.headerIcon then
		local a = props.headerIcon
		local s = Theme.Size.close
		iconButton = C.Button({
			name = "HeaderIcon",
			text = "",
			icon = a.icon,
			iconSize = math.floor(s * 0.72),
			color = a.color or "grey",
			size = UDim2.fromOffset(s, s),
			lip = 4,
			studs = false,
			order = 0,
			parent = cluster,
			onActivated = a.onActivated,
		})
		rightW += s + 8
	end

	local title = C.Text("title", props.title, {
		parent = header,
		align = "left",
		shadow = true,
		size = UDim2.new(1, -(left + rightW + 8), 0, 50),
		position = UDim2.new(0, left, 0.5, -2),
		anchor = Vector2.new(0, 0.5),
		z = 4,
		name = "Title",
	})

	-- Grey backing and the white content area, or (dark) one see-through dark body.
	local content
	if dark then
		content = C.new("Frame", {
			Name = "DarkBody",
			BackgroundColor3 = DARK,
			BackgroundTransparency = DARK_TRANSPARENCY,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(0, HEADER + Theme.Size.lipLarge - 2),
			Size = UDim2.new(1, 0, 1, -(HEADER + Theme.Size.lipLarge - 2)),
			ClipsDescendants = true,
			ZIndex = 0,
			Parent = panel,
		})
		C.corner(content, 6)
		C.stroke(content, 2, Color3.fromHex("#0B0A0F"))
	else
		local backing = C.new("Frame", {
			Name = "Backing",
			BackgroundColor3 = GREY,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(BORDER, HEADER),
			Size = UDim2.new(1, -BORDER * 2, 1, -(HEADER + BORDER)),
			ZIndex = 2,
			Parent = face,
		})
		C.corner(backing, 6)
		C.stroke(backing, 1.5, GREY_EDGE, 0.2)

		content = C.new("Frame", {
			Name = "Content",
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(GREY_PAD, GREY_PAD),
			Size = UDim2.new(1, -GREY_PAD * 2, 1, -GREY_PAD * 2),
			ClipsDescendants = true,
			Parent = backing,
		})
		C.corner(content, 5)
		C.stroke(content, 1.5, WHITE_EDGE)
	end

	local body
	if props.scroll ~= false then
		body = C.new("ScrollingFrame", {
			Name = "Body",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			CanvasSize = UDim2.new(),
			ScrollBarThickness = 6,
			ScrollBarImageColor3 = if dark then Color3.fromHex("#8C8C96") else GREY_EDGE,
			VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
		})
	else
		body = C.new("Frame", { Name = "Body", BackgroundTransparency = 1 })
	end
	body.Size = UDim2.fromScale(1, 1)
	C.pad(body, 12)
	if (props.bodyLayout or "list") == "list" then
		C.list(body, Enum.FillDirection.Vertical, props.bodyGap or 12, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Top)
	end
	body.Parent = content

	local loops = {}
	window = {
		name = props.name,
		theme = props.theme,
		designSize = design,
		root = root,
		panel = panel,
		header = header,
		body = body,
		closeButton = if close then { hit = close.root, root = close.root } else nil,
		headerNote = headerNote,
		headerActionButton = actionButton,
		headerIconButton = iconButton,
		fitScale = fitScale,
		motionScale = motionScale,
		loops = loops,
		defaultSelection = nil,
		requestClose = function()
			root.Visible = false -- replaced by the controller on register
		end,
		setTitle = function(text: string)
			title.Text = text
		end,
		setColor = function(swatchName: string)
			frame.setColor(swatchName)
		end,
		addLoop = function(t: Tween)
			table.insert(loops, t)
		end,
		removeLoop = function(t: Tween)
			local index = table.find(loops, t)
			if index then
				table.remove(loops, index)
			end
		end,
	}
	return window
end

return StudWindow
