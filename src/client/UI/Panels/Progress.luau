--!nonstrict
-- Characters (Heroes) and Upgrades windows.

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

local Progress = {}

local function buildCharacters(body: Frame)
	local header = Kit.Label({ Parent = body, Text = "Heroes follow you and smash walls. Buy them in order!", TextColor3 = Kit.Colors.Muted, Size = UDim2.new(1, 0, 0, 24), MaxTextSize = 20 })
	header.TextXAlignment = Enum.TextXAlignment.Left
	local holder = Kit.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 1, -30), Parent = body })
	local grid = Kit.Grid(holder, UDim2.fromOffset(150, 196))
	local cards = {}
	for index, character in Config.Characters do
		local card = Kit.Card({ Parent = grid, LayoutOrder = index })
		Kit.Icon({ Parent = card, Color = character.primary, StrokeColor = character.auraColor, Text = Kit.Initials(character.name), Size = UDim2.fromOffset(62, 62), Position = UDim2.new(0.5, 0, 0, 8), AnchorPoint = Vector2.new(0.5, 0) })
		local short = string.match(character.name, "^([^,]+)") or character.name
		Kit.Label({ Parent = card, Text = short, Size = UDim2.new(1, -10, 0, 24), Position = UDim2.fromOffset(5, 74), MaxTextSize = 22 })
		Kit.Label({ Parent = card, Text = `+{Format.Number(character.auraPerClick)} / click`, TextColor3 = Kit.Colors.Aura, Size = UDim2.new(1, -10, 0, 20), Position = UDim2.fromOffset(5, 98), MaxTextSize = 18 })
		Kit.Label({ Parent = card, Text = `World {character.world}`, TextColor3 = Kit.Colors.Muted, Size = UDim2.new(1, -10, 0, 16), Position = UDim2.fromOffset(5, 118), MaxTextSize = 14 })
		local button = Kit.Button({ Parent = card, Text = "", Size = UDim2.new(1, -16, 0, 38), Position = UDim2.new(0, 8, 1, -46), MaxTextSize = 20 }, function()
			local data = Store.data
			if data and index == data.Character + 1 then
				local result = Net.Request("BuyCharacter")
				if Toast.Result(result) then
					Kit.Sound("Purchase", 0.6)
					Toast.Show(`{character.name} joined you!`, "rare")
				end
			end
		end)
		cards[index] = { card = card, button = button }
	end
	return function()
		local data = Store.data
		if not data then
			return
		end
		for index, entry in cards do
			local character = Config.Characters[index]
			local button = entry.button
			if index < data.Character then
				button.Text = "Owned"
				Kit.SetButtonColor(button, Kit.Colors.Locked)
			elseif index == data.Character then
				button.Text = "Equipped"
				Kit.SetButtonColor(button, Kit.Colors.Good)
			elseif index == data.Character + 1 then
				if character.world > data.MaxWorld then
					button.Text = `World {character.world}`
					Kit.SetButtonColor(button, Kit.Colors.Locked)
				else
					button.Text = `{Format.Number(character.price)} Wins`
					Kit.SetButtonColor(button, if Store.Wins() >= character.price then Kit.Colors.Wins else Kit.Colors.Orange)
				end
			else
				button.Text = "Locked"
				Kit.SetButtonColor(button, Kit.Colors.Locked)
			end
			entry.card.BackgroundColor3 = if index == data.Character then Kit.Darken(Kit.Colors.Good, 0.55) else Kit.Colors.PanelLight
		end
	end
end

local function buildUpgrades(body: Frame)
	local list = Kit.List(body, 8)
	local rows = {}
	for i, upgrade in Config.Balance.Upgrades do
		local row = Kit.Card({ Parent = list, Size = UDim2.new(1, -16, 0, 74), LayoutOrder = i })
		local title = Kit.Label({ Parent = row, Text = upgrade.name, Size = UDim2.new(0.5, 0, 0, 28), Position = UDim2.fromOffset(12, 6), MaxTextSize = 26 })
		title.TextXAlignment = Enum.TextXAlignment.Left
		local desc = Kit.Label({ Parent = row, Text = upgrade.description, TextColor3 = Kit.Colors.Muted, Size = UDim2.new(0.6, 0, 0, 20), Position = UDim2.fromOffset(12, 36), MaxTextSize = 16 })
		desc.TextXAlignment = Enum.TextXAlignment.Left
		local level = Kit.Label({ Parent = row, Text = "", TextColor3 = Kit.Colors.Wins, Size = UDim2.new(0, 220, 0, 24), Position = UDim2.new(1, -400, 0, 8), MaxTextSize = 18 })
		local effect = Kit.Label({ Parent = row, Text = "", TextColor3 = Kit.Colors.Good, Size = UDim2.new(0, 220, 0, 22), Position = UDim2.new(1, -400, 0, 36), MaxTextSize = 18 })
		local button = Kit.Button({ Parent = row, Text = "", Size = UDim2.fromOffset(160, 50), Position = UDim2.new(1, -172, 0, 12), MaxTextSize = 20 }, function()
			local result = Net.Request("BuyUpgrade", upgrade.id)
			if Toast.Result(result) then
				Kit.Sound("Purchase", 0.5)
			end
		end)
		rows[upgrade.id] = { level = level, effect = effect, button = button }
	end

	local function describe(id: string, lvl: number): string
		local u = Formula.UpgradeById[id]
		local value = Formula.UpgradeEffect(id, lvl)
		if u.format == "percent" then
			return Format.Percent(value)
		elseif u.format == "speed" then
			return `-{math.floor((1 - value) * 100 + 0.5)}% attack time`
		end
		return `+{Format.Number(value)}`
	end

	return function()
		local data = Store.data
		if not data then
			return
		end
		for id, row in rows do
			local u = Formula.UpgradeById[id]
			local lvl = data.Upgrades[id] or 0
			row.level.Text = `Level {lvl} / {u.maxLevel}`
			if lvl >= u.maxLevel then
				row.effect.Text = describe(id, lvl)
				row.button.Text = "MAX"
				Kit.SetButtonColor(row.button, Kit.Colors.Locked)
			else
				row.effect.Text = `{describe(id, lvl)} -> {describe(id, lvl + 1)}`
				local cost = Formula.UpgradeCost(id, lvl)
				row.button.Text = `{Format.Number(cost)} Wins`
				Kit.SetButtonColor(row.button, if Store.Wins() >= cost then Kit.Colors.Good else Kit.Colors.Locked)
			end
		end
	end
end

function Progress.Register()
	Windows.Register("Characters", "Heroes", Kit.Colors.Orange, buildCharacters)
	Windows.Register("Upgrades", "Upgrades", Kit.Colors.Good, buildUpgrades)
end

return Progress
