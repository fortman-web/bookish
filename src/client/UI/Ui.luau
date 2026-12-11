--!nonstrict
-- One require for every screen: the LihFolk UI kit (Ink and Candy) plus the
-- few helpers this game needs on top of it. Panels never hand-place styled
-- frames: they use the kit components and the helpers below, which only read
-- Theme tokens.
--
--   Ui.Theme, Ui.C (components), Ui.Controller, Ui.Icons
--   Ui.text(style, text, props)        styled label (kit Text)
--   Ui.portrait(props)                 placeholder art tile (initials) until art is registered
--   Ui.grid(parent, cell, order, gap)  auto-height grid container for a window body
--   Ui.row(parent, height, order, gap, align)
--   Ui.surface(props)                  dusk raised panel (non-interactive)
--   Ui.tween / Ui.clear / Ui.sound

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Kit = ReplicatedStorage:WaitForChild("LihFolkUI")
local Theme = require(Kit:WaitForChild("LihFolkUITheme"))
local Icons = require(Kit:WaitForChild("LihFolkUIIcons"))
local C = require(Kit:WaitForChild("LihFolkUIComponents"))
local Controller = require(Kit:WaitForChild("LihFolkUIController"))

local Ui = {}
Ui.Theme = Theme
Ui.Icons = Icons
Ui.C = C
Ui.Controller = Controller
Ui.P = Theme.Palette
Ui.S = Theme.Size
Ui.SP = Theme.Space

local P = Theme.Palette

-- Menu content sits on the Stud window's dark, slightly see-through body
-- (see StudWindow), so the palette is a neutral dark one: dark grey cards with
-- black outlines, light body text, and bright accents. Stroked display text
-- stays white with its ink stroke.
do
	local h = Color3.fromHex
	P.dusk = h("#1F2023")
	P.duskRaisedHi = h("#3A3B42")
	P.duskRaised = h("#2B2C32")
	P.duskSunken = h("#16171A")
	P.line = h("#44454D")
	P.edge = h("#0B0A0F") -- outline for cards, buttons and fields (see LihFolkUIComponents)
	P.textBody = h("#F2F2F5")
	P.textMid = h("#CFCFD8")
	P.textLow = h("#A2A2AE")
	P.positive = h("#86F81E")
	P.negative = h("#FF6B7F")
	P.aura = h("#C792FF")

	-- Stud-style menu buttons: rectangular, studded and shiny (UI/ButtonSkin.luau);
	-- purchase buttons are bright green with a moving shine.
	Theme.Radius.button = 3
	Theme.PurchaseSwatch = { top = h("#86F81E"), bottom = h("#3BCF24"), shade = h("#12971A"), text = h("#FFFFFF"), textStroke = P.ink }
	Theme.ButtonSkin = require(script.Parent.ButtonSkin)
	Icons.registerMany(require(script.Parent.IconPack))
end

function Ui.new(className: string, props: { [string]: any }?, children: { Instance }?): any
	local inst = Instance.new(className)
	local parent = nil
	for key, value in props or {} do
		if key == "Parent" then
			parent = value
		else
			inst[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = inst
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

function Ui.corner(parent: Instance, radius: number | UDim): UICorner
	return Ui.new("UICorner", { CornerRadius = if typeof(radius) == "UDim" then radius else UDim.new(0, radius), Parent = parent })
end

function Ui.stroke(parent: Instance, thickness: number?, color: Color3?): UIStroke
	return Ui.new("UIStroke", {
		Thickness = thickness or Theme.Stroke.card,
		Color = color or P.ink,
		LineJoinMode = Enum.LineJoinMode.Round,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = parent,
	})
end

function Ui.text(style: string, text: string, props: { [string]: any }?): TextLabel
	return C.Text(style :: any, text, props :: any)
end

function Ui.tween(inst: Instance, goals: { [string]: any }, time: number?, style: Enum.EasingStyle?, direction: Enum.EasingDirection?): Tween
	local t = TweenService:Create(inst, TweenInfo.new(time or 0.2, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), goals)
	t:Play()
	return t
end

function Ui.clear(container: Instance)
	for _, child in container:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

-- Pop a GuiObject in with its own UIScale (never tween Size).
function Ui.pop(target: GuiObject, from: number?)
	if Theme.isReducedMotion() then
		return
	end
	local scale = target:FindFirstChild("Pop") or Ui.new("UIScale", { Name = "Pop", Parent = target })
	scale.Scale = from or 0.7
	Ui.tween(scale, { Scale = 1 }, 0.22, Enum.EasingStyle.Back)
end

---------------------------------------------------------------------------
-- Sounds: ReplicatedStorage/Assets/Sounds/<name> (your own licensed audio).
-- Silent until added; muted by the Sound effects setting.
---------------------------------------------------------------------------
function Ui.sound(name: string, volume: number?)
	if Theme.muted then
		return
	end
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

---------------------------------------------------------------------------
-- Layout helpers for window bodies (the body is a vertical list)
---------------------------------------------------------------------------
-- A full-width container whose height follows a UIGridLayout.
function Ui.grid(parent: Instance, cell: Vector2, order: number?, gap: number?): (Frame, UIGridLayout)
	local holder = Ui.new("Frame", {
		Name = "Grid",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = order or 0,
		Parent = parent,
	})
	local layout = C.Grid(holder, cell, gap)
	return holder, layout
end

function Ui.row(parent: Instance, height: number, order: number?, gap: number?, align: Enum.HorizontalAlignment?): Frame
	return C.Row({ height = height, gap = gap, align = align, layoutOrder = order, parent = parent })
end

-- A dusk raised surface for HUD pieces (not pressable, so no lip).
function Ui.surface(props: { [string]: any }): Frame
	local frame = Ui.new("Frame", {
		Name = props.Name or "Surface",
		BackgroundColor3 = Color3.new(1, 1, 1),
		Size = props.Size or UDim2.fromOffset(200, 56),
		Position = props.Position or UDim2.new(),
		AnchorPoint = props.AnchorPoint or Vector2.zero,
		LayoutOrder = props.LayoutOrder or 0,
		Parent = props.Parent,
	})
	Ui.corner(frame, props.Radius or Theme.Radius.card)
	Ui.stroke(frame, props.StrokeThickness or Theme.Stroke.card, props.StrokeColor)
	Ui.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(P.duskRaisedHi, P.duskRaised), Parent = frame })
	return frame
end

---------------------------------------------------------------------------
-- Placeholder art. Heroes, pets, eggs and artifacts have no art yet: draw a
-- clean tile with initials in the item's colour. Register real art later with
-- Ui.Icons.register("<kind>_<id>", "rbxassetid://...") and it is used instead.
---------------------------------------------------------------------------
function Ui.initials(name: string): string
	local short = string.match(name, "^([^,]+)") or name
	local letters = {}
	for word in string.gmatch(short, "%S+") do
		table.insert(letters, string.upper(string.sub(word, 1, 1)))
		if #letters == 2 then
			break
		end
	end
	return table.concat(letters)
end

export type Portrait = { root: Frame, setColor: (Color3) -> (), setText: (string) -> (), setLocked: (boolean) -> (), setPet: (string?, boolean?) -> () }

-- 3D pet art: the pet's model (ReplicatedStorage.Assets.Pets.<id>, front at
-- -Z) in a ViewportFrame, seen from the front-left and slightly above.
-- Undiscovered pets show as a dark grey silhouette of the same model.
local UNDISCOVERED = Color3.fromRGB(46, 46, 54)

function Ui.petModel(id: string): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local pets = assets and assets:FindFirstChild("Pets")
	local model = pets and pets:FindFirstChild(id)
	return if model and model:IsA("Model") then model else nil
end

-- The egg standing on its stand in the world (MapBuilder clones it from
-- ServerStorage.EggModels and tags it "EggModel"); nil when not streamed in.
function Ui.eggModel(id: string): BasePart?
	for _, part in game:GetService("CollectionService"):GetTagged("EggModel") do
		if part.Name == `EggModel_{id}` and part:IsA("BasePart") then
			return part
		end
	end
	return nil
end

function Ui.petView(source: Instance): ViewportFrame
	local view = Ui.new("ViewportFrame", {
		Name = "PetView",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		Ambient = Color3.fromRGB(170, 170, 180),
		LightColor = Color3.new(1, 1, 1),
		LightDirection = Vector3.new(-0.5, -1, -0.7),
	})
	local model: Model
	if source:IsA("Model") then
		model = source:Clone()
	else
		model = Instance.new("Model")
		local part = source:Clone() :: BasePart
		part.CFrame = CFrame.Angles(0, math.pi / 2, 0)
		part.Parent = model
	end
	-- A clone keeps its tags: drop them so world code (egg bobbing) ignores it.
	local CollectionService = game:GetService("CollectionService")
	for _, inst in { model, unpack(model:GetDescendants()) } do
		for _, tag in CollectionService:GetTags(inst) do
			CollectionService:RemoveTag(inst, tag)
		end
	end
	model.Parent = view
	local box, extent = model:GetBoundingBox()
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.Parent = view
	view.CurrentCamera = camera
	local reach = extent.Magnitude / 2
	local distance = reach / math.tan(math.rad(camera.FieldOfView / 2)) * 0.95
	local angle = math.rad(28)
	local direction = Vector3.new(-math.sin(angle), 0.32, -math.cos(angle)).Unit
	local centre = box.Position
	camera.CFrame = CFrame.lookAt(centre + direction * distance, centre)
	return view
end

function Ui.portrait(props: { key: string?, text: string, color: Color3, size: number, ring: Color3?, parent: Instance?, layoutOrder: number?, position: UDim2?, anchor: Vector2? }): Portrait
	local size = props.size
	local root = Ui.new("Frame", {
		Name = "Portrait",
		BackgroundColor3 = Color3.new(1, 1, 1),
		Size = UDim2.fromOffset(size, size),
		Position = props.position or UDim2.new(),
		AnchorPoint = props.anchor or Vector2.zero,
		LayoutOrder = props.layoutOrder or 0,
	})
	Ui.corner(root, math.floor(size * 0.22))
	local ring = Ui.stroke(root, 3, props.ring or P.ink)
	local gradient = Ui.new("UIGradient", { Rotation = 90, Parent = root })
	local label = Ui.text("number", props.text, {
		size = UDim2.fromScale(0.8, 0.6),
		position = UDim2.fromScale(0.5, 0.5),
		anchor = Vector2.new(0.5, 0.5),
		scaled = true,
		parent = root,
	})
	local lock = Icons.make("lock", UDim2.fromScale(0.42, 0.42))
	lock.AnchorPoint = Vector2.new(0.5, 0.5)
	lock.Position = UDim2.fromScale(0.5, 0.5)
	lock.Visible = false
	lock.Parent = root
	local art: GuiObject? = nil
	if props.key and Icons.has(props.key) then
		art = Icons.make(props.key, UDim2.fromScale(0.9, 0.9))
		art.AnchorPoint = Vector2.new(0.5, 0.5)
		art.Position = UDim2.fromScale(0.5, 0.5)
		art.Parent = root
		label.Visible = false
	end
	local color = props.color
	local locked = false
	local petView: ViewportFrame? = nil
	local petId: string? = nil
	local petKnown = true
	local function paint()
		local c = if locked then Theme.Roles.locked.bottom else color
		gradient.Color = ColorSequence.new(c:Lerp(Color3.new(1, 1, 1), 0.3), c:Lerp(P.ink, 0.15))
		label.Visible = not locked and art == nil and petView == nil
		lock.Visible = locked
		if art then
			art.Visible = not locked and petView == nil
		end
		if petView then
			petView.Visible = not locked
			petView.ImageColor3 = if petKnown then Color3.new(1, 1, 1) else UNDISCOVERED
		end
	end
	paint()
	if props.parent then
		root.Parent = props.parent
	end
	return {
		root = root,
		setColor = function(c: Color3)
			color = c
			paint()
		end,
		setText = function(t: string)
			label.Text = t
		end,
		setLocked = function(value: boolean)
			locked = value
			paint()
		end,
		-- Shows the pet's 3D model (if it has one); discovered = false draws it
		-- as a dark grey silhouette. nil removes it.
		setPet = function(id: string?, discovered: boolean?)
			petKnown = discovered ~= false
			if id ~= petId then
				petId = id
				if petView then
					petView:Destroy()
					petView = nil
				end
				local source = if id then Ui.petModel(id) else nil
				if source then
					petView = Ui.petView(source)
					petView.Parent = root
				end
			end
			paint()
		end,
		ring = ring,
	} :: any
end

-- A coloured strip on a card's left edge (rarity, world colour). Colour is
-- always paired with a word on the card, never the only cue.
function Ui.accent(card: Frame, color: Color3): Frame
	local strip = Ui.new("Frame", {
		Name = "Accent",
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Size = UDim2.new(0, 6, 1, -16),
		Position = UDim2.fromOffset(5, 8),
		ZIndex = 3,
		Parent = card,
	})
	Ui.corner(strip, 3)
	return strip
end

-- A pill whose text and role change in place (rebuilt only when they change).
function Ui.statusPill(parent: Instance, order: number?, props: { [string]: any }?): (text: string?, role: string?) -> ()
	local holder = Ui.new("Frame", {
		Name = "Status",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 28),
		LayoutOrder = order or 0,
		Parent = parent,
	})
	if props then
		for key, value in props do
			holder[key] = value
		end
	end
	local current: Frame? = nil
	local lastText, lastRole = nil, nil
	return function(text: string?, role: string?)
		if text == lastText and role == lastRole then
			return
		end
		lastText, lastRole = text, role
		if current then
			current:Destroy()
			current = nil
		end
		if text and text ~= "" then
			current = C.Pill(text, { role = role :: any, anchor = Vector2.new(0.5, 0), position = UDim2.fromScale(0.5, 0), parent = holder })
		end
	end
end

-- Toggle-style button: neutral "LABEL: OFF" / go "LABEL: ON".
function Ui.onOff(button: any, label: string, on: boolean)
	button.setRole(if on then "go" else "neutral")
	button.setText(`{label}: {if on then "ON" else "OFF"}`)
end

return Ui
