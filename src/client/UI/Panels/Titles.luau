--!nonstrict
-- TITLES (theme Lemon). One focal action: ROLL. The last roll shows on a
-- featured card; Auto Roll repeats; the list shows every title with its odds
-- (current luck included, same tables as the server) and EQUIP for owned ones.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Game = ReplicatedStorage:WaitForChild("Game")
local Config = require(Game:WaitForChild("Config"))
local Formula = require(Game:WaitForChild("Formula"))
local Format = require(Game:WaitForChild("Format"))
local Shared = ReplicatedStorage:WaitForChild("LihFolk")
local Net = require(Shared:WaitForChild("Net"))
local Odds = require(Shared:WaitForChild("Odds"))

local UI = script.Parent.Parent
local Ui = require(UI.Ui)
local Menus = require(UI.Menus)
local Toast = require(UI.Toast)
local Store = require(UI.Parent.Store)

local C = Ui.C
local P = Ui.P
local S = Ui.S
local SP = Ui.SP

local Titles = Config.Titles
local Rarities = Config.Rarities

local TitlesPanel = {}

local autoRoll = false

local function rarityColor(name: string): Color3
	local r = Rarities.ByName[name]
	return if r then r.color else P.textLow
end

local function build(window)
	local body = window.body

	-- Last roll
	local result = C.Card({ size = UDim2.new(1, -8, 0, 138), featured = true, gap = 2, layoutOrder = 1, parent = body })
	C.Pill("LAST ROLL", { role = "neutral", layoutOrder = 1, parent = result.content })
	local resultName = Ui.text("display", "Roll for a title!", { scaled = true, size = UDim2.new(1, 0, 0, 40), layoutOrder = 2, parent = result.content })
	local resultInfo = Ui.text("body", "Titles multiply your Aura. Rarer titles give more.", { color = P.textMid, size = UDim2.new(1, 0, 0, 22), layoutOrder = 3, parent = result.content })

	local actions = Ui.row(body, S.buttonH + 8, 2)
	local function rollOnce(): boolean
		local res = Net.Request("RollTitle")
		if res.ok then
			local def = Titles.ById[res.data.title]
			resultName.Text = def.name
			resultName.TextColor3 = rarityColor(def.rarity)
			resultInfo.Text = `{def.rarity} ({if def.oneIn > 0 then Format.OneIn(def.oneIn) else "Starter"})   x{Format.Number(def.aura)} Aura` .. (if res.data.equipped then "   EQUIPPED!" else "")
			Ui.pop(result.root, 0.94)
			Ui.sound("Roll", 0.4)
			return true
		end
		if res.code ~= "TooFast" and res.code ~= "Busy" then
			Toast.Result(res)
			return false
		end
		return true
	end
	local rollButton = C.Button({ text = "ROLL", icon = "roll", role = "go", purchase = true, size = UDim2.fromOffset(220, S.buttonH), layoutOrder = 1, parent = actions, onActivated = function()
		rollOnce()
	end })
	local autoButton
	autoButton = C.Button({ text = "AUTO ROLL: OFF", role = "neutral", size = UDim2.fromOffset(240, S.buttonH), layoutOrder = 2, parent = actions, onActivated = function()
		autoRoll = not autoRoll
		Ui.onOff(autoButton, "AUTO ROLL", autoRoll)
		while autoRoll do
			if not rollOnce() then
				break
			end
			task.wait(Titles.AutoRollInterval)
		end
		autoRoll = false
		Ui.onOff(autoButton, "AUTO ROLL", false)
	end })
	window.defaultSelection = rollButton.hit
	local costLine = Ui.text("small", "", { color = P.wins, size = UDim2.new(1, 0, 0, 24), layoutOrder = 3, parent = body })

	local autoEquip = C.SettingRow({
		label = "Auto-equip better titles",
		description = "Equip a new title right away when it beats yours.",
		icon = "title",
		value = true,
		layoutOrder = 4,
		parent = body,
		onChanged = function(value: boolean)
			Toast.Result(Net.Request("SetAutoEquipTitles", value))
		end,
	})

	local equippedRow = Ui.row(body, 48, 5, SP.md)
	local equippedLabel = Ui.text("body", "", { color = P.textMid, size = UDim2.new(1, -180, 1, 0), align = Enum.TextXAlignment.Left, layoutOrder = 1, parent = equippedRow })
	local unequip = C.Button({ text = "UNEQUIP", role = "neutral", textStyle = "small", depth = S.depthSmall, size = UDim2.fromOffset(150, 46), layoutOrder = 2, parent = equippedRow, onActivated = function()
		Toast.Result(Net.Request("EquipTitle", ""))
	end })

	C.SectionHeader("All titles (odds include your luck)", "titles", 6, body)
	local rows = {}
	for i, def in Titles.List do
		local color = rarityColor(def.rarity)
		local card = C.Card({ size = UDim2.new(1, -8, 0, 68), layout = "none", layoutOrder = 100 + i, parent = body }) -- weakest at the top
		Ui.accent(card.root, color)
		Ui.text("title", def.name, { color = color, align = Enum.TextXAlignment.Left, scaled = true, size = UDim2.new(1, -300, 0, 26), position = UDim2.fromOffset(8, -2), parent = card.content })
		local sub = Ui.text("caption", "", { color = P.textMid, align = Enum.TextXAlignment.Left, size = UDim2.new(1, -300, 0, 18), position = UDim2.fromOffset(8, 26), parent = card.content })
		Ui.text("number", `x{Format.Number(def.aura)}`, { color = P.aura, scaled = true, size = UDim2.fromOffset(100, 30), anchor = Vector2.new(1, 0.5), position = UDim2.new(1, -150, 0.5, 0), parent = card.content })
		local button = C.Button({
			text = "???",
			role = "locked",
			textStyle = "small",
			depth = S.depthSmall,
			size = UDim2.fromOffset(136, 46),
			anchor = Vector2.new(1, 0.5),
			position = UDim2.new(1, 0, 0.5, 0),
			parent = card.content,
			onActivated = function()
				Toast.Result(Net.Request("EquipTitle", def.id))
			end,
		})
		rows[def.id] = { sub = sub, button = button }
	end
	Ui.text("caption", Odds.Disclaimer, { color = P.textLow, wrap = true, size = UDim2.new(1, 0, 0, 20), layoutOrder = 1000, parent = body })

	return function()
		local data = Store.data
		local stats = Store.stats
		if not data or not stats then
			return
		end
		local current = Titles.ById[data.Title]
		equippedLabel.Text = if current then `Equipped: {current.name} (x{Format.Number(current.aura)} Aura)` else "No title equipped"
		unequip.root.Visible = current ~= nil
		costLine.Text = (if data.FreeRolls > 0 then `{data.FreeRolls} FREE ROLLS LEFT` else `{Format.Number(Formula.TitleRollCost(data))} WINS PER ROLL`)
			.. `   ·   TITLE LUCK x{Format.Number(stats.titleLuck)}`
		autoEquip.toggle.set(data.Settings.AutoEquipTitles == true, true)

		local finals = Odds.Flatten(Formula.TitleTiers(), { luck = stats.titleLuck })
		for _, shown in Odds.Shown(finals) do
			local row = rows[shown.id]
			if row then
				local owned = data.Titles[shown.id] or 0
				local def = Titles.ById[shown.id]
				row.sub.Text = `{def.rarity}  ·  {shown.text} ({shown.oneIn})` .. (if owned > 0 then `  ·  owned x{owned}` else "")
				if data.Title == shown.id then
					row.button.setRole("done")
					row.button.setText("EQUIPPED")
					row.button.setIcon("check")
					row.button.setEnabled(false)
				elseif owned > 0 then
					row.button.setRole("info")
					row.button.setText("EQUIP")
					row.button.setIcon(nil)
					row.button.setEnabled(true)
				else
					row.button.setRole("locked")
					row.button.setText("???")
					row.button.setIcon(nil)
					row.button.setEnabled(false)
				end
			end
		end
	end
end

function TitlesPanel.Register()
	Menus.Define({
		name = "Titles",
		title = "Titles",
		theme = "titles",
		icon = "title",
		size = Vector2.new(760, 580),
		hud = { label = "Titles", icon = "title", side = "right", order = 1 },
		build = build,
	})
end

return TitlesPanel
