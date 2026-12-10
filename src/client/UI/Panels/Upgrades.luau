--!nonstrict
-- UPGRADES (theme Lime). One row per upgrade: what it does, level, the
-- effect now -> next, and a price slab (green when affordable, dark with the
-- price when not, pale MAX when done). The server checks every purchase.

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

local Upgrades = {}

local ICONS = {
	Aura = "aura",
	Wins = "wins",
	Damage = "boss",
	AttackSpeed = "boost",
	WalkSpeed = "motion",
	EggLuck = "egg",
	TitleLuck = "title",
	PetStorage = "pet",
}

local function describe(id: string, level: number): string
	local u = Formula.UpgradeById[id]
	local value = Formula.UpgradeEffect(id, level)
	if u.format == "percent" then
		return Format.Percent(value)
	elseif u.format == "speed" then
		return `-{math.floor((1 - value) * 100 + 0.5)}% time`
	end
	return `+{Format.Number(value)}`
end

local function build(window)
	local body = window.body
	Ui.text("caption", "Spend Wins on permanent upgrades. They are never reset by rebirths.", {
		color = P.textLow,
		size = UDim2.new(1, 0, 0, 22),
		layoutOrder = 0,
		parent = body,
	})
	local rows = {}
	for i, upgrade in Config.Balance.Upgrades do
		local card = C.Card({ size = UDim2.new(1, -8, 0, 92), layout = "none", layoutOrder = i, parent = body })
		local icon = Ui.Icons.make(ICONS[upgrade.id] or "upgrade", UDim2.fromOffset(48, 48))
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.Position = UDim2.new(0, 0, 0.5, 0)
		icon.Parent = card.content
		Ui.text("title", upgrade.name, {
			align = Enum.TextXAlignment.Left,
			scaled = true,
			size = UDim2.new(0.45, -64, 0, 30),
			position = UDim2.fromOffset(60, 2),
			parent = card.content,
		})
		Ui.text("caption", upgrade.description, {
			color = P.textMid,
			align = Enum.TextXAlignment.Left,
			size = UDim2.new(0.45, -64, 0, 20),
			position = UDim2.fromOffset(60, 38),
			parent = card.content,
		})
		local level = Ui.text("small", "", {
			color = P.textMid,
			align = Enum.TextXAlignment.Left,
			scaled = true,
			size = UDim2.new(0.55, -184, 0, 24),
			position = UDim2.new(0.45, 0, 0, 4),
			parent = card.content,
		})
		local effect = Ui.text("caption", "", {
			color = P.positive,
			align = Enum.TextXAlignment.Left,
			size = UDim2.new(0.55, -184, 0, 22),
			position = UDim2.new(0.45, 0, 0, 34),
			parent = card.content,
		})
		local button = C.Button({
			text = "",
			icon = "wins",
			role = "locked",
			purchase = true,
			textStyle = "number",
			size = UDim2.fromOffset(172, S.buttonH),
			anchor = Vector2.new(1, 0.5),
			position = UDim2.new(1, 0, 0.5, 0),
			parent = card.content,
			onActivated = function()
				local result = Net.Request("BuyUpgrade", upgrade.id)
				if Toast.Result(result) then
					Ui.sound("Purchase", 0.5)
				end
			end,
		})
		rows[upgrade.id] = { level = level, effect = effect, button = button }
		if i == 1 then
			window.defaultSelection = button.hit
		end
	end

	return function()
		local data = Store.data
		if not data then
			return
		end
		local wins = Store.Wins()
		for id, row in rows do
			local u = Formula.UpgradeById[id]
			local lvl = data.Upgrades[id] or 0
			row.level.Text = `LEVEL {lvl} / {u.maxLevel}`
			if lvl >= u.maxLevel then
				row.effect.Text = describe(id, lvl)
				row.button.setRole("done")
				row.button.setIcon("check")
				row.button.setText("MAX")
				row.button.setEnabled(false)
			else
				row.effect.Text = `{describe(id, lvl)}  >  {describe(id, lvl + 1)}`
				local cost = Formula.UpgradeCost(id, lvl)
				local can = wins >= cost
				row.button.setIcon("wins")
				row.button.setRole(if can then "go" else "locked")
				row.button.setText(Format.Number(cost))
				row.button.setEnabled(can)
			end
		end
	end
end

function Upgrades.Register()
	Menus.Define({
		name = "Upgrades",
		title = "Upgrades",
		theme = "upgrades",
		icon = "upgrade",
		size = Vector2.new(760, 560),
		hud = { label = "Upgrades", icon = "upgrade", side = "right", order = 2 },
		build = build,
	})
end

return Upgrades
