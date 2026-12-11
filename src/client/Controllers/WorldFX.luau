--!nonstrict
-- World look and in-world labels (all built on the client, in the LihFolk
-- Ink and Candy style, from the map's tags and attributes):
--   * lighting tint per world
--   * training pads: gold "x2 Aura" text with the rebirth icon and the
--     rebirths needed (or a tick and CLICK HERE once unlocked for YOU)
--   * egg pads, reward room pads, portal, world gate
--   * egg models bob slowly on their pads (off under Reduced Motion)
--   * global leaderboard boards

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Game = ReplicatedStorage:WaitForChild("Game")
local Config = require(Game:WaitForChild("Config"))
local Formula = require(Game:WaitForChild("Formula"))
local Format = require(Game:WaitForChild("Format"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))

local Ui = require(script.Parent.Parent.UI.Ui)
local IconPack = require(script.Parent.Parent.UI.IconPack)

local P = Ui.P
local Theme = Ui.Theme

local player = Players.LocalPlayer
local Balance = Config.Balance

local WorldFX = {}

local BOARD_TITLES = { Wins = "TOP WINS", Rebirths = "TOP REBIRTHS", Walls = "MOST WALLS" }
local PAD_UNLOCKED = Color3.fromRGB(80, 220, 140)
local PAD_LOCKED = Color3.fromRGB(126, 108, 210)

---------------------------------------------------------------------------
-- Labels: a dusk card with an ink outline, a title and an optional line.
-- Sized in studs, so it shrinks with distance like a real sign.
---------------------------------------------------------------------------
type Label = { gui: BillboardGui, title: TextLabel, line: TextLabel?, card: Frame }

local function label(adornee: BasePart, studs: Vector2, offsetY: number, title: string, line: string?, maxDistance: number?): Label
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromScale(studs.X, studs.Y)
	-- StudsOffsetWorldSpace is applied in the adornee's frame, and pads are
	-- cylinders lying on their side, so turn "straight up" into that frame.
	gui.StudsOffsetWorldSpace = adornee.CFrame:VectorToObjectSpace(Vector3.new(0, offsetY, 0))
	gui.LightInfluence = 0
	gui.MaxDistance = maxDistance or 140
	gui.AlwaysOnTop = false
	gui.Adornee = adornee
	local card = Ui.new("Frame", { Name = "Card", BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromScale(1, 1), Parent = gui })
	Ui.corner(card, UDim.new(0.22, 0))
	Ui.stroke(card, 3)
	Ui.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(P.duskRaisedHi, P.dusk), Parent = card })
	local hasLine = line ~= nil
	local titleLabel = Ui.text("title", title, {
		scaled = false,
		size = if hasLine then UDim2.fromScale(0.9, 0.5) else UDim2.fromScale(0.9, 0.78),
		position = if hasLine then UDim2.fromScale(0.05, 0.06) else UDim2.fromScale(0.05, 0.11),
		parent = card,
	})
	titleLabel.TextScaled = true
	local lineLabel: TextLabel? = nil
	if hasLine then
		lineLabel = Ui.text("small", line :: string, {
			color = P.textMid,
			scaled = false,
			size = UDim2.fromScale(0.9, 0.36),
			position = UDim2.fromScale(0.05, 0.56),
			parent = card,
		})
		lineLabel.TextScaled = true
	end
	gui.Parent = adornee
	return { gui = gui, title = titleLabel, line = lineLabel, card = card }
end

---------------------------------------------------------------------------
-- Lighting
---------------------------------------------------------------------------
local correction: ColorCorrectionEffect = nil
local atmosphere: Atmosphere = nil

local function applyWorld()
	local world = Config.Worlds[player:GetAttribute("World") or 1]
	if not world then
		return
	end
	Ui.tween(correction, { TintColor = Color3.new(1, 1, 1):Lerp(world.accentColor, 0.08) }, 1)
	Ui.tween(atmosphere, { Color = world.floorColor:Lerp(Color3.new(1, 1, 1), 0.55), Decay = world.accentColor:Lerp(Color3.new(1, 1, 1), 0.3) }, 1)
	local dark = world.id == 3
	Ui.tween(Lighting, { ClockTime = if dark then 0 else 14, Brightness = if dark then 1.4 else 2.4 }, 1)
end

---------------------------------------------------------------------------
-- Training pads
---------------------------------------------------------------------------
-- Pad popups: no card, just big gold "x2 Aura" text with a dark outline and,
-- under it, the rebirth icon with the rebirths needed (a tick and CLICK HERE
-- once unlocked). Sized in studs, so they shrink with distance.
type PadLabel = { gui: BillboardGui, title: TextLabel, icon: ImageLabel, line: TextLabel }
local padLabels: { [BasePart]: PadLabel } = {}

local GOLD_TOP = Color3.fromRGB(255, 244, 110)
local GOLD_BOTTOM = Color3.fromRGB(255, 176, 34)
local OUTLINE = Color3.fromRGB(46, 28, 12)

local function outlined(text: string, props: { [string]: any }): TextLabel
	local t = Ui.new("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		Text = text,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
	})
	for key, value in props do
		(t :: any)[key] = value
	end
	Ui.new("UIStroke", { Color = OUTLINE, Thickness = 2.5, LineJoinMode = Enum.LineJoinMode.Round, Parent = t })
	return t
end

local function padLabel(pad: BasePart, mult: number): PadLabel
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromScale(13, 5.4)
	-- Above the dummy standing on the pad (the tallest tops out ~10 studs up).
	gui.StudsOffsetWorldSpace = pad.CFrame:VectorToObjectSpace(Vector3.new(0, 12.6, 0))
	gui.LightInfluence = 0
	gui.MaxDistance = 110
	gui.Adornee = pad
	local title = outlined(`x{Format.Number(mult)} Aura`, { Name = "Title", Size = UDim2.fromScale(1, 0.58), Parent = gui })
	Ui.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(GOLD_TOP, GOLD_BOTTOM), Parent = title })
	local row = Ui.new("Frame", { Name = "Need", BackgroundTransparency = 1, Position = UDim2.fromScale(0, 0.62), Size = UDim2.fromScale(1, 0.36), Parent = gui })
	Ui.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0.02, 0),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = row,
	})
	local icon = Ui.new("ImageLabel", {
		Name = "Icon",
		BackgroundTransparency = 1,
		Image = IconPack.rebirth,
		Size = UDim2.fromScale(1, 1),
		LayoutOrder = 1,
		Parent = row,
	})
	Ui.new("UIAspectRatioConstraint", { AspectRatio = 1, Parent = icon })
	local line = outlined("", { Name = "Text", Size = UDim2.fromScale(0.6, 0.86), AutomaticSize = Enum.AutomaticSize.None, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 2, Parent = row })
	gui.Parent = pad
	return { gui = gui, title = title, icon = icon, line = line }
end

local function paintPad(pad: BasePart)
	local rebirths = player:GetAttribute("Rebirths") or 0
	local need = pad:GetAttribute("Rebirths") or 0
	local unlocked = rebirths >= need
	pad.Color = if unlocked then PAD_UNLOCKED else PAD_LOCKED
	local l = padLabels[pad]
	if l then
		l.icon.Image = if unlocked then IconPack.check else IconPack.rebirth
		l.line.Text = if unlocked then "CLICK HERE" else Format.Number(need)
		l.line.TextColor3 = if unlocked then Color3.fromRGB(120, 255, 140) else Color3.new(1, 1, 1)
		-- The number is short: keep its box tight so it sits beside the icon.
		l.line.Size = if unlocked then UDim2.fromScale(0.5, 0.7) else UDim2.fromScale(0.08 + 0.07 * #l.line.Text, 0.86)
	end
end

local function setupPad(pad: Instance)
	if not pad:IsA("BasePart") or padLabels[pad] then
		return
	end
	local mult = pad:GetAttribute("Multiplier") or 1
	padLabels[pad] = padLabel(pad, mult)
	paintPad(pad)
	-- StreamingEnabled removes far pads; the tag watcher sets them up again.
	pad.AncestryChanged:Connect(function()
		if not pad:IsDescendantOf(workspace) then
			padLabels[pad] = nil
		end
	end)
end

local function paintAllPads()
	for pad in padLabels do
		paintPad(pad)
	end
end

---------------------------------------------------------------------------
-- Other markers
---------------------------------------------------------------------------
local function setupEgg(pad: Instance)
	if not pad:IsA("BasePart") or pad:FindFirstChild("Label") then
		return
	end
	local egg = Config.Pets.EggsById[pad:GetAttribute("Egg") or ""]
	if egg then
		-- Above the egg model when there is one (EggHeight is set by MapBuilder).
		local eggHeight = pad:GetAttribute("EggHeight")
		local offset = if typeof(eggHeight) == "number" then eggHeight + 2.8 else 5
		local l = label(pad, Vector2.new(10, 3.8), offset, egg.name, `{Format.Number(egg.price)} WINS`, 90)
		if l.line then
			l.line.TextColor3 = P.wins
		end
	end
end

local function setupRoom(pad: Instance)
	if not pad:IsA("BasePart") or pad:FindFirstChild("Label") then
		return
	end
	local world, wall = pad:GetAttribute("World"), pad:GetAttribute("Wall")
	if type(world) ~= "number" or type(wall) ~= "number" then
		return
	end
	local l = label(pad, Vector2.new(13, 4.4), 6, `WIN PAD {wall // Balance.RoomEvery}`, `STEP HERE: +{Format.Number(Formula.RoomWins(world, wall))} WINS`, 160)
	if l.line then
		l.line.TextColor3 = P.wins
	end
end

local function setupPortal(portal: Instance)
	if not portal:IsA("BasePart") or portal:FindFirstChild("Label") then
		return
	end
	local world = portal:GetAttribute("World") or 1
	local nextWorld = Config.Worlds[world + 1]
	label(portal, Vector2.new(18, 5), 16, if nextWorld then `TO {string.upper(nextWorld.name)}` else "MORE WORLDS SOON", `NEEDS ALL {Balance.WallsPerWorld} WALLS`, 220)
end

local function setupGate(gate: Instance)
	if not gate:IsA("BasePart") or gate:FindFirstChild("Label") then
		return
	end
	local world = Config.Worlds[gate:GetAttribute("World") or 1]
	if world then
		label(gate, Vector2.new(22, 6), 7, string.upper(world.name), "BREAK THE WALLS AHEAD!", 260)
	end
end

---------------------------------------------------------------------------
-- Leaderboards
---------------------------------------------------------------------------
local boardRows: { [string]: { any } } = {}

local function drawBoard(part: BasePart)
	local boardId = part:GetAttribute("Board")
	if type(boardId) ~= "string" then
		return
	end
	local gui = part:FindFirstChild("BoardGui")
	if not gui then
		gui = Instance.new("SurfaceGui")
		gui.Name = "BoardGui"
		gui.Face = Enum.NormalId.Back -- faces +Z, toward the hub
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 30
		gui.LightInfluence = 0
		gui.MaxDistance = 140
		gui.Parent = part
	end
	Ui.clear(gui)
	local header = Ui.new("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.new(0.92, 0, 0.1, 0), Position = UDim2.fromScale(0.04, 0.02), Parent = gui })
	Ui.corner(header, UDim.new(0.3, 0))
	Ui.stroke(header, 6)
	Ui.new("UIGradient", { Rotation = 90, Color = Theme.faceSequence(Theme.Roles.premium), Parent = header })
	local title = Ui.text("display", BOARD_TITLES[boardId] or boardId, { size = UDim2.fromScale(1, 0.9), position = UDim2.fromScale(0, 0.05), parent = header })
	title.TextScaled = true
	local stroke = title:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Thickness = 8
	end
	local rows = boardRows[boardId] or {}
	if #rows == 0 then
		local loading = Ui.text("title", "Loading...", { color = P.textLow, position = UDim2.fromScale(0, 0.16), size = UDim2.new(1, 0, 0.06, 0), parent = gui })
		loading.TextScaled = true
	end
	for i = 1, math.min(10, #rows) do
		local row = rows[i]
		local y = 0.15 + (i - 1) * 0.084
		local color = if i == 1 then P.gold elseif i <= 3 then P.textHi else P.textMid
		local name = Ui.text("title", `#{row.rank}  {row.displayName}`, { color = color, align = Enum.TextXAlignment.Left, position = UDim2.fromScale(0.06, y), size = UDim2.fromScale(0.6, 0.07), parent = gui })
		name.TextScaled = true
		local value = Ui.text("number", Format.Number(row.value), { color = color, align = Enum.TextXAlignment.Right, position = UDim2.fromScale(0.64, y), size = UDim2.fromScale(0.3, 0.07), parent = gui })
		value.TextScaled = true
	end
end

local function drawBoards(boardId: string?)
	for _, part in CollectionService:GetTagged("LeaderboardBoard") do
		if part:IsA("BasePart") and (boardId == nil or part:GetAttribute("Board") == boardId) then
			drawBoard(part)
		end
	end
end

---------------------------------------------------------------------------
-- Egg bob: a slow, smooth sine float. Client-only and visual: the server copy
-- (collision) stays put. Each egg gets its own phase so they don't move in step.
---------------------------------------------------------------------------
local BOB_HEIGHT = 0.3 -- studs above and below the rest position
local BOB_PERIOD = 4 -- seconds for one full up-and-down
local BOB_RANGE = 200 -- only animate eggs this close to the camera

local bobbing: { [BasePart]: { base: CFrame, phase: number } } = {}

local function setupEggModel(part: Instance)
	if not part:IsA("BasePart") or bobbing[part] then
		return
	end
	bobbing[part] = { base = part.CFrame, phase = (part.Position.X * 0.37) % (2 * math.pi) }
	part.AncestryChanged:Connect(function()
		if not part:IsDescendantOf(workspace) then
			bobbing[part] = nil
		end
	end)
end

local function stepBob()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local still = Theme.isReducedMotion()
	local t = os.clock() * (2 * math.pi / BOB_PERIOD)
	local eye = camera.CFrame.Position
	for part, info in bobbing do
		if still then
			if part.CFrame ~= info.base then
				part.CFrame = info.base
			end
		elseif (info.base.Position - eye).Magnitude < BOB_RANGE then
			part.CFrame = info.base + Vector3.new(0, math.sin(t + info.phase) * BOB_HEIGHT, 0)
		end
	end
end

---------------------------------------------------------------------------

local function watchTag(tag: string, setup: (Instance) -> ())
	for _, inst in CollectionService:GetTagged(tag) do
		task.spawn(setup, inst)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(setup)
end

function WorldFX.Mount()
	correction = Lighting:FindFirstChild("WorldTint") or Instance.new("ColorCorrectionEffect")
	correction.Name = "WorldTint"
	correction.Saturation = 0.05
	correction.Parent = Lighting
	atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atmosphere.Density = 0.28
	atmosphere.Haze = 1
	atmosphere.Parent = Lighting
	applyWorld()
	player:GetAttributeChangedSignal("World"):Connect(applyWorld)

	watchTag("TrainingPad", setupPad)
	watchTag("EggStand", setupEgg)
	watchTag("EggModel", setupEggModel)
	RunService.RenderStepped:Connect(stepBob)
	watchTag("RoomPlatform", setupRoom)
	watchTag("WorldPortal", setupPortal)
	watchTag("WorldGate", setupGate)
	player:GetAttributeChangedSignal("Rebirths"):Connect(paintAllPads)

	Net.On("Leaderboard.Updated", function(boardId: string, rows: { any })
		boardRows[boardId] = rows
		drawBoards(boardId)
	end)
	watchTag("LeaderboardBoard", function(part)
		if part:IsA("BasePart") then
			drawBoard(part)
		end
	end)
	task.spawn(function()
		for boardId in BOARD_TITLES do
			local result = Net.Request("Leaderboard.Get", boardId)
			if result.ok then
				boardRows[boardId] = result.data
			end
			task.wait(1.1)
		end
		drawBoards(nil)
	end)
end

return WorldFX
