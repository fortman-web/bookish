--!nonstrict
-- Worlds window: travel between unlocked worlds and start a run from any
-- checkpoint you have reached.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Game = ReplicatedStorage:WaitForChild("Game")
local Config = require(Game:WaitForChild("Config"))
local Formula = require(Game:WaitForChild("Formula"))
local Format = require(Game:WaitForChild("Format"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))

local UI = script.Parent.Parent
local Kit = require(UI.Kit)
local Windows = require(UI.Windows)
local Toast = require(UI.Toast)
local Store = require(UI.Parent.Store)

local Balance = Config.Balance

local Worlds = {}

local function build(body: Frame)
	local left = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0.42, -6, 1, 0), Parent = body })
	local right = Kit.new("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0.42, 6, 0, 0), Size = UDim2.new(0.58, -6, 1, 0), Parent = body })
	local worldList = Kit.List(left, 8)
	local selected = 1

	local header = Kit.Label({ Parent = right, Text = "", Size = UDim2.new(1, 0, 0, 30), MaxTextSize = 26 })
	Kit.Label({ Parent = right, Text = "Start a run from a checkpoint you reached:", TextColor3 = Kit.Colors.Muted, Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 32), MaxTextSize = 16 })
	local gridHolder = Kit.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 58), Size = UDim2.new(1, 0, 1, -58), Parent = right })
	local grid = Kit.Grid(gridHolder, UDim2.fromOffset(72, 46))
	local refresh

	refresh = function()
		local data = Store.data
		if not data then
			return
		end
		Kit.Clear(worldList)
		for id, world in Config.Worlds do
			local unlocked = id <= data.MaxWorld
			local card = Kit.Card({ Parent = worldList, Size = UDim2.new(1, -16, 0, 96), LayoutOrder = id, Color = if unlocked then Kit.Darken(world.accentColor, 0.55) else Kit.Colors.Locked, StrokeColor = if id == selected then Kit.Colors.Wins else nil, StrokeThickness = if id == selected then 4 else 2.5 })
			Kit.Label({ Parent = card, Text = world.name, Size = UDim2.new(1, -16, 0, 28), Position = UDim2.fromOffset(8, 6), MaxTextSize = 24 })
			local maxWall = data.MaxWall[id] or 0
			Kit.Label({
				Parent = card,
				Text = if unlocked then `Wall {maxWall} / {Balance.WallsPerWorld}` else `Locked: clear all walls of World {id - 1}`,
				TextColor3 = Kit.Colors.Muted,
				Size = UDim2.new(1, -16, 0, 20),
				Position = UDim2.fromOffset(8, 34),
				MaxTextSize = 16,
			})
			if unlocked then
				Kit.Button({ Parent = card, Text = if data.World == id then "You are here" else "Travel", Color = if data.World == id then Kit.Colors.Good else Kit.Colors.Blue, Size = UDim2.fromOffset(150, 32), Position = UDim2.fromOffset(8, 58), MaxTextSize = 16 }, function()
					if Toast.Result(Net.Request("Travel", id)) then
						Windows.Close()
					end
				end)
				Kit.Button({ Parent = card, Text = "Checkpoints", Color = Kit.Colors.Orange, Size = UDim2.fromOffset(130, 32), Position = UDim2.new(1, -138, 0, 58), MaxTextSize = 16 }, function()
					selected = id
					refresh()
				end)
			end
		end

		local world = Config.Worlds[selected]
		header.Text = world.name
		Kit.Clear(grid)
		local maxWall = data.MaxWall[selected] or 0
		local order = 0
		for wall = 0, Balance.WallsPerWorld - Balance.RoomEvery, Balance.RoomEvery do
			order += 1
			local reached = wall <= maxWall and selected <= data.MaxWorld
			local isBoss = wall > 0 and Formula.IsBoss(wall)
			local text = if wall == 0 then "Start" else tostring(wall)
			local color = if not reached then Kit.Colors.Locked elseif isBoss then Kit.Colors.Wins else Kit.Colors.Blue
			Kit.Button({ Parent = grid, Text = text, Color = color, LayoutOrder = order, MaxTextSize = 18 }, function()
				if not reached then
					Toast.Show(`Reach wall {wall} first.`, "bad")
					return
				end
				if Toast.Result(Net.Request("StartRun", selected, wall)) then
					Windows.Close()
					Toast.Show(if wall == 0 then "Run started!" else `Starting from checkpoint {wall}. Next room pays {Format.Number(Formula.RoomWins(selected, math.min(wall + Balance.RoomEvery, Balance.WallsPerWorld)))} Wins (before bonuses).`, "info")
				end
			end)
		end
	end
	return function()
		local data = Store.data
		if data and selected > data.MaxWorld then
			selected = data.World
		end
		refresh()
	end
end

function Worlds.Register()
	Windows.Register("Worlds", "Worlds", Kit.Colors.Rebirth, build, UDim2.fromOffset(780, 500))
end

return Worlds
