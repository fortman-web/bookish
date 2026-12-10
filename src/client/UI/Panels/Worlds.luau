--!nonstrict
-- WORLDS (theme Lagoon): travel between unlocked worlds, and start a run from
-- any checkpoint you have reached so you can farm your furthest rooms.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Game = ReplicatedStorage:WaitForChild("Game")
local Config = require(Game:WaitForChild("Config"))
local Formula = require(Game:WaitForChild("Formula"))
local Format = require(Game:WaitForChild("Format"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))

local UI = script.Parent.Parent
local Ui = require(UI.Ui)
local Menus = require(UI.Menus)
local Toast = require(UI.Toast)
local Store = require(UI.Parent.Store)

local C = Ui.C
local P = Ui.P
local S = Ui.S
local SP = Ui.SP

local Balance = Config.Balance

local Worlds = {}

local function build(window)
	local body = window.body
	local selected = 1
	local refresh

	C.SectionHeader("Worlds", "worlds", 1, body)
	local worldCards = {}
	for id, world in Config.Worlds do
		local card = C.Card({ size = UDim2.new(1, -8, 0, 104), layout = "none", layoutOrder = 1 + id, parent = body })
		Ui.accent(card.root, world.accentColor)
		local entry = { card = card }
		entry.name = Ui.text("title", world.name, { align = Enum.TextXAlignment.Left, scaled = true, size = UDim2.new(1, -330, 0, 30), position = UDim2.fromOffset(8, 0), parent = card.content })
		entry.bar = C.ProgressBar({ value = 0, role = "premium", text = "", size = UDim2.new(1, -330, 0, 28), parent = card.content })
		entry.bar.root.Position = UDim2.fromOffset(8, 40)
		entry.travel = C.Button({ text = "TRAVEL", role = "go", textStyle = "small", depth = S.depthSmall, size = UDim2.fromOffset(150, 48), anchor = Vector2.new(1, 0.5), position = UDim2.new(1, -160, 0.5, 0), parent = card.content, onActivated = function()
			if Toast.Result(Net.Request("Travel", id)) then
				Menus.Close()
			end
		end })
		entry.checkpoints = C.Button({ text = "CHECKPOINTS", role = "neutral", textStyle = "small", depth = S.depthSmall, size = UDim2.fromOffset(150, 48), anchor = Vector2.new(1, 0.5), position = UDim2.new(1, 0, 0.5, 0), parent = card.content, onActivated = function()
			selected = id
			refresh()
		end })
		worldCards[id] = entry
	end

	local header = C.SectionHeader("Checkpoints", "worlds", 10, body)
	local headerTitle = header:FindFirstChild("Title", true)
	Ui.text("caption", "Start a run from any checkpoint you have reached. Gold = boss checkpoint.", { color = P.textLow, size = UDim2.new(1, 0, 0, 20), layoutOrder = 11, parent = body })
	local grid = Ui.grid(body, Vector2.new(84, 52), 12, SP.sm)
	local checkpointButtons = {}
	local order = 0
	for wall = 0, Balance.WallsPerWorld - Balance.RoomEvery, Balance.RoomEvery do
		order += 1
		checkpointButtons[wall] = C.Button({
			text = if wall == 0 then "START" else tostring(wall),
			role = "locked",
			textStyle = "small",
			depth = S.depthSmall,
			size = UDim2.fromOffset(84, 52),
			layoutOrder = order,
			parent = grid,
			onActivated = function()
				if Toast.Result(Net.Request("StartRun", selected, wall)) then
					Menus.Close()
					if wall > 0 then
						local nextRoom = math.min(wall + Balance.RoomEvery, Balance.WallsPerWorld)
						Toast.Show(`Starting at checkpoint {wall}. The next room pays {Format.Number(Formula.RoomWins(selected, nextRoom))} Wins (before bonuses).`, "info")
					else
						Toast.Show("Run started!", "info")
					end
				end
			end,
		})
	end

	refresh = function()
		local data = Store.data
		if not data then
			return
		end
		if selected > data.MaxWorld then
			selected = data.World
		end
		for id, entry in worldCards do
			local unlocked = id <= data.MaxWorld
			local maxWall = data.MaxWall[id] or 0
			entry.card.setFeatured(id == selected)
			entry.bar.setValue(if unlocked then maxWall / Balance.WallsPerWorld else 0, false)
			entry.bar.setText(if unlocked then `WALL {maxWall} / {Balance.WallsPerWorld}` else `CLEAR WORLD {id - 1} TO UNLOCK`)
			entry.checkpoints.root.Visible = unlocked
			if not unlocked then
				entry.travel.setRole("locked")
				entry.travel.setIcon("lock")
				entry.travel.setText("LOCKED")
				entry.travel.setEnabled(false)
			elseif data.World == id then
				entry.travel.setRole("done")
				entry.travel.setIcon("check")
				entry.travel.setText("HERE")
				entry.travel.setEnabled(false)
			else
				entry.travel.setRole("go")
				entry.travel.setIcon(nil)
				entry.travel.setText("TRAVEL")
				entry.travel.setEnabled(true)
			end
		end
		if headerTitle and headerTitle:IsA("TextLabel") then
			headerTitle.Text = `Checkpoints · {Config.Worlds[selected].name}`
		end
		local maxWall = data.MaxWall[selected] or 0
		for wall, button in checkpointButtons do
			local reached = wall <= maxWall and selected <= data.MaxWorld
			local isBoss = wall > 0 and Formula.IsBoss(wall)
			button.setRole(if not reached then "locked" elseif isBoss then "premium" else "neutral")
			button.setEnabled(reached)
		end
	end
	return refresh
end

function Worlds.Register()
	Menus.Define({
		name = "Worlds",
		title = "Worlds",
		theme = "worlds",
		icon = "world",
		size = Vector2.new(760, 580),
		hud = { label = "Worlds", icon = "world", side = "right", order = 3 },
		build = build,
	})
end

return Worlds
