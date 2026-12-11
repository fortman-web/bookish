--!nonstrict
-- WORLDS (theme Lagoon): your progress in each world and travel between the
-- unlocked ones. Runs always start at the hub (no checkpoints).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Game = ReplicatedStorage:WaitForChild("Game")
local Config = require(Game:WaitForChild("Config"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))

local UI = script.Parent.Parent
local Ui = require(UI.Ui)
local Menus = require(UI.Menus)
local Toast = require(UI.Toast)
local Store = require(UI.Parent.Store)

local C = Ui.C
local P = Ui.P
local S = Ui.S

local Balance = Config.Balance

local Worlds = {}

local function build(window)
	local body = window.body

	local worldCards = {}
	for id, world in Config.Worlds do
		local card = C.Card({ size = UDim2.new(1, -8, 0, 104), layout = "none", layoutOrder = 1 + id, parent = body })
		Ui.accent(card.root, world.accentColor)
		local entry = { card = card }
		entry.name = Ui.text("title", world.name, { align = Enum.TextXAlignment.Left, scaled = true, size = UDim2.new(1, -170, 0, 30), position = UDim2.fromOffset(8, 0), parent = card.content })
		entry.bar = C.ProgressBar({ value = 0, role = "premium", text = "", size = UDim2.new(1, -170, 0, 28), parent = card.content })
		entry.bar.root.Position = UDim2.fromOffset(8, 40)
		entry.travel = C.Button({ text = "TRAVEL", role = "go", textStyle = "small", depth = S.depthSmall, size = UDim2.fromOffset(150, 48), anchor = Vector2.new(1, 0.5), position = UDim2.new(1, 0, 0.5, 0), parent = card.content, onActivated = function()
			if Toast.Result(Net.Request("Travel", id)) then
				Menus.Close()
			end
		end })
		worldCards[id] = entry
	end

	local function refresh()
		local data = Store.data
		if not data then
			return
		end
		for id, entry in worldCards do
			local unlocked = id <= data.MaxWorld
			local maxWall = data.MaxWall[id] or 0
			entry.card.setFeatured(id == data.World)
			entry.bar.setValue(if unlocked then maxWall / Balance.WallsPerWorld else 0, false)
			entry.bar.setText(if unlocked then `WALL {maxWall} / {Balance.WallsPerWorld}` else `CLEAR WORLD {id - 1} TO UNLOCK`)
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
	end
	return refresh
end

function Worlds.Register()
	Menus.Define({
		name = "Worlds",
		title = "Worlds",
		theme = "worlds",
		icon = "world",
		size = Vector2.new(760, 440),
		hud = { label = "Worlds", icon = "world", side = "right", order = 3 },
		build = build,
	})
end

return Worlds
