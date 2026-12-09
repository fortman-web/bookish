--!nonstrict
-- World look and in-world displays:
--   * lighting tint per world
--   * training dummies show locked / unlocked for YOUR rebirths
--   * global leaderboard boards in each hub

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Game = ReplicatedStorage:WaitForChild("Game")
local Config = require(Game:WaitForChild("Config"))
local Format = require(Game:WaitForChild("Format"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))

local Kit = require(script.Parent.Parent.UI.Kit)

local player = Players.LocalPlayer

local WorldFX = {}

local BOARD_TITLES = { Wins = "Top Wins", Rebirths = "Top Rebirths", Walls = "Most Walls" }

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
	Kit.Tween(correction, { TintColor = Color3.new(1, 1, 1):Lerp(world.accentColor, 0.12) }, 1)
	Kit.Tween(atmosphere, { Color = world.floorColor:Lerp(Color3.new(1, 1, 1), 0.5), Decay = world.accentColor }, 1)
	local dark = world.id == 3
	Kit.Tween(Lighting, { ClockTime = if dark then 0 else 14, Brightness = if dark then 1.4 else 2.2 }, 1)
end

---------------------------------------------------------------------------
-- Dummies
---------------------------------------------------------------------------

local function paintDummy(model: Model)
	local rebirths = player:GetAttribute("Rebirths") or 0
	local need = model:GetAttribute("Rebirths") or 0
	local unlocked = rebirths >= need
	local pad = model:FindFirstChild("DummyPad")
	if pad and pad:IsA("BasePart") then
		pad.Color = if unlocked then Color3.fromRGB(90, 255, 140) else Color3.fromRGB(110, 110, 120)
	end
	local body = model:FindFirstChild("Body")
	local gui = body and body:FindFirstChild("DummyLabel")
	local line = gui and gui:FindFirstChild("Line3")
	if line then
		line.Text = if unlocked then "UNLOCKED - click here!" else `Locked: {need} Rebirths`
		line.TextColor3 = if unlocked then Color3.fromRGB(120, 255, 150) else Color3.fromRGB(255, 120, 120)
	end
end

local function paintAllDummies()
	for _, model in CollectionService:GetTagged("TrainingDummy") do
		paintDummy(model)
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
	Kit.Clear(gui)
	Kit.Label({ Parent = gui, Text = BOARD_TITLES[boardId] or boardId, TextColor3 = Kit.Colors.Wins, Size = UDim2.new(1, 0, 0.1, 0), MaxTextSize = 80 })
	local rows = boardRows[boardId] or {}
	if #rows == 0 then
		Kit.Label({ Parent = gui, Text = "Loading...", TextColor3 = Kit.Colors.Muted, Position = UDim2.fromScale(0, 0.12), Size = UDim2.new(1, 0, 0.06, 0), MaxTextSize = 50 })
	end
	for i = 1, math.min(10, #rows) do
		local row = rows[i]
		local y = 0.12 + (i - 1) * 0.087
		local color = if i == 1 then Kit.Colors.Wins elseif i <= 3 then Color3.fromRGB(220, 220, 240) else Kit.Colors.Text
		local name = Kit.Label({ Parent = gui, Text = `#{row.rank}  {row.displayName}`, TextColor3 = color, Position = UDim2.fromScale(0.04, y), Size = UDim2.fromScale(0.62, 0.075), MaxTextSize = 50 })
		name.TextXAlignment = Enum.TextXAlignment.Left
		local value = Kit.Label({ Parent = gui, Text = Format.Number(row.value), TextColor3 = color, Position = UDim2.fromScale(0.66, y), Size = UDim2.fromScale(0.3, 0.075), MaxTextSize = 50 })
		value.TextXAlignment = Enum.TextXAlignment.Right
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

function WorldFX.Mount()
	correction = Lighting:FindFirstChild("WorldTint") or Instance.new("ColorCorrectionEffect")
	correction.Name = "WorldTint"
	correction.Parent = Lighting
	atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atmosphere.Density = 0.3
	atmosphere.Parent = Lighting
	applyWorld()
	player:GetAttributeChangedSignal("World"):Connect(applyWorld)

	paintAllDummies()
	player:GetAttributeChangedSignal("Rebirths"):Connect(paintAllDummies)
	CollectionService:GetInstanceAddedSignal("TrainingDummy"):Connect(paintDummy)

	Net.On("Leaderboard.Updated", function(boardId: string, rows: { any })
		boardRows[boardId] = rows
		drawBoards(boardId)
	end)
	CollectionService:GetInstanceAddedSignal("LeaderboardBoard"):Connect(function(part)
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
