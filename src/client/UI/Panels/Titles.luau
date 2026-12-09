--!nonstrict
-- Titles window: roll (single and Auto Roll), odds with current luck, and
-- the owned titles you can equip.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Game = ReplicatedStorage:WaitForChild("Game")
local Config = require(Game:WaitForChild("Config"))
local Formula = require(Game:WaitForChild("Formula"))
local Format = require(Game:WaitForChild("Format"))
local Shared = ReplicatedStorage:WaitForChild("LihFolk")
local Net = require(Shared:WaitForChild("Net"))
local Odds = require(Shared:WaitForChild("Odds"))

local UI = script.Parent.Parent
local Kit = require(UI.Kit)
local Windows = require(UI.Windows)
local Toast = require(UI.Toast)
local Store = require(UI.Parent.Store)

local Titles = Config.Titles
local Rarities = Config.Rarities

local TitlesPanel = {}

local autoRoll = false

local function rarityColor(name: string): Color3
	local r = Rarities.ByName[name]
	return if r then r.color else Kit.Colors.Muted
end

local function build(body: Frame)
	-- Left: roll area. Right: list of titles (odds + owned + equip).
	local left = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0.42, -6, 1, 0), Parent = body })
	local right = Kit.new("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0.42, 6, 0, 0), Size = UDim2.new(0.58, -6, 1, 0), Parent = body })

	local result = Kit.Card({ Parent = left, Size = UDim2.new(1, 0, 0, 150), Color = Kit.Colors.Background })
	local resultName = Kit.Label({ Parent = result, Text = "Roll for a title!", Size = UDim2.new(1, -16, 0, 44), Position = UDim2.fromOffset(8, 24), MaxTextSize = 38 })
	local resultInfo = Kit.Label({ Parent = result, Text = "", TextColor3 = Kit.Colors.Muted, Size = UDim2.new(1, -16, 0, 24), Position = UDim2.fromOffset(8, 76), MaxTextSize = 20 })
	local resultBonus = Kit.Label({ Parent = result, Text = "", TextColor3 = Kit.Colors.Aura, Size = UDim2.new(1, -16, 0, 24), Position = UDim2.fromOffset(8, 104), MaxTextSize = 20 })

	local equippedLabel = Kit.Label({ Parent = left, Text = "", Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 158), MaxTextSize = 20 })
	local costLabel = Kit.Label({ Parent = left, Text = "", TextColor3 = Kit.Colors.Wins, Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 184), MaxTextSize = 18 })
	local luckLabel = Kit.Label({ Parent = left, Text = "", TextColor3 = Kit.Colors.Good, Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 206), MaxTextSize = 16 })

	local function showRoll(id: string, equipped: boolean)
		local def = Titles.ById[id]
		resultName.Text = def.name
		resultName.TextColor3 = rarityColor(def.rarity)
		resultInfo.Text = `{def.rarity}  ({Format.OneIn(def.oneIn)})`
		resultBonus.Text = `x{Format.Number(def.aura)} Aura` .. (if equipped then "  - equipped!" else "")
		Kit.Pop(result)
	end

	local function rollOnce(): boolean
		local res = Net.Request("RollTitle")
		if res.ok then
			showRoll(res.data.title, res.data.equipped)
			Kit.Sound("Roll", 0.4)
			return true
		end
		if res.code ~= "TooFast" and res.code ~= "Busy" then
			Toast.Result(res)
			return false
		end
		return true
	end

	Kit.Button({ Parent = left, Text = "Roll", Color = Kit.Colors.Aura, Size = UDim2.new(0.48, 0, 0, 54), Position = UDim2.fromOffset(0, 236) }, function()
		rollOnce()
	end)
	local autoButton
	autoButton = Kit.Button({ Parent = left, Text = "Auto Roll: OFF", Color = Kit.Colors.Locked, Size = UDim2.new(0.48, 0, 0, 54), Position = UDim2.new(0.52, 0, 0, 236), MaxTextSize = 20 }, function()
		autoRoll = not autoRoll
		autoButton.Text = if autoRoll then "Auto Roll: ON" else "Auto Roll: OFF"
		Kit.SetButtonColor(autoButton, if autoRoll then Kit.Colors.Good else Kit.Colors.Locked)
		while autoRoll do
			if not rollOnce() then
				autoRoll = false
			end
			task.wait(Titles.AutoRollInterval)
		end
		autoButton.Text = "Auto Roll: OFF"
		Kit.SetButtonColor(autoButton, Kit.Colors.Locked)
	end)
	local autoEquip
	autoEquip = Kit.Button({ Parent = left, Text = "", Color = Kit.Colors.Locked, Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, 298), MaxTextSize = 18 }, function()
		local data = Store.data
		if data then
			Toast.Result(Net.Request("SetAutoEquipTitles", not data.Settings.AutoEquipTitles))
		end
	end)
	Kit.Button({ Parent = left, Text = "Unequip title", Color = Kit.Colors.Bad, Size = UDim2.new(1, 0, 0, 36), Position = UDim2.fromOffset(0, 346), MaxTextSize = 18 }, function()
		Toast.Result(Net.Request("EquipTitle", ""))
	end)

	Kit.Label({ Parent = right, Text = "Titles and odds (with your luck)", TextColor3 = Kit.Colors.Muted, Size = UDim2.new(1, 0, 0, 22), MaxTextSize = 18 })
	local listHolder = Kit.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 1, -44), Parent = right })
	local list = Kit.List(listHolder, 6)
	Kit.Label({ Parent = right, Text = Odds.Disclaimer, TextColor3 = Kit.Colors.Muted, Size = UDim2.new(1, 0, 0, 16), Position = UDim2.new(0, 0, 1, -16), MaxTextSize = 12 })

	local rows = {}
	for i, def in Titles.List do
		local color = rarityColor(def.rarity)
		local row = Kit.Card({ Parent = list, Size = UDim2.new(1, -16, 0, 50), LayoutOrder = #Titles.List - i, StrokeColor = color })
		local name = Kit.Label({ Parent = row, Text = def.name, TextColor3 = color, Size = UDim2.new(0.45, 0, 0, 24), Position = UDim2.fromOffset(10, 4), MaxTextSize = 22 })
		name.TextXAlignment = Enum.TextXAlignment.Left
		local sub = Kit.Label({ Parent = row, Text = "", TextColor3 = Kit.Colors.Muted, Size = UDim2.new(0.6, 0, 0, 16), Position = UDim2.fromOffset(10, 28), MaxTextSize = 14 })
		sub.TextXAlignment = Enum.TextXAlignment.Left
		local bonus = Kit.Label({ Parent = row, Text = `x{Format.Number(def.aura)}`, TextColor3 = Kit.Colors.Aura, Size = UDim2.fromOffset(70, 24), Position = UDim2.new(1, -190, 0, 12), MaxTextSize = 20 })
		local button = Kit.Button({ Parent = row, Text = "", Size = UDim2.fromOffset(100, 38), Position = UDim2.new(1, -108, 0, 6), MaxTextSize = 18 }, function()
			local data = Store.data
			if data and data.Titles[def.id] then
				Toast.Result(Net.Request("EquipTitle", def.id))
			end
		end)
		rows[def.id] = { sub = sub, button = button, bonus = bonus }
	end

	return function()
		local data = Store.data
		local stats = Store.stats
		if not data or not stats then
			return
		end
		local current = Titles.ById[data.Title]
		equippedLabel.Text = if current then `Equipped: {current.name} (x{Format.Number(current.aura)})` else "No title equipped"
		costLabel.Text = if data.FreeRolls > 0 then `{data.FreeRolls} free rolls left!` else `{Format.Number(Formula.TitleRollCost(data))} Wins per roll`
		luckLabel.Text = `Title Luck x{Format.Number(stats.titleLuck)}`
		autoEquip.Text = if data.Settings.AutoEquipTitles then "Auto-equip better titles: ON" else "Auto-equip better titles: OFF"
		Kit.SetButtonColor(autoEquip, if data.Settings.AutoEquipTitles then Kit.Colors.Good else Kit.Colors.Locked)

		local finals = Odds.Flatten(Formula.TitleTiers(), { luck = stats.titleLuck })
		for _, shown in Odds.Shown(finals) do
			local row = rows[shown.id]
			local owned = data.Titles[shown.id] or 0
			row.sub.Text = `{shown.text} ({shown.oneIn})` .. (if owned > 0 then `  |  owned x{owned}` else "")
			if data.Title == shown.id then
				row.button.Text = "Equipped"
				Kit.SetButtonColor(row.button, Kit.Colors.Good)
			elseif owned > 0 then
				row.button.Text = "Equip"
				Kit.SetButtonColor(row.button, Kit.Colors.Blue)
			else
				row.button.Text = "???"
				Kit.SetButtonColor(row.button, Kit.Colors.Locked)
			end
		end
	end
end

function TitlesPanel.Register()
	Windows.Register("Titles", "Titles", Kit.Colors.Aura, build, UDim2.fromOffset(760, 480))
end

return TitlesPanel
