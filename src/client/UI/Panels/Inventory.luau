--!nonstrict
-- Inventory window: Artifacts (boss drops) and Trails (no-hit final boss
-- rewards). Undiscovered items show as "???" with where to find them.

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

local Artifacts = Config.Artifacts
local Rarities = Config.Rarities
local Balance = Config.Balance

local Inventory = {}

local function rarityColor(name: string): Color3
	local r = Rarities.ByName[name]
	return if r then r.color else Kit.Colors.Muted
end

local function build(body: Frame)
	local tab = "Artifacts"
	local summary = Kit.Label({ Parent = body, Text = "", TextColor3 = Kit.Colors.Muted, Size = UDim2.new(1, -330, 0, 36), Position = UDim2.fromOffset(320, 2), MaxTextSize = 16 })
	summary.TextXAlignment = Enum.TextXAlignment.Right
	local holder = Kit.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 46), Size = UDim2.new(1, 0, 1, -46), Parent = body })
	local grid = Kit.Grid(holder, UDim2.fromOffset(150, 176))
	local refresh

	local function artifactCards(data)
		local equippedCount = #data.EquippedArtifacts
		local bonuses = Formula.ArtifactBonuses(data)
		local parts = {}
		for kind, value in bonuses do
			table.insert(parts, `{Artifacts.KindLabel[kind]} {Format.Percent(value)}`)
		end
		summary.Text = `Equipped {equippedCount}/{Artifacts.EquipSlots}` .. (if #parts > 0 then "  |  " .. table.concat(parts, ", ") else "")
		for i, art in Artifacts.List do
			local owned = data.Artifacts[art.id]
			local equipped = table.find(data.EquippedArtifacts, art.id) ~= nil
			local color = rarityColor(art.rarity)
			local card = Kit.Card({ Parent = grid, LayoutOrder = i, StrokeColor = if equipped then Kit.Colors.Good else color, StrokeThickness = if equipped then 4 else 2.5 })
			if owned then
				Kit.Icon({ Parent = card, Color = Kit.Darken(color, 0.2), StrokeColor = color, Text = art.glyph, Image = art.icon, Size = UDim2.fromOffset(54, 54), Position = UDim2.new(0.5, 0, 0, 6), AnchorPoint = Vector2.new(0.5, 0) })
				Kit.Label({ Parent = card, Text = art.name, Size = UDim2.new(1, -8, 0, 20), Position = UDim2.fromOffset(4, 64), MaxTextSize = 17 })
				Kit.Label({ Parent = card, Text = art.rarity, TextColor3 = color, Size = UDim2.new(1, -8, 0, 16), Position = UDim2.fromOffset(4, 84), MaxTextSize = 14 })
				Kit.Label({ Parent = card, Text = `{Format.Percent(art.bonus)} {Artifacts.KindLabel[art.kind]}`, TextColor3 = Kit.Colors.Good, Size = UDim2.new(1, -8, 0, 18), Position = UDim2.fromOffset(4, 102), MaxTextSize = 16 })
				Kit.Button({ Parent = card, Text = if equipped then "Unequip" else "Equip", Color = if equipped then Kit.Colors.Bad else Kit.Colors.Blue, Size = UDim2.new(1, -16, 0, 40), Position = UDim2.new(0, 8, 1, -48), MaxTextSize = 18 }, function()
					Toast.Result(Net.Request("EquipArtifact", art.id, not equipped))
				end)
			else
				Kit.Icon({ Parent = card, Color = Kit.Colors.Locked, Text = "?", Size = UDim2.fromOffset(54, 54), Position = UDim2.new(0.5, 0, 0, 6), AnchorPoint = Vector2.new(0.5, 0) })
				Kit.Label({ Parent = card, Text = "???", Size = UDim2.new(1, -8, 0, 20), Position = UDim2.fromOffset(4, 64), MaxTextSize = 18 })
				Kit.Label({ Parent = card, Text = art.rarity, TextColor3 = color, Size = UDim2.new(1, -8, 0, 16), Position = UDim2.fromOffset(4, 84), MaxTextSize = 14 })
				Kit.Label({ Parent = card, Text = `Boss: {Config.Worlds[art.world].bossName[art.boss]}`, TextColor3 = Kit.Colors.Muted, Size = UDim2.new(1, -8, 0, 32), Position = UDim2.fromOffset(4, 104), MaxTextSize = 13 })
				Kit.Label({ Parent = card, Text = `World {art.world}, wall {art.boss * Balance.BossEvery}  ({math.floor(art.dropChance * 1000 + 0.5) / 10}%)`, TextColor3 = Kit.Colors.Muted, Size = UDim2.new(1, -8, 0, 28), Position = UDim2.fromOffset(4, 138), MaxTextSize = 12 })
			end
		end
	end

	local function trailCards(data)
		local current = nil
		for _, t in Balance.Trails do
			if t.id == data.Trail then
				current = t
			end
		end
		summary.Text = if current then `Equipped: {current.name} ({Format.Percent(current.aura)} Aura)` else "No trail equipped"
		for i, trail in Balance.Trails do
			local owned = data.Trails[trail.id]
			local equipped = data.Trail == trail.id
			local card = Kit.Card({ Parent = grid, LayoutOrder = i, StrokeColor = if equipped then Kit.Colors.Good else trail.colors[1], StrokeThickness = if equipped then 4 else 2.5 })
			local swatch = Kit.new("Frame", { Size = UDim2.new(1, -20, 0, 40), Position = UDim2.fromOffset(10, 10), BackgroundColor3 = Color3.new(1, 1, 1), Parent = card }, {
				Kit.Corner(10),
				Kit.new("UIGradient", { Color = ColorSequence.new(trail.colors[1], trail.colors[2]) }),
			})
			swatch.BackgroundTransparency = if owned then 0 else 0.7
			Kit.Label({ Parent = card, Text = if owned then trail.name else "???", Size = UDim2.new(1, -8, 0, 20), Position = UDim2.fromOffset(4, 56), MaxTextSize = 17 })
			Kit.Label({ Parent = card, Text = `{Format.Percent(trail.aura)} Aura`, TextColor3 = Kit.Colors.Good, Size = UDim2.new(1, -8, 0, 18), Position = UDim2.fromOffset(4, 78), MaxTextSize = 16 })
			if owned then
				Kit.Button({ Parent = card, Text = if equipped then "Unequip" else "Equip", Color = if equipped then Kit.Colors.Bad else Kit.Colors.Blue, Size = UDim2.new(1, -16, 0, 40), Position = UDim2.new(0, 8, 1, -48), MaxTextSize = 18 }, function()
					Toast.Result(Net.Request("EquipTrail", if equipped then "" else trail.id))
				end)
			else
				Kit.Label({ Parent = card, Text = `Beat {Config.Worlds[trail.world].name}'s final boss without getting hit`, TextColor3 = Kit.Colors.Muted, Size = UDim2.new(1, -8, 0, 60), Position = UDim2.fromOffset(4, 100), MaxTextSize = 14, TextWrapped = true })
			end
		end
	end

	refresh = function()
		local data = Store.data
		if not data then
			return
		end
		Kit.Clear(grid)
		if tab == "Artifacts" then
			artifactCards(data)
		else
			trailCards(data)
		end
	end
	local setTab = Kit.Tabs(body, { "Artifacts", "Trails" }, function(name)
		tab = name
		refresh()
	end)
	setTab("Artifacts")
	return refresh
end

function Inventory.Register()
	Windows.Register("Inventory", "Inventory", Kit.Colors.Blue, build, UDim2.fromOffset(760, 500))
end

return Inventory
